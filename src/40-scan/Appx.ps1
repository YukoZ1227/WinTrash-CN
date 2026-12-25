# ════════════════════════════ [M3] UWP / APPX ORPHAN AUDIT (按需 · 只读) ════════════════════════════
# 不进入 $scanModules，默认全量扫描耗时不受影响（由 -Action appx / 体检页按钮按需触发）。
# 管理员用 Get-AppxPackage -AllUsers；非管理员降级为当前用户并明确标注。
# 枚举失败逐项跳过，不抛异常中断；Microsoft.* / Windows.* 系统包白名单；
# WSL vhdx 仅提示不删除；全程只读，GUI 只提供「打开目录」。

function Test-AppxSystemPackage {
    param([string]$Name)
    if (-not $Name) { return $false }
    return ($Name -match '^(Microsoft\.|Windows\.|MicrosoftWindows\.)')
}

function Get-AppxVhdxHints {
    # 只看两处常见位置的一层 *.vhdx，不递归整个包目录（避免 10s 预算被撑爆）
    param([string]$InstallLocation, [string]$PackageFamilyName)
    $hits = New-Object System.Collections.Generic.List[string]
    $dirs = @()
    if ($InstallLocation -and (Test-Path -LiteralPath $InstallLocation -ErrorAction SilentlyContinue)) { $dirs += $InstallLocation }
    if ($PackageFamilyName) {
        $local = Get-SafeFolderPath -Name 'LocalAppData'
        $state = Join-Path (Join-Path $local 'Packages') (Join-Path $PackageFamilyName 'LocalState')
        if (Test-Path -LiteralPath $state -ErrorAction SilentlyContinue) { $dirs += $state }
    }
    foreach ($d in $dirs) {
        try {
            foreach ($f in [System.IO.Directory]::EnumerateFiles($d, '*.vhdx', [System.IO.SearchOption]::TopDirectoryOnly)) {
                [void]$hits.Add($f)
            }
        } catch { }
    }
    return $hits.ToArray()
}

function Get-AppxPackages {
    # -Entries / -PackagesRoot / -OrphanNames 仅供测试注入，生产调用不传
    param([switch]$AllUsers, [object[]]$Entries = $null, [string]$PackagesRoot = $null, [string[]]$OrphanNames = $null)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $admin = Test-IsAdmin
    $wantAll = [bool]$AllUsers -and $admin
    $degraded = $false
    $reason = ''
    $errors = New-Object System.Collections.Generic.List[string]
    if ([bool]$AllUsers -and -not $admin) {
        $degraded = $true
        $reason = 'NotAdministrator'
    }
    $raw = @()
    if ($null -ne $Entries) {
        $raw = @($Entries)
    } else {
        try {
            if ($wantAll) { $raw = @(Get-AppxPackage -AllUsers -ErrorAction Stop) }
            else { $raw = @(Get-AppxPackage -ErrorAction Stop) }
        } catch {
            $errors.Add($_.Exception.Message)
            if ($wantAll) {
                # -AllUsers 枚举失败 -> 降级当前用户，不中断
                $degraded = $true
                $reason = 'AllUsersFailed'
                try { $raw = @(Get-AppxPackage -ErrorAction Stop) } catch { $errors.Add($_.Exception.Message); $raw = @() }
            }
        }
    }
    $families = @{}
    $packages = New-Object System.Collections.Generic.List[object]
    $whitelisted = 0
    foreach ($p in $raw) {
        if ($null -eq $p) { continue }
        $name = [string]$p.Name
        $family = [string]$p.PackageFamilyName
        if ($family) { $families[$family] = $true }
        $isSystem = Test-AppxSystemPackage -Name $name
        if ($isSystem) { $whitelisted++; continue }
        $loc = [string]$p.InstallLocation
        $vhdx = @(Get-AppxVhdxHints -InstallLocation $loc -PackageFamilyName $family)
        [void]$packages.Add([pscustomobject]@{
            Name = $name
            PackageFullName = [string]$p.PackageFullName
            PackageFamilyName = $family
            Publisher = [string]$p.Publisher
            InstallLocation = $loc
            Installed = [bool]($loc -and (Test-Path -LiteralPath $loc -ErrorAction SilentlyContinue))
            HasVhdx = ($vhdx.Count -gt 0)
            VhdxPaths = $vhdx
        })
    }
    # 对账 %LOCALAPPDATA%\Packages\<PackageFamilyName>：存在目录但无已安装包 -> 孤儿目录（只提示）
    $orphans = New-Object System.Collections.Generic.List[object]
    $pkgRoot = if ($PackagesRoot) { $PackagesRoot } else { Join-Path (Get-SafeFolderPath -Name 'LocalAppData') 'Packages' }
    if ($null -ne $OrphanNames) {
        foreach ($n in @($OrphanNames)) {
            if ($families.ContainsKey([string]$n)) { continue }
            [void]$orphans.Add([pscustomobject]@{ Name = [string]$n; Path = (Join-Path $pkgRoot ([string]$n)); HasVhdx = $false; VhdxPaths = @() })
        }
    } elseif (Test-Path -LiteralPath $pkgRoot -ErrorAction SilentlyContinue) {
        try {
            foreach ($d in [System.IO.Directory]::EnumerateDirectories($pkgRoot, '*', [System.IO.SearchOption]::TopDirectoryOnly)) {
                $fn = Split-Path $d -Leaf
                if ($families.ContainsKey($fn)) { continue }
                $vhdx = @(Get-AppxVhdxHints -InstallLocation '' -PackageFamilyName $fn)
                [void]$orphans.Add([pscustomobject]@{
                    Name = $fn; Path = $d; HasVhdx = ($vhdx.Count -gt 0); VhdxPaths = $vhdx
                })
            }
        } catch { $errors.Add($_.Exception.Message) }
    }
    $sw.Stop()
    return [pscustomobject]@{
        Admin = $admin
        Scope = $(if ($wantAll) { 'AllUsers' } else { 'CurrentUser' })
        Degraded = $degraded
        DegradeReason = $reason
        Total = $raw.Count
        ThirdParty = $packages.Count
        Whitelisted = $whitelisted
        Orphans = $orphans.Count
        Packages = $packages.ToArray()
        OrphanDirs = $orphans.ToArray()
        Errors = $errors.ToArray()
        Elapsed = [math]::Round($sw.Elapsed.TotalSeconds, 2)
    }
}

function Show-AppxReport {
    param([hashtable]$L, $Result = $null)
    if ($null -eq $Result) { $Result = Get-AppxPackages -AllUsers }
    $scopeLbl = if ([string]$Result.Scope -eq 'AllUsers') { [string]$L.AppxScopeAll } else { [string]$L.AppxScopeUser }
    Write-Host ([string]$L.AppxTitle) -ForegroundColor Cyan
    Write-Host (([string]$L.AppxSummary) -f $scopeLbl, [int]$Result.Total, [int]$Result.ThirdParty, [int]$Result.Whitelisted, [int]$Result.Orphans, [double]$Result.Elapsed) -ForegroundColor Cyan
    if ([bool]$Result.Degraded) {
        $msg = if ([string]$Result.DegradeReason -eq 'AllUsersFailed') { [string]$L.AppxDegradedFail } else { [string]$L.AppxDegradedAdmin }
        Write-Host ('  ! ' + $msg) -ForegroundColor Yellow
    }
    foreach ($e in @($Result.Errors)) { Write-Host ('  ! ' + $e) -ForegroundColor DarkGray }
    Write-Host ''
    Write-Host ([string]$L.AppxThirdPartyTitle) -ForegroundColor Cyan
    if (@($Result.Packages).Count -eq 0) {
        Write-Host ('  ' + [string]$L.AppxNone) -ForegroundColor DarkGray
    } else {
        foreach ($p in @($Result.Packages)) {
            Write-Host ('  · ' + [string]$p.Name + '  [' + [string]$p.Publisher + ']') -ForegroundColor White
            if ([string]$p.InstallLocation) { Write-Host ('      ' + [string]$p.InstallLocation) -ForegroundColor DarkGray }
            if ([bool]$p.HasVhdx) { Write-Host ('      ! ' + [string]$L.AppxVhdxHint) -ForegroundColor Yellow }
        }
    }
    Write-Host ''
    Write-Host ([string]$L.AppxOrphanTitle) -ForegroundColor Cyan
    if (@($Result.OrphanDirs).Count -eq 0) {
        Write-Host ('  ' + [string]$L.AppxOrphanNone) -ForegroundColor DarkGray
    } else {
        foreach ($o in @($Result.OrphanDirs)) {
            Write-Host ('  · ' + [string]$o.Name + '  ->  ' + [string]$o.Path) -ForegroundColor Yellow
            if ([bool]$o.HasVhdx) { Write-Host ('      ! ' + [string]$L.AppxVhdxHint) -ForegroundColor Yellow }
        }
    }
    Write-Host ''
    Write-Host ([string]$L.AppxDisclaimer) -ForegroundColor DarkGray
}

function Invoke-FlowAppx {
    param([hashtable]$L)
    # [M3] CLI 等价入口：按需只读审计，不写 findings、不清理
    $spinnerHandle = Start-ScanSpinner -Text ([string]$L.AppxBusy)
    try { $res = Get-AppxPackages -AllUsers } finally { Stop-ScanSpinner -Handle $spinnerHandle }
    Show-AppxReport -L $L -Result $res
}

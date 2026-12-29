# ════════════════════════ [E5] 诊断包（只读、脱敏、便于 issue 反馈） ════════════════════════
# 不联网、不上传、不删除任何用户文件；只收集环境信息与最近日志，脱敏后打成 zip。

function Hide-WtSensitiveText {
    param(
        [string]$Text,
        [string]$UserName = '',
        [string]$ComputerName = ''
    )
    if ([string]::IsNullOrEmpty($Text)) { return '' }
    if ([string]::IsNullOrWhiteSpace($UserName)) { try { $UserName = [string]$env:USERNAME } catch { $UserName = '' } }
    if ([string]::IsNullOrWhiteSpace($ComputerName)) { try { $ComputerName = [string]$env:COMPUTERNAME } catch { $ComputerName = '' } }
    $out = $Text
    if (-not [string]::IsNullOrWhiteSpace($UserName)) {
        $out = [regex]::Replace($out, [regex]::Escape($UserName), '<user>', 'IgnoreCase')
    }
    if (-not [string]::IsNullOrWhiteSpace($ComputerName)) {
        $out = [regex]::Replace($out, [regex]::Escape($ComputerName), '<computer>', 'IgnoreCase')
    }
    # 兜底：任何 C:\Users\<name> 形式都脱敏（含其他用户 profile 路径）
    $out = [regex]::Replace($out, '([A-Za-z]:[\\/]Users[\\/])([^\\/\r\n"<>|*?]+)', '$1<user>', 'IgnoreCase')
    return $out
}

function Get-WtDiagnoseInfo {
    param(
        [string]$Root,
        [string]$UserName = '',
        [string]$ComputerName = ''
    )
    if ([string]::IsNullOrWhiteSpace($Root)) { $Root = Get-WtDataDir }
    $osVer = ''
    try { $osVer = [string][Environment]::OSVersion.VersionString } catch {}
    $psVer = ''
    try { $psVer = [string]$PSVersionTable.PSVersion.ToString() } catch {}
    $isAdmin = $false
    try { $isAdmin = [bool](Test-IsAdmin) } catch {}
    $lang = ''
    try { $lang = [string]$script:Language } catch {}

    $cfgNames = @('wintrash.gui.json', 'wintrash.ignore.json', 'wintrash.cn-rules.json', 'wintrash.schedule.json')
    $configs = @()
    foreach ($n in $cfgNames) {
        $p = Join-Path $Root $n
        $configs += [pscustomobject]@{ Name = $n; Exists = (Test-Path -LiteralPath $p) }
    }
    $backups = @(Get-ChildItem -LiteralPath (Join-Path $Root 'WinTrashBackups') -Directory -ErrorAction SilentlyContinue)
    $snapshots = @(Get-ChildItem -LiteralPath (Join-Path $Root 'WinTrashSnapshots') -File -ErrorAction SilentlyContinue)
    $history = @(Get-ChildItem -LiteralPath (Join-Path $Root 'ScanHistory') -File -ErrorAction SilentlyContinue)
    $logs = @()
    foreach ($d in ($backups | Sort-Object LastWriteTime -Descending | Select-Object -First 3)) {
        $log = Join-Path $d.FullName 'cleanup.log'
        if (Test-Path -LiteralPath $log) {
            $tail = @(Get-Content -LiteralPath $log -Tail 40 -ErrorAction SilentlyContinue)
            $logs += [pscustomobject]@{
                Batch = [string]$d.Name
                Lines = @($tail | ForEach-Object { Hide-WtSensitiveText -Text ([string]$_) -UserName $UserName -ComputerName $ComputerName })
            }
        }
    }
    $modCount = 0
    try { $modCount = @($scanModules).Count } catch {}

    $info = [pscustomobject]@{
        GeneratedAt = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        Version     = [string]$script:WinTrashVersion
        OS          = $osVer
        PowerShell  = $psVer
        IsAdmin     = $isAdmin
        Language    = $lang
        DataDir     = (Hide-WtSensitiveText -Text $Root -UserName $UserName -ComputerName $ComputerName)
        ScanModules = $modCount
        Configs     = $configs
        BackupBatches = $backups.Count
        Snapshots   = $snapshots.Count
        HistoryCount = $history.Count
        RecentLogs  = $logs
    }
    return $info
}

function Format-WtDiagnoseText {
    param($Info)
    if ($null -eq $Info) { return '' }
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine('WinTrash-CN Diagnostics (redacted, read-only)')
    [void]$sb.AppendLine('GeneratedAt : ' + [string]$Info.GeneratedAt)
    [void]$sb.AppendLine('Version     : ' + [string]$Info.Version)
    [void]$sb.AppendLine('OS          : ' + [string]$Info.OS)
    [void]$sb.AppendLine('PowerShell  : ' + [string]$Info.PowerShell)
    [void]$sb.AppendLine('IsAdmin     : ' + [string]$Info.IsAdmin)
    [void]$sb.AppendLine('Language    : ' + [string]$Info.Language)
    [void]$sb.AppendLine('DataDir     : ' + [string]$Info.DataDir)
    [void]$sb.AppendLine('ScanModules : ' + [string]$Info.ScanModules)
    [void]$sb.AppendLine('Backups     : ' + [string]$Info.BackupBatches + ' batches')
    [void]$sb.AppendLine('Snapshots   : ' + [string]$Info.Snapshots)
    [void]$sb.AppendLine('History     : ' + [string]$Info.HistoryCount)
    [void]$sb.AppendLine('Configs     : ' + (($Info.Configs | ForEach-Object { '{0}={1}' -f $_.Name, $_.Exists }) -join ', '))
    foreach ($b in @($Info.RecentLogs)) {
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine('--- cleanup.log [' + [string]$b.Batch + '] ---')
        foreach ($line in @($b.Lines)) { [void]$sb.AppendLine([string]$line) }
    }
    return $sb.ToString()
}

function New-WtDiagnosePackage {
    param(
        [string]$Root,
        [string]$OutputDir,
        [string]$UserName = '',
        [string]$ComputerName = ''
    )
    if ([string]::IsNullOrWhiteSpace($Root)) { $Root = Get-WtDataDir }
    if ([string]::IsNullOrWhiteSpace($OutputDir)) { $OutputDir = $Root }
    [void](New-Item -ItemType Directory -Path $OutputDir -Force)
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $zipPath = Join-Path $OutputDir ('wintrash-diagnose_' + $stamp + '.zip')
    $staging = Join-Path $env:TEMP ('wt-diag-' + [Guid]::NewGuid().ToString('N'))
    [void](New-Item -ItemType Directory -Path $staging -Force)
    try {
        $info = Get-WtDiagnoseInfo -Root $Root -UserName $UserName -ComputerName $ComputerName
        $txtPath = Join-Path $staging 'diagnose.txt'
        $jsonPath = Join-Path $staging 'system.json'
        [System.IO.File]::WriteAllText($txtPath, (Format-WtDiagnoseText -Info $info), (New-Object System.Text.UTF8Encoding($false)))
        $json = $info | ConvertTo-Json -Depth 6
        [System.IO.File]::WriteAllText($jsonPath, $json, (New-Object System.Text.UTF8Encoding($false)))
        $prevProg = $ProgressPreference
        $ProgressPreference = 'SilentlyContinue'
        try { Compress-Archive -Path @($txtPath, $jsonPath) -DestinationPath $zipPath -Force }
        finally { $ProgressPreference = $prevProg }
        $size = [System.IO.FileInfo]::new($zipPath).Length
        return [pscustomobject]@{
            ZipPath = $zipPath
            SizeKB  = [math]::Round($size / 1KB, 1)
            Info    = $info
        }
    } finally {
        try { [System.IO.Directory]::Delete($staging, $true) } catch {}
    }
}

function Invoke-FlowDiagnose {
    param($L)
    $pkg = New-WtDiagnosePackage
    Write-Host ('诊断包已生成：' + $pkg.ZipPath + '（' + $pkg.SizeKB + ' KB，已脱敏，不含扫描结果）') -ForegroundColor Green
    return $pkg
}

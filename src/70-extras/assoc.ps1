# ════════════════════════ [M5] 字体 / 文件关联只读审计 ════════════════════════
# 独立按需模块：不进入 $scanModules，默认全量扫描耗时不受影响。
# 全程只读：不改写 UserChoice、不删除任何登记项，只给出人工判断用的提示。

function Get-AssocAuditEntries {
    param(
        [array]$FontRegistrations = @(),
        [array]$FontFileNames = @(),
        [array]$FontOrphans = @(),
        [array]$ProgIdBindings = @(),
        [array]$ApplicationEntries = @(),
        [array]$OpenWithBindings = @(),
        [int]$MaxEntries = 200
    )
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $items = [System.Collections.Generic.List[object]]::new()
    $count = 0
    $truncated = $false
    function Add-AssocEntry {
        param([string]$Kind, [string]$Title, [string]$Target, [string]$Detail, [string]$Severity)
        if ($script:_assocCount -ge $MaxEntries) { $script:_assocTrunc = $true; return }
        $script:_assocCount++
        $script:_assocItems.Add([pscustomobject]@{
            Kind = $Kind; Title = $Title; Target = $Target; Detail = $Detail; Severity = $Severity
        })
    }
    $script:_assocItems = $items
    $script:_assocCount = 0
    $script:_assocTrunc = $false

    $existing = @{}
    foreach ($fn in @($FontFileNames)) {
        if (-not $fn) { continue }
        $existing[[string]$fn.ToLowerInvariant()] = $true
    }
    foreach ($fr in @($FontRegistrations)) {
        if ($null -eq $fr) { continue }
        $file = [string]$fr.File
        if ([string]::IsNullOrWhiteSpace($file)) { continue }
        # 字体登记值可能带 ", 0" 之类的风格后缀
        $base = ($file -split ',', 2)[0].Trim()
        if (-not $existing.ContainsKey($base.ToLowerInvariant())) {
            Add-AssocEntry -Kind 'MissingFont' -Title ('字体登记指向缺失文件：' + [string]$fr.Name) -Target ([string]$fr.Hive + '\' + [string]$fr.Key + '\' + [string]$fr.Name) -Detail ('文件不在系统字体目录：' + $base) -Severity 'Medium'
        }
    }
    foreach ($fo in @($FontOrphans)) {
        if ($null -eq $fo) { continue }
        Add-AssocEntry -Kind 'OrphanFont' -Title ('未登记的字体文件：' + [string]$fo.Name) -Target ([string]$fo.Path) -Detail '用户字体目录里的文件没有对应注册表登记，仅供人工判断（可能是尚未安装的字体）。' -Severity 'Info'
    }
    foreach ($pb in @($ProgIdBindings)) {
        if ($null -eq $pb -or [bool]$pb.ProgIdExists) { continue }
        Add-AssocEntry -Kind 'MissingProgId' -Title ('文件关联指向不存在的程序：' + [string]$pb.Ext) -Target ([string]$pb.Ext) -Detail ('默认 ProgID 为 ' + [string]$pb.ProgId + '，但系统中找不到对应登记。') -Severity 'Medium'
    }
    foreach ($pb in @($ProgIdBindings)) {
        if ($null -eq $pb -or -not [bool]$pb.ProgIdExists -or [bool]$pb.CommandExists) { continue }
        Add-AssocEntry -Kind 'MissingCommand' -Title ('打开命令指向丢失的程序：' + [string]$pb.Ext) -Target ([string]$pb.Command) -Detail ('关联 ' + [string]$pb.ProgId + ' 的可执行文件已不存在。') -Severity 'Medium'
    }
    foreach ($ae in @($ApplicationEntries)) {
        if ($null -eq $ae -or [bool]$ae.Exists) { continue }
        Add-AssocEntry -Kind 'MissingApplication' -Title ('应用程序关联指向丢失程序：' + [string]$ae.Name) -Target ([string]$ae.Path) -Detail 'HKCR\Applications 下登记的可执行文件已不存在。' -Severity 'Medium'
    }
    foreach ($ow in @($OpenWithBindings)) {
        if ($null -eq $ow -or [bool]$ow.ProgIdExists) { continue }
        Add-AssocEntry -Kind 'MissingOpenWith' -Title ('「打开方式」残留：' + [string]$ow.Ext + ' → ' + [string]$ow.ProgId) -Target ([string]$ow.Ext + ' / ' + [string]$ow.ProgId) -Detail 'OpenWithProgids 中登记的 ProgID 已不存在；UserChoice 有 Hash 校验，本工具不改写。' -Severity 'Info'
    }
    $clock.Stop()
    return [pscustomobject]@{
        Entries   = $items.ToArray()
        Count     = $items.Count
        Truncated = [bool]$script:_assocTrunc
        Elapsed   = [math]::Round($clock.Elapsed.TotalSeconds, 2)
    }
}

function Test-AssocCommandExists {
    param([string]$Command, [hashtable]$Cache)
    if ([string]::IsNullOrWhiteSpace($Command)) { return $false }
    $m = [regex]::Match($Command, '^\s*"([^"]+\.exe[^"]*)"|^\s*([^\s"]+\.exe)')
    if (-not $m.Success) { return $false }
    $exe = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
    try { $exe = [Environment]::ExpandEnvironmentVariables($exe) } catch {}
    if (-not [System.IO.Path]::IsPathRooted($exe)) { return $true }
    $key = $exe.ToLowerInvariant()
    if (-not $Cache.ContainsKey($key)) { $Cache[$key] = (Test-Path -LiteralPath $exe) }
    return [bool]$Cache[$key]
}

function Get-AssocAudit {
    param([int]$MaxEntries = 200, [double]$BudgetSec = 5.0)
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $fonts = [System.Collections.Generic.List[object]]::new()
    $fontFileNames = [System.Collections.Generic.List[string]]::new()
    $fontOrphans = [System.Collections.Generic.List[object]]::new()
    $progIds = [System.Collections.Generic.List[object]]::new()
    $applications = [System.Collections.Generic.List[object]]::new()
    $openWith = [System.Collections.Generic.List[object]]::new()
    $registeredFonts = @{}

    $sysFonts = Join-Path $env:WINDIR 'Fonts'
    $userFonts = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    foreach ($dir in @($sysFonts, $userFonts)) {
        foreach ($f in (Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue)) {
            $fontFileNames.Add($f.Name)
        }
    }
    foreach ($rkSpec in @(
        @{ Hive = 'HKLM'; Root = [Microsoft.Win32.Registry]::LocalMachine; Key = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts' },
        @{ Hive = 'HKCU'; Root = [Microsoft.Win32.Registry]::CurrentUser; Key = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts' }
    )) {
        $k = $rkSpec.Root.OpenSubKey($rkSpec.Key)
        if ($null -eq $k) { continue }
        try {
            foreach ($name in $k.GetValueNames()) {
                $val = [string]$k.GetValue($name)
                $base = ($val -split ',', 2)[0].Trim()
                if ($rkSpec.Hive -eq 'HKCU' -and -not [string]::IsNullOrWhiteSpace($base)) {
                    $registeredFonts[$base.ToLowerInvariant()] = $true
                }
                $fonts.Add(@{ Hive = $rkSpec.Hive; Key = $rkSpec.Key; Name = $name; File = $base })
            }
        } finally { $k.Dispose() }
    }
    foreach ($f in (Get-ChildItem -LiteralPath $userFonts -File -ErrorAction SilentlyContinue)) {
        if (-not $registeredFonts.ContainsKey($f.Name.ToLowerInvariant())) {
            $fontOrphans.Add(@{ Name = $f.Name; Path = $f.FullName })
        }
    }

    $cr = [Microsoft.Win32.Registry]::ClassesRoot
    $exeCache = @{}

    $rootKey = $cr.OpenSubKey('')
    if ($null -ne $rootKey) {
        try {
            foreach ($ext in $rootKey.GetSubKeyNames()) {
                if ($clock.Elapsed.TotalSeconds -ge $BudgetSec) { break }
                if (-not $ext.StartsWith('.')) { continue }
                $ek = $rootKey.OpenSubKey($ext)
                if ($null -eq $ek) { continue }
                try {
                    $pidName = [string]$ek.GetValue('')
                } finally { $ek.Dispose() }
                if ([string]::IsNullOrWhiteSpace($pidName)) { continue }
                $pk = $cr.OpenSubKey($pidName)
                $pidExists = ($null -ne $pk)
                $cmd = ''
                $cmdOk = $true
                if ($pidExists) {
                    try {
                        $ck = $pk.OpenSubKey('shell\open\command')
                        if ($null -ne $ck) { try { $cmd = [string]$ck.GetValue('') } finally { $ck.Dispose() } }
                    } finally { $pk.Dispose() }
                    if (-not [string]::IsNullOrWhiteSpace($cmd)) { $cmdOk = Test-AssocCommandExists -Command $cmd -Cache $exeCache }
                }
                $progIds.Add(@{ Ext = $ext; ProgId = $pidName; ProgIdExists = $pidExists; Command = $cmd; CommandExists = $cmdOk })
            }
        } finally { $rootKey.Dispose() }
    }

    $applicationsKey = $cr.OpenSubKey('Applications')
    if ($null -ne $applicationsKey) {
        try {
            foreach ($appName in $applicationsKey.GetSubKeyNames()) {
                if ($clock.Elapsed.TotalSeconds -ge $BudgetSec) { break }
                $ak = $applicationsKey.OpenSubKey($appName)
                if ($null -eq $ak) { continue }
                try {
                    $path = [string]$ak.GetValue('')
                    $cmd = ''
                    $ck = $ak.OpenSubKey('shell\open\command')
                    if ($null -ne $ck) { try { $cmd = [string]$ck.GetValue('') } finally { $ck.Dispose() } }
                } finally { $ak.Dispose() }
                $exists = $false
                if (-not [string]::IsNullOrWhiteSpace($path)) { $exists = (Test-Path -LiteralPath $path) }
                elseif (-not [string]::IsNullOrWhiteSpace($cmd)) { $exists = Test-AssocCommandExists -Command $cmd -Cache $exeCache }
                $applications.Add(@{ Name = $appName; Path = $(if ($path) { $path } else { $cmd }); Exists = $exists })
            }
        } finally { $applicationsKey.Dispose() }
    }

    $extKeyRoot = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts')
    if ($null -ne $extKeyRoot) {
        try {
            foreach ($ext in $extKeyRoot.GetSubKeyNames()) {
                if ($clock.Elapsed.TotalSeconds -ge $BudgetSec) { break }
                $owk = $extKeyRoot.OpenSubKey(($ext + '\OpenWithProgids'))
                if ($null -eq $owk) { continue }
                try {
                    foreach ($pidName in $owk.GetValueNames()) {
                        if ([string]::IsNullOrWhiteSpace($pidName)) { continue }
                        $pk = $cr.OpenSubKey($pidName)
                        $exists = ($null -ne $pk)
                        if ($exists) { $pk.Dispose() }
                        $openWith.Add(@{ Ext = $ext; ProgId = $pidName; ProgIdExists = $exists })
                    }
                } finally { $owk.Dispose() }
            }
        } finally { $extKeyRoot.Dispose() }
    }

    $res = Get-AssocAuditEntries -FontRegistrations $fonts.ToArray() -FontFileNames $fontFileNames.ToArray() -FontOrphans $fontOrphans.ToArray() -ProgIdBindings $progIds.ToArray() -ApplicationEntries $applications.ToArray() -OpenWithBindings $openWith.ToArray() -MaxEntries $MaxEntries
    $clock.Stop()
    return [pscustomobject]@{
        Entries   = $res.Entries
        Count     = $res.Count
        Truncated = $res.Truncated -or ($clock.Elapsed.TotalSeconds -ge $BudgetSec)
        Elapsed   = [math]::Round($clock.Elapsed.TotalSeconds, 2)
        Scanned   = [pscustomobject]@{
            FontRegistrations = $fonts.Count
            FontFiles         = $fontFileNames.Count
            ProgIds           = $progIds.Count
            Applications      = $applications.Count
            OpenWith          = $openWith.Count
        }
    }
}

function Show-AssocReport {
    param($Result)
    Write-Host ('字体与文件关联只读审计：发现 {0} 条提示，扫描 {1} 项字体登记 / {2} 项扩展名关联（{3:N1}s）。' -f [int]$Result.Count, [int]$Result.Scanned.FontRegistrations, [int]$Result.Scanned.ProgIds, [double]$Result.Elapsed) -ForegroundColor Cyan
    if ([bool]$Result.Truncated) { Write-Host ('下面是已找到的部分结果（上限 {0} 条或超时）。' -f [int]$Result.Count) -ForegroundColor Yellow }
    foreach ($e in @($Result.Entries) | Select-Object -First 40) {
        Write-Host ('  [{0}] {1} → {2}' -f [string]$e.Kind, [string]$e.Title, [string]$e.Target) -ForegroundColor Gray
    }
    Write-Host '仅供人工判断，本工具不改写注册表、不删除任何项目。' -ForegroundColor DarkGray
}

function Invoke-FlowAssoc {
    param($L)
    $res = Get-AssocAudit
    Show-AssocReport -Result $res
    return $res
}

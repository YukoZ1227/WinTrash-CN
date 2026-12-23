# ════════════════════════ SHELLEXT（右键菜单 / 覆盖图标残留） ════════════════════════
# 扫描 Explorer shell 扩展残留：
#   [S1-a] 6 个 ContextMenuHandlers 位置（* / Directory / Directory\Background /
#          AllFilesystemObjects / Drive / Folder）里登记的 handler -> CLSID -> InprocServer32
#          的 DLL 已不存在（程序卸载后菜单项残留，右键变卡 / 弹报错）。
#   [S1-b] ShellIconOverlayIdentifiers（网盘同步盘的覆盖图标）登记的 CLSID 指向缺失 DLL
#          —— 典型是同步盘卸载后资源管理器每次刷新都去加载不存在的处理程序。
# v1 只做只读判定 + 备份后删除注册表项/值：
#   - handler 只删 ContextMenuHandlers\<名字> 子键，不删 CLSID（同一 CLSID 可能被多处共用）；
#   - 覆盖图标只删 ShellIconOverlayIdentifiers 下的值，不删 CLSID；
#   - DLL 存在的一律不报；InprocServer32 缺失 / 非 CLSID 值一律跳过。
# 三处注册表视图：HKLM 64 位 Classes、HKLM Wow6432Node Classes、HKCU Classes
# （不碰 HKCR 合并视图 —— 删除时会中途失败）。同名同 DLL 在不同视图合并成一条 RegKeyMulti。
# 性能提示：全部用 .NET RegistryKey 直接读写。本机实测 PowerShell 注册表 provider 的
# Test-Path 在「长路径不存在」时要 2–5 秒/次，同样查询 .NET API 只要 1–3ms。

function ConvertTo-ShellExtDllPath {
    # InprocServer32 默认值 -> 磁盘路径。可能是：
    #   "C:\Program Files\X\x.dll"
    #   C:\PROGRA~1\X\x.dll /somearg
    #   %SystemRoot%\system32\x.dll
    # 解析不出可信路径则返回 $null（宁可不报）
    param([string]$Raw)
    if ([string]::IsNullOrWhiteSpace($Raw)) { return $null }
    $s = $Raw.Trim()
    if ($s.StartsWith('"')) {
        $m = [regex]::Match($s, '^"([^"]+)"')
        if (-not $m.Success) { return $null }
        $s = $m.Groups[1].Value
    } else {
        $m = [regex]::Match($s, '^(.*?\.dll)(\s|$|,)', 'IgnoreCase')
        if ($m.Success) { $s = $m.Groups[1].Value } else { return $null }
    }
    $s = $s.Trim()
    if (-not $s) { return $null }
    $expanded = Expand-SafePath -Path $s
    if (-not $expanded) { return $null }
    $expanded = $expanded.Trim()
    if ($expanded.StartsWith('\\?\')) { $expanded = $expanded.Substring(4) }
    if ($expanded -notmatch '^[A-Za-z]:\\' -and -not $expanded.StartsWith('\\')) { return $null }
    return $expanded
}

function Get-ShellExtClsidDll {
    # 按视图顺序找 CLSID 的 InprocServer32 默认值（引用可能跨视图：HKCU handler 引用 HKLM 的 CLSID）
    param([string]$Clsid, [object[]]$Views)
    if ($Clsid -notmatch '^\{[0-9A-Fa-f\-]{36}\}$') { return $null }
    foreach ($v in $Views) {
        $k = $null
        try { $k = $v.Hive.OpenSubKey(($v.Sub + '\CLSID\' + $Clsid + '\InprocServer32')) } catch { $k = $null }
        if ($null -eq $k) { continue }
        $val = ''
        try { $val = [string]$k.GetValue('') } finally { $k.Close() }
        if (-not [string]::IsNullOrWhiteSpace($val)) { return $val }
    }
    return $null
}

function Test-ShellExtDllMissing {
    # 供单测使用的纯判定：路径合法但磁盘不存在 = $true；合法且存在 = $false；无法判定 = $null
    param([string]$Raw)
    $p = ConvertTo-ShellExtDllPath -Raw $Raw
    if (-not $p) { return $null }
    return (-not (Test-Path -LiteralPath $p -ErrorAction SilentlyContinue))
}

function Invoke-ScanShellExt {
    $views = @(
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Sub = 'SOFTWARE\Classes'; PS = 'HKLM:\SOFTWARE\Classes' },
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Sub = 'SOFTWARE\WOW6432Node\Classes'; PS = 'HKLM:\SOFTWARE\WOW6432Node\Classes' },
        @{ Hive = [Microsoft.Win32.Registry]::CurrentUser; Sub = 'SOFTWARE\Classes'; PS = 'HKCU:\SOFTWARE\Classes' }
    )
    $shellexRels = @(
        '*\shellex\ContextMenuHandlers',
        'Directory\shellex\ContextMenuHandlers',
        'Directory\Background\shellex\ContextMenuHandlers',
        'AllFilesystemObjects\shellex\ContextMenuHandlers',
        'Drive\shellex\ContextMenuHandlers',
        'Folder\shellex\ContextMenuHandlers'
    )
    $merged = [ordered]@{}
    foreach ($v in $views) {
        foreach ($rel in $shellexRels) {
            $baseKey = $null
            try { $baseKey = $v.Hive.OpenSubKey(($v.Sub + '\' + $rel)) } catch { $baseKey = $null }
            if ($null -eq $baseKey) { continue }
            try {
                foreach ($hName in @($baseKey.GetSubKeyNames())) {
                    if (-not $hName) { continue }
                    $h = $null
                    try { $h = $baseKey.OpenSubKey($hName) } catch { $h = $null }
                    if ($null -eq $h) { continue }
                    $clsid = ''
                    try { $clsid = [string]$h.GetValue('') } finally { $h.Close() }
                    if ($clsid -notmatch '^\{[0-9A-Fa-f\-]{36}\}$') { continue }
                    $dllRaw = Get-ShellExtClsidDll -Clsid $clsid -Views $views
                    if (-not $dllRaw) { continue }
                    $dllPath = ConvertTo-ShellExtDllPath -Raw $dllRaw
                    if (-not $dllPath) { continue }
                    if (Test-Path -LiteralPath $dllPath -ErrorAction SilentlyContinue) { continue }
                    $key = '{0}|{1}|{2}' -f $rel.ToLowerInvariant(), $hName.ToLowerInvariant(), $dllPath.ToLowerInvariant()
                    if (-not $merged.Contains($key)) {
                        $merged[$key] = @{
                            Rel     = $rel
                            Name    = $hName
                            Clsid   = $clsid
                            DllPath = $dllPath
                            Paths   = [System.Collections.Generic.List[string]]::new()
                        }
                    }
                    $merged[$key].Paths.Add(($v.PS + '\' + $rel + '\' + $hName))
                }
            } finally { $baseKey.Close() }
        }
    }
    foreach ($m in $merged.Values) {
        $kindText = if ($m.Rel -eq '*\shellex\ContextMenuHandlers') { '文件右键菜单' } else { '对象右键菜单' }
        if ($m.Rel.StartsWith('*\')) { $target = '*\' + $m.Name }
        elseif ($m.Rel.StartsWith('Directory\Background')) { $target = 'Directory\Background\' + $m.Name }
        else { $target = $m.Rel.Split('\')[0] + '\' + $m.Name }
        $detail = ('{0}扩展指向的 DLL 已不存在（{1}）—— 对应程序已卸载，菜单项加载失败/拖慢右键菜单' -f $kindText, $m.DllPath)
        $source = ('handler: {0} → CLSID {1} → DLL 缺失' -f ($m.Paths -join '；'), $m.Clsid)
        if ($m.Paths.Count -gt 1) {
            Add-Finding -Category 'ShellExt' -Name $m.Name -Target $target -Detail $detail -Severity 'Medium' `
                -RemoveKind 'RegKeyMulti' -RemoveData @{ Paths = $m.Paths.ToArray() } -Source $source
        } else {
            Add-Finding -Category 'ShellExt' -Name $m.Name -Target $target -Detail $detail -Severity 'Medium' `
                -RemoveKind 'RegKey' -RemoveData @{ PSPath = $m.Paths[0] } -Source $source
        }
    }

    # [S1-b] 覆盖图标（Explorer 命名空间下，不是 Classes）
    $overlayViews = @(
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers'; PS = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers' },
        @{ Hive = [Microsoft.Win32.Registry]::CurrentUser; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers'; PS = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers' }
    )
    foreach ($ov in $overlayViews) {
        $ok = $null
        try { $ok = $ov.Hive.OpenSubKey($ov.Sub) } catch { $ok = $null }
        if ($null -eq $ok) { continue }
        try {
            foreach ($valName in @($ok.GetValueNames())) {
                if (-not $valName) { continue }
                $clsid = [string]$ok.GetValue($valName, '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                if ($clsid -notmatch '^\{[0-9A-Fa-f\-]{36}\}$') { continue }
                $dllRaw = Get-ShellExtClsidDll -Clsid $clsid -Views $views
                if (-not $dllRaw) { continue }
                $dllPath = ConvertTo-ShellExtDllPath -Raw $dllRaw
                if (-not $dllPath) { continue }
                if (Test-Path -LiteralPath $dllPath -ErrorAction SilentlyContinue) { continue }
                Add-Finding -Category 'ShellExt' -Name ('覆盖图标: ' + $valName.Trim()) `
                    -Target ('ShellIconOverlayIdentifiers\' + $valName.Trim()) `
                    -Detail ('资源管理器覆盖图标指向的 DLL 已不存在（{0}）—— 同步盘/网盘卸载残留，会让资源管理器反复加载失败' -f $dllPath) `
                    -Severity 'Medium' -RemoveKind 'RegValue' -RemoveData @{ PSPath = $ov.PS; Value = $valName } `
                    -Source ('ShellIconOverlayIdentifiers 值 {0} → CLSID {1} → DLL 缺失' -f $valName, $clsid)
            }
        } finally { $ok.Close() }
    }
}

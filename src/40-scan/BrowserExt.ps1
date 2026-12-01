# ════════════════════════ BROWSER EXT（Chromium 扩展残留） ════════════════════════
# 扫描 Chromium 系浏览器扩展残留：孤儿扩展目录（磁盘有、Preferences 无登记）、
# 幽灵登记（Preferences 有目录缺失）、旧版本堆积、扩展关联数据（IndexedDB / Local Extension Settings）。
# v1 只读 Preferences，永不改写（有 HMAC 校验，误写会重置浏览器设置）；删除一律走 RecycleDir。

function Get-BrowserExtRegisteredIds {
    param([string]$ProfileDir)
    $ids = @{}
    foreach ($name in 'Preferences', 'Secure Preferences') {
        $p = Join-Path $ProfileDir $name
        if (-not (Test-Path -LiteralPath $p)) { continue }
        try {
            $json = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            $settings = $null
            try { $settings = $json.extensions.settings } catch {}
            if ($null -eq $settings) { continue }
            foreach ($prop in $settings.PSObject.Properties) {
                $id = [string]$prop.Name
                if ($id -match '^[a-p]{32}$') { $ids[$id] = [string]$prop.Value.location }
            }
        } catch {}
    }
    return $ids
}

function Get-BrowserExtOrphanData {
    param([string]$ProfileDir, [string]$ExtId)
    $paths = [System.Collections.Generic.List[string]]::new()
    $les = Join-Path $ProfileDir ('Local Extension Settings\' + $ExtId)
    if (Test-Path -LiteralPath $les) { $paths.Add($les) }
    $idb = Join-Path $ProfileDir ('IndexedDB\chrome-extension_' + $ExtId + '_0.indexeddb.leveldb')
    if (Test-Path -LiteralPath $idb) { $paths.Add($idb) }
    return $paths.ToArray()
}

function Invoke-ScanBrowserExt {
    $localAppData = Get-SafeFolderPath -Name 'LocalAppData'
    $appData = Get-SafeFolderPath -Name 'AppData'
    $programFiles = Get-SafeFolderPath -Name 'ProgramFiles'
    $programFilesX86 = Get-SafeFolderPath -Name 'ProgramFilesX86'
    $systemRoot = Get-SafeFolderPath -Name 'SystemRoot'
    $browsers = @(
        @{ Name = 'Chrome'; Proc = 'chrome'; UserData = (Join-Path $localAppData 'Google\Chrome\User Data');
           Exe = @((Join-Path $programFiles 'Google\Chrome\Application\chrome.exe'), (Join-Path $programFilesX86 'Google\Chrome\Application\chrome.exe')) }
        @{ Name = 'Edge'; Proc = 'msedge'; UserData = (Join-Path $localAppData 'Microsoft\Edge\User Data');
           Exe = @((Join-Path $programFiles 'Microsoft\Edge\Application\msedge.exe'), (Join-Path $programFilesX86 'Microsoft\Edge\Application\msedge.exe'), (Join-Path $systemRoot 'System32\msedge.exe')) }
        @{ Name = 'Brave'; Proc = 'brave'; UserData = (Join-Path $localAppData 'BraveSoftware\Brave-Browser\User Data');
           Exe = @((Join-Path $programFiles 'BraveSoftware\Brave-Browser\Application\brave.exe'), (Join-Path $programFilesX86 'BraveSoftware\Brave-Browser\Application\brave.exe'), (Join-Path $localAppData 'BraveSoftware\Brave-Browser\Application\brave.exe')) }
        @{ Name = 'Vivaldi'; Proc = 'vivaldi'; UserData = (Join-Path $localAppData 'Vivaldi\User Data');
           Exe = @((Join-Path $programFiles 'Vivaldi\Application\vivaldi.exe'), (Join-Path $localAppData 'Vivaldi\Application\vivaldi.exe')) }
        @{ Name = 'Opera'; Proc = 'opera'; UserData = (Join-Path $appData 'Opera Software\Opera Stable');
           Exe = @((Join-Path $programFiles 'Opera\opera.exe'), (Join-Path $localAppData 'Programs\Opera\opera.exe')) }
    )
    foreach ($b in $browsers) {
        $ud = $b.UserData
        if (-not $ud -or -not (Test-Path -LiteralPath $ud)) { continue }
        $exeAlive = $false
        foreach ($exePath in $b.Exe) { if ($exePath -and (Test-Path -LiteralPath $exePath)) { $exeAlive = $true; break } }
        $running = @(Get-Process -Name $b.Proc -ErrorAction SilentlyContinue).Count -gt 0
        if (-not $exeAlive) {
            $dup = @($script:findings | Where-Object { $_.Target -eq $ud }).Count -gt 0
            if (-not $dup) {
                Add-Finding -Category 'BrowserExt' -Name ("{0}（浏览器已卸载）" -f $b.Name) -Target $ud -Detail '浏览器本体已卸载但用户数据目录仍残留——含全部 Profile 与扩展数据，可整体删除' -Severity 'High' -SizeMB (Get-DirSizeMB -Path $ud) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $ud }
            }
            continue
        }
        $profiles = @(Get-ChildItem -LiteralPath $ud -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'Default' -or $_.Name -match '^Profile \d+$' -or $_.Name -eq 'System Profile' })
        foreach ($profile in $profiles) {
            $lock = @(@('lockfile', 'SingletonLock') | ForEach-Object { Join-Path $profile.FullName $_ } | Where-Object { Test-Path -LiteralPath $_ })
            if ($lock.Count -gt 0 -and $running) {
                Add-Finding -Category 'BrowserExt' -Name ("{0} {1}" -f $b.Name, $profile.Name) -Target $profile.FullName -Detail 'Profile 正在使用中（浏览器进程存活）——本次跳过扩展检查，关闭浏览器后重新扫描' -Severity 'Info'
                continue
            }
            $extRoot = Join-Path $profile.FullName 'Extensions'
            $registered = Get-BrowserExtRegisteredIds -ProfileDir $profile.FullName
            $onDisk = @()
            if (Test-Path -LiteralPath $extRoot) {
                $onDisk = @(Get-ChildItem -LiteralPath $extRoot -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^[a-p]{32}$' })
            }
            foreach ($extDir in $onDisk) {
                $id = $extDir.Name
                $shortId = $id.Substring(0, 8)
                $versions = @(Get-ChildItem -LiteralPath $extDir.FullName -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
                if (-not $registered.ContainsKey($id)) {
                    Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}…" -f $b.Name, $profile.Name, $shortId) -Target $extDir.FullName -Detail '扩展目录存在但浏览器 Preferences 无登记（卸载残留 / 策略移除 / 切换 Profile）——可安全删除' -Severity 'High' -SizeMB (Get-DirSizeMB -Path $extDir.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $extDir.FullName }
                    foreach ($dp in (Get-BrowserExtOrphanData -ProfileDir $profile.FullName -ExtId $id)) {
                        Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}… 扩展数据" -f $b.Name, $profile.Name, $shortId) -Target $dp -Detail '孤儿扩展的关联存储（IndexedDB / 扩展本地设置）——随扩展目录一并清理' -Severity 'Medium' -SizeMB (Get-DirSizeMB -Path $dp) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $dp }
                    }
                } elseif ($versions.Count -gt 1) {
                    $newest = $versions[0].Name
                    foreach ($v in ($versions | Select-Object -Skip 1)) {
                        Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}… v{3}" -f $b.Name, $profile.Name, $shortId, $v.Name) -Target $v.FullName -Detail ("旧版本扩展目录（浏览器只加载最新版本 {0}）——可安全删除" -f $newest) -Severity 'Info' -SizeMB (Get-DirSizeMB -Path $v.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $v.FullName }
                    }
                }
            }
            if ($registered.Count -gt 0) {
                foreach ($id in $registered.Keys) {
                    # 只对用户自商店安装的扩展（location=1）判幽灵：组件/策略/外部扩展本就没有 Extensions 目录
                    if ([string]$registered[$id] -ne '1') { continue }
                    if (-not (Test-Path -LiteralPath (Join-Path $extRoot $id))) {
                        Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}…" -f $b.Name, $profile.Name, $id.Substring(0, 8)) -Target ("{0}\Preferences (extensions.settings)" -f $profile.FullName) -Detail 'Preferences 有扩展登记但扩展目录缺失（幽灵登记）——本工具只报告不改写 Preferences（HMAC 校验，误写会重置浏览器设置）' -Severity 'Medium'
                    }
                }
            }
        }
    }
}

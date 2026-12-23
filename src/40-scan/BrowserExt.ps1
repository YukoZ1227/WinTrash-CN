# ════════════════════════ BROWSER EXT（浏览器扩展残留：Chromium + Firefox） ════════════════════════
# 扫描 Chromium 系浏览器扩展残留：孤儿扩展目录（磁盘有、Preferences 无登记）、
# 幽灵登记（Preferences 有目录缺失）、旧版本堆积、扩展关联数据（IndexedDB / Local Extension Settings）。
# v1 只读 Preferences，永不改写（有 HMAC 校验，误写会重置浏览器设置）；删除一律走 RecycleDir。
# Firefox 段 [B1]：对照 extensions.json / prefs.js uuids 判孤儿与幽灵登记，同样只读。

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

# ─────────────────────── B1: Firefox 扩展残留 ───────────────────────
# Firefox 与 Chromium 结构不同：登记库是 Profiles\<p>\extensions.json（addons 数组，
# location 字段如 'app-profile'）；扩展存储按 prefs.js 的 extensions.webextensions.uuids
# 映射到 storage\default\moz-extension+++<uuid>。同样只读，永不改写 prefs.js / extensions.json。

function ConvertFrom-FirefoxExtensionsJson {
    # 解析 extensions.json 文本 → @{ <addonId> = <location> }（解析失败返回空表）
    param([string]$JsonText)
    $map = @{}
    if ([string]::IsNullOrWhiteSpace($JsonText)) { return $map }
    try {
        $json = $JsonText | ConvertFrom-Json
        if ($null -ne $json.addons) {
            foreach ($a in @($json.addons)) {
                if ($null -eq $a -or -not $a.id) { continue }
                $map[[string]$a.id] = [string]$a.location
            }
        }
    } catch {}
    return $map
}

function Get-FirefoxWebExtUuidsFromPrefs {
    # 解析 prefs.js 文本 → @{ <addonId> = <uuid（小写、去花括号）> }（解析失败返回空表）
    param([string]$PrefsText)
    $map = @{}
    if ([string]::IsNullOrWhiteSpace($PrefsText)) { return $map }
    $m = [regex]::Match($PrefsText, 'user_pref\("extensions\.webextensions\.uuids",\s*"(.*?)"\);')
    if (-not $m.Success) { return $map }
    try {
        $obj = [regex]::Unescape($m.Groups[1].Value) | ConvertFrom-Json
        foreach ($p in $obj.PSObject.Properties) {
            $uuid = ([string]$p.Value).Trim('{', '}').ToLowerInvariant()
            if ($uuid) { $map[[string]$p.Name] = $uuid }
        }
    } catch {}
    return $map
}

function Invoke-ScanFirefoxExt {
    $appData = Get-SafeFolderPath -Name 'AppData'
    if (-not $appData) { return }
    $firefoxRoot = Join-Path $appData 'Mozilla\Firefox'
    if (-not (Test-Path -LiteralPath $firefoxRoot)) { return }
    $programFiles = Get-SafeFolderPath -Name 'ProgramFiles'
    $programFilesX86 = Get-SafeFolderPath -Name 'ProgramFilesX86'
    $localAppData = Get-SafeFolderPath -Name 'LocalAppData'
    $exeCandidates = @(
        (Join-Path $programFiles 'Mozilla Firefox\firefox.exe'),
        (Join-Path $programFilesX86 'Mozilla Firefox\firefox.exe'),
        (Join-Path $localAppData 'Mozilla Firefox\firefox.exe'))
    $exeAlive = $false
    foreach ($exePath in $exeCandidates) { if ($exePath -and (Test-Path -LiteralPath $exePath)) { $exeAlive = $true; break } }
    $running = @(Get-Process -Name 'firefox' -ErrorAction SilentlyContinue).Count -gt 0
    if (-not $exeAlive) {
        $dup = @($script:findings | Where-Object { $_.Target -eq $firefoxRoot }).Count -gt 0
        if (-not $dup) {
            Add-Finding -Category 'BrowserExt' -Name 'Firefox（浏览器已卸载）' -Target $firefoxRoot -Detail 'Firefox 本体已卸载但 %APPDATA%\Mozilla\Firefox 整个数据目录仍残留——含全部 Profile 与扩展数据，可整体删除' -Severity 'High' -SizeMB (Get-DirSizeMB -Path $firefoxRoot) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $firefoxRoot } -Source ('Firefox 主程序 exe 未找到: ' + (($exeCandidates | Where-Object { $_ }) -join ', '))
        }
        return
    }
    $profilesRoot = Join-Path $firefoxRoot 'Profiles'
    if (-not (Test-Path -LiteralPath $profilesRoot)) { return }
    foreach ($profile in (Get-ChildItem -LiteralPath $profilesRoot -Directory -ErrorAction SilentlyContinue)) {
        $extDir = Join-Path $profile.FullName 'extensions'
        $extJson = Join-Path $profile.FullName 'extensions.json'
        $prefsJs = Join-Path $profile.FullName 'prefs.js'
        $hasProfileData = (Test-Path -LiteralPath $extJson) -or (Test-Path -LiteralPath $prefsJs) -or (Test-Path -LiteralPath $extDir)
        if (-not $hasProfileData) { continue }
        $lock = Join-Path $profile.FullName 'parent.lock'
        if ((Test-Path -LiteralPath $lock) -and $running) {
            Add-Finding -Category 'BrowserExt' -Name ("Firefox {0}" -f $profile.Name) -Target $profile.FullName -Detail 'Profile 正在使用中（Firefox 进程存活）——本次跳过扩展检查，关闭 Firefox 后重新扫描' -Severity 'Info' -Source 'parent.lock 存在且 Firefox 进程存活'
            continue
        }
        $registered = @{}
        if (Test-Path -LiteralPath $extJson) {
            try { $registered = ConvertFrom-FirefoxExtensionsJson -JsonText (Get-Content -LiteralPath $extJson -Raw -Encoding UTF8) } catch { $registered = @{} }
        }
        # A) 孤儿 .xpi / 解包扩展目录：磁盘有、extensions.json 无登记
        if (Test-Path -LiteralPath $extDir) {
            $knownNames = @{}
            foreach ($id in $registered.Keys) { $knownNames[$id] = $true }
            foreach ($loc in $registered.Values) { $knownNames[[System.IO.Path]::GetFileName([string]$loc)] = $true }
            $entries = @(Get-ChildItem -LiteralPath $extDir -ErrorAction SilentlyContinue | Where-Object { ($_.PSIsContainer -and $_.Name -ne 'tmp') -or $_.Extension -eq '.xpi' })
            foreach ($entry in $entries) {
                if ($knownNames.ContainsKey($entry.Name)) { continue }
                Add-Finding -Category 'BrowserExt' -Name ("Firefox {0}: {1}" -f $profile.Name, $entry.Name) -Target $entry.FullName -Detail '扩展文件存在但 Firefox extensions.json 无登记（卸载残留 / 未知来源）——可在 about:addons 核实后删除' -Severity 'Medium' -SizeMB (Get-DirSizeMB -Path $entry.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $entry.FullName } -Source ('extensions.json 无此登记: ' + $entry.Name)
            }
            $tmpDir = Join-Path $extDir 'tmp'
            if (Test-Path -LiteralPath $tmpDir) {
                $tmpItems = @(Get-ChildItem -LiteralPath $tmpDir -Force -ErrorAction SilentlyContinue)
                if ($tmpItems.Count -gt 0) {
                    Add-Finding -Category 'BrowserExt' -Name ("Firefox {0}: extensions\tmp 残留" -f $profile.Name) -Target $tmpDir -Detail '扩展安装中断留下的临时文件——Firefox 会重建该目录，可删除' -Severity 'Medium' -SizeMB (Get-DirSizeMB -Path $tmpDir) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $tmpDir } -Source 'Firefox 扩展安装临时目录（extensions\tmp）非空'
                }
            }
        }
        # B) 幽灵登记：extensions.json 有 app-profile 登记、对应文件缺失（只报告，不改写）
        foreach ($id in $registered.Keys) {
            if ([string]$registered[$id] -ne 'app-profile') { continue }
            if (-not (Test-Path -LiteralPath (Join-Path $extDir ($id + '.xpi'))) -and -not (Test-Path -LiteralPath (Join-Path $extDir $id))) {
                Add-Finding -Category 'BrowserExt' -Name ("Firefox {0}: {1}" -f $profile.Name, $id) -Target ("{0}\extensions.json (addons)" -f $profile.FullName) -Detail 'extensions.json 有扩展登记但对应文件缺失（幽灵登记）——本工具只报告不改写 extensions.json' -Severity 'Medium' -Source ('extensions.json 有登记（app-profile）但文件缺失: ' + $id)
            }
        }
        # C) 孤儿扩展存储：storage 下 moz-extension+++<uuid>，uuids 映射无此 UUID
        $uuids = @{}
        if (Test-Path -LiteralPath $prefsJs) {
            try { $uuids = Get-FirefoxWebExtUuidsFromPrefs -PrefsText (Get-Content -LiteralPath $prefsJs -Raw -Encoding UTF8) } catch { $uuids = @{} }
        }
        if ($uuids.Count -gt 0) {
            foreach ($rootName in 'storage\default', 'storage\permanent') {
                $sd = Join-Path $profile.FullName $rootName
                if (-not (Test-Path -LiteralPath $sd)) { continue }
                foreach ($dir in (Get-ChildItem -LiteralPath $sd -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'moz-extension+++*' })) {
                    $uuid = $dir.Name.Substring('moz-extension+++'.Length).Trim('{', '}').ToLowerInvariant()
                    if (-not $uuid) { continue }
                    $hit = $false
                    foreach ($v in $uuids.Values) { if ($v -eq $uuid) { $hit = $true; break } }
                    if ($hit) { continue }
                    Add-Finding -Category 'BrowserExt' -Name ("Firefox {0}: {1}" -f $profile.Name, $dir.Name) -Target $dir.FullName -Detail '扩展存储目录（IndexedDB / 本地存储）对应的扩展已不在 uuids 登记中——卸载残留，可删除' -Severity 'Medium' -SizeMB (Get-DirSizeMB -Path $dir.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $dir.FullName } -Source 'prefs.js extensions.webextensions.uuids 无此 UUID'
                }
            }
        }
    }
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
        # [S2] 国产 Chromium 浏览器（360 安全 / 360 极速 / QQ 浏览器 / 2345）：
        # Cn=$true 启用三条防误报规则（见下方 canJudgeOrphan / 已卸载不报）。
        @{ Name = '360安全浏览器'; Proc = '360se'; Cn = $true; UserData = (Join-Path $appData '360se6\User Data');
           Exe = @((Join-Path $programFiles '360\360se6\Application\360se.exe'), (Join-Path $programFilesX86 '360\360se6\Application\360se.exe'), (Join-Path $appData '360se6\Application\360se.exe')) }
        @{ Name = '360极速浏览器'; Proc = '360chrome'; Cn = $true; UserData = (Join-Path $localAppData '360Chrome\Chrome\User Data');
           Exe = @((Join-Path $programFiles '360\360Chrome\Chrome\Application\360chrome.exe'), (Join-Path $programFilesX86 '360\360Chrome\Chrome\Application\360chrome.exe'), (Join-Path $localAppData '360Chrome\Chrome\Application\360chrome.exe')) }
        @{ Name = 'QQ浏览器'; Proc = 'QQBrowser'; Cn = $true; UserData = (Join-Path $localAppData 'Tencent\QQBrowser\User Data');
           Exe = @((Join-Path $programFiles 'Tencent\QQBrowser\QQBrowser.exe'), (Join-Path $programFilesX86 'Tencent\QQBrowser\QQBrowser.exe')) }
        @{ Name = '2345浏览器'; Proc = '2345Explorer'; Cn = $true; UserData = (Join-Path $localAppData '2345Explorer\User Data');
           Exe = @((Join-Path $programFiles '2345Soft\2345Explorer\2345Explorer.exe'), (Join-Path $programFilesX86 '2345Soft\2345Explorer\2345Explorer.exe')) }
    )
    foreach ($b in $browsers) {
        $ud = $b.UserData
        if (-not $ud -or -not (Test-Path -LiteralPath $ud)) { continue }
        $exeAlive = $false
        foreach ($exePath in $b.Exe) { if ($exePath -and (Test-Path -LiteralPath $exePath)) { $exeAlive = $true; break } }
        $running = @(Get-Process -Name $b.Proc -ErrorAction SilentlyContinue).Count -gt 0
        if (-not $exeAlive) {
            # [S2] 国产浏览器安装路径多变：找不到 exe 不代表已卸载，绝不报"浏览器已卸载"；
            # 主程序已卸载的场景由 CnVendor 的文件夹规则覆盖
            if ($b.Cn) { continue }
            $dup = @($script:findings | Where-Object { $_.Target -eq $ud }).Count -gt 0
            if (-not $dup) {
                Add-Finding -Category 'BrowserExt' -Name ("{0}（浏览器已卸载）" -f $b.Name) -Target $ud -Detail '浏览器本体已卸载但用户数据目录仍残留——含全部 Profile 与扩展数据，可整体删除' -Severity 'High' -SizeMB (Get-DirSizeMB -Path $ud) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $ud } -Source '浏览器主程序 exe 不存在（Program Files / LocalAppData 判定）'
            }
            continue
        }
        $profiles = @(Get-ChildItem -LiteralPath $ud -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'Default' -or $_.Name -match '^Profile \d+$' -or $_.Name -eq 'System Profile' })
        foreach ($profile in $profiles) {
            $lock = @(@('lockfile', 'SingletonLock') | ForEach-Object { Join-Path $profile.FullName $_ } | Where-Object { Test-Path -LiteralPath $_ })
            if ($lock.Count -gt 0 -and $running) {
                Add-Finding -Category 'BrowserExt' -Name ("{0} {1}" -f $b.Name, $profile.Name) -Target $profile.FullName -Detail 'Profile 正在使用中（浏览器进程存活）——本次跳过扩展检查，关闭浏览器后重新扫描' -Severity 'Info' -Source 'lockfile/SingletonLock 存在且浏览器进程存活'
                continue
            }
            $extRoot = Join-Path $profile.FullName 'Extensions'
            $registered = Get-BrowserExtRegisteredIds -ProfileDir $profile.FullName
            $onDisk = @()
            if (Test-Path -LiteralPath $extRoot) {
                $onDisk = @(Get-ChildItem -LiteralPath $extRoot -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^[a-p]{32}$' })
            }
            # [S2] 国产浏览器可能使用别的登记文件：Preferences 解析不出任何登记（Count=0）
            # 时不能判孤儿目录（否则所有扩展都会被误报成孤儿）；旧版本堆积不依赖登记表，照常判定
            $canJudgeOrphan = (-not $b.Cn) -or ($registered.Count -gt 0)
            foreach ($extDir in $onDisk) {
                $id = $extDir.Name
                $shortId = $id.Substring(0, 8)
                $versions = @(Get-ChildItem -LiteralPath $extDir.FullName -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
                if (-not $registered.ContainsKey($id)) {
                    if ($canJudgeOrphan) {
                        Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}…" -f $b.Name, $profile.Name, $shortId) -Target $extDir.FullName -Detail '扩展目录存在但浏览器 Preferences 无登记（卸载残留 / 策略移除 / 切换 Profile）——可安全删除' -Severity 'High' -SizeMB (Get-DirSizeMB -Path $extDir.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $extDir.FullName } -Source 'Preferences / Secure Preferences extensions.settings 无此 ID'
                        foreach ($dp in (Get-BrowserExtOrphanData -ProfileDir $profile.FullName -ExtId $id)) {
                            Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}… 扩展数据" -f $b.Name, $profile.Name, $shortId) -Target $dp -Detail '孤儿扩展的关联存储（IndexedDB / 扩展本地设置）——随扩展目录一并清理' -Severity 'Medium' -SizeMB (Get-DirSizeMB -Path $dp) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $dp } -Source '随孤儿扩展目录判定（Preferences 无登记）'
                        }
                    }
                    if ($versions.Count -gt 1) {
                        $newest = $versions[0].Name
                        foreach ($v in ($versions | Select-Object -Skip 1)) {
                            Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}… v{3}" -f $b.Name, $profile.Name, $shortId, $v.Name) -Target $v.FullName -Detail ("旧版本扩展目录（浏览器只加载最新版本 {0}）——可安全删除" -f $newest) -Severity 'Info' -SizeMB (Get-DirSizeMB -Path $v.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $v.FullName } -Source ("目录内并存多版本，最新版 {0}，此为旧版" -f $newest)
                        }
                    }
                } elseif ($versions.Count -gt 1) {
                    $newest = $versions[0].Name
                    foreach ($v in ($versions | Select-Object -Skip 1)) {
                        Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}… v{3}" -f $b.Name, $profile.Name, $shortId, $v.Name) -Target $v.FullName -Detail ("旧版本扩展目录（浏览器只加载最新版本 {0}）——可安全删除" -f $newest) -Severity 'Info' -SizeMB (Get-DirSizeMB -Path $v.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $v.FullName } -Source ("Preferences 登记最新版 {0}，此为旧版" -f $newest)
                    }
                }
            }
            if ($registered.Count -gt 0) {
                foreach ($id in $registered.Keys) {
                    # 只对用户自商店安装的扩展（location=1）判幽灵：组件/策略/外部扩展本就没有 Extensions 目录
                    if ([string]$registered[$id] -ne '1') { continue }
                    if (-not (Test-Path -LiteralPath (Join-Path $extRoot $id))) {
                        Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}…" -f $b.Name, $profile.Name, $id.Substring(0, 8)) -Target ("{0}\Preferences (extensions.settings)" -f $profile.FullName) -Detail 'Preferences 有扩展登记但扩展目录缺失（幽灵登记）——本工具只报告不改写 Preferences（HMAC 校验，误写会重置浏览器设置）' -Severity 'Medium' -Source 'Preferences 已登记（location=1）但 Extensions 目录缺失'
                    }
                }
            }
        }
    }
}

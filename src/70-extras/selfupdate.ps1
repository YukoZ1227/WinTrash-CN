# ════════════════════════ OPTIONAL UPDATE CHECK (E4 / v1.9.4.1) ════════════════════════
# [WinTrash-CN] 底线：永不自动联网、永不后台检查、永不自动覆盖本地文件。
# 只有用户在 GUI 主动点击「检查更新」并在弹窗确认「同意联网检查」后，才发起 1 次只读 HTTPS 请求。
# 每个 HttpWebRequest 都设置 KeepAlive = $false（Connection: close）并在 finally 中立即 Close，
# 查询/下载结束即物理断开 TCP 连接，恢复完全离线。

$script:WtRepoUrl = 'https://github.com/YukoZ1227/WinTrash-CN'
$script:WtReleaseLatestUrl = 'https://github.com/YukoZ1227/WinTrash-CN/releases/latest'
$script:WtRepoApiLatest = 'https://api.github.com/repos/YukoZ1227/WinTrash-CN/releases/latest'

function ConvertTo-PaddedVersion {
    # Chuẩn hóa [version] đủ 4 thành phần (1.4 == 1.4.0 == 1.4.0.0) - so sánh System.Version
    # thô coi 1.4.0 > 1.4 (build 0 > build -1), làm rơi entry changelog khi VERSION và
    # header lệch số thành phần
    param([version]$V)
    return [version]::new($V.Major, [Math]::Max(0, $V.Minor), [Math]::Max(0, $V.Build), [Math]::Max(0, $V.Revision))
}

function Get-ChangelogForUpdate {
    # Trích từ CHANGELOG.md các mục có phiên bản NẰM TRONG (Current, Remote] - ngưới dùng
    # thấy đúng những gì mình sắp nhận, kể cả khi nhảy cóc nhiều bản. Hàm thuần túy để
    # test không cần mạng; markdown rỗng/hỏng -> danh sách rỗng.
    param([string]$Markdown, [version]$Current, [version]$Remote)
    $out = [System.Collections.Generic.List[string]]::new()
    if ([string]::IsNullOrWhiteSpace($Markdown)) { return $out }
    $curN = ConvertTo-PaddedVersion $Current
    $remN = ConvertTo-PaddedVersion $Remote
    $include = $false
    foreach ($line in ($Markdown -split "`r?`n")) {
        $m = [regex]::Match($line, '^##\s*\[(\d+(?:\.\d+){1,3})\]\s*(.*)$')
        if ($m.Success) {
            $v = $null
            $include = [version]::TryParse($m.Groups[1].Value, [ref]$v)
            if ($include) {
                $vN = ConvertTo-PaddedVersion $v
                $include = ($vN -gt $curN) -and ($vN -le $remN)
            }
            if ($include) { $out.Add(('[{0}] {1}' -f $m.Groups[1].Value, $m.Groups[2].Value).TrimEnd()) }
            continue
        }
        # Header h2 KHÁC ([Unreleased], ghi chú tự do...) là ranh giới section mới ->
        # ngắt gom, nếu không nội dung của nó lọt nhầm vào bản phía trên
        if ($line -match '^##($|[^#])') { $include = $false; continue }
        if (-not $include) { continue }
        $clean = ($line -replace '\*\*', '').TrimEnd()
        if ($clean -match '^#{3,}\s*(.*)$') { if ($Matches[1]) { $out.Add($Matches[1].Trim() + ':') }; continue }
        if ($clean -match '^\[[^\]]+\]:') { continue }   # dòng link-reference kiểu keep-a-changelog
        if ($clean.Trim()) { $out.Add($clean) }
    }
    return $out
}

function Test-UpdatePrompt {
    # [v1.9.4.1] fork 永不启动时自动检查更新：保留函数签名兼容 main.ps1 调用点，静默返回 $false。
    # 联网检查只由用户在 GUI 手动点击并弹窗确认后触发。
    return $false
}

# ---- 纯函数（全部可离线单元测试，不发任何网络请求） ----

function ConvertFrom-WtReleaseTag {
    # 'v1.9.4.1' / 'V1.9.4.1' / '1.9.4.1' -> [version]'1.9.4.1'；非法或带预发布后缀 -> $null
    param([string]$Tag)
    if ([string]::IsNullOrWhiteSpace($Tag)) { return $null }
    $s = $Tag.Trim()
    if ($s.StartsWith('v', [System.StringComparison]::OrdinalIgnoreCase)) { $s = $s.Substring(1) }
    if (-not ($s -match '^\d+(\.\d+){1,3}$')) { return $null }
    $v = $null
    if ([version]::TryParse($s, [ref]$v)) { return $v }
    return $null
}

function Test-WtAllowedRepoUrl {
    # 只允许跳转到本仓库自身的 https 页面，防止 Release 数据被篡改后诱导打开钓鱼地址
    param([string]$Url)
    if ([string]::IsNullOrWhiteSpace($Url)) { return $false }
    return [bool]($Url -match '^https://github\.com/YukoZ1227/WinTrash-CN(/(releases(/(latest|tag/[A-Za-z0-9._-]+))?))?(/|#.*)?$')
}

function Test-WtAllowedAssetUrl {
    # Release 附件下载地址只允许 GitHub 官方域名 https 链接
    param([string]$Url)
    if ([string]::IsNullOrWhiteSpace($Url)) { return $false }
    return [bool]($Url -match '^https://github\.com/YukoZ1227/WinTrash-CN/releases/download/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$')
}

function ConvertFrom-WtGithubRelease {
    # 把 GitHub Releases API 返回（JSON 字符串或已解析对象）归一化为纯本地结构；不合法返回 $null
    param($Payload)
    if ($null -eq $Payload) { return $null }
    $obj = $Payload
    if ($Payload -is [string]) {
        if ([string]::IsNullOrWhiteSpace($Payload)) { return $null }
        try { $obj = $Payload | ConvertFrom-Json -ErrorAction Stop } catch { return $null }
    }
    $tag = [string]($obj.tag_name)
    $ver = ConvertFrom-WtReleaseTag -Tag $tag
    if ($null -eq $ver) { return $null }
    $html = [string]($obj.html_url)
    if (-not (Test-WtAllowedRepoUrl -Url $html)) { $html = $script:WtReleaseLatestUrl }
    $assets = @()
    foreach ($a in @($obj.assets)) {
        if ($null -eq $a) { continue }
        $name = [string]$a.name
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        $url = [string]$a.browser_download_url
        $dig = ''
        if ($null -ne $a.digest) { $dig = [string]$a.digest }
        $sz = [int64]0
        try { $sz = [int64]$a.size } catch { $sz = 0 }
        $assets += [pscustomobject]@{ Name = $name; Url = $url; Size = $sz; Digest = $dig }
    }
    $body = ''
    if ($null -ne $obj.body) { $body = [string]$obj.body }
    return [pscustomobject]@{
        Tag     = $tag
        Version = $ver
        HtmlUrl = $html
        Notes   = $body
        Assets  = $assets
    }
}

function Get-WtUpdateComparison {
    # 返回 'UpdateAvailable' / 'UpToDate' / 'NoRelease'；四段补齐后比较，1.9.4.1 与 1.9.4 不会比错
    param([version]$Current, $Release)
    if ($null -eq $Release) { return 'NoRelease' }
    $rv = $null
    if ($Release -is [version]) { $rv = $Release }
    elseif ($null -ne $Release.Version -and $Release.Version -is [version]) { $rv = $Release.Version }
    else { $rv = ConvertFrom-WtReleaseTag -Tag ([string]$Release.Tag) }
    if ($null -eq $rv) { return 'NoRelease' }
    if ((ConvertTo-PaddedVersion $rv) -gt (ConvertTo-PaddedVersion $Current)) { return 'UpdateAvailable' }
    return 'UpToDate'
}

function Select-WtUpdateZipAsset {
    # 只认与本版本精确对应的整包 WinTrash-CN-<版本号>.zip；找不到返回 $null（不硬塞错包）
    param($Release)
    if ($null -eq $Release) { return $null }
    $verStr = ''
    if ($null -ne $Release.Version) { $verStr = ([version]$Release.Version).ToString() }
    else {
        $v = ConvertFrom-WtReleaseTag -Tag ([string]$Release.Tag)
        if ($null -eq $v) { return $null }
        $verStr = $v.ToString()
    }
    $want = ('WinTrash-CN-{0}.zip' -f $verStr)
    foreach ($a in @($Release.Assets)) {
        if ($null -eq $a) { continue }
        if ([string]$a.Name -eq $want -and (Test-WtAllowedAssetUrl -Url ([string]$a.Url))) { return $a }
    }
    return $null
}

function Get-WtAssetSha256 {
    # 优先取 GitHub API 自带 digest ('sha256:<64hex>')；无 digest 时兜底解析 SHA256SUMS.txt 文本；都没有返回 $null
    param($Asset, [string]$SumsText = '')
    if ($null -eq $Asset) { return $null }
    if ($null -ne $Asset.Digest -and ([string]$Asset.Digest -match '(?i)^sha256:([0-9a-f]{64})$')) {
        return $Matches[1].ToUpperInvariant()
    }
    if (-not [string]::IsNullOrWhiteSpace($SumsText)) {
        $wantName = [string]$Asset.Name
        foreach ($rawLine in ($SumsText -split "`r?`n")) {
            $line = $rawLine.Trim()
            if ($line -eq '') { continue }
            $m = [regex]::Match($line, '^([0-9A-Fa-f]{64})\s+\*?(.+)$')
            if (-not $m.Success) { continue }
            $fn = ($m.Groups[2].Value.Trim() -replace '^.*[\\/]', '')
            if ($fn -eq $wantName) { return $m.Groups[1].Value.ToUpperInvariant() }
        }
    }
    return $null
}

function Format-WtReleaseNotes {
    # 把 Release body（markdown）整理成弹窗里易读的几行纯文本，去徽章图片/链接定义/HTML 注释
    param([string]$Body, [int]$MaxLines = 8, [int]$MaxChars = 420)
    if ([string]::IsNullOrWhiteSpace($Body)) { return '' }
    $text = [regex]::Replace($Body, '<!--[\s\S]*?-->', '')
    $lines = New-Object 'System.Collections.Generic.List[string]'
    foreach ($raw in ($text -split "`r?`n")) {
        $s = $raw.Trim()
        if ($s -eq '') { continue }
        if ($s -match '^\[[^\]]+\]:\s*\S+') { continue }
        if ($s -match '^\[!\[.*$') { continue }
        $s = ($s -replace '^#{1,6}\s*', '')
        $s = ($s -replace '\*\*', '' -replace '`', '')
        if ($s -match '^\[([^\]]+)\]\([^)]+\)$') { $s = $Matches[1] }
        if ($s.Length -gt 110) { $s = $s.Substring(0, 109) + '…' }
        if ($lines.Count -lt $MaxLines) { [void]$lines.Add($s) }
        if ($lines.Count -ge $MaxLines) { break }
    }
    $out = ($lines.ToArray() -join ([Environment]::NewLine))
    if ($out.Length -gt $MaxChars) { $out = $out.Substring(0, $MaxChars - 1) + '…' }
    return $out
}

function Get-WtUpdateStagingDir {
    # 更新暂存目录：<BaseDir>\WinTrashUpdates\<版本号>（版本号已解析为 System.Version，天然无路径穿越）
    param([version]$Version, [string]$BaseDir)
    $base = $BaseDir
    if ([string]::IsNullOrWhiteSpace($base)) { $base = Get-WtDataDir }
    return (Join-Path (Join-Path $base 'WinTrashUpdates') $Version.ToString())
}

# ---- 联网层（只由用户确认后的后台 runspace 调用，单次瞬时、用完即断） ----

function Invoke-WtHttpGetOnce {
    # 发起恰好 1 次 HTTP GET。KeepAlive=$false（Connection: close）+ finally 强制关闭响应与流，不留驻留连接。
    # 不传 OutFile 时返回文本；传 OutFile 时流式写入磁盘（带大小上限保护），成功后文件句柄已关闭。
    param([string]$Uri, [string]$OutFile = '', [int]$TimeoutSec = 8)
    $prevTls = [System.Net.ServicePointManager]::SecurityProtocol
    try {
        [System.Net.ServicePointManager]::SecurityProtocol = $prevTls -bor [System.Net.SecurityProtocolType]::Tls12
    } catch { }
    $req = $null
    $resp = $null
    $in = $null
    $out = $null
    try {
        $req = [System.Net.HttpWebRequest]::Create($Uri)
        $req.Method = 'GET'
        $req.KeepAlive = $false
        $req.Timeout = [int]($TimeoutSec * 1000)
        $req.ReadWriteTimeout = [int]($TimeoutSec * 1000)
        $req.UserAgent = ('WinTrash-CN/{0}' -f $script:WinTrashVersion)
        $req.Accept = 'application/vnd.github+json, application/json, */*'
        $resp = $req.GetResponse()
        $in = $resp.GetResponseStream()
        if ($OutFile -ne '') {
            $len = 0L
            if ($resp.ContentLength -gt 0) { $len = [int64]$resp.ContentLength }
            if ($len -gt 209715200) { throw 'FileTooLarge' }
            $out = [System.IO.File]::Open($OutFile, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
            $buf = New-Object byte[] 65536
            $total = 0L
            while ($true) {
                $n = $in.Read($buf, 0, $buf.Length)
                if ($n -le 0) { break }
                $out.Write($buf, 0, $n)
                $total += [int64]$n
                if ($total -gt 209715200) { throw 'FileTooLarge' }
            }
            $out.Flush()
            return $OutFile
        } else {
            $sr = New-Object System.IO.StreamReader($in, [System.Text.Encoding]::UTF8)
            try { return $sr.ReadToEnd() } finally { $sr.Dispose() }
        }
    } catch [System.Net.WebException] {
        $we = $_.Exception
        $code = 0
        if ($null -ne $we.Response) {
            try { $code = [int]$we.Response.StatusCode } catch { $code = 0 }
            try { $we.Response.Close() } catch { }
        }
        if ($code -gt 0) { throw ('HTTP {0}' -f $code) }
        throw $we.Message
    } finally {
        try { if ($null -ne $out) { $out.Close(); $out.Dispose() } } catch { }
        try { if ($null -ne $in) { $in.Close(); $in.Dispose() } } catch { }
        try { if ($null -ne $resp) { $resp.Close() } } catch { }
        try { if ($null -ne $req -and $req.PSObject.Methods['Dispose']) { $req.Dispose() } } catch { }
        try { [System.Net.ServicePointManager]::SecurityProtocol = $prevTls } catch { }
    }
}

function Get-WtLatestReleaseInfo {
    # 恰好 1 次请求查询 Releases/latest。永不抛异常给调用方，统一返回 @{ Ok; Release; Error; Elapsed }
    param([string]$ApiUrl = '', [int]$TimeoutSec = 8)
    if ([string]::IsNullOrWhiteSpace($ApiUrl)) { $ApiUrl = $script:WtRepoApiLatest }
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $raw = Invoke-WtHttpGetOnce -Uri $ApiUrl -TimeoutSec $TimeoutSec
        $rel = ConvertFrom-WtGithubRelease -Payload $raw
        if ($null -eq $rel) { throw 'InvalidReleasePayload' }
        $sw.Stop()
        return [pscustomobject]@{ Ok = $true; Release = $rel; Error = ''; Elapsed = $sw.Elapsed.TotalSeconds }
    } catch {
        $sw.Stop()
        return [pscustomobject]@{ Ok = $false; Release = $null; Error = [string]$_.Exception.Message; Elapsed = $sw.Elapsed.TotalSeconds }
    }
}

function Expand-WtSafeZip {
    # 解压 zip 到指定目录，逐条校验目标路径必须在目标目录内（防 Zip Slip 覆盖系统文件）
    param([string]$ZipPath, [string]$DestDir)
    try { Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop } catch { }
    $rootFull = [System.IO.Path]::GetFullPath($DestDir).TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
    if (-not [System.IO.Directory]::Exists($rootFull)) { [void][System.IO.Directory]::CreateDirectory($rootFull) }
    $zip = $null
    try {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
        $fileCount = 0
        foreach ($entry in @($zip.Entries)) {
            $name = ([string]$entry.FullName -replace '\\', '/')
            if ($name -eq '' -or $name.EndsWith('/')) { continue }
            if ($name -match '^[A-Za-z]:' -or $name.StartsWith('/')) { throw ('UnsafeZipEntry') }
            $destPath = [System.IO.Path]::GetFullPath((Join-Path $DestDir $name))
            if (-not $destPath.StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase)) { throw ('UnsafeZipEntry') }
            $parent = Split-Path -Parent $destPath
            if ($parent -and -not [System.IO.Directory]::Exists($parent)) { [void][System.IO.Directory]::CreateDirectory($parent) }
            $es = $null
            $fs = $null
            try {
                $es = $entry.Open()
                $fs = [System.IO.File]::Open($destPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write)
                $es.CopyTo($fs)
            } finally {
                try { if ($null -ne $fs) { $fs.Close(); $fs.Dispose() } } catch { }
                try { if ($null -ne $es) { $es.Close(); $es.Dispose() } } catch { }
            }
            $fileCount++
        }
        return $fileCount
    } finally {
        if ($null -ne $zip) { try { $zip.Dispose() } catch { } }
    }
}

function Save-WtReleaseZipUpdate {
    # 把整包 zip 下载到独立暂存目录并校验 SHA256 后解压；绝不覆盖当前运行的 exe/ps1。
    # 返回 @{ Ok; Code; Dir; ZipName; Error }；Code: Ok / NoZip / NoSha256 / HashMismatch / Error
    param($Release, [string]$DestBase = '', [int]$TimeoutSec = 90)
    if ($null -eq $Release) { return [pscustomobject]@{ Ok = $false; Code = 'Error'; Dir = ''; ZipName = ''; Error = 'NoRelease' } }
    $asset = Select-WtUpdateZipAsset -Release $Release
    if ($null -eq $asset) { return [pscustomobject]@{ Ok = $false; Code = 'NoZip'; Dir = ''; ZipName = ''; Error = 'NoMatchingZipAsset' } }
    if (-not (Test-WtAllowedAssetUrl -Url ([string]$asset.Url))) {
        return [pscustomobject]@{ Ok = $false; Code = 'Error'; Dir = ''; ZipName = ''; Error = 'UntrustedAssetUrl' }
    }
    $expected = Get-WtAssetSha256 -Asset $asset
    if (-not $expected) {
        # 兜底：API 没给 digest 时读 Release 附带的 SHA256SUMS.txt（同样单次瞬时连接）
        foreach ($sa in @($Release.Assets)) {
            if ($null -eq $sa -or [string]$sa.Name -ne 'SHA256SUMS.txt') { continue }
            if (-not (Test-WtAllowedAssetUrl -Url ([string]$sa.Url))) { continue }
            try {
                $sums = Invoke-WtHttpGetOnce -Uri ([string]$sa.Url) -TimeoutSec 8
                $expected = Get-WtAssetSha256 -Asset $asset -SumsText $sums
            } catch { }
            break
        }
    }
    if (-not $expected) {
        return [pscustomobject]@{ Ok = $false; Code = 'NoSha256'; Dir = ''; ZipName = [string]$asset.Name; Error = 'NoSha256Available' }
    }

    $staging = Get-WtUpdateStagingDir -Version ([version]$Release.Version) -BaseDir $DestBase
    $tmpZip = Join-Path $staging 'pkg.zip.part'
    $finalZip = Join-Path $staging ([string]$asset.Name)
    try {
        if (-not [System.IO.Directory]::Exists($staging)) { [void][System.IO.Directory]::CreateDirectory($staging) }
        if (Test-Path -LiteralPath $tmpZip) { [System.IO.File]::Delete($tmpZip) }
        [void](Invoke-WtHttpGetOnce -Uri ([string]$asset.Url) -OutFile $tmpZip -TimeoutSec $TimeoutSec)
        if (-not (Test-Path -LiteralPath $tmpZip)) { throw 'DownloadEmpty' }
        $actual = (Get-FileHash -LiteralPath $tmpZip -Algorithm SHA256).Hash.ToUpperInvariant()
        if ($actual -ne $expected) {
            try { [System.IO.File]::Delete($tmpZip) } catch { }
            return [pscustomobject]@{ Ok = $false; Code = 'HashMismatch'; Dir = ''; ZipName = [string]$asset.Name; Error = 'Sha256Mismatch' }
        }
        # 哈希校验通过后才解压（先清空旧的 .part，覆盖暂存目录内同名旧文件）
        [void](Expand-WtSafeZip -ZipPath $tmpZip -DestDir $staging)
        if (Test-Path -LiteralPath $finalZip) { [System.IO.File]::Delete($finalZip) }
        [System.IO.File]::Move($tmpZip, $finalZip)
        if (-not (Test-Path -LiteralPath (Join-Path $staging 'WinTrash.ps1'))) {
            return [pscustomobject]@{ Ok = $false; Code = 'Error'; Dir = ''; ZipName = [string]$asset.Name; Error = 'ZipMissingPs1' }
        }
        return [pscustomobject]@{ Ok = $true; Code = 'Ok'; Dir = $staging; ZipName = [string]$asset.Name; Error = '' }
    } catch {
        try { if (Test-Path -LiteralPath $tmpZip) { [System.IO.File]::Delete($tmpZip) } } catch { }
        return [pscustomobject]@{ Ok = $false; Code = 'Error'; Dir = ''; ZipName = [string]$asset.Name; Error = [string]$_.Exception.Message }
    }
}

function Open-WtRepoInBrowser {
    # 只做白名单校验后交给系统默认浏览器打开；PowerShell 自身不发网络请求
    param([string]$Url = '')
    if ([string]::IsNullOrWhiteSpace($Url)) { $Url = $script:WtRepoUrl }
    if (-not (Test-WtAllowedRepoUrl -Url $Url)) { return $false }
    try { Start-Process -FilePath $Url | Out-Null; return $true } catch { return $false }
}

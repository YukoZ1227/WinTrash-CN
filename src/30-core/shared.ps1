# ════════════════════════ SHARED HELPERS ════════════════════════

function Test-IsAdmin {
    $p = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Remove-Diacritics {
    param([string]$Text)
    $normalized = $Text.Normalize([System.Text.NormalizationForm]::FormD)
    $sb = [System.Text.StringBuilder]::new()
    foreach ($c in $normalized.ToCharArray()) {
        if ([System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) {
            [void]$sb.Append($c)
        }
    }
    return $sb.ToString().Replace([char]0x0111, 'd').Replace([char]0x0110, 'D')
}

function Get-NameTokens {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return @() }
    $Text = Remove-Diacritics -Text $Text
    $tokens = [regex]::Matches($Text.ToLowerInvariant(), '[a-z0-9]{3,}') | ForEach-Object { $_.Value }
    $stopWords = @('the', 'for', 'and', 'inc', 'llc', 'ltd', 'corp', 'corporation',
                   'company', 'software', 'technologies', 'version', 'bit', 'x64', 'x86',
                   'win', 'windows', 'app', 'application', 'setup', 'edition', 'update')
    return @($tokens | Where-Object { $stopWords -notcontains $_ })
}

function Resolve-CommandPath {
    param([string]$CommandLine)
    if ([string]::IsNullOrWhiteSpace($CommandLine)) { return $null }
    $cmd = [Environment]::ExpandEnvironmentVariables($CommandLine.Trim())
    if ($cmd -match '%[^%]+%') { return $null }
    if ($cmd.StartsWith('"')) {
        $m = [regex]::Match($cmd, '^"([^"]+)"')
        if ($m.Success) { return $m.Groups[1].Value }
        return $null
    }
    $tokens = $cmd -split ' '
    $invalidChars = [System.IO.Path]::GetInvalidPathChars() + @([char]'"', [char]'<', [char]'>', [char]'|', [char]'*', [char]'?')
    $candidate = ''
    foreach ($tok in $tokens) {
        $candidate = if ($candidate) { "$candidate $tok" } else { $tok }
        # Gặp ký tự không hợp lệ trong đường dẫn (vd: nháy kép giữa lệnh cmd /c "...")
        # thì dừng ghép - phần sau chắc chắn là tham số, không phải đường dẫn
        if ($candidate.IndexOfAny($invalidChars) -ge 0) { break }
        if (Test-Path -LiteralPath $candidate -PathType Leaf -ErrorAction SilentlyContinue) { return $candidate }
        if (Test-Path -LiteralPath "$candidate.exe" -PathType Leaf -ErrorAction SilentlyContinue) { return "$candidate.exe" }
    }
    $m = [regex]::Match($cmd, '^([A-Za-z]:\\.+?\.(exe|bat|cmd|com))(\s|$)', 'IgnoreCase')
    if ($m.Success) { return $m.Groups[1].Value }
    $first = $tokens[0]
    if ($first -match '^[A-Za-z]:\\' -and $first.IndexOfAny($invalidChars) -lt 0) { return $first }
    return $null
}

function Test-ExeMissing {
    param([string]$ExePath)
    if ([string]::IsNullOrWhiteSpace($ExePath)) { return $false }
    $invalidChars = [System.IO.Path]::GetInvalidPathChars() + @([char]'"', [char]'<', [char]'>', [char]'|', [char]'*', [char]'?')
    if ($ExePath.IndexOfAny($invalidChars) -ge 0) { return $false }
    return -not ( (Test-Path -LiteralPath $ExePath -ErrorAction SilentlyContinue) -or (Test-Path -LiteralPath "$ExePath.exe" -ErrorAction SilentlyContinue) )
}

function Expand-SafePath {
    # [WinTrash-CN] Expand an env-var path safely - never hand an unexpanded
    # '%PLACEHOLDER%' to the filesystem.
    # Two real-world traps this guards against:
    #  1) Machines whose ProfileList\ProgramData = '%SystemDrive%\ProgramData'.
    #     %SystemDrive% is NOT a defined environment variable, so ExpandEnvironmentVariables
    #     leaves it literal; Test-Path / Get-ChildItem then resolve it as a RELATIVE path
    #     against the CWD and create a bogus '%SystemDrive%' tree there.
    #  2) Standard vars like %APPDATA% / %USERPROFILE% / %ProgramFiles% missing from the
    #     environment block (broken user env) - GetFolderPath still knows the real path.
    # Falls back to the Known Folder API for the common placeholders and returns $null
    # if anything is still unexpanded, so callers skip the entry instead of probing a
    # relative path.
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
    $trimmed = $Path.Trim()
    # A placeholder that is NOT at the head of the path cannot be spliced with an
    # absolute root: expanding it yields nonsense such as
    #   'C:\Users\me\Desktop\C:\Program Files (x86)\a.exe'
    # (installers do write such broken shortcuts). Reject it BEFORE expansion,
    # because after expansion the '%' markers are gone and the garbage would pass
    # every later check. Placeholders that do not expand locally are handled below.
    if ($trimmed -match '%[^%]+%' -and $trimmed -notmatch '^%[^%]+%') { return $null }
    $p = [Environment]::ExpandEnvironmentVariables($trimmed)
    if ($p -notmatch '%[^%]+%') { return $p }
    # Still unexpanded (the variable does not exist on this machine): fall through to
    # the Known Folder API. A head placeholder we cannot resolve means no safe path.
    if ($p -notmatch '^%[^%]+%') { return $null }
    # Known Folder API name per placeholder, plus a hard fallback for the
    # system-wide ones that a broken ProfileList takes down with it.
    $known = @{
        'APPDATA'            = 'ApplicationData'
        'LOCALAPPDATA'       = 'LocalApplicationData'
        'PROGRAMDATA'        = 'CommonApplicationData'
        'PROGRAMFILES'       = 'ProgramFiles'
        'PROGRAMFILES(X86)'  = 'ProgramFilesX86'
        'COMMONPROGRAMFILES' = 'CommonProgramFiles'
        'USERPROFILE'        = 'UserProfile'
    }
    $fallback = @{
        'PROGRAMDATA'      = 'C:\ProgramData'
        'PROGRAMFILES'     = 'C:\Program Files'
        'PROGRAMFILES(X86)' = 'C:\Program Files (x86)'
        'COMMONPROGRAMFILES' = 'C:\Program Files\Common Files'
    }
    foreach ($name in @($known.Keys)) {
        $token = '%' + $name + '%'
        if ($p.IndexOf($token, [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
        $resolved = ''
        try { $resolved = [string][Environment]::GetFolderPath($known[$name]) } catch { $resolved = '' }
        if ([string]::IsNullOrWhiteSpace($resolved) -or $resolved -match '%[^%]+%') {
            $resolved = ''
            try { $resolved = [string][Environment]::GetEnvironmentVariable($name) } catch { $resolved = '' }
        }
        if ([string]::IsNullOrWhiteSpace($resolved) -or $resolved -match '%[^%]+%') {
            if ($fallback.ContainsKey($name)) { $resolved = $fallback[$name] }
        }
        if ([string]::IsNullOrWhiteSpace($resolved) -or $resolved -match '%[^%]+%') { continue }
        $p = [regex]::Replace($p, [regex]::Escape($token), $resolved.TrimEnd('\'), [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    }
    if ($p -match '%[^%]+%') { return $null }
    return $p
}

function Get-SafeFolderPath {
    # [WinTrash-CN] Resolve a well-known Windows folder without trusting $env:.
    # On machines with a broken user environment block (APPDATA / USERPROFILE /
    # ProgramFiles missing) the raw env vars are empty and every Join-Path built on
    # them fails with 'cannot bind argument to parameter Path because it is null'.
    # The Known Folder API still knows the real locations, so fall back to it, then to
    # a hardcoded root as the last resort.
    param([Parameter(Mandatory = $true)][string]$Name)
    $envName = @{
        'AppData'        = 'APPDATA'
        'LocalAppData'   = 'LOCALAPPDATA'
        'ProgramData'    = 'ProgramData'
        'ProgramFiles'   = 'ProgramFiles'
        'ProgramFilesX86' = 'ProgramFiles(x86)'
        'UserProfile'    = 'USERPROFILE'
        'SystemRoot'     = 'SystemRoot'
    }
    $knownName = @{
        'AppData'        = 'ApplicationData'
        'LocalAppData'   = 'LocalApplicationData'
        'ProgramData'    = 'CommonApplicationData'
        'ProgramFiles'   = 'ProgramFiles'
        'ProgramFilesX86' = 'ProgramFilesX86'
        'UserProfile'    = 'UserProfile'
        'SystemRoot'     = 'Windows'
    }
    $hard = @{
        'ProgramData'    = 'C:\ProgramData'
        'ProgramFiles'   = 'C:\Program Files'
        'ProgramFilesX86' = 'C:\Program Files (x86)'
        'SystemRoot'     = 'C:\Windows'
    }
    $v = ''
    try { $v = [string][Environment]::GetEnvironmentVariable($envName[$Name]) } catch { $v = '' }
    if ([string]::IsNullOrWhiteSpace($v) -or $v -match '%[^%]+%') {
        $v = ''
        try { $v = [string][Environment]::GetFolderPath($knownName[$Name]) } catch { $v = '' }
    }
    if ([string]::IsNullOrWhiteSpace($v) -or $v -match '%[^%]+%') {
        if ($hard.ContainsKey($Name)) { $v = $hard[$Name] }
    }
    if ([string]::IsNullOrWhiteSpace($v) -or $v -match '%[^%]+%') { return '' }
    return $v.TrimEnd('\')
}

function Test-PathSafe {
    # [WinTrash-CN] Test-Path 遇到无权限目录会抛 "Access is denied" 并在控制台打印红色报错，
    # -ErrorAction 无效（是 cmdlet 的 terminate 路径）。返回：
    #   Exists = $true/$false   PathDenied = $true 表示"访问被拒"，不能据此判断路径不存在
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return @{ Exists = $false; Denied = $false } }
    try {
        return @{ Exists = (Test-Path -LiteralPath $Path -ErrorAction Stop); Denied = $false }
    } catch {
        return @{ Exists = $false; Denied = $true }
    }
}

function Get-RawRegValue {
    param([string]$Hive, [string]$SubKey, [string]$ValueName)
    $root = if ($Hive -eq 'HKLM') { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }
    $key = $root.OpenSubKey($SubKey)
    if ($null -eq $key) { return $null }
    try { return $key.GetValue($ValueName, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) }
    finally { $key.Close() }
}

function Get-DirSizeMB {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return -1 }
    $sum = (Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction SilentlyContinue |
        Measure-Object Length -Sum).Sum
    if ($null -eq $sum) { return 0 }
    return [math]::Round($sum / 1MB, 0)
}

function ConvertTo-RegExePath {
    # 'HKLM:\SOFTWARE\X' hoặc 'Registry::HKEY_LOCAL_MACHINE\...' -> dạng reg.exe hiểu được
    param([string]$PSPath)
    $p = $PSPath -replace '^Microsoft\.PowerShell\.Core\\Registry::', '' -replace '^Registry::', ''
    $p = $p -replace '^HKLM:\\', 'HKEY_LOCAL_MACHINE\' -replace '^HKCU:\\', 'HKEY_CURRENT_USER\'
    return $p
}

$script:appFingerprint = $null
function Get-AppFingerprint {
    if ($script:appFingerprint) { return $script:appFingerprint }
    $uninstallPaths = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $installedApps = Get-ItemProperty $uninstallPaths -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName }
    $knownTokens = New-Object 'System.Collections.Generic.HashSet[string]'
    $knownLocations = [System.Collections.Generic.List[string]]::new()
    foreach ($app in $installedApps) {
        foreach ($t in (Get-NameTokens -Text $app.DisplayName)) { [void]$knownTokens.Add($t) }
        if ($app.Publisher) { foreach ($t in (Get-NameTokens -Text $app.Publisher)) { [void]$knownTokens.Add($t) } }
        if ($app.InstallLocation -and $app.InstallLocation.Trim()) {
            $knownLocations.Add($app.InstallLocation.Trim().TrimEnd('\').ToLowerInvariant())
        }
        foreach ($field in @($app.UninstallString, $app.DisplayIcon)) {
            if ([string]::IsNullOrWhiteSpace($field)) { continue }
            $pathPart = $field.Trim()
            if ($pathPart.StartsWith('"')) {
                $m = [regex]::Match($pathPart, '^"([^"]+)"')
                if ($m.Success) { $pathPart = $m.Groups[1].Value }
            } else { $pathPart = ($pathPart -split ',')[0].Trim() }
            if ($pathPart -match '^[A-Za-z]:\\') {
                $parent = Split-Path $pathPart -Parent -ErrorAction SilentlyContinue
                if ($parent) { $knownLocations.Add($parent.TrimEnd('\').ToLowerInvariant()) }
            }
        }
    }
    foreach ($proc in (Get-Process -ErrorAction SilentlyContinue)) {
        foreach ($t in (Get-NameTokens -Text $proc.Name)) { [void]$knownTokens.Add($t) }
        try {
            if ($proc.Path) {
                $procDir = Split-Path $proc.Path -Parent
                if ($procDir) { $knownLocations.Add($procDir.TrimEnd('\').ToLowerInvariant()) }
            }
        } catch {}
    }
    $script:appFingerprint = @{ Tokens = $knownTokens; Locations = $knownLocations }
    return $script:appFingerprint
}

function Test-NameMatchesInstalledApp {
    param([string]$Name)
    $fp = Get-AppFingerprint
    foreach ($ft in @(Get-NameTokens -Text $Name)) {
        if ($fp.Tokens.Contains($ft)) { return $true }
        foreach ($kt in $fp.Tokens) {
            if ($ft.StartsWith($kt) -or ($kt.Length -ge 4 -and $ft.Contains($kt))) { return $true }
            if ($kt.StartsWith($ft) -or ($ft.Length -ge 4 -and $kt.Contains($ft))) { return $true }
        }
    }
    return $false
}


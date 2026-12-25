# ════════════════════════ [M2] 启动项安全审计（只读） ════════════════════════
# 独立按需审计模块：不参与默认全量扫描、不改扫描结果表、不写 findings、不联网。
# 对象：Run/RunOnce（HKLM/HKCU 含 WOW6432Node）、当前+公共启动文件夹 .lnk、
#       Win32_Service、计划任务全部 Action。标签仅作风险提示，不提供一键删除。
# 签名校验：只查不在 SystemRoot / Program Files / Program Files (x86) 且存在的 exe，
#           按 exe 去重，总预算默认 4 秒；超预算标「未校验」，不联网做吊销检查。

function Test-AuditPathUnder {
    # Path 是否位于 Root 之下（大小写不敏感、按目录边界匹配）
    param([string]$Path, [string]$Root)
    if ([string]::IsNullOrWhiteSpace($Path) -or [string]::IsNullOrWhiteSpace($Root)) { return $false }
    $p = ([string]$Path).Trim().TrimEnd('\').ToLowerInvariant()
    $r = ([string]$Root).Trim().TrimEnd('\').ToLowerInvariant()
    if (-not $p -or -not $r) { return $false }
    if ($p -eq $r) { return $true }
    return $p.StartsWith($r + '\')
}

function ConvertTo-AuditExecutable {
    # 从命令行 / 服务 PathName 提取可执行文件路径
    param([string]$Command)
    if ([string]::IsNullOrWhiteSpace($Command)) { return '' }
    $cmd = ([string]$Command).Trim()
    if ($cmd.StartsWith('\\?\')) { $cmd = $cmd.Substring(4) }
    if ($cmd -match '(?i)^\\?SystemRoot\\') {
        $tail = $cmd.Substring($Matches[0].Length)
        $cmd = (Join-Path ([string]$env:SystemRoot) $tail)
    }
    if ($cmd.StartsWith('"')) {
        $m = [regex]::Match($cmd, '^"([^"]+)"')
        if (-not $m.Success) { return '' }
        $cand = $m.Groups[1].Value
    } else {
        $m = [regex]::Match($cmd, '^(.+?\.(exe|com|bat|cmd|vbs|js|ps1|scr|dll))(\s|$)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
        if ($m.Success) { $cand = $m.Groups[1].Value }
        else { $cand = ($cmd -split '\s+')[0] }
    }
    $cand = ([string]$cand).Trim().Trim('"')
    if (-not $cand) { return '' }
    $cand = [Environment]::ExpandEnvironmentVariables($cand)
    if ($cand -match '%[^%]+%') { return '' }
    return $cand
}

function Get-AuditUserWritableRoots {
    $roots = [System.Collections.Generic.List[string]]::new()
    $cands = @()
    foreach ($v in @($env:TEMP, $env:TMP)) { if ($v) { $cands += [string]$v } }
    try { $cands += [string][System.IO.Path]::GetTempPath() } catch { }
    try { $cands += (Join-Path (Get-SafeFolderPath -Name 'AppData') '') } catch { }
    try { $cands += (Get-SafeFolderPath -Name 'LocalAppData') } catch { }
    try {
        $prof = Get-SafeFolderPath -Name 'UserProfile'
        if ($prof) { $cands += (Join-Path $prof 'Downloads') }
    } catch { }
    if ($env:SystemDrive) { $cands += ([string]$env:SystemDrive + '\$Recycle.Bin') }
    foreach ($c in $cands) {
        if ([string]::IsNullOrWhiteSpace($c)) { continue }
        $t = ([string]$c).Trim()
        if ($t -and -not ($roots -contains $t)) { [void]$roots.Add($t) }
    }
    return $roots.ToArray()
}

function Test-AuditUserWritable {
    # 可执行文件位于用户可写目录（TEMP / APPDATA / LOCALAPPDATA / 下载 / 回收站）
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    $roots = @(Get-AuditUserWritableRoots)
    foreach ($r in $roots) {
        if (Test-AuditPathUnder -Path $Path -Root $r) { return $true }
    }
    return $false
}

function Test-AuditSystemPath {
    # 系统目录 / Program Files：不查签名、不按用户可写目录标记
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    foreach ($r in @((Get-SafeFolderPath -Name 'SystemRoot'), (Get-SafeFolderPath -Name 'ProgramFiles'), (Get-SafeFolderPath -Name 'ProgramFilesX86'))) {
        if ($r -and (Test-AuditPathUnder -Path $Path -Root $r)) { return $true }
    }
    return $false
}

function Get-AuditCommandFlags {
    # 可疑命令行参数（返回命中的标志描述列表）
    param([string]$Command)
    $flags = [System.Collections.Generic.List[string]]::new()
    if ([string]::IsNullOrWhiteSpace($Command)) { return @() }
    $c = [string]$Command
    if ($c -match '(?i)(^|\s)-(enc|ec|encodedcommand)\b') { [void]$flags.Add('-EncodedCommand') }
    if ($c -match '(?i)(^|\s)-(w|windowstyle)\s+hidden\b') { [void]$flags.Add('-WindowStyle Hidden') }
    if ($c -match '(?i)(^|\s)-(ep|executionpolicy)\s+bypass\b') { [void]$flags.Add('-ExecutionPolicy Bypass') }
    if ($c -match '(?i)frombase64string') { [void]$flags.Add('FromBase64String') }
    return $flags.ToArray()
}

function Test-AuditDoubleExtension {
    # 双扩展名（如 invoice.pdf.exe）
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    $leaf = [System.IO.Path]::GetFileName([string]$Path)
    if (-not $leaf) { return $false }
    return [bool]($leaf -match '(?i)\.(pdf|doc|docx|xls|xlsx|ppt|pptx|txt|rtf|jpg|jpeg|png|gif|bmp|mp3|mp4|avi|mkv|zip|rar|7z|tar|gz)\.(exe|scr|bat|cmd|vbs|vbe|js|jse|wsf|wsh|ps1|com|pif|hta|jar|lnk)$')
}

function Test-AuditRandomName {
    # 疑似随机文件名（保守）：去扩展名后 ≥10 位、仅字母数字、字母数字混合、含大小写且数字 ≥2 位
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    $leaf = [System.IO.Path]::GetFileName([string]$Path)
    if (-not $leaf) { return $false }
    $base = [System.IO.Path]::GetFileNameWithoutExtension($leaf)
    if ($base.Length -lt 10) { return $false }
    if ($base -notmatch '^[A-Za-z0-9]+$') { return $false }
    if ($base -notmatch '[A-Za-z]' -or $base -notmatch '[0-9]') { return $false }
    # 大小写混合检查必须用 -cnotmatch（-notmatch 默认不区分大小写）
    if ($base -cnotmatch '[A-Z]' -or $base -cnotmatch '[a-z]') { return $false }
    $digits = ([regex]::Matches($base, '[0-9]')).Count
    return ($digits -ge 2)
}

function Test-AuditHiddenFile {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    try {
        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
        $attr = [System.IO.File]::GetAttributes($Path)
        return [bool]($attr -band [System.IO.FileAttributes]::Hidden)
    } catch { return $false }
}

function New-AuditSignatureContext {
    # 测试可注入：FakeClock 返回当前已用秒数；Signer 返回状态字符串（如 Valid / NotSigned）
    param([double]$BudgetSeconds = 4.0, [scriptblock]$Signer = $null, [scriptblock]$FakeClock = $null)
    $sw = $null
    if ($null -eq $FakeClock) { $sw = [System.Diagnostics.Stopwatch]::StartNew() }
    return @{
        Budget = $BudgetSeconds; Cache = @{}; Stopwatch = $sw; FakeClock = $FakeClock
        Signer = $Signer; Checked = 0; Unchecked = 0; Reused = 0
    }
}

function Get-AuditSignatureStatus {
    # 返回 @{ Code = 'Valid'|'Invalid'|'Unchecked'|'Skipped'; Detail = <原始状态字符串> }
    param([string]$Path, [hashtable]$Context)
    if ($null -eq $Context) { $Context = New-AuditSignatureContext }
    if ([string]::IsNullOrWhiteSpace($Path)) { return @{ Code = 'Skipped'; Detail = 'no-path' } }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return @{ Code = 'Skipped'; Detail = 'missing' } }
    if (Test-AuditSystemPath -Path $Path) { return @{ Code = 'Skipped'; Detail = 'system-path' } }
    $key = ([string]$Path).ToLowerInvariant()
    if ($Context.Cache.ContainsKey($key)) {
        $Context.Reused = [int]$Context.Reused + 1
        return $Context.Cache[$key]
    }
    $now = 0.0
    if ($null -ne $Context.FakeClock) { try { $now = [double](& $Context.FakeClock) } catch { $now = 0.0 } }
    elseif ($null -ne $Context.Stopwatch) { $now = [double]$Context.Stopwatch.Elapsed.TotalSeconds }
    if ($now -ge [double]$Context.Budget) {
        $Context.Unchecked = [int]$Context.Unchecked + 1
        return @{ Code = 'Unchecked'; Detail = 'budget' }
    }
    $status = ''
    try {
        if ($null -ne $Context.Signer) {
            $status = [string](& $Context.Signer $Path)
        } else {
            $sig = Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop
            $status = [string]$sig.Status
        }
    } catch {
        $status = 'UnknownError'
    }
    if ([string]::IsNullOrWhiteSpace($status)) { $status = 'UnknownError' }
    $Context.Checked = [int]$Context.Checked + 1
    $res = $null
    if ($status -eq 'Valid') { $res = @{ Code = 'Valid'; Detail = $status } }
    else { $res = @{ Code = 'Invalid'; Detail = $status } }
    $Context.Cache[$key] = $res
    return $res
}

function Get-AuditEntryTags {
    # 单个自启条目 -> 风险标签数组（每项 @{ Id; Detail }）；不修改任何系统状态
    param($Entry, [hashtable]$Context = $null)
    $tags = [System.Collections.Generic.List[object]]::new()
    if ($null -eq $Entry) { return @() }
    if ($null -eq $Context) { $Context = New-AuditSignatureContext }
    $cmd = [string]$Entry.Command
    $exe = [string]$Entry.Executable
    if (-not $exe) { $exe = ConvertTo-AuditExecutable -Command $cmd }
    if ($exe -and (Test-AuditUserWritable -Path $exe)) {
        [void]$tags.Add([pscustomobject]@{ Id = 'UserWritable'; Detail = $exe })
    }
    $flags = @(Get-AuditCommandFlags -Command $cmd)
    if ($flags.Count -gt 0) {
        [void]$tags.Add([pscustomobject]@{ Id = 'SuspiciousCommand'; Detail = ($flags -join ', ') })
    }
    if ([string]$Entry.Source -eq 'Service' -and ([string]$Entry.Account -match '(?i)(SYSTEM|LocalSystem)') -and $exe -and (Test-AuditUserWritable -Path $exe)) {
        [void]$tags.Add([pscustomobject]@{ Id = 'SystemServiceUserDir'; Detail = [string]$Entry.Account })
    }
    if ($exe -and (Test-AuditDoubleExtension -Path $exe)) {
        [void]$tags.Add([pscustomobject]@{ Id = 'DoubleExtension'; Detail = (Split-Path $exe -Leaf) })
    }
    $hidden = $false
    if ($exe -and (Test-AuditHiddenFile -Path $exe)) { $hidden = $true }
    if ($Entry.EntryFile -and (Test-AuditHiddenFile -Path ([string]$Entry.EntryFile))) { $hidden = $true }
    if ($hidden) {
        [void]$tags.Add([pscustomobject]@{ Id = 'Hidden'; Detail = (Split-Path $exe -Leaf) })
    }
    if ($exe -and (Test-AuditRandomName -Path $exe)) {
        [void]$tags.Add([pscustomobject]@{ Id = 'RandomName'; Detail = (Split-Path $exe -Leaf) })
    }
    if ($exe -and (Test-Path -LiteralPath $exe -PathType Leaf) -and -not (Test-AuditSystemPath -Path $exe)) {
        $sig = Get-AuditSignatureStatus -Path $exe -Context $Context
        if ($sig.Code -eq 'Invalid') {
            [void]$tags.Add([pscustomobject]@{ Id = 'BadSignature'; Detail = [string]$sig.Detail })
        } elseif ($sig.Code -eq 'Unchecked') {
            [void]$tags.Add([pscustomobject]@{ Id = 'SignatureUnchecked'; Detail = ('budget {0:N1}s' -f [double]$Context.Budget) })
        }
    }
    return $tags.ToArray()
}

function Get-AuditTagLabel {
    # 标签 ID -> 当前语言文案（i18n 键：AuditTag<Id>）；缺失时返回 ID
    param([string]$Id, [hashtable]$L)
    $key = 'AuditTag' + [string]$Id
    if ($null -ne $L -and $L.ContainsKey($key)) { return [string]$L[$key] }
    return [string]$Id
}

function Get-StartupAuditEntries {
    # 采集本机自启项（只读）
    $entries = [System.Collections.Generic.List[object]]::new()
    # 1) Run / RunOnce（含 HKLM WOW6432Node）
    $runSpecs = @(
        @{ Hive = [Microsoft.Win32.Registry]::CurrentUser; Source = 'HKCU Run'; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Run' },
        @{ Hive = [Microsoft.Win32.Registry]::CurrentUser; Source = 'HKCU RunOnce'; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce' },
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Source = 'HKLM Run'; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Run' },
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Source = 'HKLM RunOnce'; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce' },
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Source = 'HKLM Run (WOW6432)'; Sub = 'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run' },
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Source = 'HKLM RunOnce (WOW6432)'; Sub = 'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce' }
    )
    foreach ($spec in $runSpecs) {
        $key = $null
        try { $key = $spec.Hive.OpenSubKey($spec.Sub) } catch { $key = $null }
        if ($null -eq $key) { continue }
        try {
            foreach ($vn in @($key.GetValueNames())) {
                $val = ''
                try { $val = [string]$key.GetValue($vn) } catch { $val = '' }
                [void]$entries.Add([pscustomobject]@{
                    Source = [string]$spec.Source; Name = [string]$vn; Command = $val
                    Executable = (ConvertTo-AuditExecutable -Command $val); Account = ''; EntryFile = ''
                })
            }
        } finally { $key.Close() }
    }
    # 2) 启动文件夹 .lnk（当前用户 + 公共）
    foreach ($folder in @([Environment]::GetFolderPath('Startup'), [Environment]::GetFolderPath('CommonStartup'))) {
        if ([string]::IsNullOrWhiteSpace($folder)) { continue }
        if (-not (Test-Path -LiteralPath $folder)) { continue }
        foreach ($f in @(Get-ChildItem -LiteralPath $folder -Filter '*.lnk' -File -ErrorAction SilentlyContinue)) {
            $tgt = ''
            try { $tgt = Get-CnShortcutTarget -Path $f.FullName } catch { $tgt = '' }
            [void]$entries.Add([pscustomobject]@{
                Source = 'Startup'; Name = [string]$f.Name; Command = $tgt
                Executable = (ConvertTo-AuditExecutable -Command $tgt); Account = ''; EntryFile = [string]$f.FullName
            })
        }
    }
    # 3) 服务
    try {
        foreach ($svc in @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue)) {
            if ($null -eq $svc) { continue }
            $p = [string]$svc.PathName
            if ([string]::IsNullOrWhiteSpace($p)) { continue }
            [void]$entries.Add([pscustomobject]@{
                Source = 'Service'; Name = [string]$svc.Name; Command = $p
                Executable = (ConvertTo-AuditExecutable -Command $p); Account = [string]$svc.StartName; EntryFile = ''
            })
        }
    } catch { }
    # 4) 计划任务
    try {
        foreach ($task in @(Get-ScheduledTask -ErrorAction SilentlyContinue)) {
            if ($null -eq $task) { continue }
            $taskLabel = ([string]$task.TaskPath + [string]$task.TaskName)
            $acct = ''
            try { $acct = [string]$task.Principal.UserId } catch { $acct = '' }
            foreach ($act in @($task.Actions)) {
                if ($null -eq $act) { continue }
                $exeAct = ''
                try { $exeAct = [string]$act.Execute } catch { $exeAct = '' }
                if ([string]::IsNullOrWhiteSpace($exeAct)) { continue }
                $argText = ''
                try { $argText = [string]$act.Arguments } catch { $argText = '' }
                $cmd = ($exeAct + ' ' + $argText).Trim()
                [void]$entries.Add([pscustomobject]@{
                    Source = 'Task'; Name = $taskLabel; Command = $cmd
                    Executable = (ConvertTo-AuditExecutable -Command $cmd); Account = $acct; EntryFile = ''
                })
            }
        }
    } catch { }
    return $entries.ToArray()
}

function Invoke-StartupAudit {
    # 执行只读审计；-Entries 可传入自定义条目（测试用，跳过系统采集）
    param([double]$BudgetSeconds = 4.0, [object[]]$Entries = $null, [scriptblock]$Signer = $null)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $list = @()
    if ($null -ne $Entries) { $list = @($Entries) } else { $list = @(Get-StartupAuditEntries) }
    $ctx = New-AuditSignatureContext -BudgetSeconds $BudgetSeconds -Signer $Signer
    $results = [System.Collections.Generic.List[object]]::new()
    $tagged = 0
    foreach ($e in $list) {
        if ($null -eq $e) { continue }
        $tags = @(Get-AuditEntryTags -Entry $e -Context $ctx)
        if ($tags.Count -gt 0) {
            $tagged++
            [void]$results.Add([pscustomobject]@{
                Source = [string]$e.Source; Name = [string]$e.Name; Command = [string]$e.Command
                Executable = [string]$e.Executable; Tags = $tags
            })
        }
    }
    $sw.Stop()
    return [pscustomobject]@{
        Total = $list.Count
        Tagged = $tagged
        Results = $results.ToArray()
        Elapsed = [math]::Round($sw.Elapsed.TotalSeconds, 2)
        SignatureChecked = [int]$ctx.Checked
        SignatureUnchecked = [int]$ctx.Unchecked
        SignatureReused = [int]$ctx.Reused
    }
}

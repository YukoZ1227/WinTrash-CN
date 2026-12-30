# ════════════════════════ [M11] 受限并行扫描 ════════════════════════
# 22 模块按 Serial 标记分两组：纯文件/注册表类 2-4 路并发 runspace，
# WMI / 服务类串行；-NoParallel 可整体回退串行。
# 每个 runspace dot-source 合并脚本后拥有自己的 $script:findings，主线程合并。

$script:WtParallelWorkerScript = @'
param($ScriptPath, $Queue, $OtherUserProfiles, $QuietMode)
$oldTest = $env:WINTRASH_TEST
$env:WINTRASH_TEST = '1'
try {
    . $ScriptPath
    $script:otherUserProfiles = if ($OtherUserProfiles) { $OtherUserProfiles } else { @() }
    if ($QuietMode) {
        $stub = { param([Parameter(Position = 0, ValueFromRemainingArguments = $true)][object[]]$Object) }
        Set-Item -Path 'Function:script:Write-Host' -Value $stub -ErrorAction SilentlyContinue
    }
    $mods = @{}
    foreach ($m in @($scanModules)) { $mods[[string]$m.Name] = $m }
    $done = [System.Collections.Generic.List[object]]::new()
    $name = $null
    while ($Queue.TryDequeue([ref]$name)) {
        if (-not $mods.ContainsKey($name)) { continue }
        $m = $mods[$name]
        $before = $script:findings.Count
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $err = ''
        try { & $m.Fn } catch { $err = [string]$_.Exception.Message }
        $sw.Stop()
        [void]$done.Add(@{ Name = $name; Found = ($script:findings.Count - $before); Seconds = [double]$sw.Elapsed.TotalSeconds; Error = $err })
    }
    return @{ Findings = @($script:findings | ForEach-Object { $_ }); Done = @($done.ToArray()) }
} finally {
    if ($null -eq $oldTest) { [Environment]::SetEnvironmentVariable('WINTRASH_TEST', $null) } else { $env:WINTRASH_TEST = $oldTest }
}
'@

function Get-WtScanModuleGroups {
    param([object[]]$Modules = $null)
    if ($null -eq $Modules) { $Modules = @($scanModules) }
    $par = [System.Collections.Generic.List[object]]::new()
    $ser = [System.Collections.Generic.List[object]]::new()
    foreach ($m in @($Modules)) {
        if ($null -eq $m) { continue }
        if ([bool]$m.Serial) { [void]$ser.Add($m) } else { [void]$par.Add($m) }
    }
    return @{ Parallel = $par.ToArray(); Serial = $ser.ToArray() }
}

function Get-WtParallelWorkerCount {
    param([int]$ParallelModules = 0, [int]$MaxWorkers = 0, [bool]$NoParallel = $false)
    if ($NoParallel -or $MaxWorkers -eq 1 -or $ParallelModules -lt 2) { return 1 }
    $cpu = 2
    try { $cpu = [int][Environment]::ProcessorCount } catch {}
    $n = [Math]::Min(4, [Math]::Max(2, $cpu))
    if ($MaxWorkers -gt 1) { $n = [Math]::Min($n, $MaxWorkers) }
    if ($n -gt $ParallelModules) { $n = $ParallelModules }
    return $n
}

function Write-WtScanModuleLine {
    param([string]$IndexText, [string]$Name, [int]$Found, [double]$Seconds, [hashtable]$L)
    $countColor = if ($Found -gt 0) { [ConsoleColor]::Yellow } else { [ConsoleColor]::DarkGray }
    $redirected = $false
    try { $redirected = [Console]::IsOutputRedirected } catch {}
    if ($redirected) {
        Write-Host ("√ {0} {1,-12} {2,3} {3}  ({4:N1}s)" -f $IndexText, $Name, $Found, $L.Found, $Seconds)
    } else {
        $w = 120
        try { $w = [Console]::WindowWidth - 1 } catch {}
        Write-Host ("`r" + (' ' * $w) + "`r") -NoNewline
        Write-C '√ ' -Color Green -NoNewline
        Write-C ("{0} {1,-12} " -f $IndexText, $Name) -Color Gray -NoNewline
        Write-C ("{0,3} {1}" -f $Found, $L.Found) -Color $countColor -NoNewline
        Write-C ("  ({0:N1}s)" -f $Seconds) -Color DarkGray
    }
}

function Invoke-SerialScanModule {
    param([object]$Mod, [int]$Index, [int]$Total, [hashtable]$L)
    $before = $script:findings.Count
    $spinnerHandle = Start-ScanSpinner -Text ("[{0,2}/{1}] {2}..." -f $Index, $Total, $Mod.Name)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try { & $Mod.Fn } catch { $script:ScanErrors.Add(([string]$Mod.Name + ': ' + $_.Exception.Message)) }
    finally { $sw.Stop(); Stop-ScanSpinner -Handle $spinnerHandle }
    Write-WtScanModuleLine -IndexText ("[{0,2}/{1}]" -f $Index, $Total) -Name ([string]$Mod.Name) `
        -Found ($script:findings.Count - $before) -Seconds $sw.Elapsed.TotalSeconds -L $L
}

function Invoke-ParallelScanBatch {
    param([object[]]$Modules, [hashtable]$L, [int]$Workers, [string]$ScriptPath)
    $queue = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()
    foreach ($m in $Modules) { $queue.Enqueue([string]$m.Name) }
    $pool = $null
    $jobs = [System.Collections.Generic.List[object]]::new()
    $spinner = Start-ScanSpinner -Text ("[并行 {0} 路] {1} 个模块..." -f $Workers, $Modules.Count)
    try {
        $iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault2()
        $pool = [runspacefactory]::CreateRunspacePool(1, $Workers, $iss, $Host)
        $pool.Open()
        for ($i = 0; $i -lt $Workers; $i++) {
            $ps = [powershell]::Create()
            $ps.RunspacePool = $pool
            [void]$ps.AddScript($script:WtParallelWorkerScript)
            [void]$ps.AddArgument($ScriptPath)
            [void]$ps.AddArgument($queue)
            [void]$ps.AddArgument(@($script:otherUserProfiles))
            [void]$ps.AddArgument([bool]$script:QuietMode)
            $jobs.Add(@{ Ps = $ps; Handle = $ps.BeginInvoke() })
        }
        $mi = 0
        foreach ($j in $jobs) {
            try {
                $res = $j.Ps.EndInvoke($j.Handle)
                if ($null -ne $res) {
                    foreach ($f in @($res.Findings | Where-Object { $null -ne $_ })) { $script:findings.Add($f) }
                    foreach ($d in @($res.Done | Where-Object { $null -ne $_ })) {
                        $mi++
                        if (-not [string]::IsNullOrWhiteSpace([string]$d.Error)) {
                            $script:ScanErrors.Add(([string]$d.Name + ': ' + [string]$d.Error))
                        }
                        Write-WtScanModuleLine -IndexText ("[并行 {0,2}/{1}]" -f $mi, $Modules.Count) `
                            -Name ([string]$d.Name) -Found ([int]$d.Found) -Seconds ([double]$d.Seconds) -L $L
                    }
                }
            } catch {
                $script:ScanErrors.Add('parallel worker: ' + $_.Exception.Message)
            } finally {
                try { $j.Ps.Dispose() } catch {}
            }
        }
    } catch {
        $script:ScanErrors.Add('parallel pool: ' + $_.Exception.Message)
    } finally {
        Stop-ScanSpinner -Handle $spinner
        if ($null -ne $pool) { try { $pool.Close() } catch {}; try { $pool.Dispose() } catch {} }
    }
    # 队列仍有剩余（并行池异常降级）-> 串行补跑，保证 22 模块一个不漏
    $left = $null
    while ($queue.TryDequeue([ref]$left)) {
        foreach ($m in $Modules) {
            if ([string]$m.Name -ne [string]$left) { continue }
            Invoke-SerialScanModule -Mod $m -Index ($Modules.Count + 1) -Total $Modules.Count -L $L
            break
        }
    }
}

function Invoke-AllScans {
    param([hashtable]$L, [int]$MaxWorkers = 0)
    $script:findings.Clear()
    $script:appFingerprint = $null
    $script:ScanErrors.Clear()
    Write-Host ''
    $totalSw = [System.Diagnostics.Stopwatch]::StartNew()
    $groups = Get-WtScanModuleGroups
    $workers = Get-WtParallelWorkerCount -ParallelModules $groups.Parallel.Count `
        -MaxWorkers $MaxWorkers -NoParallel $script:NoParallel
    $scriptPath = $PSCommandPath
    if ([string]::IsNullOrWhiteSpace($scriptPath)) { $scriptPath = Join-Path $PSScriptRoot 'WinTrash.ps1' }
    $parallelOk = $false
    if ($workers -gt 1 -and (Test-Path -LiteralPath $scriptPath)) {
        try {
            Invoke-ParallelScanBatch -Modules $groups.Parallel -L $L -Workers $workers -ScriptPath $scriptPath
            $parallelOk = $true
        } catch {
            $script:ScanErrors.Add('parallel init: ' + $_.Exception.Message)
            $script:findings.Clear()
        }
    }
    if (-not $parallelOk) {
        foreach ($mod in $groups.Parallel) {
            Invoke-SerialScanModule -Mod $mod -Index 1 -Total $scanModules.Count -L $L
        }
    }
    $mi = $groups.Parallel.Count
    foreach ($mod in $groups.Serial) {
        $mi++
        Invoke-SerialScanModule -Mod $mod -Index $mi -Total $scanModules.Count -L $L
    }
    $totalSw.Stop()
}

function Show-ScanSummary {
    param([hashtable]$L)
    Write-Host ''
    Write-Host ('═' * 60) -ForegroundColor Cyan
    Write-Host ("  {0}: {1}" -f $L.Scanning, $script:findings.Count) -ForegroundColor Cyan
    Write-Host ('═' * 60) -ForegroundColor Cyan
    foreach ($g in ($script:findings | Group-Object Category | Sort-Object Count -Descending)) {
        $high = @($g.Group | Where-Object Severity -eq 'High').Count
        $med  = @($g.Group | Where-Object Severity -eq 'Medium').Count
        $info = @($g.Group | Where-Object Severity -eq 'Info').Count
        $size = ($g.Group | Measure-Object SizeMB -Sum).Sum
        $sizeText = if ($size -gt 0) { " | {0:N0} MB" -f $size } else { '' }
        Write-Host ("  {0,-12} {1,3}  (High: {2}, Medium: {3}, Info: {4}){5}" -f $g.Name, $g.Count, $high, $med, $info, $sizeText)
    }
}

function Export-HtmlReport {
    param([string]$Path)
    $enc = { param($s) [System.Net.WebUtility]::HtmlEncode([string]$s) }
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine('<!DOCTYPE html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="color-scheme" content="light dark"><title>WinTrash 报告 Report</title><style>')
    [void]$sb.AppendLine('body{font-family:Segoe UI,Arial,sans-serif;margin:24px;background:#f6f8fa;color:#1f2328}h1{font-size:22px}h2{font-size:17px;margin-top:26px}.sub{color:#57606a;margin-bottom:16px}')
    [void]$sb.AppendLine('table{border-collapse:collapse;width:100%;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,.08);margin-bottom:14px}')
    [void]$sb.AppendLine('th,td{border:1px solid #d0d7de;padding:6px 10px;text-align:left;font-size:13px;vertical-align:top}th{background:#eaeef2}td.mono{font-family:Consolas,monospace;word-break:break-all}')
    [void]$sb.AppendLine('.sev-High{background:#ffebe9}.sev-Medium{background:#fff8c5}.sev-Info{background:#f6f8fa}')
    [void]$sb.AppendLine('.badge{display:inline-block;padding:1px 8px;border-radius:10px;font-size:12px;font-weight:600}.b-High{background:#cf222e;color:#fff}.b-Medium{background:#bf8700;color:#fff}.b-Info{background:#6e7781;color:#fff}')
    [void]$sb.AppendLine('.chart{display:flex;gap:28px;align-items:center;flex-wrap:wrap;background:#fff;border:1px solid #d0d7de;border-radius:8px;padding:16px;margin-bottom:16px}')
    [void]$sb.AppendLine('.pie{width:180px;height:180px;border-radius:50%;box-shadow:0 1px 3px rgba(0,0,0,.12);flex:none}')
    [void]$sb.AppendLine('.legend{list-style:none;margin:0;padding:0;font-size:13px;line-height:1.9;flex:1;min-width:240px}')
    [void]$sb.AppendLine('.dot{display:inline-block;width:11px;height:11px;border-radius:3px;margin-right:8px}')
    [void]$sb.AppendLine('.meta{color:#57606a;font-size:12px}')
    [void]$sb.AppendLine('details{border:1px solid #d0d7de;border-radius:8px;margin-bottom:14px;background:#fff;padding:6px 14px}')
    [void]$sb.AppendLine('summary{cursor:pointer;font-weight:600;padding:6px 0;font-size:14px}details table{margin-top:10px}')
    [void]$sb.AppendLine('@media (prefers-color-scheme: dark){body{background:#0d1117;color:#e6edf3}.sub,.meta{color:#8b949e}')
    [void]$sb.AppendLine('table,details,.chart{background:#161b22}th{background:#21262d}th,td,details,.chart{border-color:#30363d}')
    [void]$sb.AppendLine('.sev-High{background:#3d1518}.sev-Medium{background:#3a2d00}.sev-Info{background:#161b22}}')
    [void]$sb.AppendLine('</style></head><body><h1>🧹 WinTrash 扫描报告 Scan Report</h1>')
    $mode = if (Test-IsAdmin) { '管理员 Admin' } else { '普通用户 User' }
    [void]$sb.AppendLine(('<div class="sub">主机 Host {0} | 时间 Time {1} | 发现 Findings: {2} | 权限 {3}</div>' -f (& $enc $env:COMPUTERNAME), (Get-Date -Format 'yyyy-MM-dd HH:mm'), $script:findings.Count, $mode))
    # ---- 分类统计与配色 ----
    $groups = @($script:findings | Group-Object Category | Sort-Object Count -Descending)
    $total = $script:findings.Count
    $sevOrder = @{ High = 0; Medium = 1; Info = 2 }
    $palette = @('#1f77b4', '#ff7f0e', '#2ca02c', '#d62728', '#9467bd', '#8c564b', '#e377c2', '#7f7f7f', '#bcbd22', '#17becf', '#aec7e8', '#ffbb78')
    # ---- 分类占比饼图（纯 CSS conic-gradient，离线可用，无外部资源）----
    $acc = 0.0
    $stops = @()
    for ($ci = 0; $ci -lt $groups.Count; $ci++) {
        $pct = if ($total -gt 0) { ($groups[$ci].Count / $total) * 100 } else { 0 }
        $stops += ('{0} {1:N2}% {2:N2}%' -f $palette[$ci % $palette.Count], $acc, ($acc + $pct))
        $acc += $pct
    }
    $grad = if ($stops.Count -gt 0) { 'conic-gradient(' + ($stops -join ', ') + ')' } else { '#d0d7de' }
    [void]$sb.AppendLine('<div class="chart"><div class="pie" style="background:' + $grad + '"></div><ul class="legend">')
    for ($ci = 0; $ci -lt $groups.Count; $ci++) {
        $pct = if ($total -gt 0) { [math]::Round(($groups[$ci].Count / $total) * 100, 1) } else { 0 }
        $sizeMB = (($groups[$ci].Group | Measure-Object SizeMB -Sum).Sum)
        [void]$sb.AppendLine(('<li><span class="dot" style="background:{0}"></span>{1} — {2} 项 ({3}%) | {4:N0} MB</li>' -f $palette[$ci % $palette.Count], (& $enc $groups[$ci].Name), $groups[$ci].Count, $pct, $sizeMB))
    }
    if ($groups.Count -eq 0) { [void]$sb.AppendLine('<li>没有发现任何残留 / no findings</li>') }
    [void]$sb.AppendLine('</ul><div class="meta">按类别统计 / by category</div></div>')
    # ---- 汇总表 ----
    [void]$sb.AppendLine('<table><tr><th>类别 Category</th><th>数量 Count</th><th>高危 High</th><th>中危 Medium</th><th>提示 Info</th><th>MB</th></tr>')
    foreach ($g in $groups) {
        [void]$sb.AppendLine(('<tr><td>{0}</td><td>{1}</td><td>{2}</td><td>{3}</td><td>{4}</td><td>{5:N0}</td></tr>' -f (& $enc $g.Name), $g.Count,
            @($g.Group | Where-Object Severity -eq 'High').Count, @($g.Group | Where-Object Severity -eq 'Medium').Count,
            @($g.Group | Where-Object Severity -eq 'Info').Count, (($g.Group | Measure-Object SizeMB -Sum).Sum)))
    }
    [void]$sb.AppendLine('</table>')
    # ---- 明细：按类别折叠，首个分类默认展开 ----
    [void]$sb.AppendLine('<h2>分类明细 Details</h2>')
    $firstGroup = $true
    foreach ($g in $groups) {
        $openAttr = if ($firstGroup) { ' open' } else { '' }
        $firstGroup = $false
        $hi = @($g.Group | Where-Object Severity -eq 'High').Count
        $me = @($g.Group | Where-Object Severity -eq 'Medium').Count
        $inf = @($g.Group | Where-Object Severity -eq 'Info').Count
        $mb = (($g.Group | Measure-Object SizeMB -Sum).Sum)
        [void]$sb.AppendLine(('<details{0}><summary>{1} — {2} 项 (High {3} / Medium {4} / Info {5}) | {6:N0} MB</summary>' -f $openAttr, (& $enc $g.Name), $g.Count, $hi, $me, $inf, $mb))
        [void]$sb.AppendLine('<table><tr><th>级别 Sev</th><th>名称 Name</th><th>目标 Target</th><th>详情 Detail</th><th>溯源 Trace [B2]</th></tr>')
        foreach ($f in ($g.Group | Sort-Object @{E={$sevOrder[$_.Severity]}}, Name)) {
            $sev = $f.Severity
            $sevLabel = @{ High = '高危 High'; Medium = '中危 Medium'; Info = '提示 Info' }[$sev]
            [void]$sb.AppendLine(('<tr class="sev-{0}"><td><span class="badge b-{0}">{1}</span></td><td>{2}</td><td class="mono">{3}</td><td>{4}</td><td class="sub">{5}</td></tr>' -f $sev, $sevLabel, (& $enc $f.Name), (& $enc $f.Target), (& $enc $f.Detail), (& $enc ([string]$f.Source))))
        }
        [void]$sb.AppendLine('</table></details>')
    }
    [void]$sb.AppendLine('<div class="sub">WinTrash Toolkit - MIT License | WinTrash-CN</div></body></html>')
    [System.IO.File]::WriteAllText($Path, $sb.ToString(), [System.Text.UTF8Encoding]::new($true))
}

function Invoke-FlowScan {
    param([hashtable]$L)
    # [WinTrash-CN] 非管理员时先说明：部分位置会跳过/无法访问，报错属正常
    if (-not (Test-IsAdmin) -and $L.ScanNonAdminHint) {
        Write-Host ''
        Write-C ('  ' + $L.ScanNonAdminHint) -Color Yellow
    }
    if ($script:ScanOtherUsers) { Request-MultiUserScan -L $L -Auto } else { Request-MultiUserScan -L $L }
    Invoke-AllScans -L $L
    Show-ScanSummary -L $L
    Save-ScanHistoryAndDiff -L $L
    $html = Join-Path (Get-WtDataDir) ("wintrash-report_{0}.html" -f (Get-Date -Format 'yyyyMMdd_HHmm'))
    Export-HtmlReport -Path $html
    Write-Host ''
    Write-Host ($L.ReportSaved -f $html) -ForegroundColor Green
    if ($script:Language -ne 'vi') { Write-Host $L.NoteVi -ForegroundColor DarkGray }
    # [WinTrash-CN] 扫描结束再提醒一次（此时用户已看到实际有多少项被跳过）
    if (-not (Test-IsAdmin)) {
        Write-Host ''
        Write-C ('  ' + $L.ScanNonAdminHint) -Color Yellow
    }
    # [E6] 非 -Quiet 的 -Action scan 同样支持 -FailOn / -Threshold 退出码
    $script:ScanExitCode = Get-QuietFailCode -Findings @($script:findings) -FailOn $script:FailOn `
        -Threshold $script:Threshold -ScanErrorCount $script:ScanErrors.Count
}

function Invoke-FlowClean {
    param([hashtable]$L, [switch]$DevOnly)
    if ($DevOnly) {
        $script:findings.Clear()
        $spinnerHandle = Start-ScanSpinner -Text 'DevTrash...'
        try { Invoke-ScanDevTrash } finally { Stop-ScanSpinner -Handle $spinnerHandle }
    } else {
        if (-not (Test-IsAdmin) -and $L.ScanNonAdminHint) {
            Write-Host ''
            Write-C ('  ' + $L.ScanNonAdminHint) -Color Yellow
        }
        Request-MultiUserScan -L $L
        Invoke-AllScans -L $L
        Show-ScanSummary -L $L
    }
    # Áp danh sách bỏ qua (wintrash.ignore.json)
    $ignoreIds = @(Get-IgnoreList)
    $allRemovable = @($script:findings | Where-Object { $_.RemoveKind -ne 'None' })
    $removable = @($allRemovable | Where-Object { $ignoreIds -notcontains (Get-FindingId $_) })
    $hiddenCount = $allRemovable.Count - $removable.Count
    if ($hiddenCount -gt 0) {
        Write-Host ''
        Write-C ($L.IgnoredHidden -f $hiddenCount) -Color DarkGray
        Write-Host ''
    }
    if ($removable.Count -eq 0) {
        Write-Host ''
        Write-Host $L.NothingFound -ForegroundColor Green
        return
    }
    $labels = foreach ($f in $removable) {
        $sizeText = if ($f.SizeMB -gt 0) { " ({0:N0} MB)" -f $f.SizeMB } else { '' }
        "[{0}] {1}{2} → {3}" -f $f.Category, $f.Name, $sizeText, $f.Target
    }
    $sevs = foreach ($f in $removable) { $f.Severity }
    $selectedIdx = Show-CheckboxMenu -Labels @($labels) -Severities @($sevs) -Title $L.PickerTitle -Help $L.PickerHelp -AllowIgnore
    # Ghi các mục user bấm I vào ignore list (kể cả khi Esc)
    if ($script:pickerIgnored.Count -gt 0) {
        $newIgnoreIds = @($script:pickerIgnored | ForEach-Object { Get-FindingId $removable[$_] })
        Add-ToIgnoreList -Ids $newIgnoreIds
        Write-C ($L.IgnoredHidden -f $newIgnoreIds.Count) -Color DarkGray
        Write-Host ''
    }
    if ($null -eq $selectedIdx) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
    if ($selectedIdx.Count -eq 0) { Write-Host $L.NothingSel -ForegroundColor Yellow; return }

    $selected = @($selectedIdx | ForEach-Object { $removable[$_] })
    Show-ImpactPreview -Selected $selected -L $L   # [B4] 清理前影响面预览
    $answer = Read-Host ($L.ConfirmDel -f $selected.Count)
    if ($answer -notmatch '^[yY]') { Write-Host $L.NothingSel -ForegroundColor Yellow; return }

    # Chưa phải admin mà có mục cần admin -> đề nghị mở cửa sổ Administrator
    # (tránh cảnh cả trăm dòng lỗi "Access is denied" như trước)
    if (-not (Test-IsAdmin)) {
        $adminNeeded = @($selected | Where-Object { Test-FindingNeedsAdmin -Finding $_ })
        if ($adminNeeded.Count -gt 0 -and (Test-Interactive)) {
            $elevAnswer = Read-Host ($L.ElevateAsk -f $adminNeeded.Count, $selected.Count)
            if ($elevAnswer -match '^[yY]') {
                # Lưu danh sách ID đã chọn -> cửa sổ admin quét lại và dọn đúng các mục này
                $pendingDir = Join-Path (Get-WtDataDir) 'WinTrashBackups'
                if (-not (Test-Path -LiteralPath $pendingDir)) { New-Item -ItemType Directory -Path $pendingDir -Force | Out-Null }
                $ids = @($selected | ForEach-Object { Get-FindingId $_ })
                ConvertTo-Json $ids | Set-Content -LiteralPath (Join-Path $pendingDir 'pending-clean.json') -Encoding UTF8
                $argStr = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Language {1} -Action clean-resume -DataDir "{2}"' -f $PSCommandPath, $script:Language, (Get-WtDataDir)
                Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argStr
                Write-Host $L.ElevateLaunched -ForegroundColor Green
                return
            }
            # Chọn n: chỉ dọn phần làm được ở quyền thường
            $selected = @($selected | Where-Object { -not (Test-FindingNeedsAdmin -Finding $_) })
            Write-Host ($L.SkippedAdmin -f $adminNeeded.Count) -ForegroundColor Yellow
            if ($selected.Count -eq 0) { return }
        }
    }
    Remove-SelectedFindings -Selected $selected -L $L -RestorePoint:$script:RestorePoint
}

function Invoke-FlowCleanResume {
    # Chạy trong cửa sổ Administrator: đọc danh sách ID đã chọn, quét lại, dọn đúng các mục đó
    param([hashtable]$L)
    $pendingFile = Join-Path (Get-WtDataDir) 'WinTrashBackups\pending-clean.json'
    if (-not (Test-Path -LiteralPath $pendingFile)) { Write-Host $L.ResumeNothing -ForegroundColor Yellow; return }
    $ids = @(Get-Content -LiteralPath $pendingFile -Raw | ConvertFrom-Json | ForEach-Object { $_ })
    Remove-Item -LiteralPath $pendingFile -Force -ErrorAction SilentlyContinue
    Request-MultiUserScan -L $L -Auto   # bao phủ cả mục của user khác trong danh sách đã chọn
    Invoke-AllScans -L $L
    if (@($ids | Where-Object { $_ -like 'DevTrash|*' }).Count -gt 0) {
        $spinnerHandle = Start-ScanSpinner -Text 'DevTrash...'
        try { Invoke-ScanDevTrash } finally { Stop-ScanSpinner -Handle $spinnerHandle }
    }
    $selected = @($script:findings | Where-Object { $_.RemoveKind -ne 'None' -and $ids -contains (Get-FindingId $_) })
    if ($selected.Count -eq 0) { Write-Host $L.ResumeNothing -ForegroundColor Yellow; return }
    Remove-SelectedFindings -Selected $selected -L $L -RestorePoint:$script:RestorePoint
}

function Invoke-FlowHealth {
    param([hashtable]$L)
    # [C2] 一键体检：基础清理 -> 深度清理 -> 安全审计（CLI 等价入口，GUI 为主）
    # [M9] 末尾追加 0-100 评分卡 / 扣分明细 / 最近 12 次趋势 / 清理战报
    $finishReport = {
        Show-StartupAuditReport -L $L
        Show-HealthScoreReport -L $L
    }
    if ($script:ScanOtherUsers) { Request-MultiUserScan -L $L -Auto } else { Request-MultiUserScan -L $L }
    Invoke-AllScans -L $L
    $report = @(Get-HealthReport -Items @($script:findings))
    Write-Host ''
    Write-Host $L.HealthTitle -ForegroundColor Cyan
    $total = 0
    foreach ($rep in $report) {
        $total = $total + [int]$rep.Count
        $risk = Get-HealthRiskLabel -Risk ([string]$rep.Risk) -L $L
        Write-Host ('  ' + (Get-HealthStepTitle -Step $rep -L $L) + '  [' + $risk + ']') -ForegroundColor Cyan
        $desc = Get-HealthStepDesc -Step $rep -L $L
        if ($desc) { Write-Host ('    ' + $desc) -ForegroundColor DarkGray }
        Write-Host (('    ' + [string]$L.HealthStepSummary) -f ([int]$rep.Count), ([double]$rep.SizeMB), ([int]$rep.Removable))
        foreach ($it in @($rep.Items)) {
            Write-Host ('      - [' + [string]$it.Category + '] ' + [string]$it.Name + ' -> ' + [string]$it.Target)
        }
    }
    Write-Host ''
    if ($total -eq 0) { Write-Host $L.HealthNothing -ForegroundColor Green; Write-Host ''; & $finishReport; return }
    if (-not (Test-Interactive)) { Write-Host ($L.HealthDone -f $total) -ForegroundColor Green; Write-Host ''; & $finishReport; return }
    foreach ($rep in $report) {
        if (-not [bool]$rep.Cleanable) { continue }
        $targets = @(@($rep.Items) | Where-Object { [string]$_.RemoveKind -ne 'None' })
        if ($targets.Count -eq 0) { continue }
        $ans = Read-Host (([string]$L.HealthCleanStep) -f $targets.Count)
        if ($ans -notmatch '^[yY]') { continue }
        Remove-SelectedFindings -Selected $targets -L $L -RestorePoint:$script:RestorePoint
    }
    Write-Host ($L.HealthDone -f $total) -ForegroundColor Green
    Write-Host ''
    & $finishReport
}

# ──────────────────────────── [M10] 定向厂商清理（只读报告） ────────────────────────────
function Invoke-FlowVendor {
    param([hashtable]$L, [string]$Name)
    # 只跑 CnVendor 中匹配厂商的规则：只读报告，不清理、不写 HTML / 扫描历史
    $cfg = Get-CnVendorRulesConfig
    $all = @($cfg.Vendors | Where-Object { $null -ne $_ -and $_.disabled -ne $true })
    $labels = @($all | ForEach-Object {
        $d = if ($_.display) { [string]$_.display } else { [string]$_.vendor }
        ('{0} ({1})' -f $d, [string]$_.vendor)
    })
    $kw = ''
    if ($Name) { $kw = ([string]$Name).Trim() }
    if (-not $kw) {
        Write-Host ''
        Write-Host ([string]$L.VendorCliUsage) -ForegroundColor Yellow
        Write-Host (([string]$L.VendorCliAvailable) -f $all.Count, ($labels -join ', ')) -ForegroundColor DarkGray
        return
    }
    $kwLower = $kw.ToLowerInvariant()
    $matched = [System.Collections.Generic.List[object]]::new()
    foreach ($v in $all) {
        $hay = [System.Collections.Generic.List[string]]::new()
        [void]$hay.Add([string]$v.vendor)
        [void]$hay.Add([string]$v.display)
        foreach ($p in @($v.presence.namePatterns)) { if ($p) { [void]$hay.Add([string]$p) } }
        foreach ($p in @($v.presence.folders)) { if ($p) { [void]$hay.Add([string]$p) } }
        foreach ($r in @($v.rules)) {
            if ($null -eq $r) { continue }
            if ($r.path) { [void]$hay.Add([string]$r.path) }
            if ($r.name) { [void]$hay.Add([string]$r.name) }
        }
        $hit = $false
        foreach ($h in $hay) {
            if (([string]$h).ToLowerInvariant().Contains($kwLower)) { $hit = $true; break }
        }
        if (-not $hit) {
            foreach ($p in @($v.presence.namePatterns)) {
                if (-not $p) { continue }
                try { if ($kw -match [string]$p) { $hit = $true; break } } catch { }
            }
        }
        if ($hit) { [void]$matched.Add($v) }
    }
    if ($matched.Count -eq 0) {
        Write-Host ''
        Write-Host (([string]$L.VendorCliNoMatch) -f $kw, $all.Count, ($labels -join ', ')) -ForegroundColor Yellow
        return
    }
    Write-Host ''
    Write-Host (([string]$L.VendorCliTitle) -f $kw) -ForegroundColor Cyan
    $totalHits = 0
    foreach ($v in $matched) {
        $label = if ($v.display) { [string]$v.display } else { [string]$v.vendor }
        Write-Host ('  [' + [string]$v.vendor + '] ' + $label) -ForegroundColor White
        $present = Test-CnVendorPresent -Vendor $v
        if ($present) {
            Write-Host ([string]$L.VendorCliPresent) -ForegroundColor Yellow
            continue
        }
        Write-Host ([string]$L.VendorCliAbsent) -ForegroundColor DarkGray
        $res = Invoke-CnVendorRuleTest -Vendor $v -Label $label
        $hits = @($res.Hits)
        $totalHits += $hits.Count
        if ($hits.Count -eq 0) { Write-Host ([string]$L.VendorCliNoHits) -ForegroundColor DarkGray; continue }
        Write-Host (([string]$L.VendorCliHitCount) -f $hits.Count) -ForegroundColor Green
        foreach ($h in $hits) {
            $size = if ([double]$h.SizeMB -gt 0) { ('  {0:N0} MB' -f [double]$h.SizeMB) } else { '' }
            Write-Host (([string]$L.VendorCliHitLine) -f [string]$h.Type, [string]$h.Name, [string]$h.Target, [string]$h.Severity, $size) -ForegroundColor Gray
        }
    }
    Write-Host ''
    Write-Host (([string]$L.VendorCliDone) -f $matched.Count, $totalHits) -ForegroundColor Cyan
}

# ──────────────────────────── [M2] 启动项安全审计（只读） ────────────────────────────
function Show-StartupAuditReport {
    param([hashtable]$L, $Result = $null)
    if ($null -eq $Result) { $Result = Invoke-StartupAudit -BudgetSeconds 4.0 }
    Write-Host ([string]$L.AuditCliTitle) -ForegroundColor Cyan
    Write-Host (([string]$L.AuditCliSummary) -f [int]$Result.Total, [int]$Result.Tagged, [double]$Result.Elapsed) -ForegroundColor Cyan
    if ([int]$Result.Total -eq 0) { Write-Host ([string]$L.AuditCliEmpty) -ForegroundColor Yellow; return }
    if ([int]$Result.Tagged -eq 0) {
        Write-Host ([string]$L.AuditCliNone) -ForegroundColor Green
    } else {
        foreach ($e in @($Result.Results)) {
            $lbl = @()
            foreach ($tg in @($e.Tags)) { $lbl += (Get-AuditTagLabel -Id ([string]$tg.Id) -L $L) }
            Write-Host ('  [' + ($lbl -join ' / ') + '] ' + [string]$e.Source + ' · ' + [string]$e.Name) -ForegroundColor Yellow
            if ([string]$e.Command) { Write-Host ('      ' + [string]$e.Command) -ForegroundColor DarkGray }
            foreach ($tg in @($e.Tags)) {
                if ([string]$tg.Detail) { Write-Host ('      - ' + (Get-AuditTagLabel -Id ([string]$tg.Id) -L $L) + ': ' + [string]$tg.Detail) -ForegroundColor DarkGray }
            }
        }
    }
    Write-Host ''
    Write-Host ([string]$L.AuditCliDisclaimer) -ForegroundColor DarkGray
    Write-Host ([string]$L.AuditCliHint) -ForegroundColor DarkGray
}

function Invoke-FlowAudit {
    param([hashtable]$L)
    # [M2] 启动项安全审计（只读；不写 findings、不提供清理交互）
    Write-Host ''
    Show-StartupAuditReport -L $L
}

function Invoke-FlowSnapshot {
    param([hashtable]$L)
    # [C4] 快照对比与回滚中心（CLI 等价入口，GUI 为主）
    $snapRoot = Join-Path (Get-WtDataDir) 'WinTrashSnapshots'
    $snaps = @(Get-SnapshotList -Root $snapRoot)
    Write-Host ''
    Write-Host $L.SnapshotTitle -ForegroundColor Cyan
    Write-Host ('  ' + [string]$L.SnapshotIntro) -ForegroundColor DarkGray
    if ($snaps.Count -eq 0) {
        Write-Host $L.SnapshotEmpty -ForegroundColor Yellow
    } else {
        Write-Host ('  ' + [string]$L.SnapshotDiffTitle) -ForegroundColor Cyan
        if ($snaps.Count -lt 2) {
            Write-Host ('    ' + [string]$L.SnapshotNoDiff) -ForegroundColor DarkGray
        } else {
            $oldSnap = Get-SnapshotDetail -Path $snaps[1].Path
            $newSnap = Get-SnapshotDetail -Path $snaps[0].Path
            if ($null -ne $oldSnap -and $null -ne $newSnap) {
                $cmp = Compare-SnapshotState -Old $oldSnap -New $newSnap
                Write-Host ('    ' + (([string]$L.SnapshotAdded) -f @($cmp.Added).Count)) -ForegroundColor Green
                Write-Host ('    ' + (([string]$L.SnapshotRemoved) -f @($cmp.Removed).Count)) -ForegroundColor Yellow
                Write-Host ('    ' + (([string]$L.SnapshotKept) -f [int]$cmp.Kept)) -ForegroundColor DarkGray
                Write-Host ('    ' + (([string]$L.SnapshotSysChanged) -f @($cmp.SystemChanges).Count)) -ForegroundColor DarkGray
                foreach ($sc in @($cmp.SystemChanges)) {
                    Write-Host ('      - ' + [string]$sc.Name + ': ' + [string]$sc.Old + ' -> ' + [string]$sc.New) -ForegroundColor DarkGray
                }
            }
        }
        foreach ($s in $snaps) {
            Write-Host ('    ' + [string]$s.Name + '  ' + [string]$s.Date + '  ' + [string]$s.Label + '  ' + [string]$s.Total + ' items') -ForegroundColor Gray
        }
    }

    Write-Host ''
    Write-Host ('  ' + [string]$L.SnapshotBatchTitle) -ForegroundColor Cyan
    $batches = @(Get-BackupBatchInfo -Root (Join-Path (Get-WtDataDir) 'WinTrashBackups'))
    if ($batches.Count -eq 0) {
        Write-Host ('    ' + [string]$L.SnapshotBatchEmpty) -ForegroundColor Yellow
        return
    }
    for ($bi = 0; $bi -lt [Math]::Min($batches.Count, 15); $bi++) {
        $b = $batches[$bi]
        Write-Host ('    {0}. {1}  ({2} items, {3} reg, {4} task)' -f ($bi + 1), [string]$b.Name, [int]$b.Items, [int]$b.Reg, [int]$b.Tasks) -ForegroundColor Gray
    }
    if (-not (Test-Interactive)) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
    Write-Host ('  ' + (([string]$L.SnapshotRollbackAsk) -f [string]$batches[0].Name)) -ForegroundColor Yellow
    $choice = Read-Host '>'
    $sel = 0
    if (-not [int]::TryParse($choice, [ref]$sel) -or $sel -lt 1 -or $sel -gt $batches.Count) { return }
    $dir = [string]$batches[$sel - 1].Dir
    $r = Invoke-BatchRollback -Dir $dir
    Write-Host ''
    Write-Host (([string]$L.SnapshotRollbackDone) -f [int]$r.Ok, [int]$r.Fail) -ForegroundColor $(if ([int]$r.Fail) { 'Yellow' } else { 'Green' })
}

function Invoke-FlowRestore {
    param([hashtable]$L)
    $backupRoot = Join-Path (Get-WtDataDir) 'WinTrashBackups'
    $backups = @(Get-ChildItem -LiteralPath $backupRoot -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
    if ($backups.Count -eq 0) { Write-Host $L.RestoreNothing -ForegroundColor Yellow; return }

    Write-Host ''
    Write-Host $L.RestoreTitle -ForegroundColor Cyan
    for ($bi = 0; $bi -lt [Math]::Min($backups.Count, 15); $bi++) {
        $regCount = @(Get-ChildItem -LiteralPath $backups[$bi].FullName -Filter '*.reg' -ErrorAction SilentlyContinue).Count
        $xmlCount = @(Get-ChildItem -LiteralPath $backups[$bi].FullName -Filter '*.xml' -ErrorAction SilentlyContinue).Count
        Write-Host ("  {0}. {1}  ({2} .reg, {3} task)" -f ($bi + 1), $backups[$bi].Name, $regCount, $xmlCount)
    }
    if (-not (Test-Interactive)) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
    $choice = Read-Host '>'
    $sel = 0
    if (-not [int]::TryParse($choice, [ref]$sel) -or $sel -lt 1 -or $sel -gt $backups.Count) { return }
    $dir = $backups[$sel - 1].FullName

    # [M6] 统一回滚核心：注册表 / 计划任务 / PATH / 环境变量 / 服务配置 / 防火墙规则
    $progressCb = {
        param($ev)
        $line = [string]$ev.Text
        if ($line.StartsWith('OK   ')) {
            Write-StatusLine ("  √ " + $line.Substring(5)) -Color Green -Persist
        } elseif ($line.StartsWith('FAIL ')) {
            Write-StatusLine ("  × " + $line.Substring(5)) -Color Red -Persist
        } else {
            Write-StatusLine ("  " + $line) -Color Gray -Persist
        }
    }
    $r = Invoke-WtBackupRollbackCore -Dir $dir -Progress $progressCb
    $ok = [int]$r.Ok; $fail = [int]$r.Fail
    Write-Host ''
    Write-Host ($L.RestoreDone -f $ok, $fail) -ForegroundColor $(if ($fail) { 'Yellow' } else { 'Green' })
    Write-Host '提示：已进入回收站的目录/文件，请从 Windows 回收站恢复。' -ForegroundColor DarkGray
}

function Invoke-FlowTemp {
    param([hashtable]$L)
    $targets = @(
        @{ Label = 'User Temp';    Path = $env:TEMP },
        @{ Label = 'Windows Temp'; Path = (Join-Path (Get-SafeFolderPath -Name 'SystemRoot') 'Temp') },
        @{ Label = 'CrashDumps';   Path = (Join-Path (Get-SafeFolderPath -Name 'LocalAppData') 'CrashDumps') }
    )
    $cutoff = (Get-Date).AddHours(-24)
    Write-Host ''
    Write-Host $L.TempTitle -ForegroundColor Cyan
    $allFiles = [System.Collections.Generic.List[object]]::new()
    foreach ($t in $targets) {
        if (-not (Test-Path -LiteralPath $t.Path)) { continue }
        Write-StatusLine ("  {0} {1}..." -f (Get-SpinFrame), $t.Label)
        $files = @(Get-ChildItem -LiteralPath $t.Path -Recurse -File -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -lt $cutoff })
        $sizeMB = [math]::Round((($files | Measure-Object Length -Sum).Sum) / 1MB, 0)
        foreach ($f in $files) { $allFiles.Add($f) }
        Write-StatusLine ("  √ {0,-14} {1,6} file, {2,8:N0} MB   ({3})" -f $t.Label, $files.Count, $sizeMB, $t.Path) -Color Gray -Persist
    }
    $totalMB = [math]::Round((($allFiles | Measure-Object Length -Sum).Sum) / 1MB, 0)
    if ($allFiles.Count -eq 0 -or $totalMB -lt 1) { Write-Host $L.TempNothing -ForegroundColor Green; return }
    if (-not (Test-Interactive)) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }

    $answer = Read-Host ($L.TempConfirm -f $totalMB)
    if ($answer -notmatch '^[yY]') { Write-Host $L.NothingSel -ForegroundColor Yellow; return }
    $deleted = 0; $freedBytes = 0
    foreach ($f in $allFiles) {
        try {
            $len = $f.Length
            Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop
            $deleted++; $freedBytes += $len
        } catch {}   # file đang bị khóa - bỏ qua, không sao
    }
    # Dọn thư mục rỗng còn sót trong Temp user
    Get-ChildItem -LiteralPath $env:TEMP -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        if (-not (Get-ChildItem -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue)) {
            Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
        }
    }
    Write-Host ($L.TempDone -f [math]::Round($freedBytes / 1MB, 0), $deleted) -ForegroundColor Green
}

# [B3] Invoke-FlowSchedule chuyển sang src/70-extras/schedule.ps1 (cấu hình được)

function Invoke-FlowDownloads {
    param([hashtable]$L)
    $dl = (Get-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders' -ErrorAction SilentlyContinue).'{374DE290-123F-4565-9164-39C4925E467B}'
    if (-not $dl) { $dl = Join-Path (Get-SafeFolderPath -Name 'UserProfile') 'Downloads' }
    $dl = Expand-SafePath -Path $dl
    if (-not $dl) { $dl = Join-Path (Get-SafeFolderPath -Name 'UserProfile') 'Downloads' }

    $categories = [ordered]@{
        'Documents'  = @('.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.txt', '.md', '.csv', '.odt', '.ods', '.rtf', '.epub', '.mobi', '.xps', '.one')
        'Images'     = @('.jpg', '.jpeg', '.png', '.gif', '.webp', '.svg', '.bmp', '.ico', '.heic', '.tif', '.tiff', '.raw', '.psd', '.ai', '.avif')
        'Videos'     = @('.mp4', '.mkv', '.avi', '.mov', '.wmv', '.webm', '.flv', '.m4v', '.ts', '.mpg', '.mpeg')
        'Audio'      = @('.mp3', '.wav', '.flac', '.m4a', '.ogg', '.aac', '.wma', '.opus', '.mid')
        'Archives'   = @('.zip', '.rar', '.7z', '.tar', '.gz', '.bz2', '.xz', '.tgz', '.cab')
        'Installers' = @('.exe', '.msi', '.msix', '.msixbundle', '.appx', '.appxbundle', '.msu', '.apk', '.ipa')
        'DiskImages' = @('.iso', '.img', '.vhd', '.vhdx', '.dmg', '.wim')
        'Code'       = @('.js', '.ts', '.py', '.ps1', '.sh', '.bat', '.cmd', '.json', '.xml', '.yml', '.yaml', '.sql', '.ipynb', '.c', '.cpp', '.cs', '.java', '.go', '.rs', '.html', '.css')
        'Fonts'      = @('.ttf', '.otf', '.woff', '.woff2')
        'Torrents'   = @('.torrent')
        'Subtitles'  = @('.srt', '.ass', '.vtt')
    }
    $skipExt = @('.crdownload', '.part', '.partial', '.tmp', '.download', '.opdownload', '.!ut')
    $ageCutoff = (Get-Date).AddHours(-1)

    $plan = [System.Collections.Generic.List[object]]::new()
    foreach ($file in (Get-ChildItem -LiteralPath $dl -File -ErrorAction SilentlyContinue)) {
        $ext = $file.Extension.ToLowerInvariant()
        if ($file.Name -eq 'desktop.ini' -or $skipExt -contains $ext) { continue }
        if ($file.LastWriteTime -gt $ageCutoff) { continue }
        foreach ($cat in $categories.Keys) {
            if ($categories[$cat] -contains $ext) {
                $plan.Add([PSCustomObject]@{ File = $file; Category = $cat })
                break
            }
        }
    }
    if ($plan.Count -eq 0) { Write-Host $L.DlNothing -ForegroundColor Green; return }

    $groups = @($plan | Group-Object Category | Sort-Object Count -Descending)
    $labels = foreach ($g in $groups) {
        $size = [math]::Round((($g.Group.File | Measure-Object Length -Sum).Sum) / 1MB, 0)
        "{0}  -  {1} file, {2:N0} MB" -f $g.Name, $g.Count, $size
    }
    $selectedIdx = Show-CheckboxMenu -Labels @($labels) -Title $L.DlTitle -Help $L.PickerHelp
    if ($null -eq $selectedIdx) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
    if ($selectedIdx.Count -eq 0) { Write-Host $L.NothingSel -ForegroundColor Yellow; return }

    $undoLog = [System.Collections.Generic.List[object]]::new()
    $moved = 0
    foreach ($gi in $selectedIdx) {
        $group = $groups[$gi]
        $targetDir = Join-Path $dl $group.Name
        if (-not (Test-Path -LiteralPath $targetDir)) { New-Item -ItemType Directory -Path $targetDir -Force | Out-Null }
        foreach ($item in $group.Group) {
            try {
                $destPath = Join-Path $targetDir $item.File.Name
                $counter = 1
                while (Test-Path -LiteralPath $destPath) {
                    $destPath = Join-Path $targetDir ("{0} ({1}){2}" -f $item.File.BaseName, $counter, $item.File.Extension)
                    $counter++
                }
                Move-Item -LiteralPath $item.File.FullName -Destination $destPath
                $undoLog.Add([PSCustomObject]@{ From = $item.File.FullName; To = $destPath })
                $moved++
            } catch {
                Write-Host ("  × {0}: {1}" -f $item.File.Name, $_.Exception.Message) -ForegroundColor Red
            }
        }
        Write-Host ("  √ {0}: {1} file" -f $group.Name, $group.Count) -ForegroundColor Green
    }
    if ($undoLog.Count -gt 0) {
        $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
        $logDir = Join-Path (Get-WtDataDir) 'DownloadsLogs'
        if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
        $undoPath = Join-Path $logDir "Undo-Downloads_$timestamp.ps1"
        $undoLines = [System.Collections.Generic.List[string]]::new()
        $undoLines.Add('$ErrorActionPreference = "Continue"')
        foreach ($entry in $undoLog) {
            $from = $entry.To -replace "'", "''"
            $to = $entry.From -replace "'", "''"
            $undoLines.Add("Move-Item -LiteralPath '$from' -Destination '$to' -ErrorAction Continue")
        }
        Set-Content -LiteralPath $undoPath -Value $undoLines -Encoding UTF8
        $undoLog | Export-Csv -LiteralPath (Join-Path $logDir "moves_$timestamp.csv") -NoTypeInformation -Encoding UTF8
        Write-Host ''
        Write-Host ($L.DlDone -f $moved, $undoPath) -ForegroundColor Green
    }
}

function Invoke-FlowInstall {
    param([hashtable]$L, [string]$Package)
    $npm = Get-Command npm -ErrorAction SilentlyContinue
    if (-not $npm) { Write-Host $L.NeedNode -ForegroundColor Red; return }
    try {
        $ver = (& node --version) -replace '^v', ''
        if ([version]$ver -lt [version]'18.0') { Write-Host $L.NeedNode -ForegroundColor Red; return }
    } catch {}
    # Chạy TRỰC TIẾP trong console (không spinner, không cửa sổ ẩn):
    # - người dùng thấy tiến trình thật của npm/npx
    # - installer TƯƠNG TÁC như Claudefy (có menu chọn) hoạt động bình thường
    #   (trước đây chạy ẩn -> installer chờ phím trong cửa sổ vô hình = tưởng bị treo)
    Write-Host ''
    Write-C ("═══ {0} {1} ═══" -f $L.Installing, $Package) -Color Cyan
    Write-Host ''
    if ($Package -eq 'devradar') {
        & npm install -g '@hasoftware/devradar'
    } else {
        & npx --yes '@hasoftware/claudefy'
    }
    if ($LASTEXITCODE -eq 0) {
        Write-Host ''
        Write-C ("√ {0}" -f $L.InstallOk) -Color Green
        Write-Host ''
    } else {
        Write-Host ''
        Write-C ("× " + ($L.InstallFail -f "exit code $LASTEXITCODE")) -Color Red
        Write-Host ''
    }
}


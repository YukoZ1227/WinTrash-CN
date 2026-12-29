# ════════════════════════════ HEALTH CHECK (C2) ════════════════════════════
# [WinTrash-CN][C2] 一键体检：把扫描结果分成三步（基础清理 / 深度清理 / 安全审计）
# 本模块只做「分组 + 风险评级」，不写 console —— GUI 与 CLI 共用同一套逻辑。

function Get-HealthSteps {
    # 三步体检的定义（分类 -> 步骤）。改这里 = 改体检的分组策略。
    return @(
        [pscustomobject]@{
            Id = 'basic'
            Categories = @('Folders', 'Firewall', 'Startup', 'Shortcuts', 'AppPaths')
            Risk = 'Low'
            Cleanable = $true
        }
        [pscustomobject]@{
            Id = 'deep'
            Categories = @('Uninstall', 'CnVendor', 'VendorReg', 'BrowserExt', 'Path', 'EnvVars', 'Docker', 'WSL')
            Risk = 'Medium'
            Cleanable = $true
        }
        [pscustomobject]@{
            Id = 'audit'
            Categories = @('IFEO', 'Defender', 'NativeMsg', 'Protocols', 'Tasks', 'Services', 'Certs')
            Risk = 'High'
            Cleanable = $false
        }
    )
}

function Get-HealthStepItems {
    param($Step, [object[]]$Items)
    if ($null -eq $Step) { return @() }
    $set = @{}
    foreach ($c in @($Step.Categories)) { $set[[string]$c] = $true }
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($it in @($Items)) {
        if ($null -eq $it) { continue }
        if ($set.ContainsKey([string]$it.Category)) { [void]$out.Add($it) }
    }
    return $out.ToArray()
}

function Get-HealthStepSummary {
    param($Step, [object[]]$Items)
    $list = @(Get-HealthStepItems -Step $Step -Items $Items)
    $size = 0.0
    $high = 0; $medium = 0; $info = 0; $removable = 0
    foreach ($it in $list) {
        $size += [double]$it.SizeMB
        $sev = [string]$it.Severity
        if ($sev -eq 'High') { $high++ } elseif ($sev -eq 'Medium') { $medium++ } else { $info++ }
        if ([string]$it.RemoveKind -ne 'None') { $removable++ }
    }
    return [pscustomobject]@{
        Id = [string]$Step.Id
        Risk = [string]$Step.Risk
        Cleanable = [bool]$Step.Cleanable
        Count = $list.Count
        SizeMB = [math]::Round($size, 1)
        High = $high
        Medium = $medium
        Info = $info
        Removable = $removable
        Categories = @($Step.Categories)
        Items = $list
    }
}

function Get-HealthReport {
    param([object[]]$Items)
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($s in @(Get-HealthSteps)) {
        [void]$out.Add((Get-HealthStepSummary -Step $s -Items $Items))
    }
    return $out.ToArray()
}

function Get-HealthRiskLabel {
    # 语言无关的兜底：GUI / CLI 各自传自己的语言表进来
    param([string]$Risk, [hashtable]$L)
    if ($null -ne $L) {
        if ($Risk -eq 'Low' -and $L.ContainsKey('HealthRiskLow')) { return [string]$L.HealthRiskLow }
        if ($Risk -eq 'Medium' -and $L.ContainsKey('HealthRiskMedium')) { return [string]$L.HealthRiskMedium }
        if ($Risk -eq 'High' -and $L.ContainsKey('HealthRiskHigh')) { return [string]$L.HealthRiskHigh }
    }
    return $Risk
}

function Get-HealthStepTitle {
    param($Step, [hashtable]$L)
    $id = [string]$Step.Id
    if ($null -ne $L) {
        if ($id -eq 'basic' -and $L.ContainsKey('HealthBasic')) { return [string]$L.HealthBasic }
        if ($id -eq 'deep' -and $L.ContainsKey('HealthDeep')) { return [string]$L.HealthDeep }
        if ($id -eq 'audit' -and $L.ContainsKey('HealthAudit')) { return [string]$L.HealthAudit }
    }
    return $id
}

function Get-HealthStepDesc {
    param($Step, [hashtable]$L)
    $id = [string]$Step.Id
    if ($null -ne $L) {
        if ($id -eq 'basic' -and $L.ContainsKey('HealthBasicDesc')) { return [string]$L.HealthBasicDesc }
        if ($id -eq 'deep' -and $L.ContainsKey('HealthDeepDesc')) { return [string]$L.HealthDeepDesc }
        if ($id -eq 'audit' -and $L.ContainsKey('HealthAuditDesc')) { return [string]$L.HealthAuditDesc }
    }
    return ''
}

# ════════════════════════════ [M9] 0–100 清洁度评分与趋势 ════════════════════════════
# 权重公开、可解释；只依据当前扫描结果，不编造释放体积。
# 规则：
#   1) 安全审计类（IFEO/Defender/NativeMsg/Protocols/Tasks/Services/Certs）每条 -3，上限 25
#   2) 其余高危项每条 -2，上限 30
#   3) 其余中危项每条 -1，上限 15
#   4) 残留体积超过 500 MB，每 500 MB -2，上限 10
#   5) 可清理项超过 20 条，每 5 条 -1，上限 10
function Get-HealthScore {
    param([object[]]$Items)
    $auditCats = @('IFEO', 'Defender', 'NativeMsg', 'Protocols', 'Tasks', 'Services', 'Certs')
    $auditHigh = 0; $auditMed = 0; $high = 0; $med = 0
    $sizeMB = 0.0; $removable = 0; $count = 0
    foreach ($it in @($Items)) {
        if ($null -eq $it) { continue }
        $count++
        $sizeMB += [double]$it.SizeMB
        if ([string]$it.RemoveKind -ne 'None') { $removable++ }
        $sev = [string]$it.Severity
        if ($auditCats -contains [string]$it.Category) {
            if ($sev -eq 'High') { $auditHigh++ } elseif ($sev -eq 'Medium') { $auditMed++ }
        } elseif ($sev -eq 'High') { $high++ }
        elseif ($sev -eq 'Medium') { $med++ }
    }
    $details = New-Object System.Collections.Generic.List[object]
    $pAudit = [math]::Min(25, 3 * ($auditHigh + $auditMed))
    $pHigh = [math]::Min(30, 2 * $high)
    $pMed = [math]::Min(15, 1 * $med)
    $pSize = if ($sizeMB -gt 500) { [math]::Min(10, 2 * [int][math]::Floor($sizeMB / 500.0)) } else { 0 }
    $pRem = if ($removable -gt 20) { [math]::Min(10, [int][math]::Floor(($removable - 20) / 5.0)) } else { 0 }
    if ($pAudit -gt 0) { [void]$details.Add([pscustomobject]@{ Id = 'AuditItems'; Count = ($auditHigh + $auditMed); Points = $pAudit }) }
    if ($pHigh -gt 0) { [void]$details.Add([pscustomobject]@{ Id = 'HighItems'; Count = $high; Points = $pHigh }) }
    if ($pMed -gt 0) { [void]$details.Add([pscustomobject]@{ Id = 'MediumItems'; Count = $med; Points = $pMed }) }
    if ($pSize -gt 0) { [void]$details.Add([pscustomobject]@{ Id = 'LargeSize'; Count = [math]::Round($sizeMB, 1); Points = $pSize }) }
    if ($pRem -gt 0) { [void]$details.Add([pscustomobject]@{ Id = 'ManyRemovable'; Count = $removable; Points = $pRem }) }
    $penalty = $pAudit + $pHigh + $pMed + $pSize + $pRem
    $score = [math]::Max(0, 100 - $penalty)
    $grade = if ($score -ge 90) { 'A' } elseif ($score -ge 70) { 'B' } elseif ($score -ge 50) { 'C' } else { 'D' }
    return [pscustomobject]@{
        Score = [int]$score; Grade = [string]$grade; Penalty = [int]$penalty
        Details = $details.ToArray(); Count = $count; High = ($auditHigh + $auditMed + $high)
        Medium = ($auditMed + $med); SizeMB = [math]::Round($sizeMB, 1); Removable = $removable
    }
}

function Get-HealthScoreDetailLabel {
    param([string]$Id, [hashtable]$L)
    $key = switch ($Id) {
        'AuditItems'    { 'HealthScoreAuditItems' }
        'HighItems'     { 'HealthScoreHighItems' }
        'MediumItems'   { 'HealthScoreMediumItems' }
        'LargeSize'     { 'HealthScoreLargeSize' }
        'ManyRemovable' { 'HealthScoreManyRemovable' }
        default         { '' }
    }
    if ($key -and $null -ne $L -and $L.ContainsKey($key)) { return [string]$L[$key] }
    return $Id
}

function Get-ScanHistoryTrend {
    # 读取最近 Max 次扫描记录；旧版文件缺 Count/SizeMB/High/Score 时兼容（Score=$null, Legacy=$true）
    param([int]$Max = 12, [string]$Root = $null)
    if (-not $Root) { $Root = Join-Path (Get-WtDataDir) 'ScanHistory' }
    if (-not (Test-Path -LiteralPath $Root -ErrorAction SilentlyContinue)) { return @() }
    $files = @(Get-ChildItem -LiteralPath $Root -Filter 'scan_*.json' -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First ([int]$Max))
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($f in $files) {
        try {
            $raw = Get-Content -LiteralPath $f.FullName -Raw | ConvertFrom-Json
            $ids = @($raw.Ids)
            $props = $raw.PSObject.Properties
            $legacy = ($props.Match('Score').Count -eq 0)
            $cnt = if ($props.Match('Count').Count -gt 0) { [int]$raw.Count } else { $ids.Count }
            $mb = if ($props.Match('SizeMB').Count -gt 0) { [double]$raw.SizeMB } else { 0.0 }
            $hi = if ($props.Match('High').Count -gt 0) { [int]$raw.High } else { 0 }
            $sc = if ($legacy) { $null } else { [int]$raw.Score }
            [void]$rows.Add([pscustomobject]@{ Date = [string]$raw.Date; Count = $cnt; SizeMB = $mb; High = $hi; Score = $sc; Legacy = $legacy })
        } catch { }
    }
    $rows.Reverse()
    return $rows.ToArray()
}

function Get-CleanBattleReport {
    # [M9] 清理战报：只从 cleanup.log 汇总「清理项数 + 批次数」，不编造释放体积
    # （回收站 / 覆盖 / 同一路径多次清理都会让体积相加失真）
    param([string]$Root = $null)
    if (-not $Root) { $Root = Join-Path (Get-WtDataDir) 'WinTrashBackups' }
    $ok = 0; $fail = 0; $batches = 0; $last = ''
    if (Test-Path -LiteralPath $Root -ErrorAction SilentlyContinue) {
        try {
            foreach ($d in (Get-ChildItem -LiteralPath $Root -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)) {
                $logPath = Join-Path $d.FullName 'cleanup.log'
                if (-not (Test-Path -LiteralPath $logPath)) { continue }
                $batches++
                if (-not $last) { $last = [string]$d.Name }
                foreach ($line in (Get-Content -LiteralPath $logPath -ErrorAction SilentlyContinue)) {
                    if ($line -match '^OK\s+\[') { $ok++ }
                    elseif ($line -match '^FAIL\s+\[') { $fail++ }
                }
            }
        } catch { }
    }
    return [pscustomobject]@{ Batches = $batches; Ok = $ok; Fail = $fail; LastBatch = $last }
}

function Show-HealthScoreReport {
    param([hashtable]$L, $Score = $null, $Trend = $null, $Battle = $null)
    if ($null -eq $Score) { $Score = Get-HealthScore -Items @($script:findings) }
    if ($null -eq $Trend) { $Trend = @(Get-ScanHistoryTrend -Max 12) }
    if ($null -eq $Battle) { $Battle = Get-CleanBattleReport }
    $gradeKey = 'HealthGrade' + [string]$Score.Grade
    $gradeLbl = if ($L.ContainsKey($gradeKey)) { [string]$L[$gradeKey] } else { [string]$Score.Grade }
    Write-Host ''
    Write-Host ([string]$L.HealthScoreTitle) -ForegroundColor Cyan
    Write-Host (([string]$L.HealthScoreLine) -f [int]$Score.Score, $gradeLbl, [int]$Score.Count, [double]$Score.SizeMB) -ForegroundColor Cyan
    foreach ($d in @($Score.Details)) {
        Write-Host ('  - ' + (Get-HealthScoreDetailLabel -Id ([string]$d.Id) -L $L) + ': -' + [int]$d.Points) -ForegroundColor DarkGray
    }
    if (@($Score.Details).Count -eq 0) { Write-Host ('  ' + [string]$L.HealthScoreClean) -ForegroundColor Green }
    Write-Host ''
    Write-Host ([string]$L.HealthTrendTitle) -ForegroundColor Cyan
    if (@($Trend).Count -eq 0) {
        Write-Host ('  ' + [string]$L.HealthTrendEmpty) -ForegroundColor DarkGray
    } else {
        foreach ($r in @($Trend)) {
            $sc = if ($null -eq $r.Score) { [string]$L.HealthTrendLegacy } else { ('{0}' -f [int]$r.Score) }
            Write-Host (('  {0,-18} score {1,-4} | {2,4} items | {3,8:N1} MB | High {4}') -f [string]$r.Date, $sc, [int]$r.Count, [double]$r.SizeMB, [int]$r.High) -ForegroundColor Gray
        }
    }
    Write-Host ''
    Write-Host ([string]$L.HealthBattleTitle) -ForegroundColor Cyan
    Write-Host (([string]$L.HealthBattleLine) -f [int]$Battle.Batches, [int]$Battle.Ok, [int]$Battle.Fail) -ForegroundColor Gray
    Write-Host ([string]$L.HealthBattleNote) -ForegroundColor DarkGray
}

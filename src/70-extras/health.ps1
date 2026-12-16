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

# ════════════════════════ B6：静默模式（-Quiet） ════════════════════════
# 对应设计文档 §6.2 B6：-Action scan -Quiet 只输出 JSON，供 CI / 脚本消费。
# 规则（安全底线）：
#   - 只读：只扫描，绝不删除任何东西
#   - 零副作用：不写 HTML 报告、不写 ScanHistory、不写任何文件（除非显式给 -QuietPath）
#   - stdout 只有一份 JSON，可以直接 | ConvertFrom-Json
#
# 为什么必须遮蔽 Write-Host：Windows PowerShell 5.1 里 Write-Host / Write-Warning
# 写的是 stdout（不是 stderr），不遮蔽就会把 JSON 污染成没法解析。

function Enable-QuietMode {
    # 用脚本作用域的空壳函数遮蔽 Write-Host / Write-Warning。
    # 脚本作用域的函数优先级高于 cmdlet，所以 src/ 各处的 Write-Host 全部失效。
    $script:QuietMode = $true
    $script:LangNoNotice = $true
    $hostStub = {
        param(
            [Parameter(Position = 0, ValueFromRemainingArguments = $true)][object[]]$Object,
            [object]$ForegroundColor,
            [object]$BackgroundColor,
            [object]$Separator,
            [switch]$NoNewline
        )
    }
    try { Set-Item -Path 'Function:script:Write-Host' -Value $hostStub -ErrorAction Stop } catch { }
    $warnStub = {
        param([Parameter(Position = 0, ValueFromRemainingArguments = $true)][object[]]$Message)
    }
    try { Set-Item -Path 'Function:script:Write-Warning' -Value $warnStub -ErrorAction Stop } catch { }
}

function Test-QuietFailArgs {
    # [E6] 校验 -FailOn / -Threshold；非法参数一律返回 2（而不是 PowerShell 默认的 1）
    param([string]$FailOn = 'high', [object]$Threshold = $null)
    $mode = ([string]$FailOn).ToLowerInvariant()
    if ($mode -notin @('high', 'medium', 'any', 'score')) {
        return @{ Valid = $false; Message = ('-FailOn 只支持 high|medium|any|score，收到：' + [string]$FailOn) }
    }
    if ($null -eq $Threshold -or [string]::IsNullOrWhiteSpace([string]$Threshold)) {
        return @{ Valid = $true; Message = '' }
    }
    $t = 0
    if (-not [int]::TryParse([string]$Threshold, [ref]$t)) {
        return @{ Valid = $false; Message = ('-Threshold 必须是整数，收到：' + [string]$Threshold) }
    }
    if ($mode -eq 'score') {
        if ($t -lt 1 -or $t -gt 100) {
            return @{ Valid = $false; Message = '-FailOn score 时 -Threshold 需在 1-100 之间（允许的最低健康评分）' }
        }
    } elseif ($t -lt 1) {
        return @{ Valid = $false; Message = '-Threshold 至少要为 1' }
    }
    return @{ Valid = $true; Message = '' }
}

function Get-QuietThreshold {
    # high/medium/any 默认 1；score 默认 90（评分低于 90 判失败）
    param([string]$FailOn = 'high', [object]$Threshold = $null)
    if ($null -ne $Threshold -and -not [string]::IsNullOrWhiteSpace([string]$Threshold)) {
        $t = 0
        if ([int]::TryParse([string]$Threshold, [ref]$t)) { return $t }
    }
    if (([string]$FailOn).ToLowerInvariant() -eq 'score') { return 90 }
    return 1
}

function Get-QuietFailCode {
    # [E6] 返回结果码：0 = 未超阈值 / 1 = 超阈值 / 2 = 扫描过程出错
    param([object[]]$Findings = @(), [string]$FailOn = 'high', [object]$Threshold = $null, [int]$ScanErrorCount = 0)
    if ([int]$ScanErrorCount -gt 0) { return 2 }
    $mode = ([string]$FailOn).ToLowerInvariant()
    if ($mode -notin @('high', 'medium', 'any', 'score')) { return 2 }
    $t = Get-QuietThreshold -FailOn $mode -Threshold $Threshold
    $items = @($Findings | ForEach-Object { $_ })
    if ($mode -eq 'score') {
        $score = [int](Get-HealthScore -Items $items).Score
        return $(if ($score -lt $t) { 1 } else { 0 })
    }
    $high = 0; $med = 0
    foreach ($f in $items) {
        if ($null -eq $f) { continue }
        if ([string]$f.Severity -eq 'High') { $high++ }
        elseif ([string]$f.Severity -eq 'Medium') { $med++ }
    }
    $hit = switch ($mode) {
        'high'   { $high }
        'medium' { $high + $med }
        'any'    { $items.Count }
    }
    return $(if ([int]$hit -ge $t) { 1 } else { 0 })
}

function Invoke-FlowQuietScan {
    # [B6] -Action scan -Quiet：只读扫描 + stdout 一份 JSON + [E6] 退出码
    param([hashtable]$L, [string]$Path = '')
    $script:ScanErrors.Clear()
    try {
        if ($script:ScanOtherUsers) {
            Request-MultiUserScan -L $L -Auto | Out-Null
        } else {
            Request-MultiUserScan -L $L | Out-Null
        }
        Invoke-AllScans -L $L | Out-Null
    } catch {
        $script:ScanErrors.Add([string]$_.Exception.Message)
    }
    $doc = Get-FindingsJsonDocument
    $json = $doc | ConvertTo-Json -Depth 6
    if (-not [string]::IsNullOrWhiteSpace($Path)) {
        $full = $Path
        if (-not [System.IO.Path]::IsPathRooted($full)) { $full = Join-Path $PSScriptRoot $full }
        [System.IO.File]::WriteAllText($full, $json, (New-Object System.Text.UTF8Encoding($false)))
    }
    $script:ScanExitCode = Get-QuietFailCode -Findings @($script:findings) -FailOn $script:FailOn `
        -Threshold $script:Threshold -ScanErrorCount $script:ScanErrors.Count
    if ($script:ScanErrors.Count -gt 0) {
        [Console]::Error.WriteLine('WinTrash scan error: ' + ($script:ScanErrors -join '; '))
    }
    Write-Output $json
}

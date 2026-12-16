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

function Invoke-FlowQuietScan {
    # [B6] -Action scan -Quiet：只读扫描 + stdout 一份 JSON
    param([hashtable]$L, [string]$Path = '')
    if ($script:ScanOtherUsers) {
        Request-MultiUserScan -L $L -Auto | Out-Null
    } else {
        Request-MultiUserScan -L $L | Out-Null
    }
    Invoke-AllScans -L $L | Out-Null
    $doc = Get-FindingsJsonDocument
    $json = $doc | ConvertTo-Json -Depth 6
    if (-not [string]::IsNullOrWhiteSpace($Path)) {
        $full = $Path
        if (-not [System.IO.Path]::IsPathRooted($full)) { $full = Join-Path $PSScriptRoot $full }
        [System.IO.File]::WriteAllText($full, $json, (New-Object System.Text.UTF8Encoding($false)))
    }
    Write-Output $json
}

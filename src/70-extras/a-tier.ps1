# ════════════════════════ A 档增强：导出 / 忽略列表管理 / 管理员自检 ════════════════════════
# 对应设计文档 §6.2 A2 / A3 / A4：全部为只读或本地文件操作，不触碰删除引擎。

function Show-AdminStatusHint {
    # [A3] 启动时明确告知当前权限级别与提权方式，避免用户以为"扫不到就是没残留"
    param([hashtable]$L)
    if ($null -eq $L) { return }
    if (Test-IsAdmin) {
        Write-C ("  " + $L.AdminYes) -Color Green
    } else {
        Write-C ("  " + $L.AdminNo) -Color Yellow
        if ($L.AdminTip) { Write-Host ("      " + $L.AdminTip) -ForegroundColor DarkGray }
    }
}

function Export-FindingsCsv {
    # [A2] 导出当前发现为 CSV（UTF-8 BOM，Excel 直接打开不乱码）
    param([string]$Path, $Findings = $null)
    if ($null -eq $Findings) { $Findings = $script:findings }
    $list = @($Findings)
    if ($list.Count -eq 0) {
        $rows = @([PSCustomObject]@{
            "类别 Category" = ""; "级别 Severity" = ""; "名称 Name" = ""; "目标 Target" = ""
            "详情 Detail" = ""; "溯源 Trace" = ""; "大小MB" = 0; "删除方式 RemoveKind" = ""; "ID" = ""
        })
        $rows | Select-Object -First 0 | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding UTF8
        return 0
    }
    $rows = foreach ($f in $list) {
        [PSCustomObject]@{
            "类别 Category"      = [string]$f.Category
            "级别 Severity"      = [string]$f.Severity
            "名称 Name"          = [string]$f.Name
            "目标 Target"        = [string]$f.Target
            "详情 Detail"        = [string]$f.Detail
            "溯源 Trace"         = [string]$f.Source
            "大小MB"             = [math]::Round([double]$f.SizeMB, 2)
            "删除方式 RemoveKind" = [string]$f.RemoveKind
            "ID"                 = (Get-FindingId $f)
        }
    }
    $rows | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding UTF8
    return $list.Count
}

function Get-FindingsJsonDocument {
    # [B6] 构造 JSON 文档（Export-FindingsJson 与静默模式共用同一 schema）
    param($Findings = $null)
    if ($null -eq $Findings) { $Findings = $script:findings }
    $list = @($Findings)
    $items = @(foreach ($f in $list) {
        [ordered]@{
            id         = (Get-FindingId $f)
            category   = [string]$f.Category
            severity   = [string]$f.Severity
            name       = [string]$f.Name
            target     = [string]$f.Target
            detail     = [string]$f.Detail
            sizeMB     = [math]::Round([double]$f.SizeMB, 2)
            removeKind = [string]$f.RemoveKind
            source     = [string]$f.Source
        }
    })
    $cats = @(foreach ($g in ($list | Group-Object Category | Sort-Object Count -Descending)) {
        [ordered]@{
            name   = [string]$g.Name
            count  = $g.Count
            high   = @($g.Group | Where-Object Severity -eq "High").Count
            medium = @($g.Group | Where-Object Severity -eq "Medium").Count
            info   = @($g.Group | Where-Object Severity -eq "Info").Count
            sizeMB = [math]::Round((($g.Group | Measure-Object SizeMB -Sum).Sum), 2)
        }
    })
    return [ordered]@{
        tool        = "WinTrash-CN"
        version     = [string]$script:WinTrashVersion
        generatedAt = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
        host        = $env:COMPUTERNAME
        isAdmin     = (Test-IsAdmin)
        total       = $items.Count
        categories  = $cats
        findings    = $items
    }
}

function Export-FindingsJson {
    # [A2] 导出为结构化 JSON（供脚本消费：CI / 自建看板 / 二次统计）
    param([string]$Path, $Findings = $null)
    $doc = Get-FindingsJsonDocument -Findings $Findings
    [System.IO.File]::WriteAllText($Path, ($doc | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($true)))
    return @($doc.findings).Count
}

function Invoke-FlowExport {
    # [A2] -Action export：只读扫描后同时导出 CSV + JSON（并保留 HTML 报告）
    param([hashtable]$L)
    if (-not (Test-IsAdmin) -and $L.ScanNonAdminHint) {
        Write-Host ""
        Write-C ("  " + $L.ScanNonAdminHint) -Color Yellow
    }
    Request-MultiUserScan -L $L
    Invoke-AllScans -L $L
    Show-ScanSummary -L $L
    $stamp = Get-Date -Format "yyyyMMdd_HHmm"
    $csv = Join-Path (Get-WtDataDir) ("wintrash-findings_{0}.csv" -f $stamp)
    $json = Join-Path (Get-WtDataDir) ("wintrash-findings_{0}.json" -f $stamp)
    $html = Join-Path (Get-WtDataDir) ("wintrash-report_{0}.html" -f $stamp)
    [void](Export-FindingsCsv -Path $csv)
    [void](Export-FindingsJson -Path $json)
    Export-HtmlReport -Path $html
    Write-Host ""
    Write-Host ($L.ExportDone -f $script:findings.Count) -ForegroundColor Green
    Write-Host ("  CSV : " + $csv) -ForegroundColor Gray
    Write-Host ("  JSON: " + $json) -ForegroundColor Gray
    Write-Host ("  HTML: " + $html) -ForegroundColor Gray
}

function Save-IgnoreList {
    # [A4] 整体写回忽略列表（空数组 = 清空）
    param([string[]]$Ids)
    $clean = @()
    foreach ($id in @($Ids)) {
        if (-not $id) { continue }
        $sid = [string]$id
        if ($clean -notcontains $sid) { $clean += $sid }
    }
    if ($clean.Count -eq 0) {
        ConvertTo-Json -InputObject @() | Set-Content -LiteralPath $script:ignoreFile -Encoding UTF8
    } else {
        ConvertTo-Json -InputObject @($clean) | Set-Content -LiteralPath $script:ignoreFile -Encoding UTF8
    }
}

function Invoke-FlowIgnoreManage {
    # [A4] -Action ignore-manage：查看 / 按编号移除 / C 清空（原本只能手改 JSON）
    param([hashtable]$L)
    while ($true) {
        $ids = @(Get-IgnoreList)
        Write-Host ""
        Write-Host ("=" * 60) -ForegroundColor Cyan
        Write-Host ("  " + ($L.IgnoreTitle -f $ids.Count)) -ForegroundColor Cyan
        Write-Host ("=" * 60) -ForegroundColor Cyan
        if ($ids.Count -eq 0) {
            Write-Host ("  " + $L.IgnoreEmpty) -ForegroundColor DarkGray
            Write-Host ""
            return
        }
        for ($i = 0; $i -lt $ids.Count; $i++) {
            $parts = @([string]$ids[$i] -split "|")
            $cat = if ($parts.Count -ge 1) { $parts[0] } else { "?" }
            $nm = if ($parts.Count -ge 2) { $parts[1] } else { "" }
            $tgt = if ($parts.Count -ge 3) { ($parts[2..($parts.Count - 1)] -join "|") } else { "" }
            Write-Host ("  {0,3}. [{1}] {2}" -f ($i + 1), $cat, $nm)
            Write-Host ("       " + $tgt) -ForegroundColor DarkGray
        }
        if (-not (Test-Interactive)) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
        Write-Host ""
        Write-Host ("  " + $L.IgnoreHelp) -ForegroundColor DarkGray
        $ans = Read-Host $L.Prompt
        if (-not $ans) { return }
        if ($ans -eq "0") { return }
        if ($ans -match "^[cC]$") {
            Save-IgnoreList -Ids @()
            Write-Host ("  " + $L.IgnoreCleared) -ForegroundColor Green
            continue
        }
        $del = @()
        foreach ($tok in @($ans -split "[,s]+")) {
            $n = 0
            if ([int]::TryParse($tok, [ref]$n) -and $n -ge 1 -and $n -le $ids.Count) { $del += ($n - 1) }
        }
        if ($del.Count -eq 0) { Write-Host $L.Invalid -ForegroundColor Red; continue }
        $remain = @()
        for ($i = 0; $i -lt $ids.Count; $i++) { if ($del -notcontains $i) { $remain += [string]$ids[$i] } }
        Save-IgnoreList -Ids $remain
        Write-Host ("  " + ($L.IgnoreRemoved -f $del.Count)) -ForegroundColor Green
    }
}

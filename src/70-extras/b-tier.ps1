# ════════════════════════ B 档增强：B4 清理前影响面预览（含 B2 溯源展示） ════════════════════════
# 对应设计文档 §6.2 B4：在用户确认删除之前，先展示影响面——
#   将清理多少项 / 多大体量、涉及哪些类别、用哪些删除方式、是否需要管理员权限、有没有大项。
# B2 溯源依据（Add-Finding -Source，见 findings.ps1 与各扫描器）在此抽样展示前 5 条，
# 完整溯源在 HTML / CSV / JSON 报告中（见 flows.ps1 Export-HtmlReport 与 a-tier.ps1 导出）。
# 本文件全部为只读展示逻辑，不改变任何扫描或删除行为。

function Show-ImpactPreview {
    # [B4] 确认删除前的影响面预览。$Selected = 已勾选的发现列表；$L = 当前语言表。
    param($Selected, [hashtable]$L)
    if ($null -eq $L) { return }
    $sel = @($Selected)
    if ($sel.Count -eq 0) { return }

    $sumMB = ($sel | Measure-Object SizeMB -Sum).Sum
    if ($null -eq $sumMB) { $sumMB = 0 }
    $totalMB = [math]::Round([double]$sumMB, 1)

    $catParts = @($sel | Group-Object Category | Sort-Object Count -Descending |
        ForEach-Object { '{0}×{1}' -f $_.Name, $_.Count })
    $kindParts = @($sel | Group-Object RemoveKind | Sort-Object Count -Descending |
        ForEach-Object {
            $label = $_.Name
            if ($L.RemoveKinds -and $L.RemoveKinds[$_.Name]) { $label = [string]$L.RemoveKinds[$_.Name] }
            '{0}×{1}' -f $label, $_.Count
        })

    Write-Host ''
    Write-C $L.ImpactTitle -Color Cyan
    Write-Host ('  ' + ($L.ImpactSummary -f $sel.Count, $totalMB))
    Write-Host ('  ' + ($L.ImpactCats -f ($catParts -join ', ')))
    Write-Host ('  ' + ($L.ImpactKinds -f ($kindParts -join ', ')))

    $adminNeeded = @($sel | Where-Object { Test-FindingNeedsAdmin -Finding $_ })
    if ($adminNeeded.Count -gt 0) {
        Write-Host ('  ' + ($L.ImpactAdminWarn -f $adminNeeded.Count)) -ForegroundColor Yellow
    }

    # [B4] 大项提示：单项 >= 1 GB 清理耗时长，避免用户误以为程序卡死
    $big = @($sel | Where-Object { [double]($_.SizeMB) -ge 1024 })
    if ($big.Count -gt 0) {
        $names = ($big | Select-Object -First 3 | ForEach-Object { [string]$_.Name }) -join ', '
        if ($big.Count -gt 3) { $names += '…' }
        Write-Host ('  ' + ($L.ImpactBigWarn -f $names)) -ForegroundColor Yellow
    }

    # [B2] 溯源依据抽样（最多 5 条），完整溯源见报告
    $traced = @($sel | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_.Source) })
    if ($traced.Count -gt 0) {
        Write-Host ('  ' + $L.ImpactTrace)
        $shown = 0
        foreach ($t in $traced) {
            if ($shown -ge 5) { break }
            Write-Host ('    • ' + [string]$t.Name + ' ← ' + [string]$t.Source) -ForegroundColor DarkGray
            $shown++
        }
        if ($traced.Count -gt $shown) {
            Write-Host ($L.ImpactTraceMore -f ($traced.Count - $shown)) -ForegroundColor DarkGray
        }
    }

    Write-Host ('  ' + $L.ImpactBackup) -ForegroundColor DarkGray
}

# ════════════════════════ 20 MODULE QUÉT ════════════════════════

function Invoke-ScanPath {
    foreach ($scope in 'Machine', 'User') {
        $subKey = if ($scope -eq 'Machine') { 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' } else { 'Environment' }
        $hive = if ($scope -eq 'Machine') { 'HKLM' } else { 'HKCU' }
        $rawPath = Get-RawRegValue -Hive $hive -SubKey $subKey -ValueName 'Path'
        if ([string]::IsNullOrEmpty($rawPath)) { continue }
        $seen = @{}
        $pos = 0
        foreach ($entry in ($rawPath -split ';')) {
            $pos++
            $rd = @{ Scope = $scope; Position = $pos }
            if ([string]::IsNullOrWhiteSpace($entry)) {
                Add-Finding -Category 'Path' -Name "$scope #$pos" -Target '<空>' -Detail '空条目（多余的 ;）' -RemoveKind 'PathEntry' -RemoveData $rd
                continue
            }
            $expanded = Expand-SafePath -Path $entry.Trim().Trim('"')
            if (-not $expanded) { continue }
            $norm = $expanded.TrimEnd('\', '/').ToLowerInvariant()
            if ($seen.ContainsKey($norm)) {
                Add-Finding -Category 'Path' -Name "$scope #$pos" -Target $entry.Trim() -Detail "与条目 #$($seen[$norm])" -RemoveKind 'PathEntry' -RemoveData $rd
            } else { $seen[$norm] = $pos }
            # [WinTrash-CN] 用 Test-PathSafe：「无法访问」≠「不存在」，不判死链，也避免
            # 无权限目录（systemprofile\...\WindowsApps 等）刷红色 Access denied 报错
            $chk = Test-PathSafe -Path $expanded
            if (-not $chk.Exists -and -not $chk.Denied) {
                Add-Finding -Category 'Path' -Name "$scope #$pos" -Target $entry.Trim() -Detail '目录不存在' -RemoveKind 'PathEntry' -RemoveData $rd
            }
        }
    }
}


function Invoke-ScanFirewall {
    try {
        $filters = Get-NetFirewallApplicationFilter -ErrorAction Stop |
            Where-Object { $_.Program -and $_.Program -ne 'Any' -and $_.Program -notmatch '^System$' }
        $checked = @{}
        $ruleMap = $null
        foreach ($f in $filters) {
            $exe = Expand-SafePath -Path $f.Program
            if (-not $exe) { continue }
            if ($exe -notmatch '^[A-Za-z]:\\') { continue }
            $exeKey = $exe.ToLowerInvariant()
            if ($checked.ContainsKey($exeKey)) {
                if (-not $checked[$exeKey]) { continue }
            } else {
                $checked[$exeKey] = Test-ExeMissing -ExePath $exe
                if (-not $checked[$exeKey]) { continue }
            }
            if ($null -eq $ruleMap) {
                $ruleMap = @{}
                foreach ($r in @(Get-NetFirewallRule -ErrorAction SilentlyContinue)) {
                    if ($r.InstanceID) { $ruleMap[[string]$r.InstanceID] = $r }
                }
            }
            $rule = $ruleMap[[string]$f.InstanceID]
            $ruleName = if ($rule) { $rule.DisplayName } else { $f.InstanceID }
            $ruleId = if ($rule) { $rule.Name } else { $f.InstanceID }
            Add-Finding -Category 'Firewall' -Name $ruleName -Target $exe -Detail '指向已丢失程序的防火墙规则' -Severity 'Info' `
                -RemoveKind 'Firewall' -RemoveData @{ RuleName = $ruleId }
        }
    } catch {
        Write-Warning "无法扫描防火墙：$($_.Exception.Message)"
    }
}


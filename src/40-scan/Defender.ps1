function Invoke-ScanDefender {
    try { $pref = Get-MpPreference -ErrorAction Stop } catch { return }
    foreach ($path in @($pref.ExclusionPath)) {
        if ([string]::IsNullOrWhiteSpace($path) -or $path -like 'N/A*') { continue }
        $expanded = Expand-SafePath -Path $path
        if (-not $expanded) { continue }
        $chk = Test-PathSafe -Path $expanded
        if (-not $chk.Exists -and -not $chk.Denied) {
            Add-Finding -Category 'Defender' -Name '失效的 ExclusionPath' -Target $path `
                -Detail '排除项指向不存在的路径——毫无意义的杀毒盲区' -Severity 'Medium' `
                -RemoveKind 'DefenderPath' -RemoveData @{ Value = $path }
        }
    }
    foreach ($proc in @($pref.ExclusionProcess)) {
        if ([string]::IsNullOrWhiteSpace($proc) -or $proc -like 'N/A*') { continue }
        $expanded = Expand-SafePath -Path $proc
        if (-not $expanded) { continue }
        if ($expanded -match '^[A-Za-z]:\\' -and (Test-ExeMissing -ExePath $expanded)) {
            Add-Finding -Category 'Defender' -Name '失效的 ExclusionProcess' -Target $proc `
                -Detail '进程排除项对应的 exe 已不存在' -Severity 'Medium' `
                -RemoveKind 'DefenderProcess' -RemoveData @{ Value = $proc }
        }
    }
    if (@($pref.ExclusionPath) -like 'N/A*') {
        Write-Warning 'Defender 对非管理员隐藏排除项——请以管理员身份运行以完整扫描。'
    }
}


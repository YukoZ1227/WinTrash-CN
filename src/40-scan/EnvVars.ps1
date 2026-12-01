function Invoke-ScanEnvVars {
    foreach ($loc in @(
        @{ Scope = 'Machine'; Hive = 'HKLM'; SubKey = 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' },
        @{ Scope = 'User';    Hive = 'HKCU'; SubKey = 'Environment' })) {
        $root = if ($loc.Hive -eq 'HKLM') { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }
        $key = $root.OpenSubKey($loc.SubKey)
        if ($null -eq $key) { continue }
        try {
            foreach ($name in $key.GetValueNames()) {
                if ($name -in 'Path', 'PATHEXT', 'PSModulePath', 'OS', 'TEMP', 'TMP') { continue }
                $value = [string]$key.GetValue($name)
                if ($value -notmatch '^[A-Za-z]:\\' -or $value.Contains(';')) { continue }
                $expanded = Expand-SafePath -Path $value
                if (-not $expanded) { continue }
                $chk = Test-PathSafe -Path $expanded
                if (-not $chk.Exists -and -not $chk.Denied) {
                    Add-Finding -Category 'EnvVars' -Name "$($loc.Scope): $name" -Target $value -Detail '环境变量指向不存在的路径' `
                        -RemoveKind 'RegValue' -RemoveData @{ PSPath = ("{0}:\{1}" -f $loc.Hive, $loc.SubKey); Value = $name }
                }
            }
        } finally { $key.Close() }
    }
}


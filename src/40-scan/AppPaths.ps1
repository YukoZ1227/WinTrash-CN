function Invoke-ScanAppPaths {
    # Gộp các bản "song sinh" giữa view 64-bit và WOW6432Node (nhiều key App Paths
    # là bản chiếu của nhau - xóa bản này bản kia biến mất theo): mỗi cặp
    # (tên key + exe đích) chỉ ra MỘT finding, khi xóa sẽ quét cả các view
    $merged = [ordered]@{}
    foreach ($base in @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths')) {
        if (-not (Test-Path $base)) { continue }
        foreach ($sub in (Get-ChildItem -Path $base -ErrorAction SilentlyContinue)) {
            $default = ($sub | Get-ItemProperty -ErrorAction SilentlyContinue).'(default)'
            if ([string]::IsNullOrWhiteSpace($default)) { continue }
            $exe = Expand-SafePath -Path $default.Trim('"')
            if (-not $exe) { continue }
            if ($exe -match '^[A-Za-z]:\\' -and (Test-ExeMissing -ExePath $exe)) {
                $mergeKey = '{0}|{1}' -f $sub.PSChildName.ToLowerInvariant(), $exe.ToLowerInvariant()
                if (-not $merged.Contains($mergeKey)) {
                    $merged[$mergeKey] = @{
                        Name  = $sub.PSChildName
                        Target = $exe
                        Paths = [System.Collections.Generic.List[string]]::new()
                    }
                }
                $merged[$mergeKey].Paths.Add((Join-Path $base $sub.PSChildName))
            }
        }
    }
    foreach ($m in $merged.Values) {
        Add-Finding -Category 'AppPaths' -Name $m.Name -Target $m.Target `
            -Detail ("失效的 App Path（{0} 个注册表视图）" -f $m.Paths.Count) `
            -RemoveKind 'RegKeyMulti' -RemoveData @{ Paths = $m.Paths.ToArray() } -Source ('App Paths 键: ' + ($m.Paths -join '；'))
    }
}


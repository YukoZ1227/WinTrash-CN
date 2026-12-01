function Invoke-ScanNativeMsg {
    $bases = @(
        'HKCU:\SOFTWARE\Google\Chrome\NativeMessagingHosts',
        'HKLM:\SOFTWARE\Google\Chrome\NativeMessagingHosts',
        'HKLM:\SOFTWARE\WOW6432Node\Google\Chrome\NativeMessagingHosts',
        'HKCU:\SOFTWARE\Microsoft\Edge\NativeMessagingHosts',
        'HKLM:\SOFTWARE\Microsoft\Edge\NativeMessagingHosts',
        'HKCU:\SOFTWARE\Mozilla\NativeMessagingHosts',
        'HKLM:\SOFTWARE\Mozilla\NativeMessagingHosts'
    )
    foreach ($base in $bases) {
        if (-not (Test-Path $base)) { continue }
        foreach ($sub in (Get-ChildItem -Path $base -ErrorAction SilentlyContinue)) {
            $manifest = ($sub | Get-ItemProperty -ErrorAction SilentlyContinue).'(default)'
            if ([string]::IsNullOrWhiteSpace($manifest)) { continue }
            $manifest = Expand-SafePath -Path $manifest.Trim('"')
            if (-not $manifest) { continue }
            $keyPath = Join-Path $base $sub.PSChildName
            if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) {
                Add-Finding -Category 'NativeMsg' -Name $sub.PSChildName -Target $manifest `
                    -Detail "Manifest JSON 已丢失——注册于 $base" `
                    -RemoveKind 'RegKey' -RemoveData @{ PSPath = $keyPath }
                continue
            }
            try {
                $json = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json
                if ($json.path) {
                    $exePath = [string]$json.path
                    if ($exePath -notmatch '^[A-Za-z]:\\') { $exePath = Join-Path (Split-Path $manifest -Parent) $exePath }
                    if (Test-ExeMissing -ExePath $exePath) {
                        Add-Finding -Category 'NativeMsg' -Name $sub.PSChildName -Target $exePath `
                            -Detail "manifest 中的 exe 已丢失——注册于 $base" `
                            -RemoveKind 'RegKey' -RemoveData @{ PSPath = $keyPath }
                    }
                }
            } catch {}
        }
    }
}


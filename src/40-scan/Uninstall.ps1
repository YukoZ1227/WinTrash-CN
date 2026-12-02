function Invoke-ScanUninstall {
    $uninstallPaths = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($app in (Get-ItemProperty $uninstallPaths -ErrorAction SilentlyContinue)) {
        if (-not $app.DisplayName -or -not $app.UninstallString) { continue }
        if ($app.UninstallString -match 'msiexec') { continue }
        $exe = Resolve-CommandPath -CommandLine $app.UninstallString
        if ($exe -and (Test-ExeMissing -ExePath $exe)) {
            $psPath = $app.PSPath -replace '^Microsoft\.PowerShell\.Core\\', ''
            Add-Finding -Category 'Uninstall' -Name $app.DisplayName -Target $exe `
                -Detail '卸载程序已丢失——“添加/删除程序”中的幽灵条目' `
                -RemoveKind 'RegKey' -RemoveData @{ PSPath = $psPath } -Source ('卸载表键: ' + $psPath)
        }
    }
}


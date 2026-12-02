function Invoke-ScanServices {
    foreach ($svc in (Get-CimInstance Win32_Service -ErrorAction SilentlyContinue)) {
        if ([string]::IsNullOrWhiteSpace($svc.PathName)) { continue }
        $exe = Resolve-CommandPath -CommandLine $svc.PathName
        if ($exe -and (Test-ExeMissing -ExePath $exe)) {
            Add-Finding -Category 'Services' -Name $svc.Name -Target $exe `
                -Detail ("服务文件已丢失（{0} / {1}）" -f $svc.StartMode, $svc.State) `
                -RemoveKind 'Service' -RemoveData @{ Name = $svc.Name } -Source ('服务键: HKLM\SYSTEM\CurrentControlSet\Services\' + $svc.Name)
        }
    }
}


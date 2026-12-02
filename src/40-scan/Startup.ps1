function Invoke-ScanStartup {
    $runKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce'
    )
    foreach ($key in $runKeys) {
        if (-not (Test-Path $key)) { continue }
        $props = Get-ItemProperty -Path $key -ErrorAction SilentlyContinue
        foreach ($prop in $props.PSObject.Properties) {
            if ($prop.Name -in 'PSPath', 'PSParentPath', 'PSChildName', 'PSDrive', 'PSProvider') { continue }
            $exe = Resolve-CommandPath -CommandLine ([string]$prop.Value)
            if ($exe -and (Test-ExeMissing -ExePath $exe)) {
                Add-Finding -Category 'Startup' -Name $prop.Name -Target $exe -Detail "Run 项位于 $key" `
                    -RemoveKind 'RegValue' -RemoveData @{ PSPath = $key; Value = $prop.Name } -Source ('Run/RunOnce 启动项键: ' + $key)
            }
        }
    }
    # Multi-user: Run/RunOnce của các user KHÁC
    foreach ($up in $script:otherUserProfiles) {
        if ($up.Loaded) {
            # User đang đăng nhập: hive có sẵn trong HKEY_USERS
            foreach ($suffix in 'Run', 'RunOnce') {
                $hkuKey = "Registry::HKEY_USERS\$($up.Sid)\SOFTWARE\Microsoft\Windows\CurrentVersion\$suffix"
                if (-not (Test-Path $hkuKey)) { continue }
                $props = Get-ItemProperty -Path $hkuKey -ErrorAction SilentlyContinue
                foreach ($prop in $props.PSObject.Properties) {
                    if ($prop.Name -in 'PSPath', 'PSParentPath', 'PSChildName', 'PSDrive', 'PSProvider') { continue }
                    $exe = Resolve-CommandPath -CommandLine ([string]$prop.Value)
                    if ($exe -and (Test-ExeMissing -ExePath $exe)) {
                        Add-Finding -Category 'Startup' -Name ("[{0}] {1}" -f $up.Name, $prop.Name) -Target $exe `
                            -Detail "用户 $($up.Name) 的 Run 项" `
                            -RemoveKind 'RegValue' -RemoveData @{ PSPath = $hkuKey; Value = $prop.Name } -Source ('HKU Run 键: ' + $hkuKey)
                    }
                }
            }
        } else {
            # User OFFLINE: nạp tạm NTUSER.DAT (reg load), đọc xong NHẢ NGAY.
            # Hive đang bị khóa (user vừa đăng nhập / process giữ) -> bỏ qua êm.
            $entries = Read-OfflineRunKeys -ProfilePath $up.Path
            foreach ($entry in $entries) {
                $exe = Resolve-CommandPath -CommandLine $entry.Command
                if ($exe -and (Test-ExeMissing -ExePath $exe)) {
                    Add-Finding -Category 'Startup' -Name ("[{0}] {1}" -f $up.Name, $entry.Value) -Target $exe `
                        -Detail ("用户 {0} 的 Run 项（离线 hive）" -f $up.Name) `
                        -RemoveKind 'OfflineRegValue' `
                        -RemoveData @{ Hive = (Join-Path $up.Path 'NTUSER.DAT'); SubKey = $entry.SubKey; Value = $entry.Value } -Source ('离线 hive: ' + (Join-Path $up.Path 'NTUSER.DAT') + ' → ' + $entry.SubKey)
                }
            }
        }
    }

    $shell = New-Object -ComObject WScript.Shell
    $startupDirs = [System.Collections.Generic.List[string]]::new()
    $startupDirs.Add([Environment]::GetFolderPath('Startup'))
    $startupDirs.Add([Environment]::GetFolderPath('CommonStartup'))
    foreach ($up in $script:otherUserProfiles) {
        $startupDirs.Add((Join-Path $up.Path 'AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup'))
    }
    foreach ($dir in $startupDirs) {
        if (-not (Test-Path -LiteralPath $dir)) { continue }
        foreach ($item in (Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue)) {
            if ($item.Extension -ne '.lnk') { continue }
            try {
                $target = $shell.CreateShortcut($item.FullName).TargetPath
                if ($target -and (Test-ExeMissing -ExePath $target)) {
                    Add-Finding -Category 'Startup' -Name $item.Name -Target $target -Detail "启动文件夹快捷方式，位于 $dir" `
                        -RemoveKind 'RecycleFile' -RemoveData @{ Path = $item.FullName } -Source ('启动文件夹快捷方式: ' + $dir)
                }
            } catch {}
        }
    }
}


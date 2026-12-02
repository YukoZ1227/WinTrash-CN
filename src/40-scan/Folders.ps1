function Invoke-ScanFolders {
    param([int]$StaleDays = 90, [double]$MinSizeMB = 5)
    $systemFolders = @(
        'Microsoft', 'Windows', 'Packages', 'Temp', 'Programs', 'Comms',
        'ConnectedDevicesPlatform', 'D3DSCache', 'PeerDistRepub', 'Publishers',
        'USOShared', 'USOPrivate', 'SoftwareDistribution', 'Package Cache',
        'PlaceholderTileLogoFolder', 'regid.1991-06.com.microsoft', 'ssh',
        'WindowsHolographicDevices', 'Application Data', 'Documents',
        'Start Menu', 'Desktop', 'Templates', 'CanonicalGroupLimited',
        'PackageManagement', 'GroupPolicy', 'dotnet', 'IsolatedStorage',
        'AMD', 'NVIDIA', 'NVIDIA Corporation', 'Intel', 'InstallShield',
        'Docker', 'DockerDesktop', 'Docker Desktop'   # module Docker chuyên trách - tránh trùng finding + đếm đôi MB
    )
    $fp = Get-AppFingerprint
    $scanRoots = [System.Collections.Generic.List[object]]::new()
    $appData = Get-SafeFolderPath -Name 'AppData'
    $localAppData = Get-SafeFolderPath -Name 'LocalAppData'
    $programData = Get-SafeFolderPath -Name 'ProgramData'
    $scanRoots.Add(@{ Label = 'Roaming';       Path = $appData })
    $scanRoots.Add(@{ Label = 'Local';         Path = $localAppData })
    $scanRoots.Add(@{ Label = 'LocalLow';      Path = (Join-Path (Split-Path $localAppData -Parent) 'LocalLow') })
    $scanRoots.Add(@{ Label = 'LocalPrograms'; Path = (Join-Path $localAppData 'Programs') })
    $scanRoots.Add(@{ Label = 'ProgramData';   Path = $programData })
    # Multi-user (admin đã duyệt): quét thêm AppData của từng user khác
    foreach ($up in $script:otherUserProfiles) {
        $scanRoots.Add(@{ Label = "[$($up.Name)] Roaming";       Path = (Join-Path $up.Path 'AppData\Roaming') })
        $scanRoots.Add(@{ Label = "[$($up.Name)] Local";         Path = (Join-Path $up.Path 'AppData\Local') })
        $scanRoots.Add(@{ Label = "[$($up.Name)] LocalLow";      Path = (Join-Path $up.Path 'AppData\LocalLow') })
        $scanRoots.Add(@{ Label = "[$($up.Name)] LocalPrograms"; Path = (Join-Path $up.Path 'AppData\Local\Programs') })
    }
    $staleCutoff = (Get-Date).AddDays(-$StaleDays)
    foreach ($rootInfo in $scanRoots) {
        if (-not (Test-Path -LiteralPath $rootInfo.Path)) { continue }
        $folders = @(Get-ChildItem -LiteralPath $rootInfo.Path -Directory -ErrorAction SilentlyContinue)
        $fi = 0
        foreach ($folder in $folders) {
            $fi++
            # Cập nhật text cho spinner nền (không tự ghi console -> không tranh chấp)
            if ($script:scanStatus) {
                $script:scanStatus.Text = ('{0} › {1} ({2}/{3}): {4}' -f $script:scanStatus.Prefix, $rootInfo.Label, $fi, $folders.Count, $folder.Name)
            }
            if ($systemFolders -contains $folder.Name) { continue }
            if ($rootInfo.Label.EndsWith('Local') -and $folder.Name -eq 'Programs') { continue }

            $folderLower = $folder.FullName.TrimEnd('\').ToLowerInvariant()
            $matched = $false
            foreach ($loc in $fp.Locations) {
                if ($loc -eq $folderLower -or $loc.StartsWith("$folderLower\") -or $folderLower.StartsWith("$loc\")) { $matched = $true; break }
            }
            if (-not $matched) { $matched = Test-NameMatchesInstalledApp -Name $folder.Name }
            if ($matched) { continue }

            $files = @(Get-ChildItem -LiteralPath $folder.FullName -Recurse -File -Force -ErrorAction SilentlyContinue)
            if ($files.Count -eq 0) {
                Add-Finding -Category 'Folders' -Name $folder.Name -Target $folder.FullName -Detail '完全空目录' -Severity 'Info' -Source ('空目录判定: 0 个文件；目录时间戳 ' + $folder.LastWriteTime.ToString('yyyy-MM-dd')) `
                    -RemoveKind 'RecycleDir' -RemoveData @{ Path = $folder.FullName }
                continue
            }
            $sizeMB = [math]::Round((($files | Measure-Object Length -Sum).Sum) / 1MB, 1)
            if ($sizeMB -lt $MinSizeMB) { continue }
            $lastUsed = $folder.LastWriteTime
            foreach ($f in $files) {
                if ($f.LastWriteTime -gt $lastUsed) { $lastUsed = $f.LastWriteTime }
                if ($f.LastAccessTime -gt $lastUsed) { $lastUsed = $f.LastAccessTime }
            }
            if ($lastUsed -lt $staleCutoff) {
                Add-Finding -Category 'Folders' -Name $folder.Name -Target $folder.FullName `
                    -Detail ("不匹配任何已安装应用；自 {0} 起未使用" -f $lastUsed.ToString('yyyy-MM-dd')) -Severity 'Medium' -SizeMB $sizeMB -Source ('目录最后使用时间戳: ' + $lastUsed.ToString('yyyy-MM-dd')) `
                    -RemoveKind 'RecycleDir' -RemoveData @{ Path = $folder.FullName }
            }
        }
    }
}


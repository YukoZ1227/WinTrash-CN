function Invoke-ScanShortcuts {
    $shell = New-Object -ComObject WScript.Shell
    $dirs = [System.Collections.Generic.List[string]]::new()
    $dirs.Add([Environment]::GetFolderPath('StartMenu'))
    $dirs.Add([Environment]::GetFolderPath('CommonStartMenu'))
    $dirs.Add([Environment]::GetFolderPath('Desktop'))
    $dirs.Add([Environment]::GetFolderPath('CommonDesktopDirectory'))
    # Multi-user: Start Menu + Desktop của các user khác
    foreach ($up in $script:otherUserProfiles) {
        $dirs.Add((Join-Path $up.Path 'AppData\Roaming\Microsoft\Windows\Start Menu'))
        $dirs.Add((Join-Path $up.Path 'Desktop'))
    }
    foreach ($dir in ($dirs | Select-Object -Unique)) {
        if (-not (Test-Path -LiteralPath $dir)) { continue }
        foreach ($lnkFile in (Get-ChildItem -LiteralPath $dir -Recurse -Filter '*.lnk' -File -ErrorAction SilentlyContinue)) {
            try {
                $target = $shell.CreateShortcut($lnkFile.FullName).TargetPath
                if ([string]::IsNullOrWhiteSpace($target)) { continue }
                $expanded = Expand-SafePath -Path $target
                if ($expanded) { $target = $expanded }
                if ($target -notmatch '^[A-Za-z]:\\') { continue }
                if ((Test-ExeMissing -ExePath $target) -and -not (Test-Path -LiteralPath $target -PathType Container)) {
                    Add-Finding -Category 'Shortcuts' -Name $lnkFile.Name -Target $target `
                        -Detail ("失效的快捷方式，位于 {0}" -f $lnkFile.DirectoryName) -Severity 'Medium' `
                        -RemoveKind 'RecycleFile' -RemoveData @{ Path = $lnkFile.FullName }
                }
            } catch {}
        }
    }
}


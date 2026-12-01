# ════════════════════════ DEV TRASH (Developer) ════════════════════════

function Invoke-ScanDevTrash {
    param([switch]$AsFindings)
    $localAppData = Get-SafeFolderPath -Name 'LocalAppData'
    $userProfile = Get-SafeFolderPath -Name 'UserProfile'
    $programData = Get-SafeFolderPath -Name 'ProgramData'
    $tempRoot = [string][Environment]::GetEnvironmentVariable('TEMP')
    $toolchains = @(
        @{ Name = 'Node.js / npm';  Command = 'npm';    Caches = @((Join-Path $localAppData 'npm-cache')); CleanCmd = 'npm cache clean --force' }
        @{ Name = 'pnpm';           Command = 'pnpm';   Caches = @((Join-Path $localAppData 'pnpm-cache'), (Join-Path $localAppData 'pnpm\store')); CleanCmd = 'pnpm store prune' }
        @{ Name = 'Yarn';           Command = 'yarn';   Caches = @((Join-Path $localAppData 'Yarn\Cache')); CleanCmd = 'yarn cache clean' }
        @{ Name = 'Bun';            Command = 'bun';    Caches = @((Join-Path $userProfile '.bun\install\cache')); CleanCmd = 'bun pm cache rm' }
        @{ Name = 'Python / pip';   Command = 'pip';    Caches = @((Join-Path $localAppData 'pip\cache')); CleanCmd = 'pip cache purge' }
        @{ Name = '.NET / NuGet';   Command = 'dotnet'; Caches = @((Join-Path $userProfile '.nuget\packages'), (Join-Path $localAppData 'NuGet')); CleanCmd = 'dotnet nuget locals all --clear' }
        @{ Name = 'Java / Gradle';  Command = 'gradle'; Caches = @((Join-Path $userProfile '.gradle\caches'), (Join-Path $userProfile '.gradle\daemon')); CleanCmd = 'gradle --stop 然后删除 .gradle\caches' }
        @{ Name = 'Java / Maven';   Command = 'mvn';    Caches = @((Join-Path $userProfile '.m2\repository')); CleanCmd = 'mvn dependency:purge-local-repository' }
        @{ Name = 'Go';             Command = 'go';     Caches = @((Join-Path $userProfile 'go\pkg\mod'), (Join-Path $localAppData 'go-build')); CleanCmd = 'go clean -modcache; go clean -cache' }
        @{ Name = 'Rust / Cargo';   Command = 'cargo';  Caches = @((Join-Path $userProfile '.cargo\registry'), (Join-Path $userProfile '.cargo\git')); CleanCmd = 'cargo cache -a' }
        @{ Name = 'Flutter / Dart'; Command = 'flutter';Caches = @((Join-Path $localAppData 'Pub\Cache')); CleanCmd = 'flutter pub cache clean' }
        @{ Name = 'PHP / Composer'; Command = 'composer';Caches = @((Join-Path $localAppData 'Composer')); CleanCmd = 'composer clear-cache' }
        @{ Name = 'Playwright';     Command = 'npx';    Caches = @((Join-Path $localAppData 'ms-playwright')); CleanCmd = 'npx playwright uninstall --all（小心）' }
        @{ Name = 'Chocolatey';     Command = 'choco';  Caches = @((Join-Path $tempRoot 'chocolatey'), (Join-Path $programData 'ChocolateyHttpCache')); CleanCmd = 'choco cache remove' }
        @{ Name = 'Scoop';          Command = 'scoop';  Caches = @((Join-Path $userProfile 'scoop\cache')); CleanCmd = 'scoop cache rm *' }
    )
    $installed = [System.Collections.Generic.List[object]]::new()
    $ti = 0
    foreach ($tc in $toolchains) {
        $ti++
        if ($script:scanStatus) {
            $script:scanStatus.Text = ('{0} › {1} ({2}/{3})' -f $script:scanStatus.Prefix, $tc.Name, $ti, $toolchains.Count)
        } else {
            Write-StatusLine ("  {0} DevTrash ({1}/{2}): {3}" -f (Get-SpinFrame), $ti, $toolchains.Count, $tc.Name)
        }
        $isInstalled = $null -ne (Get-Command $tc.Command -ErrorAction SilentlyContinue)
        $cacheSizeMB = 0.0
        $existing = [System.Collections.Generic.List[object]]::new()
        foreach ($cache in $tc.Caches) {
            $size = Get-DirSizeMB -Path $cache
            if ($size -ge 0) { $cacheSizeMB += $size; $existing.Add(@{ Path = $cache; SizeMB = $size }) }
        }
        if ($existing.Count -eq 0 -and -not $isInstalled) { continue }
        if ($isInstalled) {
            $installed.Add([PSCustomObject]@{ Name = $tc.Name; SizeMB = $cacheSizeMB; Caches = $existing; CleanCmd = $tc.CleanCmd })
        } elseif ($existing.Count -gt 0) {
            foreach ($c in $existing) {
                Add-Finding -Category 'DevTrash' -Name $tc.Name -Target $c.Path -SizeMB $c.SizeMB `
                    -Detail '该 toolchain 已不再安装——缓存属残留文件，可安全删除' -Severity 'High' `
                    -RemoveKind 'RecycleDir' -RemoveData @{ Path = $c.Path }
            }
        }
    }
    # In báo cáo qua cơ chế "nhường" của spinner nền (caller start spinner TRƯỚC khi
    # gọi hàm này, stop ở finally SAU khi return) - in thẳng sẽ bị frame spinner
    # 80ms vẽ đè lên dòng đang in -> báo cáo garbled/lệch cột (xác suất thấp nhưng thật)
    Invoke-WithSpinnerPaused -Handle $script:activeSpinner -Body {
        Write-StatusLine ("√ DevTrash: 已检查 {0} 个 toolchain" -f $toolchains.Count) -Color Green -Persist
        Write-Host ("[已安装] {0} 个 toolchain——请用官方命令清理（不自动删除）：" -f $installed.Count) -ForegroundColor Cyan
        foreach ($it in ($installed | Sort-Object SizeMB -Descending)) {
            $color = if ($it.SizeMB -gt 1024) { 'Yellow' } else { 'Gray' }
            Write-Host ("  • {0,-18} {1,8:N0} MB   → {2}" -f $it.Name, $it.SizeMB, $it.CleanCmd) -ForegroundColor $color
        }
    }
}

function Test-FindingNeedsAdmin {
    # Ước lượng mục này có cần Administrator để xóa không (để cảnh báo TRƯỚC khi làm)
    param($Finding)
    switch ($Finding.RemoveKind) {
        'Service'         { return $true }
        'Firewall'        { return $true }
        'DefenderPath'    { return $true }
        'DefenderProcess' { return $true }
        'Task'            { return ($Finding.RemoveData.TaskPath -eq '\') }   # task gốc thường của hệ thống
        'PathEntry'       { return ($Finding.RemoveData.Scope -eq 'Machine') }
        'RegValue'        { return ([string]$Finding.RemoveData.PSPath -match '^(HKLM:|Registry::HKEY_LOCAL_MACHINE|Registry::HKEY_USERS)') }
        'RegKey'          { return ([string]$Finding.RemoveData.PSPath -match '^(HKLM:|Registry::HKEY_LOCAL_MACHINE|Registry::HKEY_USERS)') }
        'RegKeyMulti'     { return [bool](@($Finding.RemoveData.Paths) | Where-Object { $_ -match '^(HKLM:|Registry::HKEY_LOCAL_MACHINE|Registry::HKEY_USERS)' }) }
        'ProtocolKey'     { return (Test-Path ("HKLM:\Software\Classes\{0}" -f $Finding.RemoveData.Name)) }
        'OfflineRegValue' { return $true }   # reg load/unload cần Administrator
        'RecycleDir'      {
            $p = [string]$Finding.RemoveData.Path
            $ownProfile = Get-SafeFolderPath -Name 'UserProfile'
            return ($p -match '^[A-Za-z]:\\(ProgramData|Program Files)') -or
                   ($p -match '^[A-Za-z]:\\Users\\' -and $ownProfile -and -not $p.StartsWith($ownProfile, [System.StringComparison]::OrdinalIgnoreCase))
        }
        'RecycleFile'     {
            $p = [string]$Finding.RemoveData.Path
            $ownProfile = Get-SafeFolderPath -Name 'UserProfile'
            return ($p -match '^[A-Za-z]:\\(ProgramData|Program Files)') -or
                   ($p -match '^[A-Za-z]:\\Users\\' -and $ownProfile -and -not $p.StartsWith($ownProfile, [System.StringComparison]::OrdinalIgnoreCase))
        }
        default           { return $false }
    }
}


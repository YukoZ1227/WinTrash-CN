# ════════════════════════ REMOVAL ENGINE ════════════════════════

function Remove-SelectedFindings {
    param([object[]]$Selected, [hashtable]$L, [scriptblock]$Progress = $null, [switch]$RestorePoint)
    # 防御：PS 5.1 的 ConvertFrom-Json 解析顶层 JSON 数组会返回单个 Object[]，
    # 若调用方未展开就传进来，整批项会被当成 1 个 finding 处理并触发空 Path 错误。
    $flatSelected = New-Object 'System.Collections.Generic.List[object]'
    foreach ($entry in @($Selected)) {
        if ($entry -is [array]) {
            foreach ($one in @($entry)) { if ($null -ne $one) { [void]$flatSelected.Add($one) } }
        } elseif ($null -ne $entry) {
            [void]$flatSelected.Add($entry)
        }
    }
    $Selected = $flatSelected.ToArray()
    Add-Type -AssemblyName Microsoft.VisualBasic
    $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $backupDir = Join-Path (Get-WtDataDir) "WinTrashBackups\$timestamp"
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    # [C4] Ghi snapshot 'truoc khi don' (chi doc, khong duoc lam that bai)
    $snapRoot = Join-Path (Get-WtDataDir) 'WinTrashSnapshots'
    try {
        [void](Save-SnapshotState -Root $snapRoot -Label 'pre-clean' -Items @($Selected) -Note $timestamp)
    } catch { }
    # [S4] 清理前系统还原点（opt-in）：早于任何实际改动；失败只警告、绝不阻断清理
    if ($RestorePoint) {
        $rp = Invoke-PreCleanRestorePoint
        if ($rp.Ok) {
            Write-Host '  √ 已创建系统还原点（WinTrash 清理前）' -ForegroundColor Green
            if ($null -ne $Progress) { & $Progress @{ Type = 'rp-ok' } }
        } else {
            Write-Host ('  ! 系统还原点未创建：' + $rp.Message + ' —— 清理继续（备份与快照仍可恢复）') -ForegroundColor Yellow
            if ($null -ne $Progress) { & $Progress @{ Type = 'rp-failed'; Message = [string]$rp.Message } }
        }
    }
    $log = [System.Collections.Generic.List[string]]::new()
    $ok = 0; $fail = 0
    $isAdmin = Test-IsAdmin
    $pathChanges = @{}   # gom các PathEntry theo scope để xử lý 1 lần
    # [M6] 结构化备份清单：服务配置 / 防火墙规则 / PATH 之外环境变量
    $backupExtras = @{
        Services = [System.Collections.Generic.List[object]]::new()
        Firewall = [System.Collections.Generic.List[object]]::new()
        EnvVars  = [System.Collections.Generic.List[object]]::new()
    }

    $idx = 0
    $total = $Selected.Count
    # Spinner nền quay đều suốt quá trình gỡ (mục xóa lâu không làm đứng hình);
    # các dòng kết quả √/× in qua cơ chế "nhường" để không tranh chấp console
    $removalSpinner = if ($null -ne $Progress) { $null } else { Start-ScanSpinner -Text $L.Cleaning }
    try {
    foreach ($f in $Selected) {
        $idx++
        if ($removalSpinner) { $removalSpinner.Hash.Text = ('[{0}/{1}] {2}: {3}' -f $idx, $total, $f.Category, $f.Name) }
        $deferOrSkip = $false
        try {
            switch ($f.RemoveKind) {
                'PathEntry' {
                    # LƯU Ý: không dùng 'continue' trong switch (nó không nhảy vòng foreach) - dùng cờ
                    $scope = $f.RemoveData.Scope
                    if (-not $pathChanges.ContainsKey($scope)) { $pathChanges[$scope] = [System.Collections.Generic.List[int]]::new() }
                    $pathChanges[$scope].Add([int]$f.RemoveData.Position)
                    $deferOrSkip = $true   # xử lý gộp ở cuối
                }
                'RecycleDir' {
                    # Thư mục vượt quota Recycle Bin bị shell xóa VĨNH VIỄN, im lặng, KHÔNG
                    # exception (OnlyErrorDialogs = FOF_NOCONFIRMATION) -> vhdx Docker/WSL hàng
                    # chục GB sẽ mất trắng. Thư mục lớn chuyển thẳng vào backup của lần dọn:
                    # cùng volume là rename tức thì, khác volume MoveDirectory tự copy+xóa
                    # (chậm nhưng giữ đúng lời hứa "mọi xóa đều backup").
                    $dirSizeMB = if ($f.SizeMB -gt 0) { $f.SizeMB } else { Get-DirSizeMB -Path $f.RemoveData.Path }
                    if ($dirSizeMB -gt 4096) {
                        $destDir = Join-Path $backupDir ("dir_{0}_{1}" -f $idx, (Split-Path $f.RemoveData.Path -Leaf))
                        [Microsoft.VisualBasic.FileIO.FileSystem]::MoveDirectory($f.RemoveData.Path, $destDir)
                    } else {
                        try {
                            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($f.RemoveData.Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
                        } catch {
                            # API Recycle Bin dở chứng (vd: "not supported") -> chuyển cả thư mục
                            # vào backup của lần dọn (vẫn hoàn tác được). Dùng MoveDirectory của VB
                            # vì Move-Item với THƯ MỤC không đi qua volume khác được trên PS 5.1
                            $destDir = Join-Path $backupDir ("dir_{0}_{1}" -f $idx, (Split-Path $f.RemoveData.Path -Leaf))
                            [Microsoft.VisualBasic.FileIO.FileSystem]::MoveDirectory($f.RemoveData.Path, $destDir)
                        }
                    }
                    if (Test-Path -LiteralPath $f.RemoveData.Path) { throw 'Thư mục vẫn còn (bị khóa?)' }
                }
                'RecycleFile' {
                    try {
                        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($f.RemoveData.Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
                    } catch {
                        # Fallback: copy file vào backup rồi xóa thẳng (fix "not supported" ở ProgramData)
                        $destFile = Join-Path $backupDir ("file_{0}_{1}" -f $idx, (Split-Path $f.RemoveData.Path -Leaf))
                        Copy-Item -LiteralPath $f.RemoveData.Path -Destination $destFile -Force -ErrorAction Stop
                        Remove-Item -LiteralPath $f.RemoveData.Path -Force -ErrorAction Stop
                    }
                }
                'ProtocolKey' {
                    # Xóa ở CẢ HAI hive thật (HKCU + HKLM Software\Classes), backup từng cái
                    $protoName = $f.RemoveData.Name
                    $safeProto = ($protoName -replace '[^\w\.-]', '_')
                    $deletedAny = $false
                    $protoErrors = [System.Collections.Generic.List[string]]::new()
                    foreach ($hivePair in @(
                        @{ PS = "HKCU:\Software\Classes\$protoName"; Reg = "HKEY_CURRENT_USER\Software\Classes\$protoName" },
                        @{ PS = "HKLM:\Software\Classes\$protoName"; Reg = "HKEY_LOCAL_MACHINE\Software\Classes\$protoName" })) {
                        if (-not (Test-Path -Path $hivePair.PS)) { continue }
                        & reg.exe export $hivePair.Reg (Join-Path $backupDir "protocol_$idx`_$safeProto.reg") /y | Out-Null
                        try {
                            Remove-Item -Path $hivePair.PS -Recurse -Force -ErrorAction Stop
                            $deletedAny = $true
                        } catch { $protoErrors.Add($_.Exception.Message) }
                    }
                    if ($protoErrors.Count -gt 0) {
                        if ($deletedAny) { throw ('已删除 1 个 hive，其余 hive 删除出错：' + ($protoErrors -join '; ')) }
                        throw ($protoErrors -join '; ')
                    }
                    if (-not $deletedAny) { throw '未在任何 hive 中找到该注册表项（可能已被提前删除？）' }
                }
                'RegValue' {
                    # Value đã biến mất (bản chiếu WOW64 / đã dọn trước đó) = mục tiêu đạt được -> OK
                    $existing = Get-ItemProperty -Path $f.RemoveData.PSPath -Name $f.RemoveData.Value -ErrorAction SilentlyContinue
                    if ($null -ne $existing) {
                        if ([string]$f.Category -eq 'EnvVars') {
                            $hive = if ([string]$f.RemoveData.PSPath -like 'HKLM:\*') { 'HKLM' } else { 'HKCU' }
                            $scope = if ($hive -eq 'HKLM') { 'Machine' } else { 'User' }
                            $rawVal = Get-RawRegValue -Hive $hive -SubKey ($f.RemoveData.PSPath -replace '^HK(LM|CU):\\', '') -ValueName ([string]$f.RemoveData.Value)
                            [void]$backupExtras.EnvVars.Add(@{
                                Scope = $scope; Name = [string]$f.RemoveData.Value
                                Value = [string]$rawVal; Kind = 'ExpandString'
                            })
                        }
                        $regExe = ConvertTo-RegExePath -PSPath $f.RemoveData.PSPath
                        $safe = ($f.Name -replace '[^\w\.-]', '_')
                        & reg.exe export $regExe (Join-Path $backupDir "regval_$idx`_$safe.reg") 2>$null /y | Out-Null
                        Remove-ItemProperty -Path $f.RemoveData.PSPath -Name $f.RemoveData.Value -Force -ErrorAction Stop
                    }
                }
                'RegValues' {
                    # 一次删同一个键下的多个值（如 ProxyEnable + ProxyServer）：先整键导出备份，再逐个删
                    $existingVals = @()
                    foreach ($vn in @($f.RemoveData.Values)) {
                        if ($null -ne (Get-ItemProperty -Path $f.RemoveData.PSPath -Name $vn -ErrorAction SilentlyContinue)) { $existingVals += [string]$vn }
                    }
                    if ($existingVals.Count -gt 0) {
                        $regExe = ConvertTo-RegExePath -PSPath $f.RemoveData.PSPath
                        $safe = ($f.Name -replace '[^\w\.-]', '_')
                        & reg.exe export $regExe (Join-Path $backupDir "regvals_$idx`_$safe.reg") 2>$null /y | Out-Null
                        foreach ($vn in $existingVals) {
                            Remove-ItemProperty -Path $f.RemoveData.PSPath -Name $vn -Force -ErrorAction Stop
                        }
                    }
                }
                'RegKey' {
                    # Key đã biến mất = mục tiêu đạt được -> OK, không báo lỗi
                    if (Test-Path -Path $f.RemoveData.PSPath) {
                        $regExe = ConvertTo-RegExePath -PSPath $f.RemoveData.PSPath
                        $safe = ($f.Name -replace '[^\w\.-]', '_')
                        & reg.exe export $regExe (Join-Path $backupDir "regkey_$idx`_$safe.reg") 2>$null /y | Out-Null
                        Remove-Item -Path $f.RemoveData.PSPath -Recurse -Force -ErrorAction Stop
                    }
                }
                'OfflineRegValue' {
                    # Run-key của user offline: nạp hive -> backup -> xóa value -> nhả hive
                    $od = $f.RemoveData
                    $safe = ($f.Name -replace '[^\w\.-]', '_')
                    $offlineResult = Invoke-WithOfflineHive -HivePath $od.Hive -Body {
                        & reg.exe export ("HKEY_USERS\{0}\{1}" -f $script:offlineMount, $od.SubKey) `
                            (Join-Path $backupDir "offline_$idx`_$safe.reg") 2>$null /y | Out-Null
                        $key = [Microsoft.Win32.Registry]::Users.OpenSubKey("$script:offlineMount\$($od.SubKey)", $true)
                        if ($null -eq $key) { return 'notfound' }
                        try { $key.DeleteValue($od.Value, $false) } finally { $key.Close() }
                        return 'ok'
                    }
                    if ($null -eq $offlineResult) { throw '无法加载 hive（该用户刚登录？请稍后再试）' }
                }
                'RegKeyMulti' {
                    # Một finding đại diện cho cùng key ở nhiều view registry (64-bit + WOW6432Node):
                    # xóa mọi view còn tồn tại; view đã biến mất (bản chiếu) thì bỏ qua êm
                    $safe = ($f.Name -replace '[^\w\.-]', '_')
                    $multiErrors = [System.Collections.Generic.List[string]]::new()
                    foreach ($regPath in @($f.RemoveData.Paths)) {
                        if (-not (Test-Path -Path $regPath)) { continue }
                        $regExe = ConvertTo-RegExePath -PSPath $regPath
                        & reg.exe export $regExe (Join-Path $backupDir "regkey_$idx`_$safe.reg") 2>$null /y | Out-Null
                        try { Remove-Item -Path $regPath -Recurse -Force -ErrorAction Stop }
                        catch { $multiErrors.Add($_.Exception.Message) }
                    }
                    if ($multiErrors.Count -gt 0) { throw ($multiErrors -join '; ') }
                }
                'Service' {
                    & reg.exe export ("HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\" + $f.RemoveData.Name) (Join-Path $backupDir "service_$($f.RemoveData.Name).reg") /y | Out-Null
                    # [M6] 记录启动类型 / 可执行路径 / 依赖，供回滚按配置还原（不自动拉起服务）
                    try {
                        $svcInfo = Get-CimInstance Win32_Service -Filter ("Name='{0}'" -f (([string]$f.RemoveData.Name) -replace "'", "''")) -ErrorAction Stop
                        if ($svcInfo) {
                            [void]$backupExtras.Services.Add(@{
                                Name = [string]$svcInfo.Name
                                DisplayName = [string]$svcInfo.DisplayName
                                Description = [string]$svcInfo.Description
                                StartMode = [string]$svcInfo.StartMode
                                PathName = [string]$svcInfo.PathName
                                StartName = [string]$svcInfo.StartName
                                Dependencies = @($svcInfo.Dependencies)
                            })
                        }
                    } catch { }
                    Stop-Service -Name $f.RemoveData.Name -Force -ErrorAction SilentlyContinue
                    & sc.exe delete $f.RemoveData.Name | Out-Null
                    if ($LASTEXITCODE -ne 0) { throw "sc delete 错误码 $LASTEXITCODE（需要管理员权限？）" }
                }
                'Task' {
                    $safe = ($f.RemoveData.TaskName -replace '[^\w\.-]', '_')
                    Export-ScheduledTask -TaskPath $f.RemoveData.TaskPath -TaskName $f.RemoveData.TaskName -ErrorAction SilentlyContinue |
                        Set-Content -LiteralPath (Join-Path $backupDir "task_$safe.xml") -Encoding Unicode
                    # Manifest để restore đúng TaskPath/TaskName gốc
                    Add-Content -LiteralPath (Join-Path $backupDir 'tasks_manifest.txt') `
                        -Value ("task_$safe.xml|{0}|{1}" -f $f.RemoveData.TaskPath, $f.RemoveData.TaskName) -Encoding UTF8
                    Unregister-ScheduledTask -TaskPath $f.RemoveData.TaskPath -TaskName $f.RemoveData.TaskName -Confirm:$false -ErrorAction SilentlyContinue
                    if (Get-ScheduledTask -TaskPath $f.RemoveData.TaskPath -TaskName $f.RemoveData.TaskName -ErrorAction SilentlyContinue) {
                        throw '计划任务仍存在（需要管理员权限？）'
                    }
                }
                'Firewall' {
                    $ruleName = [string]$f.RemoveData.RuleName
                    $rule = Get-NetFirewallRule -Name $ruleName -ErrorAction Stop
                    $rule | Out-String | Add-Content -LiteralPath (Join-Path $backupDir 'firewall_rules_info.txt')
                    # [M6] 结构化导出全部回建所需字段，供 New-NetFirewallRule 还原
                    try {
                        $appFilter = $rule | Get-NetFirewallApplicationFilter -ErrorAction SilentlyContinue
                        $portFilter = $rule | Get-NetFirewallPortFilter -ErrorAction SilentlyContinue
                        $addrFilter = $rule | Get-NetFirewallAddressFilter -ErrorAction SilentlyContinue
                        [void]$backupExtras.Firewall.Add(@{
                            Name = [string]$rule.Name
                            DisplayName = [string]$rule.DisplayName
                            Description = [string]$rule.Description
                            Direction = [string]$rule.Direction
                            Action = [string]$rule.Action
                            Enabled = [string]$rule.Enabled
                            Protocol = [string]$portFilter.Protocol
                            LocalPort = [string]$portFilter.LocalPort
                            RemotePort = [string]$portFilter.RemotePort
                            LocalAddress = [string]$addrFilter.LocalAddress
                            RemoteAddress = [string]$addrFilter.RemoteAddress
                            Program = [string]$appFilter.Program
                            Profile = [string]$rule.Profile
                            Group = [string]$rule.Group
                            ServiceName = [string]$rule.ServiceName
                            InterfaceType = [string]$rule.InterfaceType
                            EdgeTraversalPolicy = [string]$rule.EdgeTraversalPolicy
                        })
                    } catch { }
                    Remove-NetFirewallRule -Name $ruleName -ErrorAction Stop
                }
                'DefenderPath' {
                    if (-not $isAdmin) { throw 'Cần Administrator' }
                    Remove-MpPreference -ExclusionPath $f.RemoveData.Value -ErrorAction Stop
                }
                'DefenderProcess' {
                    if (-not $isAdmin) { throw 'Cần Administrator' }
                    Remove-MpPreference -ExclusionProcess $f.RemoveData.Value -ErrorAction Stop
                }
                default { $deferOrSkip = $true }
            }
            if ($deferOrSkip) { continue }
            # KHÔNG dùng GetNewClosure: nó buộc block vào dynamic module -> khi chạy
            # script kiểu `.\WinTrash.ps1` (hàm nằm ở script scope, không phải global
            # như khi chạy -File) thì module không thấy Write-StatusLine (issue #1).
            # Block thường giữ session state gốc -> hàm lẫn biến đều resolve đúng.
            Invoke-WithSpinnerPaused -Handle $removalSpinner -Body {
                Write-StatusLine ("  √ [{0}/{1}] [{2}] {3}" -f $idx, $total, $f.Category, $f.Name) -Color Green -Persist
            }
            $log.Add("OK   [$($f.Category)] $($f.Name) -> $($f.Target)")
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'clean-ok'; Index = $idx; Total = $total; Category = [string]$f.Category; Name = [string]$f.Name } }
        }
        catch {
            $errMsg = $_.Exception.Message
            Invoke-WithSpinnerPaused -Handle $removalSpinner -Body {
                Write-StatusLine ("  × [{0}/{1}] [{2}] {3} - {4}" -f $idx, $total, $f.Category, $f.Name, $errMsg) -Color Red -Persist
            }
            $log.Add("FAIL [$($f.Category)] $($f.Name) - $errMsg")
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'clean-fail'; Index = $idx; Total = $total; Category = [string]$f.Category; Name = [string]$f.Name; Message = [string]$errMsg } }
        }
    }
    } finally { Stop-ScanSpinner -Handle $removalSpinner }

    # Xử lý gộp các mục PATH (mỗi scope ghi lại 1 lần, backup raw trước)
    foreach ($scope in $pathChanges.Keys) {
        try {
            $subKey = if ($scope -eq 'Machine') { 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' } else { 'Environment' }
            $hive = if ($scope -eq 'Machine') { 'HKLM' } else { 'HKCU' }
            if ($scope -eq 'Machine' -and -not $isAdmin) { throw 'Cần Administrator cho PATH Machine' }
            $raw = Get-RawRegValue -Hive $hive -SubKey $subKey -ValueName 'Path'
            Set-Content -LiteralPath (Join-Path $backupDir "PATH_$scope.txt") -Value $raw -Encoding UTF8
            $entries = $raw -split ';'
            $keep = [System.Collections.Generic.List[string]]::new()
            for ($p = 0; $p -lt $entries.Count; $p++) {
                if ($pathChanges[$scope] -contains ($p + 1)) { continue }
                if ($entries[$p].Trim()) { $keep.Add($entries[$p].Trim().Trim('"')) }
            }
            $root = if ($hive -eq 'HKLM') { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }
            $key = $root.OpenSubKey($subKey, $true)
            try { $key.SetValue('Path', ($keep -join ';'), [Microsoft.Win32.RegistryValueKind]::ExpandString) } finally { $key.Close() }
            Write-Host ("  √ [Path] {0}: 已删除 {1} 项" -f $scope, $pathChanges[$scope].Count) -ForegroundColor Green
            $log.Add("OK   [Path] $scope - removed $($pathChanges[$scope].Count) entries")
            $ok += $pathChanges[$scope].Count
        } catch {
            Write-Host ("  × [Path] {0} - {1}" -f $scope, $_.Exception.Message) -ForegroundColor Red
            $log.Add("FAIL [Path] $scope - $($_.Exception.Message)")
            $fail += $pathChanges[$scope].Count
        }
    }

    # [M6] 写结构化备份清单（仅当本批次确有对应类型改动）
    foreach ($extra in @(
        @{ Name = 'services_manifest.json'; Items = $backupExtras.Services.ToArray() },
        @{ Name = 'firewall_rules.json';     Items = $backupExtras.Firewall.ToArray() },
        @{ Name = 'env_manifest.json';       Items = $backupExtras.EnvVars.ToArray() }
    )) {
        if ($extra.Items.Count -gt 0) {
            [void](Write-WtBackupManifest -Dir $backupDir -Name $extra.Name -Items $extra.Items)
        }
    }
    Set-Content -LiteralPath (Join-Path $backupDir 'cleanup.log') -Value $log -Encoding UTF8
    # [C4] Ghi snapshot 'sau khi don' de doi chieu
    try {
        [void](Save-SnapshotState -Root $snapRoot -Label 'post-clean' -Items @($Selected) -Note $timestamp)
    } catch { }
    Write-Host ''
    Write-Host ($L.CleanDone -f $ok, $fail, $backupDir) -ForegroundColor $(if ($fail) { 'Yellow' } else { 'Green' })
    if ($fail -gt 0) { Write-Host $L.NeedAdmin -ForegroundColor DarkGray }
    if ($null -ne $Progress) { & $Progress @{ Type = 'clean-done'; Ok = $ok; Fail = $fail; BackupDir = $backupDir } }
}


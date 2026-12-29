# ════════════════════════════ SNAPSHOT CENTER (C4) ════════════════════════════
# [WinTrash-CN][C4] 快照对比与回滚中心：清理前后系统状态快照 + 整批回滚。
# 本模块只做「状态采集 / 快照存取 / 差异对比 / 整批回滚」，不写 console —— GUI 与 CLI 共用。

function Get-SnapshotCategories {
    # 按类别统计数量（有序），用于快照里的小结与差异对比
    param([object[]]$Items)
    $map = [ordered]@{}
    foreach ($it in @($Items)) {
        if ($null -eq $it) { continue }
        $c = [string]$it.Category
        if (-not $map.Contains($c)) { $map[$c] = 0 }
        $map[$c] = [int]$map[$c] + 1
    }
    return $map
}

function Get-SnapshotFindingState {
    # 一组发现项的「状态摘要」：总数 / 占用 / 分类计数 / 稳定 ID 列表
    param([object[]]$Items)
    $list = @($Items | Where-Object { $null -ne $_ })
    $size = 0.0
    $ids = New-Object System.Collections.Generic.List[string]
    foreach ($it in $list) {
        $size += [double]$it.SizeMB
        [void]$ids.Add(('{0}|{1}|{2}' -f [string]$it.Category, [string]$it.Name, [string]$it.Target))
    }
    return [pscustomobject]@{
        Total = $list.Count
        SizeMB = [math]::Round($size, 1)
        Categories = Get-SnapshotCategories -Items $list
        Ids = $ids.ToArray()
    }
}

function Get-SnapshotSystemState {
    # 采集「系统状态」：PATH、服务数、计划任务数、防火墙规则数（只读）
    param([switch]$Light)
    $state = [ordered]@{ PathUser = ''; PathMachine = ''; Services = 0; Tasks = 0; Firewall = 0 }
    try { $state.PathUser = [string](Get-RawRegValue -Hive 'HKCU' -SubKey 'Environment' -ValueName 'Path') } catch { }
    try { $state.PathMachine = [string](Get-RawRegValue -Hive 'HKLM' -SubKey 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' -ValueName 'Path') } catch { }
    try { $state.Services = @(Get-Service -ErrorAction SilentlyContinue).Count } catch { }
    try { $state.Tasks = @(Get-ScheduledTask -ErrorAction SilentlyContinue).Count } catch { }
    if (-not $Light) {
        try { $state.Firewall = @(Get-NetFirewallRule -ErrorAction SilentlyContinue).Count } catch { }
    }
    return [pscustomobject]$state
}

function Save-SnapshotState {
    # 落一份快照到 WinTrashSnapshots/snap_*.json，返回摘要对象
    param([string]$Root, [string]$Label, [object[]]$Items, [string]$Note = '', [switch]$Light)
    if ([string]::IsNullOrWhiteSpace($Root)) { $Root = Join-Path (Get-WtDataDir) 'WinTrashSnapshots' }
    if (-not (Test-Path -LiteralPath $Root)) { New-Item -ItemType Directory -Path $Root -Force | Out-Null }
    $stamp = (Get-Date -Format 'yyyyMMdd_HHmmss')
    $snap = [pscustomobject]@{
        Schema = 'wintrash-snapshot/1'
        Stamp = $stamp
        Date = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
        Label = [string]$Label
        Note = [string]$Note
        Findings = Get-SnapshotFindingState -Items $Items
        System = Get-SnapshotSystemState -Light:$Light
    }
    $file = Join-Path $Root ("snap_{0}.json" -f $stamp)
    $snap | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $file -Encoding UTF8
    return [pscustomobject]@{
        Path = $file; Name = (Split-Path $file -Leaf); Date = $snap.Date; Label = [string]$Label
        Note = [string]$Note; Total = [int]$snap.Findings.Total; SizeMB = [double]$snap.Findings.SizeMB
    }
}

function Get-SnapshotList {
    # 列出全部快照（新的在前）；损坏文件自动跳过
    param([string]$Root)
    if ([string]::IsNullOrWhiteSpace($Root)) { $Root = Join-Path (Get-WtDataDir) 'WinTrashSnapshots' }
    $out = New-Object System.Collections.Generic.List[object]
    if (-not (Test-Path -LiteralPath $Root)) { return $out.ToArray() }
    foreach ($f in @(Get-ChildItem -LiteralPath $Root -Filter 'snap_*.json' -File -ErrorAction SilentlyContinue | Sort-Object Name -Descending)) {
        try {
            $d = Get-Content -LiteralPath $f.FullName -Raw | ConvertFrom-Json
            [void]$out.Add([pscustomobject]@{
                Path = $f.FullName; Name = $f.Name; Date = [string]$d.Date; Label = [string]$d.Label
                Note = [string]$d.Note; Total = [int]$d.Findings.Total; SizeMB = [double]$d.Findings.SizeMB
                PathUser = [string]$d.System.PathUser; PathMachine = [string]$d.System.PathMachine
                Services = [int]$d.System.Services; Tasks = [int]$d.System.Tasks; Firewall = [int]$d.System.Firewall
            })
        } catch { }
    }
    return $out.ToArray()
}

function Get-SnapshotDetail {
    # 读回单份快照的原始对象（对比用）
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    try { return (Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json) } catch { return $null }
}

function Compare-SnapshotState {
    # 对比两份快照：新增 / 消失 / 保留 + 系统状态变化
    param($Old, $New)
    $idsOld = @(@($Old.Findings.Ids) | ForEach-Object { [string]$_ })
    $idsNew = @(@($New.Findings.Ids) | ForEach-Object { [string]$_ })
    $added = New-Object System.Collections.Generic.List[string]
    foreach ($id in $idsNew) { if ($idsOld -notcontains $id) { [void]$added.Add($id) } }
    $removed = New-Object System.Collections.Generic.List[string]
    foreach ($id in $idsOld) { if ($idsNew -notcontains $id) { [void]$removed.Add($id) } }
    $sys = New-Object System.Collections.Generic.List[object]
    foreach ($k in @('PathUser', 'PathMachine', 'Services', 'Tasks', 'Firewall')) {
        $o = [string]$Old.System.$k
        $n = [string]$New.System.$k
        if ($o -ne $n) {
            [void]$sys.Add([pscustomobject]@{ Name = [string]$k; Old = $o; New = $n })
        }
    }
    $catAdded = [ordered]@{}
    foreach ($id in $added) { $c = ($id -split '\|')[0]; if (-not $catAdded.Contains($c)) { $catAdded[$c] = 0 }; $catAdded[$c] = [int]$catAdded[$c] + 1 }
    $catRemoved = [ordered]@{}
    foreach ($id in $removed) { $c = ($id -split '\|')[0]; if (-not $catRemoved.Contains($c)) { $catRemoved[$c] = 0 }; $catRemoved[$c] = [int]$catRemoved[$c] + 1 }
    return [pscustomobject]@{
        TotalOld = [int]$Old.Findings.Total; TotalNew = [int]$New.Findings.Total
        Added = $added.ToArray(); Removed = $removed.ToArray()
        Kept = [math]::Max(0, $idsOld.Count - $removed.Count)
        SystemChanges = $sys.ToArray()
        CategoryAdded = $catAdded; CategoryRemoved = $catRemoved
    }
}

function Remove-SnapshotState {
    # 删除一份快照文件
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    try { Remove-Item -LiteralPath $Path -Force -ErrorAction Stop; return $true } catch { return $false }
}

function Get-BackupBatchInfo {
    # 备份批次清单：可整批回滚的清理记录
    param([string]$Root)
    if ([string]::IsNullOrWhiteSpace($Root)) { $Root = Join-Path (Get-WtDataDir) 'WinTrashBackups' }
    $out = New-Object System.Collections.Generic.List[object]
    if (-not (Test-Path -LiteralPath $Root)) { return $out.ToArray() }
    foreach ($d in @(Get-ChildItem -LiteralPath $Root -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)) {
        $files = @(Get-ChildItem -LiteralPath $d.FullName -File -Recurse -ErrorAction SilentlyContinue)
        $bytes = 0.0
        foreach ($f in $files) { $bytes += [double]$f.Length }
        $reg = @($files | Where-Object { $_.Extension -eq '.reg' }).Count
        $xml = @($files | Where-Object { $_.Extension -eq '.xml' }).Count
        $logFile = Join-Path $d.FullName 'cleanup.log'
        $items = 0
        if (Test-Path -LiteralPath $logFile) {
            try { $items = @((Get-Content -LiteralPath $logFile) | Where-Object { $_ -match '^OK' }).Count } catch { $items = 0 }
        }
        [void]$out.Add([pscustomobject]@{
            Dir = $d.FullName; Name = $d.Name; Files = $files.Count; Reg = $reg; Tasks = $xml
            Items = $items; SizeMB = [math]::Round($bytes / 1MB, 1); HasLog = (Test-Path -LiteralPath $logFile)
        })
    }
    return $out.ToArray()
}

function Invoke-BatchRollback {
    # 整批回滚：把一个备份目录里的注册表 / 计划任务 / PATH 全部还原
    param([string]$Dir, [scriptblock]$Progress = $null)
    $ok = 0; $fail = 0
    if ([string]::IsNullOrWhiteSpace($Dir) -or -not (Test-Path -LiteralPath $Dir)) {
        return [pscustomobject]@{ Ok = 0; Fail = 1; Detail = 'missing-dir' }
    }
    foreach ($regFile in @(Get-ChildItem -LiteralPath $Dir -Filter '*.reg' -File -ErrorAction SilentlyContinue)) {
        try {
            & reg.exe import $regFile.FullName 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { $ok++ } else { $fail++ }
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = (('OK   ' + [string]$regFile.Name)) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL ' + [string]$regFile.Name) } }
        }
    }
    $manifest = Join-Path $Dir 'tasks_manifest.txt'
    if (Test-Path -LiteralPath $manifest) {
        foreach ($line in @(Get-Content -LiteralPath $manifest)) {
            $parts = @([string]$line -split '\|')
            if ($parts.Count -lt 3) { continue }
            $xmlPath = Join-Path $Dir $parts[0]
            if (-not (Test-Path -LiteralPath $xmlPath)) { continue }
            try {
                Register-ScheduledTask -Xml (Get-Content -LiteralPath $xmlPath -Raw) -TaskPath $parts[1] -TaskName $parts[2] -Force -ErrorAction Stop | Out-Null
                $ok++
                if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   task ' + $parts[1] + $parts[2]) } }
            } catch {
                $fail++
                if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL task ' + $parts[2]) } }
        }
    }
    }
    foreach ($scope in @('Machine', 'User')) {
        $pathFile = Join-Path $Dir ('PATH_' + $scope + '.txt')
        if (-not (Test-Path -LiteralPath $pathFile)) { continue }
        try {
            $raw = (Get-Content -LiteralPath $pathFile -Raw).TrimEnd([char]13, [char]10)
            $subKey = 'Environment'
            if ($scope -eq 'Machine') { $subKey = 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' }
            $root = [Microsoft.Win32.Registry]::CurrentUser
            if ($scope -eq 'Machine') { $root = [Microsoft.Win32.Registry]::LocalMachine }
            $key = $root.OpenSubKey($subKey, $true)
            try { $key.SetValue('Path', $raw, [Microsoft.Win32.RegistryValueKind]::ExpandString) } finally { $key.Close() }
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   PATH ' + $scope) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL PATH ' + $scope) } }
        }
    }
    return [pscustomobject]@{ Ok = $ok; Fail = $fail }
}

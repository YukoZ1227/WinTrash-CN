# ════════════════════════ [M8] 备份治理（保留策略 / 归档 / 迁移包） ════════════════════════
# 纯逻辑模块：不自动删除任何东西；建议清理只是标记，删除 / 归档都必须由用户确认触发。
$script:BackupDefaultKeep = 5
$script:BackupDefaultDays = 30

function Get-BackupPolicy {
    # 保留策略：最近 Keep 份 或 Days 天内（任一满足即保留）；可在 wintrash.gui.json 手改 BackupKeep / BackupDays
    param([string]$PrefsFile = '')
    $keep = $script:BackupDefaultKeep
    $days = $script:BackupDefaultDays
    if ($PrefsFile -and (Test-Path -LiteralPath $PrefsFile)) {
        try {
            $raw = Get-Content -LiteralPath $PrefsFile -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($null -ne $raw) {
                if ($null -ne $raw.BackupKeep) {
                    $k = 0
                    if ([int]::TryParse([string]$raw.BackupKeep, [ref]$k) -and $k -ge 1 -and $k -le 100) { $keep = $k }
                }
                if ($null -ne $raw.BackupDays) {
                    $d = 0
                    if ([int]::TryParse([string]$raw.BackupDays, [ref]$d) -and $d -ge 1 -and $d -le 3650) { $days = $d }
                }
            }
        } catch { }
    }
    return @{ Keep = $keep; Days = $days }
}

function Get-BackupArchiveDate {
    # 批次名 yyyyMMdd_HHmmss -> DateTime；解析失败返回 $null
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return $null }
    try {
        return [datetime]::ParseExact(([string]$Name).Trim(), 'yyyyMMdd_HHmmss', [System.Globalization.CultureInfo]::InvariantCulture)
    } catch { return $null }
}

function Get-BackupRetention {
    # 输入批次（含 Name / Date）；返回 @{ Suggested = 建议清理（旧->新）; Kept = 保留 }
    param([object[]]$Batches, [int]$Keep = 5, [int]$Days = 30, [datetime]$Now = (Get-Date))
    $suggested = [System.Collections.Generic.List[string]]::new()
    $kept = [System.Collections.Generic.List[string]]::new()
    $list = [System.Collections.Generic.List[object]]::new()
    foreach ($b in @($Batches)) {
        if ($null -eq $b) { continue }
        $d = $b.Date
        if ($d -isnot [datetime]) {
            $parsed = Get-BackupArchiveDate -Name ([string]$b.Name)
            if ($null -eq $parsed) { continue }
            $d = $parsed
        }
        [void]$list.Add([pscustomobject]@{ Name = [string]$b.Name; Date = [datetime]$d })
    }
    $ordered = @($list.ToArray() | Sort-Object -Property @{ Expression = { $_.Date }; Descending = $true }, @{ Expression = { $_.Name }; Descending = $true })
    for ($i = 0; $i -lt $ordered.Count; $i++) {
        $name = [string]$ordered[$i].Name
        $ageDays = ($Now - [datetime]$ordered[$i].Date).TotalDays
        $keepByCount = ($i -lt $Keep)
        $keepByAge = ($ageDays -lt $Days)
        if ($keepByCount -or $keepByAge) { [void]$kept.Add($name) } else { [void]$suggested.Add($name) }
    }
    $sug = @($suggested.ToArray() | Sort-Object)
    return @{ Suggested = $sug; Kept = $kept.ToArray() }
}

function Get-BackupGovernance {
    # 扫描备份根目录：批次（目录）+ 归档（*.zip），附保留建议、体积统计
    param([string]$Root, [string]$PrefsFile = '', [datetime]$Now = (Get-Date))
    if ([string]::IsNullOrWhiteSpace($Root)) { $Root = Join-Path (Get-WtDataDir) 'WinTrashBackups' }
    $policy = Get-BackupPolicy -PrefsFile $PrefsFile
    $batchList = [System.Collections.Generic.List[object]]::new()
    $zips = [System.Collections.Generic.List[object]]::new()
    $totalBytes = 0.0
    if (Test-Path -LiteralPath $Root) {
        foreach ($z in @(Get-ChildItem -LiteralPath $Root -Filter '*.zip' -File -ErrorAction SilentlyContinue)) {
            $totalBytes += [double]$z.Length
            [void]$zips.Add([pscustomobject]@{
                Name = [string]$z.Name; Path = [string]$z.FullName
                Bytes = [double]$z.Length; MB = [math]::Round([double]$z.Length / 1MB, 1)
                Date = [datetime]$z.LastWriteTime; DateText = $z.LastWriteTime.ToString('yyyy-MM-dd HH:mm')
            })
        }
        foreach ($d in @(Get-ChildItem -LiteralPath $Root -Directory -ErrorAction SilentlyContinue)) {
            $dt = Get-BackupArchiveDate -Name $d.Name
            if ($null -eq $dt) { $dt = [datetime]$d.LastWriteTime }
            $files = @(Get-ChildItem -LiteralPath $d.FullName -File -Recurse -ErrorAction SilentlyContinue)
            $bytes = 0.0
            foreach ($f in $files) { $bytes += [double]$f.Length }
            $totalBytes += $bytes
            [void]$batchList.Add([pscustomobject]@{
                Name = [string]$d.Name; Dir = [string]$d.FullName; Date = [datetime]$dt
                DateText = $dt.ToString('yyyy-MM-dd HH:mm'); Files = $files.Count
                Bytes = $bytes; MB = [math]::Round($bytes / 1MB, 1)
                AgeDays = [math]::Max(0, [math]::Round(($Now - $dt).TotalDays, 0))
                Suggested = $false; KeepFlag = $false
                ZipPath = (Join-Path $Root ($d.Name + '.zip'))
                HasZip = (Test-Path -LiteralPath (Join-Path $Root ($d.Name + '.zip')) -PathType Leaf)
            })
        }
    }
    $batches = @($batchList.ToArray() | Sort-Object -Property @{ Expression = { $_.Name }; Descending = $true })
    $ret = Get-BackupRetention -Batches $batches -Keep ([int]$policy.Keep) -Days ([int]$policy.Days) -Now $Now
    $sugSet = @{}
    foreach ($n in @($ret.Suggested)) { $sugSet[[string]$n] = $true }
    foreach ($b in $batches) {
        if ($sugSet.ContainsKey([string]$b.Name)) { $b.Suggested = $true } else { $b.KeepFlag = $true }
    }
    $zipTotal = 0.0
    foreach ($z in $zips) { $zipTotal += [double]$z.Bytes }
    return [pscustomobject]@{
        Batches = $batches
        Zips = @($zips.ToArray() | Sort-Object -Property @{ Expression = { $_.Name }; Descending = $true })
        Policy = $policy
        TotalMB = [math]::Round($totalBytes / 1MB, 1)
        ZipMB = [math]::Round($zipTotal / 1MB, 1)
        BatchCount = $batches.Count
        ZipCount = $zips.Count
    }
}

function Get-BackupDirStats {
    param([string]$Dir)
    $bytes = 0.0; $count = 0
    if (Test-Path -LiteralPath $Dir) {
        foreach ($f in @(Get-ChildItem -LiteralPath $Dir -File -Recurse -ErrorAction SilentlyContinue)) {
            $bytes += [double]$f.Length; $count++
        }
    }
    return @{ Files = $count; Bytes = $bytes }
}

function Invoke-BackupArchive {
    # 批次目录 -> <批次名>.zip：校验 zip 条目数 == 原文件数后才删除原目录；失败保留原目录
    param([string]$BatchDir, [string]$ZipPath, [scriptblock]$Progress = $null)
    if ([string]::IsNullOrWhiteSpace($BatchDir) -or -not (Test-Path -LiteralPath $BatchDir -PathType Container)) {
        return @{ Ok = $false; Error = 'batch dir missing'; Name = ''; Files = 0; Bytes = 0.0; ZipPath = $ZipPath }
    }
    if ([string]::IsNullOrWhiteSpace($ZipPath)) { $ZipPath = ($BatchDir.TrimEnd('\') + '.zip') }
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
    $st = Get-BackupDirStats -Dir $BatchDir
    $name = Split-Path $BatchDir -Leaf
    if ($null -ne $Progress) { & $Progress @{ Type = 'backup-op-progress'; Text = ('archiving ' + $name) } }
    $created = $false
    try {
        if (Test-Path -LiteralPath $ZipPath) { throw ('zip already exists: ' + $ZipPath) }
        [System.IO.Compression.ZipFile]::CreateFromDirectory($BatchDir, $ZipPath, [System.IO.Compression.CompressionLevel]::Optimal, $false)
        $created = $true
        $zip = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
        try { $entries = @($zip.Entries).Count } finally { $zip.Dispose() }
        if ($entries -ne [int]$st.Files) { throw ('zip entry count mismatch: {0} != {1}' -f $entries, [int]$st.Files) }
        Remove-Item -LiteralPath $BatchDir -Recurse -Force -ErrorAction Stop
        return @{ Ok = $true; Error = ''; Name = $name; Files = [int]$st.Files; Bytes = [double]$st.Bytes; ZipPath = $ZipPath; Entries = $entries }
    } catch {
        if ($created -and (Test-Path -LiteralPath $ZipPath)) { try { Remove-Item -LiteralPath $ZipPath -Force -ErrorAction SilentlyContinue } catch { } }
        return @{ Ok = $false; Error = [string]$_.Exception.Message; Name = $name; Files = [int]$st.Files; Bytes = [double]$st.Bytes; ZipPath = $ZipPath }
    }
}

function Remove-BackupBatch {
    # 删除单个批次目录（尽量走回收站；失败回退永久删除）
    param([string]$Dir)
    if ([string]::IsNullOrWhiteSpace($Dir) -or -not (Test-Path -LiteralPath $Dir)) {
        return @{ Ok = $false; Error = 'batch dir missing'; Bytes = 0.0; Name = '' }
    }
    $name = Split-Path $Dir -Leaf
    $st = Get-BackupDirStats -Dir $Dir
    try {
        Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction SilentlyContinue
        try {
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($Dir, 'OnlyErrorDialogs', 'SendToRecycleBin')
        } catch {
            Remove-Item -LiteralPath $Dir -Recurse -Force -ErrorAction Stop
        }
        if (Test-Path -LiteralPath $Dir) { throw 'directory still exists' }
        return @{ Ok = $true; Error = ''; Bytes = [double]$st.Bytes; Name = $name }
    } catch {
        return @{ Ok = $false; Error = [string]$_.Exception.Message; Bytes = 0.0; Name = $name }
    }
}

function Remove-BackupZip {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
        return @{ Ok = $false; Error = 'zip missing'; Bytes = 0.0; Name = '' }
    }
    $name = Split-Path $Path -Leaf
    $bytes = 0.0
    try { $bytes = [double](Get-Item -LiteralPath $Path).Length } catch { $bytes = 0.0 }
    try {
        Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction SilentlyContinue
        try {
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
        } catch {
            Remove-Item -LiteralPath $Path -Force -ErrorAction Stop
        }
        if (Test-Path -LiteralPath $Path) { throw 'zip still exists' }
        return @{ Ok = $true; Error = ''; Bytes = $bytes; Name = $name }
    } catch {
        return @{ Ok = $false; Error = [string]$_.Exception.Message; Bytes = 0.0; Name = $name }
    }
}

function New-MigrationPackage {
    # 导出迁移包：WinTrashSnapshots + 数据文件（可选含 WinTrashBackups）；只导出不导入
    param([string]$Root, [string]$Dest, [switch]$IncludeBackups, [scriptblock]$Progress = $null)
    if ([string]::IsNullOrWhiteSpace($Root)) { $Root = $PSScriptRoot }
    if ([string]::IsNullOrWhiteSpace($Dest)) { $Dest = (Join-Path $Root ('WinTrashMigrate_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.zip')) }
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
    $items = [System.Collections.Generic.List[object]]::new()
    foreach ($dirName in @('WinTrashSnapshots')) {
        $d = Join-Path $Root $dirName
        if (Test-Path -LiteralPath $d) {
            foreach ($f in @(Get-ChildItem -LiteralPath $d -File -Recurse -ErrorAction SilentlyContinue)) {
                $rel = $dirName + '\' + $f.FullName.Substring($d.TrimEnd('\').Length + 1)
                [void]$items.Add(@{ Rel = $rel; Full = $f.FullName })
            }
        }
    }
    if ($IncludeBackups) {
        $d = Join-Path $Root 'WinTrashBackups'
        if (Test-Path -LiteralPath $d) {
            foreach ($f in @(Get-ChildItem -LiteralPath $d -File -Recurse -ErrorAction SilentlyContinue)) {
                $rel = 'WinTrashBackups\' + $f.FullName.Substring($d.TrimEnd('\').Length + 1)
                [void]$items.Add(@{ Rel = $rel; Full = $f.FullName })
            }
        }
    }
    foreach ($fileName in @('wintrash.ignore.json', 'wintrash.cn-rules.json', 'wintrash.schedule.json', 'wintrash.gui.json')) {
        $full = Join-Path $Root $fileName
        if (Test-Path -LiteralPath $full -PathType Leaf) { [void]$items.Add(@{ Rel = $fileName; Full = $full }) }
    }
    if ($items.Count -eq 0) {
        return @{ Ok = $false; Error = 'nothing to export'; Path = $Dest; Files = 0; Bytes = 0.0 }
    }
    $zip = $null
    $created = $false
    try {
        if (Test-Path -LiteralPath $Dest) { throw ('destination exists: ' + $Dest) }
        $zip = [System.IO.Compression.ZipFile]::Open($Dest, [System.IO.Compression.ZipArchiveMode]::Create)
        $created = $true
        $files = 0; $bytes = 0.0
        foreach ($it in $items) {
            $entryName = ([string]$it.Rel).Replace('\', '/')
            $len = 0.0
            try { $len = [double](Get-Item -LiteralPath ([string]$it.Full)).Length } catch { $len = 0.0 }
            [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, [string]$it.Full, $entryName, [System.IO.Compression.CompressionLevel]::Optimal)
            $files++; $bytes += $len
            if ($null -ne $Progress) { & $Progress @{ Type = 'backup-op-progress'; Text = ('packing ' + $entryName) } }
        }
        $zip.Dispose(); $zip = $null
        return @{ Ok = $true; Error = ''; Path = $Dest; Files = $files; Bytes = $bytes }
    } catch {
        if ($null -ne $zip) { try { $zip.Dispose() } catch { } }
        if ($created -and (Test-Path -LiteralPath $Dest)) { try { Remove-Item -LiteralPath $Dest -Force -ErrorAction SilentlyContinue } catch { } }
        return @{ Ok = $false; Error = [string]$_.Exception.Message; Path = $Dest; Files = 0; Bytes = 0.0 }
    }
}

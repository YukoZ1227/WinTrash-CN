# ════════════════════════════ [M1] SPACE ANALYSIS (只读统计 + 可选定向清理) ════════════════════════════
# 独立按需模块：不进入 $scanModules，默认全量扫描耗时与 v1.9.1 持平。
# 统计 9 类系统/缓存占用 + 最大文件 Top N（约 10 秒预算，超时即停止并标注 Truncated）。
# 只读统计；只有 UserTemp / WindowsTemp / CrashDumps 中超过 24 小时的文件可勾选，
# 且必须走既有确认面板 / 备份 / 回收站管线（Remove-SelectedFindings），不提供一键全清。

function Get-SpaceCategories {
    $win = Get-SafeFolderPath -Name 'SystemRoot'
    $local = Get-SafeFolderPath -Name 'LocalAppData'
    $prog = Get-SafeFolderPath -Name 'ProgramData'
    return @(
        [pscustomobject]@{
            Id = 'UserTemp'; Cleanable = $true; HintOnly = $false
            Paths = @($env:TEMP)
            Label = '我的软件临时文件'
        }
        [pscustomobject]@{
            Id = 'WindowsTemp'; Cleanable = $true; HintOnly = $false
            Paths = @((Join-Path $win 'Temp'))
            Label = 'Windows 系统临时文件'
        }
        [pscustomobject]@{
            Id = 'CrashDumps'; Cleanable = $true; HintOnly = $false
            Paths = @((Join-Path $local 'CrashDumps'))
            Label = '程序崩溃记录'
        }
        [pscustomobject]@{
            Id = 'WinUpdate'; Cleanable = $false; HintOnly = $false
            Paths = @((Join-Path $win 'SoftwareDistribution\Download'))
            Label = '系统更新下载包'
        }
        [pscustomobject]@{
            Id = 'DeliveryOpt'; Cleanable = $false; HintOnly = $false
            Paths = @((Join-Path $win 'SoftwareDistribution\DeliveryOptimization'))
            Label = '系统更新共享缓存'
        }
        [pscustomobject]@{
            Id = 'ThumbCache'; Cleanable = $false; HintOnly = $false
            Paths = @((Join-Path $local 'Microsoft\Windows\Explorer'))
            Label = '图片和图标缩略图'
        }
        [pscustomobject]@{
            Id = 'CbsLogs'; Cleanable = $false; HintOnly = $false
            Paths = @((Join-Path $win 'Logs\CBS'))
            Label = '系统安装日志'
        }
        [pscustomobject]@{
            Id = 'Prefetch'; Cleanable = $false; HintOnly = $false
            Paths = @((Join-Path $win 'Prefetch'))
            Label = '程序启动预读记录'
        }
        [pscustomobject]@{
            Id = 'SysHints'; Cleanable = $false; HintOnly = $true
            Paths = @((Join-Path $win 'hiberfil.sys'), (Join-Path $win 'Windows.old'), (Join-Path $prog 'Microsoft\Windows\WER'))
            Label = '休眠文件和旧系统备份'
        }
    )
}

function Get-SpaceCleanableCategoryIds {
    return @('UserTemp', 'WindowsTemp', 'CrashDumps')
}

function Get-SpaceSelectionSummary {
    # 汇总已选可清理类别的旧文件数与体积（只用统计缓存，不重新扫盘）
    param($Categories = $null, [hashtable]$Selected = $null)
    $files = 0; $mb = 0.0
    $items = New-Object System.Collections.Generic.List[object]
    foreach ($c in @($Categories)) {
        if ($null -eq $c) { continue }
        if (-not [bool]$c.Cleanable) { continue }
        if ([int]$c.OldFiles -le 0) { continue }
        $id = [string]$c.Id
        if ($null -eq $Selected -or -not $Selected.ContainsKey($id) -or -not [bool]$Selected[$id]) { continue }
        $files += [int]$c.OldFiles
        $mb += [double]$c.OldSizeMB
        [void]$items.Add($c)
    }
    return [pscustomobject]@{
        Files = $files
        SizeMB = [math]::Round($mb, 1)
        Categories = $items.ToArray()
        Count = $items.Count
        HasSelection = ($files -gt 0)
    }
}

function Get-SpaceCategoryLabel {
    # 把内部类别 ID 翻成用户看得懂的名称（7 语言文案表，缺键时回退中文默认名）
    param([string]$Id, [hashtable]$L = $null)
    $map = @{
        UserTemp = 'SpaceCatUserTemp'; WindowsTemp = 'SpaceCatWindowsTemp'
        CrashDumps = 'SpaceCatCrashDumps'; WinUpdate = 'SpaceCatWinUpdate'
        DeliveryOpt = 'SpaceCatDeliveryOpt'; ThumbCache = 'SpaceCatThumbCache'
        CbsLogs = 'SpaceCatCbsLogs'; Prefetch = 'SpaceCatPrefetch'
        SysHints = 'SpaceCatSysHints'
    }
    if ($null -ne $L -and $map.ContainsKey($Id) -and $L.ContainsKey($map[$Id])) {
        return [string]$L[$map[$Id]]
    }
    foreach ($c in @(Get-SpaceCategories)) {
        if ([string]$c.Id -eq $Id) { return [string]$c.Label }
    }
    return $Id
}

function Get-SpaceDirStats {
    # 广度优先遍历单个目录：共享预算 + 文件数上限，超时/超限立即停止并标记 Truncated。
    # 收集遍历过程中最大的 TopN 文件（只保留固定 N 项，避免内存膨胀）。
    param(
        [string]$Path,
        [double]$BudgetSeconds = 10.0,
        [int]$MaxFiles = 8000,
        [Nullable[datetime]]$OlderThan = $null,
        [int]$TopN = 20,
        [System.Diagnostics.Stopwatch]$Clock = $null,
        [double]$Deadline = 10.0,
        [System.Collections.Generic.List[object]]$TopSink = $null,
        [string]$Category = ''
    )
    $files = 0; $bytes = 0.0; $oldFiles = 0; $oldBytes = 0.0
    $truncated = $false
    $ownClock = $false
    if ($null -eq $Clock) { $Clock = [System.Diagnostics.Stopwatch]::StartNew(); $ownClock = $true }
    if (-not (Test-Path -LiteralPath $Path -ErrorAction SilentlyContinue)) {
        return [pscustomobject]@{ Path = $Path; Files = 0; Bytes = 0.0; SizeMB = 0.0; OldFiles = 0; OldBytes = 0.0; OldSizeMB = 0.0; Truncated = $false }
    }
    $queue = [System.Collections.Generic.Queue[string]]::new()
    $queue.Enqueue($Path)
    while ($queue.Count -gt 0) {
        if ($Clock.Elapsed.TotalSeconds -ge $Deadline -or $files -ge $MaxFiles) { $truncated = $true; break }
        $dir = $queue.Dequeue()
        try {
            foreach ($f in [System.IO.Directory]::EnumerateFiles($dir, '*', [System.IO.SearchOption]::TopDirectoryOnly)) {
                $files++
                try {
                    $fi = [System.IO.FileInfo]::new($f)
                    $len = [double]$fi.Length
                    $bytes += $len
                    $isOld = ($null -ne $OlderThan -and $fi.LastWriteTime -lt $OlderThan)
                    if ($isOld) { $oldFiles++; $oldBytes += $len }
                    if ($null -ne $TopSink -and $len -gt 0) {
                        [void](Add-SpaceTopFile -Sink $TopSink -Path $f -Length $len -Category $Category -Cleanable $isOld -TopN $TopN)
                    }
                } catch { }
                if ($files -ge $MaxFiles -or $Clock.Elapsed.TotalSeconds -ge $Deadline) { $truncated = $true; break }
            }
            if ($truncated) { break }
            foreach ($d in [System.IO.Directory]::EnumerateDirectories($dir, '*', [System.IO.SearchOption]::TopDirectoryOnly)) {
                $queue.Enqueue($d)
            }
        } catch { }
    }
    return [pscustomobject]@{
        Path = $Path; Files = $files; Bytes = $bytes
        SizeMB = [math]::Round($bytes / 1MB, 1)
        OldFiles = $oldFiles; OldBytes = $oldBytes; OldSizeMB = [math]::Round($oldBytes / 1MB, 1)
        Truncated = $truncated
    }
}

function Add-SpaceTopFile {
    # 固定容量 TopN 列表：按字节降序插入，超出直接丢弃最小项
    param([System.Collections.Generic.List[object]]$Sink, [string]$Path, [double]$Length,
          [string]$Category, [bool]$Cleanable, [int]$TopN = 20)
    $i = 0
    while ($i -lt $Sink.Count -and [double]$Sink[$i].Bytes -ge $Length) { $i++ }
    if ($i -ge $TopN) { return $false }
    $item = [pscustomobject]@{
        Path = $Path; Bytes = $Length; SizeMB = [math]::Round($Length / 1MB, 1)
        Category = $Category; Cleanable = $Cleanable
    }
    if ($i -lt $Sink.Count) { $Sink.Insert($i, $item) } else { $Sink.Add($item) }
    while ($Sink.Count -gt $TopN) { $Sink.RemoveAt($Sink.Count - 1) }
    return $true
}

function Get-SpaceHintStats {
    # 仅提示项（休眠文件 / Windows.old / WER）：只看存在与大小，不递归
    param([string[]]$Paths, [System.Diagnostics.Stopwatch]$Clock = $null, [double]$Deadline = 10.0)
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($p in @($Paths)) {
        if (-not $p -or -not (Test-Path -LiteralPath $p -ErrorAction SilentlyContinue)) { continue }
        if ($null -ne $Clock -and $Clock.Elapsed.TotalSeconds -ge $Deadline) { break }
        try {
            $it = Get-Item -LiteralPath $p -Force -ErrorAction Stop
            $mb = if ($it.PSIsContainer) { [double](Get-SpaceDirStats -Path $p -Clock $Clock -Deadline $Deadline -MaxFiles 2000 -TopN 0 -TopSink $null).SizeMB } else { [math]::Round([double]$it.Length / 1MB, 1) }
            [void]$out.Add([pscustomobject]@{ Path = $p; SizeMB = $mb; Kind = $(if ($it.PSIsContainer) { 'Dir' } else { 'File' }) })
        } catch { }
    }
    return $out.ToArray()
}

function Get-SpaceAnalysis {
    param([double]$BudgetSeconds = 10.0, [int]$TopN = 20, [int]$CleanHours = 24, [hashtable]$L = $null)
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $deadline = [double]$BudgetSeconds
    $cutoff = (Get-Date).AddHours(-1 * [int]$CleanHours)
    $topSink = [System.Collections.Generic.List[object]]::new()
    $cats = New-Object System.Collections.Generic.List[object]
    $anyTruncated = $false
    $totalMB = 0.0
    $cleanableMB = 0.0
    $cleanableFiles = 0

    foreach ($cat in @(Get-SpaceCategories)) {
        if ($clock.Elapsed.TotalSeconds -ge $deadline) { $anyTruncated = $true; break }
        if ([bool]$cat.HintOnly) {
            $hints = @(Get-SpaceHintStats -Paths @($cat.Paths) -Clock $clock -Deadline $deadline)
            $mb = 0.0
            foreach ($h in $hints) { $mb += [double]$h.SizeMB }
            $mb = [math]::Round($mb, 1)
            $totalMB += $mb
            [void]$cats.Add([pscustomobject]@{
                Id = [string]$cat.Id; Label = Get-SpaceCategoryLabel -Id ([string]$cat.Id) -L $L; Path = ($cat.Paths -join '; ')
                Cleanable = $false; HintOnly = $true; Files = $hints.Count
                SizeMB = $mb; OldFiles = 0; OldSizeMB = 0.0
                Truncated = $false; Hints = $hints
            })
            continue
        }
        $files = 0; $bytes = 0.0; $oldFiles = 0; $oldBytes = 0.0; $trunc = $false
        $paths = @($cat.Paths)
        for ($pi = 0; $pi -lt $paths.Count; $pi++) {
            if ($clock.Elapsed.TotalSeconds -ge $deadline) { $trunc = $true; break }
            $st = Get-SpaceDirStats -Path $paths[$pi] -Clock $clock -Deadline $deadline `
                -MaxFiles 8000 -OlderThan $cutoff -TopN $TopN -TopSink $topSink -Category ([string]$cat.Id)
            $files += [int]$st.Files; $bytes += [double]$st.Bytes
            $oldFiles += [int]$st.OldFiles; $oldBytes += [double]$st.OldBytes
            if ([bool]$st.Truncated) { $trunc = $true }
        }
        $mb = [math]::Round($bytes / 1MB, 1)
        $totalMB += $mb
        $oldMB = if ([bool]$cat.Cleanable) { [math]::Round($oldBytes / 1MB, 1) } else { 0.0 }
        $oldCount = if ([bool]$cat.Cleanable) { $oldFiles } else { 0 }
        if ([bool]$cat.Cleanable) { $cleanableMB += $oldMB; $cleanableFiles += $oldCount }
        if ($trunc) { $anyTruncated = $true }
        [void]$cats.Add([pscustomobject]@{
            Id = [string]$cat.Id; Label = Get-SpaceCategoryLabel -Id ([string]$cat.Id) -L $L; Path = ($paths -join '; ')
            Cleanable = [bool]$cat.Cleanable; HintOnly = $false; Files = $files
            SizeMB = $mb; OldFiles = $oldCount; OldSizeMB = $oldMB
            Truncated = $trunc; Hints = @()
        })
    }
    $top = @($topSink.ToArray())
    $clock.Stop()
    return [pscustomobject]@{
        Categories = $cats.ToArray()
        TopFiles = $top
        TotalSizeMB = [math]::Round($totalMB, 1)
        CleanableSizeMB = [math]::Round($cleanableMB, 1)
        CleanableFiles = $cleanableFiles
        CleanHours = [int]$CleanHours
        Elapsed = [math]::Round($clock.Elapsed.TotalSeconds, 2)
        Truncated = $anyTruncated
    }
}

function Get-SpaceCleanableFindings {
    # 生成可清理 finding 列表（每个文件一项）：交给既有 Remove-SelectedFindings
    # （确认面板 -> 备份 -> 回收站 / cleanup.log），不在此函数里做任何删除。
    # -Paths 仅供测试/定向注入：绕过固定类别路径，直接枚举指定目录。
    param([string[]]$Categories = $null, [int]$CleanHours = 24, [int]$MaxFiles = 20000,
          [string[]]$Paths = $null, [string]$Label = '', [hashtable]$L = $null)
    $allow = if ($null -eq $Categories -or $Categories.Count -eq 0) { @(Get-SpaceCleanableCategoryIds) } else { @($Categories) }
    $cutoff = (Get-Date).AddHours(-1 * [int]$CleanHours)
    $out = New-Object System.Collections.Generic.List[object]
    $truncated = $false
    $groups = @(Get-SpaceCategories)
    if ($Paths -and $Paths.Count -gt 0) {
        $groups = @([pscustomobject]@{ Id = '__custom__'; Label = $(if ($Label) { $Label } else { 'Custom' }); Cleanable = $true; Paths = @($Paths) })
        $allow = @('__custom__')
    }
    foreach ($cat in $groups) {
        if ($allow -notcontains [string]$cat.Id -or -not [bool]$cat.Cleanable) { continue }
        foreach ($p in @($cat.Paths)) {
            if (-not $p -or -not (Test-Path -LiteralPath $p -ErrorAction SilentlyContinue)) { continue }
            $queue = [System.Collections.Generic.Queue[string]]::new()
            $queue.Enqueue($p)
            while ($queue.Count -gt 0) {
                if ($out.Count -ge $MaxFiles) { $truncated = $true; break }
                $dir = $queue.Dequeue()
                try {
                    foreach ($f in [System.IO.Directory]::EnumerateFiles($dir, '*', [System.IO.SearchOption]::TopDirectoryOnly)) {
                        try {
                            $fi = [System.IO.FileInfo]::new($f)
                            if ($fi.LastWriteTime -ge $cutoff -or $fi.Length -le 0) { continue }
                            $sizeMB = [math]::Round([double]$fi.Length / 1MB, 2)
                            $catName = if ($Paths -and $Paths.Count -gt 0 -and $Label) { $Label } else { Get-SpaceCategoryLabel -Id ([string]$cat.Id) -L $L }
                            $out.Add([PSCustomObject]@{
                                Category = 'Space'; Severity = 'Info'
                                Name = ('{0} · {1}' -f $catName, $fi.Name)
                                Target = $f; Detail = ('{0} 小时前留下的旧文件（空间分析）' -f [int]$CleanHours)
                                SizeMB = $sizeMB; RemoveKind = 'RecycleFile'
                                RemoveData = @{ Path = $f }
                                Source = 'Space'; Vendor = ''; NeedsAdmin = $false
                            })
                            if ($out.Count -ge $MaxFiles) { $truncated = $true; break }
                        } catch { }
                    }
                    if ($truncated) { break }
                    foreach ($d in [System.IO.Directory]::EnumerateDirectories($dir, '*', [System.IO.SearchOption]::TopDirectoryOnly)) { $queue.Enqueue($d) }
                } catch { }
            }
            if ($truncated) { break }
        }
        if ($truncated) { break }
    }
    return [pscustomobject]@{ Findings = $out.ToArray(); Truncated = $truncated }
}

function Show-SpaceReport {
    param([hashtable]$L, $Analysis = $null)
    if ($null -eq $Analysis) { $Analysis = Get-SpaceAnalysis }
    Write-Host ''
    Write-Host ([string]$L.SpaceTitle) -ForegroundColor Cyan
    Write-Host (([string]$L.SpaceSummary) -f [int]$Analysis.Categories.Count, [double]$Analysis.TotalSizeMB, [double]$Analysis.CleanableSizeMB, [int]$Analysis.CleanableFiles, [int]$Analysis.CleanHours, [double]$Analysis.Elapsed) -ForegroundColor Cyan
    if ([bool]$Analysis.Truncated) { Write-Host ([string]$L.SpaceTruncated) -ForegroundColor Yellow }
    Write-Host ''
    foreach ($c in @($Analysis.Categories)) {
        $tag = if ([bool]$c.HintOnly) { [string]$L.SpaceHintOnly } elseif ([bool]$c.Cleanable) { [string]$L.SpaceCleanable } else { [string]$L.SpaceReadOnly }
        $sizeTxt = if ($L.ContainsKey('SpaceCatFiles')) { ([string]$L.SpaceCatFiles -f [double]$c.SizeMB, [int]$c.Files) } else { ('{0:N1} MB · {1} files' -f [double]$c.SizeMB, [int]$c.Files) }
        $line = '  {0,-28} {1}  [{2}]' -f (Get-SpaceCategoryLabel -Id ([string]$c.Id) -L $L), $sizeTxt, $tag
        Write-Host $line -ForegroundColor $(if ([bool]$c.Cleanable) { 'Yellow' } else { 'Gray' })
        if ([bool]$c.HintOnly) {
            foreach ($h in @($c.Hints)) { Write-Host ('      ! ' + [string]$h.Path + '  (' + ('{0:N1}' -f [double]$h.SizeMB) + ' MB)') -ForegroundColor DarkGray }
        }
    }
    Write-Host ''
    Write-Host ([string]$L.SpaceTopTitle) -ForegroundColor Cyan
    $top = @($Analysis.TopFiles)
    if ($top.Count -eq 0) {
        Write-Host ('  ' + [string]$L.SpaceTopEmpty) -ForegroundColor DarkGray
    } else {
        $fmt = if ($L.ContainsKey('SpaceTopLine')) { [string]$L.SpaceTopLine } else { '{0,2}. {1,9:N1} MB  [{2}]  {3}' }
        for ($i = 0; $i -lt $top.Count; $i++) {
            $f = $top[$i]
            Write-Host ($fmt -f ($i + 1), [double]$f.SizeMB, (Get-SpaceCategoryLabel -Id ([string]$f.Category) -L $L), [string]$f.Path) -ForegroundColor Gray
        }
    }
    Write-Host ''
    Write-Host ([string]$L.SpaceDisclaimer) -ForegroundColor DarkGray
}

function Invoke-FlowSpace {
    param([hashtable]$L)
    # [M1] CLI 等价入口：只读统计 + 最大文件 Top 20；勾选清理在 GUI「空间分析」视图完成
    $spinnerHandle = Start-ScanSpinner -Text ([string]$L.SpaceBusy)
    try { $res = Get-SpaceAnalysis -BudgetSeconds 10.0 -TopN 20 -L $L } finally { Stop-ScanSpinner -Handle $spinnerHandle }
    Show-SpaceReport -L $L -Analysis $res
}

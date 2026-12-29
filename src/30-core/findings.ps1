# ════════════════════════ FINDINGS STORE ════════════════════════
# RemoveKind: None | PathEntry | RegValue | RegKey | RecycleDir | RecycleFile |
#             Service | Task | Firewall | DefenderPath | DefenderProcess

$script:findings = [System.Collections.Generic.List[object]]::new()
$script:otherUserProfiles = @()   # hồ sơ user khác được duyệt quét (multi-user, cần admin)

function Get-OtherUserProfiles {
    # Liệt kê hồ sơ user KHÁC trên máy (trừ user hiện tại, hồ sơ hệ thống/Default)
    $currentSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $result = [System.Collections.Generic.List[object]]::new()
    foreach ($p in (Get-CimInstance Win32_UserProfile -ErrorAction SilentlyContinue)) {
        if ($p.Special) { continue }
        if ($p.SID -eq $currentSid) { continue }
        if (-not $p.LocalPath -or -not (Test-Path -LiteralPath $p.LocalPath)) { continue }
        $result.Add([PSCustomObject]@{
            Sid    = $p.SID
            Path   = $p.LocalPath
            Name   = (Split-Path $p.LocalPath -Leaf)
            Loaded = [bool]$p.Loaded   # hive registry đang nạp (user đang đăng nhập)
        })
    }
    return $result.ToArray()
}

$script:offlineMount = 'WinTrash_Offline'   # điểm gắn tạm trong HKEY_USERS cho hive offline

function Invoke-WithOfflineHive {
    <# Nạp NTUSER.DAT của user offline vào HKU\WinTrash_Offline, chạy $Body,
       rồi LUÔN unload (kể cả khi lỗi). Trả về $null nếu không nạp được
       (hive đang bị khóa - user vừa đăng nhập chẳng hạn). #>
    param([string]$HivePath, [scriptblock]$Body)
    # NTUSER.DAT của user khác: non-admin bị từ chối cả quyền đọc -> im lặng bỏ qua
    if (-not (Test-Path -LiteralPath $HivePath -ErrorAction SilentlyContinue)) { return $null }
    & reg.exe load "HKU\$script:offlineMount" $HivePath 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { return $null }
    try {
        return & $Body
    } finally {
        # .NET giữ handle registry -> phải GC trước khi unload mới thành công
        [gc]::Collect()
        [gc]::WaitForPendingFinalizers()
        & reg.exe unload "HKU\$script:offlineMount" 2>$null | Out-Null
    }
}

function Read-OfflineRunKeys {
    # Đọc Run/RunOnce từ hive offline của một profile - trả về mảng entry
    param([string]$ProfilePath)
    $hive = Join-Path $ProfilePath 'NTUSER.DAT'
    $result = Invoke-WithOfflineHive -HivePath $hive -Body {
        $found = [System.Collections.Generic.List[object]]::new()
        foreach ($suffix in 'Run', 'RunOnce') {
            $subKey = "SOFTWARE\Microsoft\Windows\CurrentVersion\$suffix"
            $key = [Microsoft.Win32.Registry]::Users.OpenSubKey("$script:offlineMount\$subKey")
            if ($null -eq $key) { continue }
            try {
                foreach ($valueName in $key.GetValueNames()) {
                    $found.Add([PSCustomObject]@{
                        SubKey  = $subKey
                        Value   = $valueName
                        Command = [string]$key.GetValue($valueName)
                    })
                }
            } finally { $key.Close() }
        }
        return $found.ToArray()
    }
    if ($null -eq $result) { return @() }
    return @($result)
}

function Request-MultiUserScan {
    # Chạy admin + máy có user khác -> hỏi có quét cả hồ sơ của họ không.
    # -Auto: không hỏi, bật luôn (dùng cho clean-resume để khớp danh sách đã chọn)
    param([hashtable]$L, [switch]$Auto)
    $script:otherUserProfiles = @()
    if (-not (Test-IsAdmin)) { return }
    $others = @(Get-OtherUserProfiles)
    if ($others.Count -eq 0) { return }
    if ($Auto) { $script:otherUserProfiles = $others; return }
    if (-not (Test-Interactive)) { return }
    $names = ($others | ForEach-Object { $_.Name }) -join ', '
    $answer = Read-Host ($L.MultiUserAsk -f $others.Count, $names)
    if ($answer -match '^[yY]') {
        $script:otherUserProfiles = $others
        Write-C ($L.MultiUserOn -f $others.Count) -Color Cyan
        Write-Host ''
    }
}

function Get-FindingId {
    # ID ổn định của một phát hiện - dùng cho ignore list và so sánh giữa các lần quét
    param($Finding)
    return '{0}|{1}|{2}' -f $Finding.Category, $Finding.Name, $Finding.Target
}

$script:ignoreFile = Join-Path (Get-WtDataDir) 'wintrash.ignore.json'
function Get-IgnoreList {
    # [FIX] Không dùng `return @(...pipeline...)`: PowerShell 5.1 trả về mảng lồng nhau
    # (1 phần tử kiểu System.Object[]) khiến @(Get-IgnoreList) chỉ có 1 phần tử.
    # Gán kết quả vào biến trước, rồi return @($biến) để giữ đúng mảng phẳng.
    if (-not (Test-Path -LiteralPath $script:ignoreFile)) { return @() }
    try {
        $raw = Get-Content -LiteralPath $script:ignoreFile -Raw | ConvertFrom-Json
        return @($raw)
    } catch {
        return @()
    }
}
function Add-ToIgnoreList {
    param([string[]]$Ids)
    $current = [System.Collections.Generic.List[string]]::new()
    foreach ($existingId in (Get-IgnoreList)) { $current.Add([string]$existingId) }
    foreach ($id in $Ids) { if ($current -notcontains $id) { $current.Add($id) } }
    ConvertTo-Json @($current) | Set-Content -LiteralPath $script:ignoreFile -Encoding UTF8
}

function Save-ScanHistoryAndDiff {
    # Lưu snapshot lần quét này + so sánh với lần trước (mục mới / mục biến mất)
    # [M9] mở rộng Count / SizeMB / High / Score cho xu hướng; vẫn đọc được file cũ chỉ có Ids
    param([hashtable]$L, [switch]$Silent, [string]$Root = $null)
    $histDir = if ($Root) { $Root } else { Join-Path (Get-WtDataDir) 'ScanHistory' }
    if (-not (Test-Path -LiteralPath $histDir)) { New-Item -ItemType Directory -Path $histDir -Force | Out-Null }
    $currentIds = @($script:findings | ForEach-Object { Get-FindingId $_ })

    $prevFile = Get-ChildItem -LiteralPath $histDir -Filter 'scan_*.json' -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1
    if (-not $Silent) {
        if ($prevFile) {
            try {
                $prev = Get-Content -LiteralPath $prevFile.FullName -Raw | ConvertFrom-Json
                $prevIds = @($prev.Ids)
                $newIds = @($currentIds | Where-Object { $prevIds -notcontains $_ })
                $goneCount = @($prevIds | Where-Object { $currentIds -notcontains $_ }).Count
                Write-Host ''
                $prevDate = [string]$prev.Date
                Write-C ($L.DiffNew -f $prevDate, $newIds.Count, $goneCount) -Color $(if ($newIds.Count -gt 0) { 'Yellow' } else { 'Green' })
                Write-Host ''
                foreach ($newId in ($newIds | Select-Object -First 10)) {
                    Write-Host ("    + {0}" -f $newId) -ForegroundColor DarkYellow
                }
                if ($newIds.Count -gt 10) { Write-Host ("    ... 还有 {0} 项" -f ($newIds.Count - 10)) -ForegroundColor DarkGray }
            } catch {}
        } else {
            Write-Host ''
            Write-C $L.DiffFirst -Color DarkGray
            Write-Host ''
        }
    }

    $score = 0
    try { $score = [int](Get-HealthScore -Items @($script:findings)).Score } catch { $score = 0 }
    $size = 0.0
    $high = 0
    foreach ($f in @($script:findings)) {
        $size += [double]$f.SizeMB
        if ([string]$f.Severity -eq 'High') { $high++ }
    }
    $snapshot = @{
        Date = (Get-Date -Format 'yyyy-MM-dd HH:mm')
        Ids = $currentIds
        Count = $currentIds.Count
        SizeMB = [math]::Round($size, 1)
        High = $high
        Score = $score
    }
    $snapFile = Join-Path $histDir ("scan_{0}.json" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $snapshot | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $snapFile -Encoding UTF8
    # Giữ tối đa 12 bản gần nhất
    $oldFiles = @(Get-ChildItem -LiteralPath $histDir -Filter 'scan_*.json' -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -Skip 12)
    foreach ($of in $oldFiles) { Remove-Item -LiteralPath $of.FullName -Force -ErrorAction SilentlyContinue }
}

function Add-Finding {
    param(
        [string]$Category, [string]$Name, [string]$Target, [string]$Detail,
        [string]$Severity = 'High', [double]$SizeMB = 0,
        [string]$RemoveKind = 'None', [hashtable]$RemoveData = $null,
        [string]$Source = '', [string]$Vendor = ''
    )
    $script:findings.Add([PSCustomObject]@{
        Category = $Category; Severity = $Severity; Name = $Name
        Target = $Target; Detail = $Detail; SizeMB = $SizeMB
        RemoveKind = $RemoveKind; RemoveData = $RemoveData; Source = $Source
        Vendor = $Vendor
    })
}


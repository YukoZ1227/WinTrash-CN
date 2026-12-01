# ════════════════════ KIỂM TRA BẢN QUYỀN WINDOWS ════════════════════
# 8 hạng mục CHỈ ĐỌC: phát hiện dấu vết KMS lậu / MAS / HWID / KMS38 / can thiệp
# hệ thống cấp phép. Không thay đổi gì trên máy - chỉ báo cáo.

function Limit-LicText {
    param([string]$Text, [int]$Max = 90)
    $t = ($Text -replace '\s+', ' ').Trim()
    if ($t.Length -gt $Max) { return $t.Substring(0, $Max - 1) + '…' }
    return $t
}

function New-LicResult {
    param([bool]$Bad, [System.Collections.Generic.List[string]]$Details)
    return [PSCustomObject]@{ Bad = $Bad; Details = @($Details) }
}

function Test-LicKmsCrack {
    # 1. Máy chủ KMS lậu cấu hình trong SoftwareProtectionPlatform (toàn cục + từng SKU)
    param([bool]$PartOfDomain)
    $details = [System.Collections.Generic.List[string]]::new()
    $bad = $false
    $knownBad = @(
        'kms.digiboy.ir', 'kms8.msguides.com', 'kms9.msguides.com', 'kms.chinancce.com',
        'kms.loli.beer', 'kms.03k.org', 'kms.library.hk', 's1.kms.cx', 'kms.cangshui.net',
        'kms.moeclub.org', 'zh.us.to', 'kms.lotro.cc', 'kms.bige0.com', 'kms.ghpym.com',
        'kms.wxlost.com', 'kms.iaini.net', 'kms.v0v.bid', 'kms.moeyuuko.top', 'kms.sixyin.com',
        'kms.ddz.red', 'kms.zhuxiaole.org', 'kms.jm33.me', 'kms.dwhd.org', 'kms.luody.info',
        'kms.mogeko.me', 'kms.ijio.net', 'kms.51it.wang', 'kms-default.uzfull.com'
    )
    $sppKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SoftwareProtectionPlatform'
    $keyPaths = [System.Collections.Generic.List[string]]::new()
    $keyPaths.Add($sppKey)
    $skuRoot = Join-Path $sppKey '55c92734-d682-4d71-983e-d6ec3f16059f'
    if (Test-Path -LiteralPath $skuRoot) {
        foreach ($sub in (Get-ChildItem -LiteralPath $skuRoot -ErrorAction SilentlyContinue)) {
            $keyPaths.Add($sub.PSPath)
        }
    }
    foreach ($kp in $keyPaths) {
        $props = Get-ItemProperty -LiteralPath $kp -ErrorAction SilentlyContinue
        if ($null -eq $props) { continue }
        $kmsName = [string]$props.KeyManagementServiceName
        if ([string]::IsNullOrWhiteSpace($kmsName)) { continue }
        $hostOnly = $kmsName.Split(':')[0].Trim().ToLowerInvariant()
        if ($hostOnly -match '^(127\.|localhost$|::1$|0\.0\.0\.0$)') {
            $bad = $true
            $details.Add(("KMS 服务器指向 loopback '{0}'——本机正在运行 KMS 模拟器的迹象（KMSpico/vlmcsd）。" -f $kmsName))
        } elseif ($knownBad -contains $hostOnly) {
            $bad = $true
            $details.Add(("KMS 服务器 '{0}' 位于公开盗版 KMS 服务器名单中。" -f $kmsName))
        } elseif (-not $PartOfDomain) {
            $bad = $true
            $details.Add(("计算机不属于公司域，却存在手动配置的 KMS 服务器：'{0}'。" -f $kmsName))
        } else {
            $details.Add(("计算机属于域——KMS 服务器 '{0}' 很可能是合法的内部 KMS。" -f $kmsName))
        }
    }
    if ($keyPaths.Count -gt 0 -and $details.Count -eq 0) {
        $details.Add('注册表中未配置任何 KMS 服务器。')
    }
    return New-LicResult -Bad $bad -Details $details
}

function Test-LicMasHistory {
    # 2. Dấu vết MAS / HWID / lệnh bẻ khóa trong lịch sử dòng lệnh (PSReadLine + RunMRU)
    $details = [System.Collections.Generic.List[string]]::new()
    $bad = $false
    $pattern = '(?i)massgrave|activated\.win|get\.activated|Microsoft-Activation-Scripts|MAS_AIO|TSforge|kms38|gatherosstate|hwidgen|[/\\-]HWID\b|slmgr(\.vbs)?\s+[-/]ipk|kmspico|kms[-_ ]?auto|kms_vl|vlmcsd|py-kms|SppExtComObjHook|\bohook\b'
    $relHist = 'AppData\Roaming\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt'
    $histFiles = [System.Collections.Generic.List[string]]::new()
    $histFiles.Add((Join-Path (Get-SafeFolderPath -Name 'AppData') 'Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt'))
    foreach ($up in (Get-OtherUserProfiles)) { $histFiles.Add((Join-Path $up.Path $relHist)) }
    $scanned = 0
    foreach ($hf in $histFiles) {
        if (-not (Test-Path -LiteralPath $hf)) { continue }
        $scanned++
        $hits = @(Select-String -LiteralPath $hf -Pattern $pattern -ErrorAction SilentlyContinue)
        if ($hits.Count -gt 0) {
            $bad = $true
            $owner = Split-Path (($hf -split '\\AppData\\')[0]) -Leaf
            $details.Add(("用户 '{1}' 的 PowerShell 历史中有 {0} 条可疑命令：" -f $hits.Count, $owner))
            foreach ($h in ($hits | Select-Object -First 3)) {
                $details.Add(('  > ' + (Limit-LicText $h.Line)))
            }
        }
    }
    # Hộp thoại Run (Win+R) của user hiện tại
    $mru = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU' -ErrorAction SilentlyContinue
    if ($mru) {
        foreach ($p in $mru.PSObject.Properties) {
            if ($p.Name -in 'MRUList', 'PSPath', 'PSParentPath', 'PSChildName', 'PSDrive', 'PSProvider') { continue }
            if ([string]$p.Value -match $pattern) {
                $bad = $true
                $details.Add(('“运行”对话框（Win+R）中的可疑命令：' + (Limit-LicText ([string]$p.Value))))
            }
        }
    }
    if (-not $bad) { $details.Add(("已扫描 {0} 个 PowerShell 历史文件 + 运行对话框——未发现盗版激活命令。" -f $scanned)) }
    return New-LicResult -Bad $bad -Details $details
}

function Test-LicKms38 {
    # 3. KMS38: đẩy hạn kích hoạt KMS tới năm 2038 (hoặc vĩnh viễn kiểu TSforge)
    param([object[]]$Products)
    $details = [System.Collections.Generic.List[string]]::new()
    $bad = $false
    $kmsProducts = @($Products | Where-Object { $_.LicenseStatus -eq 1 -and [string]$_.Description -match 'KMSCLIENT' })
    if ($kmsProducts.Count -eq 0) {
        $details.Add('没有许可证通过 KMS 渠道激活——期限结构一致，属正常。')
        return New-LicResult -Bad $false -Details $details
    }
    foreach ($p in $kmsProducts) {
        $minutes = [double]$p.GracePeriodRemaining
        if ($minutes -gt 302400) {
            # KMS hợp lệ tối đa 180 ngày (259.200 phút); trên 210 ngày là bất thường
            $expiry = (Get-Date).AddMinutes($minutes)
            $bad = $true
            $details.Add(("'{0}'：KMS 有效期至 {1:yyyy-MM-dd}（约 {2:N0} 天）——远超标准 180 天，属 KMS38 迹象。" -f $p.Name, $expiry, ($minutes / 1440)))
        } elseif ($minutes -le 0) {
            $bad = $true
            $details.Add(("'{0}'：在 KMS 渠道上「永久激活」——合法 KMS 不可能出现（TSforge/ZeroCID 迹象）。" -f $p.Name))
        } else {
            $details.Add(("'{0}'：KMS 有效期还剩 {1:N0} 天——处于正常 180 天续期范围内。" -f $p.Name, ($minutes / 1440)))
        }
    }
    return New-LicResult -Bad $bad -Details $details
}

function Test-LicChannelBios {
    # 4. Đối chiếu kênh cấp phép đang hoạt động với key OEM nhúng trong BIOS/UEFI (OA3)
    param([object[]]$Products, [object]$Service, [bool]$PartOfDomain)
    $details = [System.Collections.Generic.List[string]]::new()
    $bad = $false
    $os = $Products | Where-Object { $_.LicenseStatus -eq 1 -and [string]$_.Name -match '^Windows' } | Select-Object -First 1
    if ($null -eq $os) {
        $details.Add('无法确定当前生效的 Windows 许可证（未激活或 WMI 读取失败）。')
        return New-LicResult -Bad $false -Details $details
    }
    $channel = ''
    try { $channel = [string]$os.ProductKeyChannel } catch {}
    if (-not $channel -and [string]$os.Description -match '(\S+)\s+channel') { $channel = $Matches[1] }
    $biosKey = ''
    $biosDesc = ''
    if ($Service) {
        try { $biosKey = [string]$Service.OA3xOriginalProductKey } catch {}
        try { $biosDesc = [string]$Service.OA3xOriginalProductKeyDescription } catch {}
    }
    $hasBiosKey = -not [string]::IsNullOrWhiteSpace($biosKey)
    if ($hasBiosKey -and $channel -match '(?i)volume') {
        $bad = $true
        $details.Add(("BIOS 内置 OEM 密钥（{0}），但 Windows 以 '{1}' 渠道激活——许可渠道与机器来源不符。" -f $(if ($biosDesc) { $biosDesc } else { 'OA3' }), $channel))
    } elseif ($channel -match '(?i)volume' -and -not $PartOfDomain) {
        $bad = $true
        $details.Add(("许可渠道 '{0}'（企业渠道）出现在不属于域的计算机上——许可逻辑不成立。" -f $channel))
    } else {
        if ($hasBiosKey) {
            $details.Add(("许可渠道 '{0}' 与 BIOS 内嵌的 OEM 密钥（{1}）相符。" -f $channel, $(if ($biosDesc) { $biosDesc } else { 'OA3' })))
        } else {
            $details.Add(("许可渠道 '{0}'；BIOS 无内嵌 OEM 密钥——属正常组合（手动输入的 Retail/MAK 密钥）。" -f $channel))
        }
    }
    return New-LicResult -Bad $bad -Details $details
}

function Test-LicPirateFolders {
    # 5. Thư mục / tệp đặc trưng của tool kích hoạt lậu (KMSpico, KMSAuto, KMS Online...)
    $details = [System.Collections.Generic.List[string]]::new()
    $bad = $false
    $roots = @((Get-SafeFolderPath -Name 'ProgramFiles'), (Get-SafeFolderPath -Name 'ProgramFilesX86'), (Get-SafeFolderPath -Name 'ProgramData')) | Where-Object { $_ }
    $namePattern = '(?i)^(kms[-_ ]?(pico|auto|online|vl|tools?)?$|kmspico|kmsauto|autokms|kms_vl_all|micro(soft)?[ ]?toolkit|ratiborus|hwidgen|w10[ ]?digital[ ]?activation|py-kms|vlmcsd)'
    foreach ($root in $roots) {
        foreach ($dir in (Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue)) {
            if ($dir.Name -match $namePattern) {
                $bad = $true
                $details.Add(('可疑目录：' + $dir.FullName))
            }
        }
    }
    # Tàn dư KMSpico/ohook để lại ngay trong thư mục Windows
    $knownFiles = @(
        (Join-Path $env:WINDIR 'SECOH-QAD.exe'),
        (Join-Path $env:WINDIR 'SECOH-QAD.dll'),
        (Join-Path $env:WINDIR 'System32\SppExtComObjHook.dll'),
        (Join-Path $env:WINDIR 'System32\SppExtComObjPatcher.exe'),
        (Join-Path $env:WINDIR 'KMS')
    )
    foreach ($f in $knownFiles) {
        if (Test-Path -LiteralPath $f) {
            $bad = $true
            $details.Add(('盗版激活工具的残留文件/目录：' + $f))
        }
    }
    if (-not $bad) { $details.Add('未发现与 KMSpico / KMSAuto / KMS Online 相关的目录或文件。') }
    return New-LicResult -Bad $bad -Details $details
}

function Test-LicRogueTasks {
    # 6. Task Scheduler: tác vụ gia hạn kích hoạt lậu (thường ẩn dưới tên vô hại)
    $details = [System.Collections.Generic.List[string]]::new()
    $bad = $false
    $namePattern = '(?i)autokms|kmspico|kms[-_ ]?auto|kms[-_ ]?(renew|activ|online|emulat)|activation[-_ ]?renew|massgrave|win10act|SppExtComObj'
    $actionPattern = '(?i)kmspico|autokms|kms[-_ ]?auto|kms_vl|vlmcsd|py-kms|SppExtComObjHook|SECOH-QAD|slmgr(\.vbs)?.{0,40}[-/](ipk|ato|skms)|activated\.win|massgrave|gatherosstate'
    foreach ($t in @(Get-ScheduledTask -ErrorAction SilentlyContinue)) {
        $fullName = $t.TaskPath + $t.TaskName
        $hit = $null
        if ($t.TaskName -match $namePattern) {
            $hit = 'tên tác vụ nghi vấn'
        } else {
            foreach ($a in @($t.Actions)) {
                $cmd = ('{0} {1}' -f [string]$a.Execute, [string]$a.Arguments).Trim()
                if ($cmd -and $cmd -match $actionPattern) { $hit = 'lệnh thực thi: ' + (Limit-LicText $cmd 70); break }
            }
        }
        if ($hit) {
            $bad = $true
            $details.Add(("盗版续期任务：'{0}'（{1}）。" -f $fullName, $hit))
        }
    }
    if (-not $bad) { $details.Add('任务计划程序中未发现盗版激活续期任务。') }
    return New-LicResult -Bad $bad -Details $details
}

function Test-LicRegistryTamper {
    # 7. Registry: khóa chặn hệ thống gửi/kiểm tra bản quyền, vô hiệu dịch vụ cấp phép
    $details = [System.Collections.Generic.List[string]]::new()
    $bad = $false
    foreach ($actPath in @(
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SoftwareProtectionPlatform\Activation',
        'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\CurrentVersion\Software Protection Platform')) {
        $props = Get-ItemProperty -LiteralPath $actPath -ErrorAction SilentlyContinue
        if ($props -and $props.PSObject.Properties['NoGenTicket'] -and $props.NoGenTicket -eq 1) {
            $bad = $true
            $details.Add(("{0} 处存在 'NoGenTicket = 1' 键——阻止系统生成/发送正版验证 ticket。" -f $actPath))
        }
    }
    foreach ($svcName in 'sppsvc', 'ClipSVC') {
        $svcKey = "HKLM:\SYSTEM\CurrentControlSet\Services\$svcName"
        $props = Get-ItemProperty -LiteralPath $svcKey -ErrorAction SilentlyContinue
        if ($props -and $props.Start -eq 4) {
            $bad = $true
            $details.Add(("许可服务 '{0}' 被禁用（Start = 4）——系统无法自行验证许可证。" -f $svcName))
        }
    }
    foreach ($exe in 'sppsvc.exe', 'SppExtComObj.exe', 'slui.exe') {
        $ifeo = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\$exe"
        $props = Get-ItemProperty -LiteralPath $ifeo -ErrorAction SilentlyContinue
        if ($props -and $props.PSObject.Properties['Debugger']) {
            $bad = $true
            $details.Add(("IFEO 以 Debugger = '{1}' 劫持 '{0}' 的执行——许可进程被偷换。" -f $exe, $props.Debugger))
        }
    }
    if (-not $bad) { $details.Add('未发现阻止许可证验证的注册表项（NoGenTicket、sppsvc/ClipSVC 服务、IFEO 均正常）。') }
    return New-LicResult -Bad $bad -Details $details
}

function Test-LicUnsafeServers {
    # 8. Kết nối tới máy chủ không an toàn: hosts chặn/chuyển hướng máy chủ kích hoạt
    #    Microsoft + kết nối TCP đang mở tới cổng KMS 1688
    $details = [System.Collections.Generic.List[string]]::new()
    $bad = $false
    $hostsPath = Join-Path $env:WINDIR 'System32\drivers\etc\hosts'
    $msPattern = '(?i)(activation|validation|licensing|displaycatalog|purchase|sls)[a-z0-9.-]*\.(sls\.|mp\.)?microsoft\.com|go\.microsoft\.com'
    if (Test-Path -LiteralPath $hostsPath) {
        foreach ($line in (Get-Content -LiteralPath $hostsPath -ErrorAction SilentlyContinue)) {
            $trimmed = $line.Trim()
            if (-not $trimmed -or $trimmed.StartsWith('#')) { continue }
            if ($trimmed -match $msPattern) {
                $bad = $true
                $details.Add(('hosts 文件存在阻止/重定向 Microsoft 激活服务器的条目：' + (Limit-LicText $trimmed)))
            }
        }
    }
    $conns = @()
    try { $conns = @(Get-NetTCPConnection -RemotePort 1688 -ErrorAction SilentlyContinue) } catch {}
    foreach ($c in $conns) {
        $remote = [string]$c.RemoteAddress
        $bad = $true
        if ($remote -match '^(127\.|::1$)') {
            $details.Add(("本机 ({0}) 存在 KMS 1688 端口连接——KMS 模拟器正在运行。" -f $remote))
        } else {
            $details.Add(("当前连接着外部 KMS 服务器 {0}:1688（状态 {1}）。" -f $remote, $c.State))
        }
    }
    if (-not $bad) { $details.Add('hosts 文件干净，且无任何指向 KMS 1688 端口的连接。') }
    return New-LicResult -Bad $bad -Details $details
}

function Initialize-LicNative {
    # Nạp P/Invoke SLWGA một lần cho phiên. Slwga.dll là API chính chủ Microsoft
    # (Software Licensing / Windows Genuine Advantage) kiểm tra cờ Tampered của
    # giấy phép - đúng cơ chế Windows tự dùng để tự xác minh chính hãng.
    if ('WinTrash.LicNative' -as [type]) { return $true }
    $src = @'
using System;
using System.Runtime.InteropServices;

namespace WinTrash {
    public static class LicNative {
        [DllImport("Slwga.dll", PreserveSig = true)]
        public static extern uint SLIsGenuineLocal(ref Guid appId, out int genuineState, IntPtr options);
    }
}
'@
    try { Add-Type -TypeDefinition $src -ErrorAction Stop; return $true } catch { return $false }
}

function Get-LicGenuineState {
    # Trả về SL_GENUINE_STATE: 0 = chính hãng, 1 = giấy phép không hợp lệ,
    # 2 = giấy phép bị can thiệp (Tampered), 3 = chưa xác minh được (offline);
    # -1 = không gọi được API (SKU thiếu Slwga.dll...)
    if (-not (Initialize-LicNative)) { return -1 }
    try {
        $windowsAppId = [Guid]'55c92734-d682-4d71-983e-d6ec3f16059f'
        $state = 0
        $hr = [WinTrash.LicNative]::SLIsGenuineLocal([ref]$windowsAppId, [ref]$state, [IntPtr]::Zero)
        if ($hr -ne 0) { return -1 }
        return $state
    } catch { return -1 }
}

function Get-LicVerdict {
    # Kết luận tổng từ 3 nguồn: SLWGA + LicenseStatus WMI + số hạng mục phát hiện.
    # 'genuine' = chính hãng sạch sẽ; 'traces' = chính hãng nhưng còn dấu vết tool
    # lậu; 'not-genuine' = chưa có bản quyền hợp lệ. SLWGA offline/API lỗi thì
    # rơi về trạng thái kích hoạt; LicenseStatus -1 = không đọc được WMI.
    param([int]$GenuineState, [int]$LicenseStatus, [int]$BadCount)
    $notGenuine = ($GenuineState -eq 1 -or $GenuineState -eq 2)
    $activated = ($LicenseStatus -eq 1) -or ($GenuineState -eq 0 -and $LicenseStatus -lt 0)
    if ($notGenuine -or -not $activated) { return 'not-genuine' }
    if ($BadCount -gt 0) { return 'traces' }
    return 'genuine'
}

function Invoke-FlowLicenseCheck {
    param([hashtable]$L)
    Write-Host ''
    Write-Host $L.LicTitle -ForegroundColor Cyan
    if (-not (Test-IsAdmin)) { Write-Host ('  ' + $L.LicNeedAdmin) -ForegroundColor DarkGray }
    Write-Host ''

    $spinnerHandle = Start-ScanSpinner -Text $L.LicRunning
    $checks = $null
    try {
        $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue
        $partOfDomain = [bool]($cs -and $cs.PartOfDomain)
        # Chỉ truy vấn WMI cấp phép MỘT lần (chậm) rồi chia cho các hạng mục 3 + 4
        $slProducts = @(Get-CimInstance -ClassName SoftwareLicensingProduct `
            -Filter "ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f' AND PartialProductKey IS NOT NULL" `
            -ErrorAction SilentlyContinue)
        $slService = Get-CimInstance -ClassName SoftwareLicensingService -ErrorAction SilentlyContinue
        $genState = Get-LicGenuineState

        $checks = @(
            [PSCustomObject]@{ Name = $L.Lic1; Kind = 'detect'; Result = (Test-LicKmsCrack -PartOfDomain $partOfDomain) }
            [PSCustomObject]@{ Name = $L.Lic2; Kind = 'clean';  Result = (Test-LicMasHistory) }
            [PSCustomObject]@{ Name = $L.Lic3; Kind = 'valid';  Result = (Test-LicKms38 -Products $slProducts) }
            [PSCustomObject]@{ Name = $L.Lic4; Kind = 'valid';  Result = (Test-LicChannelBios -Products $slProducts -Service $slService -PartOfDomain $partOfDomain) }
            [PSCustomObject]@{ Name = $L.Lic5; Kind = 'detect'; Result = (Test-LicPirateFolders) }
            [PSCustomObject]@{ Name = $L.Lic6; Kind = 'detect'; Result = (Test-LicRogueTasks) }
            [PSCustomObject]@{ Name = $L.Lic7; Kind = 'detect'; Result = (Test-LicRegistryTamper) }
            [PSCustomObject]@{ Name = $L.Lic8; Kind = 'detect'; Result = (Test-LicUnsafeServers) }
        )
    } finally { Stop-ScanSpinner -Handle $spinnerHandle }

    # ── Phần 1: tình trạng bản quyền (xác minh chính hãng) ──
    $osProduct = $slProducts | Where-Object { $_.LicenseStatus -eq 1 -and [string]$_.Name -match '^Windows' } | Select-Object -First 1
    if ($null -eq $osProduct) {
        $osProduct = $slProducts | Where-Object { [string]$_.Name -match '^Windows' } | Select-Object -First 1
    }
    $licStatus = if ($osProduct) { [int]$osProduct.LicenseStatus } else { -1 }
    $statusText = if ($licStatus -ge 0 -and $licStatus -le 6) { $L["LicSt$licStatus"] } else { $L.LicUnknown }
    $genLabel = switch ($genState) {
        0 { $L.LicGenGenuine } 1 { $L.LicGenInvalid } 2 { $L.LicGenTampered }
        3 { $L.LicGenOffline } default { $L.LicGenApiFail }
    }
    $genColor = switch ($genState) { 0 { 'Green' } 1 { 'Red' } 2 { 'Red' } default { 'DarkYellow' } }
    $edition = if ($osProduct) { [string]$osProduct.Name } else { $L.LicUnknown }
    $channelText = $L.LicUnknown
    if ($osProduct) {
        $ch = ''
        try { $ch = [string]$osProduct.ProductKeyChannel } catch {}
        if (-not $ch -and [string]$osProduct.Description -match '(\S+)\s+channel') { $ch = $Matches[1] }
        if ($ch) { $channelText = ('{0} (key ...{1})' -f $ch, [string]$osProduct.PartialProductKey) }
    }
    $biosDesc = ''
    $hasBiosKey = $false
    if ($slService) {
        try { $hasBiosKey = -not [string]::IsNullOrWhiteSpace([string]$slService.OA3xOriginalProductKey) } catch {}
        try { $biosDesc = [string]$slService.OA3xOriginalProductKeyDescription } catch {}
    }
    $biosText = if ($hasBiosKey) { $L.LicOemYes -f $(if ($biosDesc) { $biosDesc } else { 'OA3' }) } else { $L.LicOemNo }

    Write-Host ('  ── ' + $L.LicGenTitle + ' ──') -ForegroundColor Cyan
    Write-Host ("  {0,-28}: {1}" -f $L.LicEdition, $edition)
    Write-Host ("  {0,-28}: " -f $L.LicActStatus) -NoNewline
    Write-Host $statusText -ForegroundColor $(if ($licStatus -eq 1) { 'Green' } elseif ($licStatus -lt 0) { 'DarkGray' } else { 'Red' })
    Write-Host ("  {0,-28}: " -f $L.LicGenVerify) -NoNewline
    Write-Host $genLabel -ForegroundColor $genColor
    Write-Host ("  {0,-28}: {1}" -f $L.LicChannel, $channelText)
    Write-Host ("  {0,-28}: {1}" -f $L.LicBiosKey, $biosText)
    Write-Host ''

    # ── Phần 2: 8 hạng mục phát hiện can thiệp ──
    $badCount = 0
    $idx = 0
    foreach ($c in $checks) {
        $idx++
        $isBad = [bool]$c.Result.Bad
        if ($isBad) { $badCount++ }
        $status = switch ($c.Kind) {
            'valid' { if ($isBad) { $L.LicInvalid } else { $L.LicValid } }
            'clean' { if ($isBad) { $L.LicNotClean } else { $L.LicClean } }
            default { if ($isBad) { $L.LicDetected } else { $L.LicNotDetected } }
        }
        Write-Host ("  [{0}/8] " -f $idx) -NoNewline -ForegroundColor DarkGray
        Write-Host ("{0,-52} " -f $c.Name) -NoNewline
        Write-Host $status -ForegroundColor $(if ($isBad) { 'Red' } else { 'Green' })
        foreach ($d in $c.Result.Details) {
            Write-Host ('        - ' + $d) -ForegroundColor $(if ($isBad) { 'Yellow' } else { 'DarkGray' })
        }
    }
    Write-Host ''
    if ($badCount -eq 0) { Write-C ($L.LicSummaryClean -f $checks.Count, $checks.Count) -Color Green }
    else { Write-C ($L.LicSummaryBad -f $badCount, $checks.Count) -Color Red }

    # ── Kết luận tổng + khuyến nghị mua bản quyền chính hãng khi cần ──
    $verdict = Get-LicVerdict -GenuineState $genState -LicenseStatus $licStatus -BadCount $badCount
    Write-Host ''
    switch ($verdict) {
        'genuine' { Write-C ('√ ' + $L.LicVerdictGenuine) -Color Green }
        'traces'  { Write-C ('! ' + $L.LicVerdictTraces) -Color Yellow }
        default   { Write-C ('× ' + $L.LicVerdictNotGenuine) -Color Red }
    }
    if ($verdict -ne 'genuine') {
        Write-Host ''
        Write-Host ('  • ' + $L.LicBuy1) -ForegroundColor Cyan
        Write-Host ('  • ' + $L.LicBuy2) -ForegroundColor Cyan
        Write-Host ('  • ' + $L.LicBuy3) -ForegroundColor Cyan
        Write-Host ('  • ' + $L.LicLawVN) -ForegroundColor DarkGray
    }
    Write-Host ''
}


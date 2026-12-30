# ══════════════════════════════════════════════════════════════════════════════
# WinTrash-CN —— 基于 WinTrash 的中文增强二创（fork）
# 上游项目: https://github.com/hasoftware/WinTrash （MIT License）
# 上游版权: Copyright (c) 2026 HASOFTWARE (hoanganhdev)
# 本 fork 修改: 模块化重构 / 中国软件适配 / BrowserExt 模块 / 禁用上游自更新
# 衍生声明: NOTICE.md    变更记录: CHANGELOG-CN.md    构建: build/merge.ps1
# ══════════════════════════════════════════════════════════════════════════════
<#
.SYNOPSIS
    WinTrash Toolkit - ALL-IN-ONE. Quét 22 loại tàn dư ứng dụng Windows,
    cho CHỌN TỪNG MỤC bằng phím Space rồi mới dọn (luôn backup trước khi xóa).

.DESCRIPTION
    Một file duy nhất gồm:
      - Menu đa ngôn ngữ (中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文)
      - 2 vai trò: User / Developer
      - 22 module quét (PATH, EnvVars, Folders, Services, Startup, Tasks,
        Uninstall, AppPaths, Shortcuts, Firewall, Defender, Certs, IFEO,
        NativeMsg, Protocols, VendorReg, Docker, WSL,
        BrowserExt, CnVendor, ShellExt, NetConfig [WinTrash-CN])
      - Dọn dẹp TƯƠNG TÁC: danh sách checkbox, ↑↓ di chuyển, Space chọn,
        A chọn hết, N bỏ hết, Enter xác nhận, Esc hủy
      - Mọi thao tác xóa đều backup (.reg / .xml / Recycle Bin / log)
      - [Developer] Quét cache toolchain + cài DevRadar, Claudefy (có spinner)
      - Sắp xếp Downloads an toàn (chỉ file rời ở gốc, chọn nhóm, có Undo)
      - Mặc định mở GIAO DIỆN ĐỒ HỌA (WPF); dùng -NoGui để vào menu console
      - [B3] Lịch quét tự động cấu hình được (wintrash.schedule.json) — cả ở GUI
      - [B6] Chế độ im lặng -Quiet: chỉ xuất JSON ra stdout (dành cho CI / script)

.PARAMETER Language
    vi | en | zh | ru | ja | ko | zh-TW - bỏ qua bước hỏi ngôn ngữ.

.PARAMETER Role
    User | Developer - bỏ qua bước hỏi vai trò.

.PARAMETER Action
    Chạy thẳng: scan | clean | gui | downloads | temp | restore | schedule | ram | license | devscan |
    install-devradar | install-claudefy | health | snapshot | export | ignore-manage |
    vendor (định hướng nhà cung cấp, chỉ đọc) | audit (kiểm tra mục tự khởi động, chỉ đọc) |
    space (phân tích dung lượng 9 nhóm cache + Top 20, chỉ đọc) | appx (kiểm tra UWP/Appx, chỉ đọc) |
    assoc (kiểm tra phông chữ / liên kết tệp, chỉ đọc) | rules (tự kiểm tra bộ quy tắc, chỉ đọc) |
    diagnose (tạo gói chẩn đoán đã ẩn danh, chỉ đọc)

.PARAMETER Name
    Chỉ dùng với -Action vendor: từ khoá nhà cung cấp (ID / tên hiển thị / mẫu tên hiện diện).

.PARAMETER Quiet
    Chỉ dùng cùng -Action scan: chế độ im lặng [B6]. Không in gì ra console,
    chỉ trả về đúng một JSON (stdout) để CI / script tiêu thụ. Chỉ đọc, không xóa gì.

.PARAMETER FailOn
    [E6] 扫描退出码判定依据（配合 -Action scan / -Quiet）：high（高危项数，默认）|
    medium（高危+中危项数）| any（全部发现项数）| score（健康评分低于阈值）。
    0 = 未超阈值，1 = 超阈值，2 = 参数或扫描错误。只读，不清理任何内容。

.PARAMETER Threshold
    [E6] -FailOn 的阈值：high / medium / any 默认为 1（达到即返回 1）；
    score 模式默认 90（评分低于该值返回 1），可传 1-100。

.PARAMETER NoParallel
    [M11] 关闭受限并行扫描，回退为全串行（默认开启 2-4 路并发，仅纯文件/注册表模块）。

.PARAMETER NoGui
    Không mở GUI: quay lại menu console (mặc định chạy không có -Action sẽ mở GUI).

.PARAMETER GuiCachePath
    [nội bộ] File cache kết quả quét do GUI truyền lại khi tự khởi động lại với quyền
    Administrator (UAC không kế thừa biến môi trường, nên truyền qua tham số dòng lệnh).

.PARAMETER DataDir
    [E7] 用户数据目录（备份 / 快照 / 报告 / 扫描历史 / 日志 / 配置）。省略时优先脚本同目录，
    脚本位于只读目录（如 Program Files）时自动回退 %LOCALAPPDATA%\WinTrash-CN。

.PARAMETER QuietPath
    Ghi thêm bản JSON của chế độ im lặng vào file này (tùy chọn).

.PARAMETER ScanOtherUsers
    Quét luôn hồ sơ của user khác (cần chạy với quyền Administrator).

.PARAMETER RestorePoint
    [S4] Tạo điểm khôi phục hệ thống (System Restore point) trước khi dọn dẹp.
    Mặc định TẮT (opt-in): chỉ có tác dụng khi truyền cờ này (CLI) hoặc tick ô
    trong hộp thoại xác nhận (GUI). Cần quyền Administrator và System Protection
    đang bật; nếu tạo thất bại chỉ cảnh báo, KHÔNG chặn quá trình dọn.

.EXAMPLE
    .\WinTrash.ps1
    .\WinTrash.ps1 -Language vi -Role Developer -Action scan
    .\WinTrash.ps1 -Language en -Action scan -Quiet

.NOTES
    Giấy phép MIT. Tương thích Windows PowerShell 5.1 và PowerShell 7+.
#>

[CmdletBinding()]
param(
    [ValidateSet('vi', 'en', 'zh', 'ru', 'ja', 'ko', 'zh-TW')]
    [string]$Language,
    [ValidateSet('User', 'Developer')]
    [string]$Role,
    [ValidateSet('scan', 'clean', 'downloads', 'devscan', 'install-devradar', 'install-claudefy', 'restore', 'temp', 'schedule', 'health', 'snapshot', 'clean-resume', 'ram', 'license', 'export', 'ignore-manage', 'gui', 'vendor', 'audit', 'space', 'appx', 'assoc', 'rules', 'diagnose')]
    [string]$Action,
    [switch]$Quiet,
    [string]$QuietPath,
    [switch]$ScanOtherUsers,
    [switch]$RestorePoint,
    [switch]$NoGui,
    [switch]$NoParallel,
    [string]$GuiCachePath,
    [string]$Name,
    [string]$DataDir,
    [string]$FailOn = 'high',
    [object]$Threshold = $null
)

$ErrorActionPreference = 'Continue'
# Tắt progress bar mặc định của các cmdlet hệ thống (Get/Remove-NetFirewallRule,
# Invoke-WebRequest...) - chúng vẽ khối xanh to chèn lên giao diện của mình
$ProgressPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

$script:WinTrashVersion = [version]'1.9.4.1'
$script:RestorePoint = [bool]$RestorePoint   # [S4] 清理前创建系统还原点（opt-in，默认关闭）
$script:QuietMode = $false   # [B6] -Quiet: tắt toàn bộ output console, chỉ xuất JSON
$script:UpdateRawBase = ''   # [WinTrash-CN fork] 上游更新通道已禁用（见 CHANGELOG-CN.md；恢复：改为 fork raw 地址）
$script:DataDirOverride = if ($PSBoundParameters.ContainsKey('DataDir')) { [string]$DataDir } else { '' }
$script:DataDir = $null
# [E6] 退出码 / [M11] 并行开关
$script:FailOn = [string]$FailOn
$script:Threshold = $Threshold
$script:NoParallel = [bool]$NoParallel
$script:ScanExitCode = 0
$script:ScanErrors = [System.Collections.Generic.List[string]]::new()

function Get-WtDataDir {
    # [E7] 统一数据根目录：显式 -DataDir > 脚本同目录（可写）> %LOCALAPPDATA%\WinTrash-CN
    if ($script:DataDir) { return $script:DataDir }
    $override = $script:DataDirOverride
    if ([string]::IsNullOrWhiteSpace($override)) {
        try { $override = [string](Get-Variable -Name 'DataDir' -ErrorAction Stop).Value } catch { $override = '' }
    }
    if (-not [string]::IsNullOrWhiteSpace($override)) {
        $full = [System.IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($override))
        [void](New-Item -ItemType Directory -Path $full -Force)
        $script:DataDir = $full.TrimEnd('\')
        return $script:DataDir
    }
    $root = $PSScriptRoot
    if ([string]::IsNullOrWhiteSpace($root)) { $root = Split-Path -Parent $PSCommandPath }
    $probe = Join-Path $root ('.wt-write-' + [Guid]::NewGuid().ToString('N') + '.tmp')
    $writable = $false
    try {
        $fs = [System.IO.File]::Open($probe, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
        $fs.Dispose()
        [System.IO.File]::Delete($probe)
        $writable = $true
    } catch { $writable = $false }
    if ($writable) {
        $script:DataDir = $root
    } else {
        $fallback = Join-Path $env:LOCALAPPDATA 'WinTrash-CN'
        [void](New-Item -ItemType Directory -Path $fallback -Force)
        $script:DataDir = $fallback
    }
    return $script:DataDir
}

# ════════════════════════════ I18N ════════════════════════════
$i18n = @{
    vi = @{
        ChooseLang  = 'Chọn ngôn ngữ / Choose language / 选择语言 / Выберите язык / 言語を選択 / 언어 선택 / 選擇語言:'
        LangFallback = 'i18n: ngôn ngữ {0} thiếu {1} khoá ({2}); dùng fallback tiếng Trung, rồi tiếng Anh.'
        LangUnsupported = 'Không nhận ra ngôn ngữ "{0}"; dùng tiếng Trung.'
        ChooseRole  = 'Bạn là ai?'
        RoleUser    = 'Người dùng thường'
        RoleDev     = 'Developer (thêm quét toolchain, cài DevRadar + Claudefy)'
        MenuTitle   = 'WINTRASH TOOLKIT'
        MenuScan    = 'Quét tổng thể 20 loại tàn dư (chỉ đọc + báo cáo HTML)'
        MenuGui     = 'Mở giao diện đồ họa (WPF GUI)'
        MenuClean   = 'Quét & DỌN DẸP - tự chọn từng mục bằng phím Space'
        MenuDl      = 'Sắp xếp Downloads (xem trước, chọn nhóm, có Undo)'
        MenuDevScan = '[Dev] Quét cache toolchain + dọn cache mồ côi'
        MenuRadar   = '[Dev] Cài DevRadar'
        MenuClaudefy= '[Dev] Cài Claudefy'
        MenuExit    = 'Thoát'
        Prompt      = 'Chọn số'
        Invalid     = 'Lựa chọn không hợp lệ.'
        PressEnter  = 'Nhấn Enter để tiếp tục...'
        Init        = 'Đang khởi tạo'
        Scanning    = 'Đang quét'
        PickerHelp  = '↑/↓ di chuyển  Space chọn  A hết  N bỏ  F lọc mức độ  I ẩn vĩnh viễn  Enter xác nhận  Esc hủy'
        MenuTemp    = 'Dọn file tạm an toàn (Temp > 24 giờ)'
        MenuRestore = 'Khôi phục từ backup (hoàn tác lần dọn trước)'
        MenuSched   = 'Cấu hình lịch quét tự động'
        MenuHealth = 'Kiểm tra sức khoẻ một chạm (dọn cơ bản → dọn sâu → kiểm tra bảo mật)'
        HealthTitle = 'BÁO CÁO KIỂM TRA SỨC KHOẺ'
        HealthBasic = 'Bước 1 · Dọn cơ bản'
        HealthDeep = 'Bước 2 · Dọn sâu'
        HealthAudit = 'Bước 3 · Kiểm tra bảo mật'
        HealthBasicDesc = 'Rủi ro thấp: thư mục rỗng, quy tắc tường lửa / mục tự khởi động / lối tắt hỏng, App Paths còn sót.'
        HealthDeepDesc = 'Rủi ro trung bình: sót lại sau gỡ cài đặt, registry của hãng, tiện ích trình duyệt, PATH / biến môi trường hỏng, sót lại Docker / WSL.'
        HealthAuditDesc = 'Rủi ro cao: IFEO, ngoại lệ Defender, native message, giao thức URL, scheduled task, dịch vụ, chứng thư root. Chỉ kiểm tra, không tự dọn.'
        HealthStepSummary = '{0} mục · khoảng {1} MB · dọn được {2} mục'
        HealthCleanable = 'dọn được'
        HealthAuditOnly = 'chỉ kiểm tra'
        HealthRiskLow = 'Rủi ro thấp'
        HealthRiskMedium = 'Rủi ro trung bình'
        HealthRiskHigh = 'Rủi ro cao'
        HealthCleanStep = 'Dọn {0} mục của bước này? [y/N]'
        HealthDone = 'Kiểm tra xong: {0} mục cần xử lý.'
        HealthNothing = 'Kiểm tra xong: không có mục nào cần xử lý.'
        MenuSnapshot = 'So sánh ảnh chụp & hoàn tác (snapshot)'
        SnapshotTitle = 'Trung tâm so sánh ảnh chụp & hoàn tác'
        SnapshotIntro = 'Mỗi lần dọn tự lưu ảnh chụp trạng thái hệ thống; so sánh khác biệt hoặc hoàn tác toàn bộ một lần dọn.'
        SnapshotEmpty = 'Chưa có ảnh chụp. Hãy chạy một lần dọn.'
        SnapshotDiffTitle = 'So sánh hai ảnh chụp gần nhất'
        SnapshotAdded = 'thêm {0} mục'
        SnapshotRemoved = 'mất {0} mục'
        SnapshotKept = 'giữ {0} mục'
        SnapshotSysChanged = 'trạng thái hệ thống đổi {0} mục'
        SnapshotBatchTitle = 'Các lần dọn có thể hoàn tác'
        SnapshotBatchEmpty = 'Không có lần dọn nào để hoàn tác.'
        SnapshotRollbackAsk = 'Hoàn tác toàn bộ {0}? Registry / scheduled task / PATH sẽ được khôi phục. [y/N]'
        SnapshotRollbackDone = 'Hoàn tác xong: {0} thành công, {1} thất bại.'
        SnapshotNoDiff = 'Cần ít nhất hai ảnh chụp để so sánh.'
        IgnoredHidden = 'Đã ẩn {0} mục theo danh sách bỏ qua (wintrash.ignore.json)'
        DiffFirst   = 'Lần quét đầu tiên đã được lưu để so sánh cho lần sau.'
        DiffNew     = 'So với lần quét {0}: +{1} mục mới, {2} mục đã biến mất'
        RestoreTitle= 'Các bản backup có sẵn (nhập số để khôi phục, Enter để thoát):'
        RestoreNothing = 'Chưa có bản backup nào trong WinTrashBackups.'
        RestoreDone = 'Khôi phục xong: {0} OK, {1} lỗi.'
        TempTitle   = 'DỌN FILE TẠM AN TOÀN - chỉ xóa file cũ hơn 24 giờ'
        TempConfirm = 'Xóa {0:N0} MB file tạm cũ? [y/N]'
        TempDone    = 'Đã giải phóng {0:N0} MB ({1} file).'
        TempNothing = 'Không có file tạm cũ nào đáng kể.'
        SchedCreated= 'Đã tạo lịch quét: task "{0}" ({1}).'
        SchedRemoved= 'Đã xóa lịch quét hàng tháng.'
        SchedAskRemove = 'Lịch quét đã tồn tại. Xóa nó? [y/N]'
        SchedTitle    = 'Lịch quét tự động'
        SchedCfgTask  = 'Tên task'
        SchedCfgFreq  = 'Tần suất'
        SchedCfgDay   = 'Ngày trong tháng'
        SchedCfgWeek  = 'Thứ trong tuần'
        SchedCfgTime  = 'Giờ'
        SchedCfgOther = 'Quét user khác'
        SchedState    = 'Trạng thái task'
        SchedExists   = 'đang tồn tại'
        SchedNotExists= 'chưa tạo'
        SchedOptCreate= 'Tạo / cập nhật task theo cấu hình hiện tại'
        SchedOptDelete= 'Xóa task'
        SchedOptFreq  = 'Đổi tần suất'
        SchedOptDay   = 'Đổi ngày'
        SchedOptTime  = 'Đổi giờ'
        SchedOptName  = 'Đổi tên task'
        SchedOptOther = 'Bật/tắt quét user khác'
        SchedFreqs    = @{ monthly='Hàng tháng'; weekly='Hàng tuần'; daily='Hàng ngày' }
        SchedWeekdays = @{ '0'='Chủ nhật'; '1'='Thứ hai'; '2'='Thứ ba'; '3'='Thứ tư'; '4'='Thứ năm'; '5'='Thứ sáu'; '6'='Thứ bảy' }
        SchedNoDay    = 'Lịch hàng ngày không có ngày trong tháng.'
        QuietBadAction= '-Quiet chỉ dùng cùng -Action scan.'
        Back        = 'Quay lại'
        MenuSwitch  = 'Đổi ngôn ngữ / vai trò'
        UpdateCheck = 'Đang kiểm tra phiên bản mới...'
        UpdateFound = 'Có phiên bản mới {0} (bạn đang dùng {1}). Cập nhật ngay? [y/N]'
        UpdateWhatsNew = 'CÓ GÌ MỚI trong {0}:'
        UpdateMoreNotes = '... và {0} dòng nữa - xem đầy đủ: CHANGELOG.md trên GitHub'
        UpdateDone  = 'Cập nhật thành công - đang khởi động lại...'
        UpdateFail  = 'Không cập nhật được: {0} - tiếp tục dùng phiên bản hiện tại.'
        ElevateAsk  = '{0}/{1} mục cần quyền Administrator. Mở cửa sổ Admin để dọn TOÀN BỘ? [y = mở Admin / n = chỉ dọn phần làm được]'
        ElevateLaunched = 'Đã mở cửa sổ Administrator - phần dọn tiếp tục ở đó (quét lại nhanh rồi tự dọn đúng các mục bạn đã chọn).'
        SkippedAdmin = 'Đã bỏ qua {0} mục cần Administrator.'
        ResumeNothing = 'Không còn mục nào khớp danh sách đã chọn (có thể đã được dọn).'
        MultiUserAsk = 'Máy có {0} user khác ({1}). Quét cả hồ sơ của họ? [y/N]'
        MultiUserOn  = 'Sẽ quét thêm hồ sơ của {0} user khác (AppData, Startup, Run-key, Shortcuts).'
        PickerTitle = 'CHỌN CÁC MỤC MUỐN DỌN (chưa xóa gì cho tới khi bạn xác nhận)'
        NothingFound= 'Không phát hiện mục nào có thể dọn. Máy sạch!'
        NothingSel  = 'Không chọn mục nào - không làm gì cả.'
        ConfirmDel  = 'Xóa {0} mục đã chọn? Mọi mục đều được backup trước. [y/N]'
        ImpactTitle     = 'TỔNG QUAN TÁC ĐỘNG TRƯỚC KHI DỌN [B4]'
        ImpactSummary   = 'Sẽ dọn {0} mục | khoảng {1:N0} MB'
        ImpactCats      = 'Nhóm: {0}'
        ImpactKinds     = 'Cách xóa: {0}'
        ImpactAdminWarn = '⚠ Có {0} mục cần quyền Administrator (sẽ hỏi nâng quyền sau khi xác nhận)'
        ImpactBigWarn   = '⚠ Mục lớn (>1 GB, dọn lâu): {0}'
        ImpactTrace     = 'Căn cứ xác định (giúp bạn quyết định có xóa hay không):'
        ImpactTraceMore = '  … còn {0} mục nữa, xem báo cáo HTML / CSV / JSON'
        ImpactBackup    = 'Mọi thứ được backup trước khi xóa: registry xuất .reg, thư mục/file vào Recycle Bin hoặc thư mục backup, scheduled task xuất XML.'
        RemoveKinds     = @{ RecycleDir='Thư mục → Recycle Bin'; RecycleFile='Tệp → Recycle Bin'; RegKey='Khóa registry'; RegValue='Giá trị registry'; RegKeyMulti='Khóa registry (nhiều view)'; OfflineRegValue='Giá trị registry (hive offline)'; ProtocolKey='Giao thức URL'; Service='Dịch vụ hệ thống'; Task='Scheduled task'; Firewall='Quy tắc firewall'; DefenderPath='Loại trừ Defender (path)'; DefenderProcess='Loại trừ Defender (process)'; PathEntry='Mục PATH'; None='Chỉ báo cáo' }
        Cleaning    = 'Đang dọn dẹp'
        CleanDone   = 'Hoàn tất: {0} OK, {1} lỗi. Backup tại: {2}'
        NeedAdmin   = '(một số mục cần Administrator - mục lỗi hãy chạy lại bằng quyền admin)'
        ScanNonAdminHint = '[Gợi ý] Đang chạy KHÔNG có quyền Administrator: dịch vụ, tác vụ, registry toàn máy, firewall, exclusion Defender, hồ sơ user khác sẽ bị bỏ qua hoặc không truy cập được (lỗi Access is denied là bình thường). Muốn quét đầy đủ, hãy chạy PowerShell bằng quyền Administrator.'
        NeedNode    = 'Cần Node.js >= 18: https://nodejs.org (hoặc: winget install OpenJS.NodeJS.LTS)'
        Installing  = 'Đang cài đặt'
        InstallOk   = 'Cài đặt xong.'
        InstallFail = 'Cài đặt lỗi - xem log: {0}'
        NoInteract  = 'Console không tương tác - bỏ qua bước chọn (dùng -Action scan để xem báo cáo).'
        DlTitle     = 'SẮP XẾP DOWNLOADS - chọn nhóm muốn áp dụng'
        DlNothing   = 'Không có file rời nào cần sắp xếp.'
        DlDone      = 'Đã sắp xếp {0} file. Hoàn tác: {1}'
        ReportSaved = 'Báo cáo HTML: {0}'
        Found       = 'phát hiện'
        NoteVi      = 'Lưu ý: khung báo cáo đã song ngữ (Việt/Anh); chi tiết các mục đã dịch sang tiếng Trung (M2b).'
        MenuRam     = 'Dọn RAM (nhẹ nhàng / bất chấp)'
        RamTitle    = 'DỌN RAM - chọn chế độ'
        RamStatus   = 'RAM trống: {0:N0} MB / {1:N0} MB tổng'
        RamModeDeep = 'BẤT CHẤP - đóng ứng dụng bạn chọn rồi dọn sâu (cẩn thận dữ liệu chưa lưu)'
        RamModeSoft = 'NHẸ NHÀNG - chỉ dọn rác RAM (nén working set, xả cache chờ), KHÔNG đóng ứng dụng'
        RamKillWarn = 'CẢNH BÁO: đóng ứng dụng có thể mất dữ liệu chưa lưu. App được đóng LỊCH SỰ trước (kịp hỏi lưu); chỉ buộc dừng nếu bạn đồng ý thêm một lần nữa.'
        RamPickTitle= 'CHỌN ỨNG DỤNG MUỐN ĐÓNG (chưa đóng gì cho tới khi bạn xác nhận)'
        RamKillConfirm = 'Đóng {0} ứng dụng đã chọn? [y/N]'
        RamClosed   = 'Đã đóng lịch sự {0} ứng dụng.'
        RamForceAsk = '{0} ứng dụng chưa tự đóng ({1}). BUỘC DỪNG ngay - mất dữ liệu chưa lưu? [y/N]'
        RamForceDone= 'Đã buộc dừng {0} ứng dụng.'
        RamNoApps   = 'Không có ứng dụng cửa sổ nào để đóng.'
        RamCleaning = 'Đang dọn rác RAM'
        RamNeedAdmin= 'Chưa chạy Administrator - chỉ nén được working set của tiến trình truy cập được; xả standby cache cần quyền admin.'
        RamSwept    = 'Đã nén working set của {0} tiến trình ({1} tiến trình không truy cập được).'
        RamPurged   = 'Đã xả standby cache + trang modified của hệ thống (quyền admin).'
        RamDone     = 'RAM trống: {0:N0} MB -> {1:N0} MB (chênh lệch {2:+#,0;-#,0;0} MB).'
        MenuLicense = 'Kiểm tra bản quyền Windows (phát hiện KMS lậu / MAS / HWID)'
        AdminYes   = 'Đang chạy với quyền Administrator: mọi vị trí quét đều dùng được.'
        AdminNo    = 'Đang chạy KHÔNG có quyền Administrator: dịch vụ, tác vụ, registry toàn máy, firewall, Defender, hồ sơ user khác sẽ bị bỏ qua.'
        AdminTip   = 'Muốn kết quả đầy đủ, hãy chuột phải > Run as administrator (hoặc Win+X > Terminal (Admin)) rồi chạy script.'
        MenuExport = 'Xuất kết quả quét (CSV + JSON, quét chỉ đọc)'
        MenuIgnore = 'Quản lý danh sách bỏ qua (xem / bỏ mục đã ẩn vĩnh viễn)'
        ExportDone = 'Đã xuất {0} mục (CSV / JSON / HTML).'
        IgnoreTitle= 'Danh sách bỏ qua: {0} mục - nhập số (cách nhau dấu phẩy) để bỏ, C xóa hết, 0/Enter quay lại'
        IgnoreEmpty= 'Danh sách bỏ qua trống (chưa có wintrash.ignore.json).'
        IgnoreHelp = 'Nhập số (có thể nhiều, vd 1,3,5) để bỏ; C xóa tất cả; 0 hoặc Enter quay lại.'
        IgnoreCleared= 'Đã xóa toàn bộ danh sách bỏ qua.'
        IgnoreRemoved= 'Đã bỏ {0} mục khỏi danh sách.'
        LicTitle    = 'KIỂM TRA BẢN QUYỀN WINDOWS - chỉ đọc, không thay đổi gì'
        LicRunning  = 'Đang kiểm tra bản quyền Windows'
        LicDetected    = 'PHÁT HIỆN'
        LicNotDetected = 'KHÔNG PHÁT HIỆN'
        LicValid    = 'HỢP LỆ'
        LicInvalid  = 'KHÔNG HỢP LỆ'
        LicClean    = 'Lịch sử dòng lệnh sạch'
        LicNotClean = 'Lịch sử dòng lệnh KHÔNG sạch'
        LicSummaryClean = 'Kết luận: {0}/{1} hạng mục sạch - không thấy dấu hiệu bẻ khóa bản quyền.'
        LicSummaryBad   = 'Kết luận: {0}/{1} hạng mục có dấu hiệu bẻ khóa / can thiệp bản quyền.'
        LicNeedAdmin = '(mẹo: chạy bằng Administrator để kiểm tra đầy đủ hơn - dịch vụ, task hệ thống)'
        Lic1 = 'KMS Crack - cấu hình máy chủ KMS lậu'
        Lic2 = 'MAS / HWID - lịch sử dòng lệnh'
        Lic3 = 'KMS38 Hook - cấu trúc thời hạn kích hoạt'
        Lic4 = 'Logic bản quyền - đối chiếu kênh cấp phép và BIOS'
        Lic5 = 'Thư mục tool lậu - KMSpico / KMSAuto / KMS Online'
        Lic6 = 'Tác vụ ẩn - task gia hạn lậu trong Task Scheduler'
        Lic7 = 'Can thiệp Registry - khóa chặn kiểm tra bản quyền'
        Lic8 = 'Kết nối máy chủ không an toàn - hosts + cổng KMS 1688'
        LicGenTitle  = 'TÌNH TRẠNG BẢN QUYỀN - xác minh chính hãng'
        LicEdition   = 'Phiên bản Windows'
        LicActStatus = 'Trạng thái kích hoạt'
        LicGenVerify = 'Xác minh Microsoft (SLWGA)'
        LicChannel   = 'Kênh cấp phép'
        LicBiosKey   = 'Key OEM trong BIOS (OA3)'
        LicSt0 = 'Chưa có giấy phép (Unlicensed)'
        LicSt1 = 'Đã kích hoạt (Licensed)'
        LicSt2 = 'Chưa kích hoạt - đang hạn dùng ban đầu (OOB Grace)'
        LicSt3 = 'Cần kích hoạt lại - thay đổi phần cứng (OOT Grace)'
        LicSt4 = 'KHÔNG chính hãng - đang hạn ân hạn (Non-Genuine Grace)'
        LicSt5 = 'Chế độ thông báo - kích hoạt không hợp lệ (Notification)'
        LicSt6 = 'Hạn ân hạn mở rộng (Extended Grace)'
        LicGenGenuine  = 'CHÍNH HÃNG - giấy phép nguyên vẹn'
        LicGenInvalid  = 'KHÔNG CHÍNH HÃNG - giấy phép không hợp lệ'
        LicGenTampered = 'KHÔNG CHÍNH HÃNG - giấy phép bị can thiệp (Tampered)'
        LicGenOffline  = 'Chưa xác minh được (offline) - dựa theo trạng thái kích hoạt'
        LicGenApiFail  = 'Không gọi được API xác minh - dựa theo trạng thái kích hoạt'
        LicOemYes = 'Có ({0}) - máy xuất xưởng kèm bản quyền Windows'
        LicOemNo  = 'Không - máy không kèm bản quyền OEM'
        LicUnknown = 'Không xác định'
        LicVerdictGenuine    = 'Windows của bạn là bản quyền CHÍNH HÃNG - yên tâm sử dụng.'
        LicVerdictTraces     = 'Windows đã kích hoạt chính hãng NHƯNG còn dấu vết công cụ bẻ khóa (mục đỏ ở trên) - nên gỡ sạch để tránh rủi ro bảo mật và pháp lý.'
        LicVerdictNotGenuine = 'Windows CHƯA có bản quyền hợp lệ - cân nhắc mua bản quyền chính hãng để tránh rủi ro pháp lý và bảo mật.'
        LicBuy1 = 'Mua chính hãng tại nguồn chính thức của Microsoft: microsoft.com/vi-vn (Microsoft Store), hoặc dùng bản Windows cài sẵn theo máy của nhà sản xuất.'
        LicBuy2 = 'Cảnh giác key giá rẻ bất thường (vài chục ~ vài trăm nghìn đồng): thường là key OEM/volume trôi nổi, có thể bị Microsoft thu hồi bất cứ lúc nào.'
        LicBuy3 = 'Tự kiểm tra nhanh trong Windows: Settings > System > Activation.'
        LicLawVN = 'Lưu ý pháp lý: dùng phần mềm không bản quyền là hành vi xâm phạm quyền tác giả và có thể bị xử lý theo pháp luật sở hữu trí tuệ của quốc gia bạn đang sử dụng; doanh nghiệp nên dùng bản quyền hợp lệ.'
        VendorCliUsage = 'Cách dùng: WinTrash.ps1 -Action vendor -Name <từ khóa nhà cung cấp> (báo cáo chỉ đọc, không dọn, không ghi lịch sử)'
        VendorCliAvailable = 'Đối chiếu: ID / tên hiển thị / mẫu kiểm tra hiện diện (không phân biệt hoa thường). Hiện có {0} nhà cung cấp: {1}'
        VendorCliNoMatch = 'Không tìm thấy nhà cung cấp khớp "{0}" (hiện có {1}): {2}'
        VendorCliTitle = 'Báo cáo theo nhà cung cấp (chỉ đọc): {0}'
        VendorCliPresent = '  ! Ứng dụng vẫn được cài (khớp kiểm tra hiện diện): bỏ qua quét quy tắc để tránh báo nhầm.'
        VendorCliAbsent = '  Ứng dụng vắng mặt (không có trong bảng gỡ cài đặt và thư mục cài đặt), đối chiếu quy tắc sót lại:'
        VendorCliNoHits = '    không có mục khớp'
        VendorCliHitCount = '    khớp {0} mục (chỉ đọc, không dọn):'
        VendorCliHitLine = '      [{0}] {1} -> {2}  [{3}]{4}'
        VendorCliDone = 'Xong: khớp {0} nhà cung cấp, tổng {1} mục khớp (chỉ đọc).'
        AuditCliTitle = 'Kiểm tra bảo mật tự khởi động (chỉ đọc, không mạng)'
        AuditCliSummary = 'Đã kiểm tra {0} mục tự khởi động (Run/RunOnce, thư mục khởi động, dịch vụ, tác vụ): {1} mục có gợi ý rủi ro, mất {2:N2} giây'
        AuditCliEmpty = 'Không có mục tự khởi động.'
        AuditCliNone = 'Không có mục tự khởi động có gợi ý rủi ro.'
        AuditCliDisclaimer = 'Miễn trừ: các nhãn trên chỉ là gợi ý rủi ro theo heuristic, không phải kết luận mã độc; công cụ không cung cấp xóa một chạm, hãy tự kiểm chứng.'
        AuditCliHint = 'Gợi ý: trang "Kiểm tra sức khoẻ một chạm" trong GUI chạy cùng kiểm tra này kèm chi tiết từng mục.'
        AuditTagUserWritable = 'Thư mục người dùng ghi được'
        AuditTagSuspiciousCommand = 'Dòng lệnh đáng ngờ'
        AuditTagSystemServiceUserDir = 'Dịch vụ SYSTEM nằm trong thư mục người dùng'
        AuditTagDoubleExtension = 'Đuôi kép'
        AuditTagHidden = 'Thuộc tính ẩn'
        AuditTagRandomName = 'Tên tệp có vẻ ngẫu nhiên'
        AuditTagBadSignature = 'Không có chữ ký số hợp lệ'
        AuditTagSignatureUnchecked = 'Chưa kiểm chữ ký (vượt ngân sách thời gian)'
        MenuSpace = 'Xem chỗ nào chiếm dung lượng trên ổ C: (chỉ xem, không tự xóa)'
        MenuAppx = 'Kiểm tra thư mục mồ côi UWP / Appx (chỉ đọc)'
        MenuAssoc = 'Kiểm tra phông chữ & liên kết tệp hỏng (chỉ đọc)'
        MenuRulesCheck = 'Tự kiểm tra bộ quy tắc nhà cung cấp (chỉ đọc)'
        MenuDiagnose = 'Tạo gói chẩn đoán đã ẩn danh (để báo lỗi)'
        SpaceTitle = 'Phân tích dung lượng ổ C: (chỉ xem dung lượng, không tự xóa)'
        SpaceSummary = 'Đã kiểm tra {0} vị trí, tổng khoảng {1:N1} MB; trong đó {2:N1} MB ({3} tệp không đụng đến quá {4} giờ) có thể chọn dọn. Mất {5:N1} giây.'
        SpaceTruncated = 'Đã dừng sớm để bạn không phải chờ lâu; dưới đây là kết quả tìm được.'
        SpaceHintOnly = 'Chỉ nhắc nhở'
        SpaceCleanable = 'Có thể chọn dọn'
        SpaceReadOnly = 'Chỉ xem dung lượng'
        SpaceTopTitle = '20 tệp lớn nhất'
        SpaceTopEmpty = 'Không tìm thấy tệp lớn.'
        SpaceDisclaimer = 'Chỉ được chọn tệp cũ trên 24 giờ trong Tệp tạm của ứng dụng của tôi / Tệp tạm của Windows / Bản ghi ứng dụng bị lỗi trong mục Phân tích dung lượng, rồi đi qua xác nhận / sao lưu / Thùng rác hiện có.'
        SpaceBusy = 'Đang kiểm tra các vị trí chiếm dung lượng trên ổ C:...'
        SpaceCatUserTemp = 'Tệp tạm của ứng dụng của tôi'
        SpaceCatWindowsTemp = 'Tệp tạm của Windows'
        SpaceCatCrashDumps = 'Bản ghi ứng dụng bị lỗi'
        SpaceCatWinUpdate = 'Tệp tải về của Windows Update'
        SpaceCatDeliveryOpt = 'Bộ nhớ chia sẻ của Windows Update'
        SpaceCatThumbCache = 'Ảnh thu nhỏ của hình ảnh và biểu tượng'
        SpaceCatCbsLogs = 'Nhật ký cài đặt Windows'
        SpaceCatPrefetch = 'Bản ghi khởi chạy ứng dụng'
        SpaceCatSysHints = 'Tệp ngủ đông và bản sao Windows cũ'
        SpaceCatFiles = '{0:N1} MB · {1} tệp'
        SpaceCatOldFiles = 'Có thể dọn: {0} tệp cũ / {1:N1} MB'
        SpaceTopLine = '{0,2}. {1,9:N1} MB  [{2}]  {3}'
        AppxTitle = 'Kiểm tra thư mục mồ côi UWP / Appx (chỉ đọc)'
        AppxSummary = '{0} · {1} gói · {2} bên thứ ba · {3} danh sách trắng · {4} thư mục mồ côi · {5:N2} s'
        AppxScopeAll = 'Tất cả người dùng (-AllUsers)'
        AppxScopeUser = 'Người dùng hiện tại'
        AppxDegradedAdmin = 'Không phải Administrator: đã hạ xuống phạm vi người dùng hiện tại.'
        AppxDegradedFail = 'Liệt kê tất cả người dùng thất bại: đã hạ xuống phạm vi người dùng hiện tại.'
        AppxThirdPartyTitle = 'Gói bên thứ ba (trừ Microsoft.* / Windows.*)'
        AppxNone = 'Không có gói Appx bên thứ ba.'
        AppxVhdxHint = 'Tìm thấy .vhdx: chỉ gợi ý, không xóa (có thể là dữ liệu WSL).'
        AppxOrphanTitle = 'Thư mục gói mồ côi (đối chiếu %LOCALAPPDATA%\Packages)'
        AppxOrphanNone = 'Không có thư mục gói mồ côi.'
        AppxDisclaimer = 'Chỉ đọc tuyệt đối: không xóa gói hay thư mục; GUI chỉ mở thư mục để tự kiểm tra.'
        AppxBusy = 'Đang liệt kê gói Appx và thư mục mồ côi...'
        HealthScoreTitle = 'Điểm sạch (0–100, trọng số công khai)'
        HealthScoreLine = '{0} điểm ({1}) · {2} mục · ~{3:N1} MB'
        HealthScoreClean = 'Không bị trừ điểm; phạm vi quét hiện tại khá sạch.'
        HealthGradeA = 'Tốt nhất'
        HealthGradeB = 'Tốt'
        HealthGradeC = 'Trung bình'
        HealthGradeD = 'Cần xử lý'
        HealthScoreAuditItems = 'Mục kiểm tra bảo mật (-3 / mục, tối đa 25)'
        HealthScoreHighItems = 'Mục nguy hiểm khác (-2 / mục, tối đa 30)'
        HealthScoreMediumItems = 'Mục trung bình khác (-1 / mục, tối đa 15)'
        HealthScoreLargeSize = 'Tàn dư trên 500 MB (-2 / 500 MB, tối đa 10)'
        HealthScoreManyRemovable = 'Trên 20 mục có thể dọn (-1 / 5 mục, tối đa 10)'
        HealthTrendTitle = 'Xu hướng 12 lần quét gần nhất'
        HealthTrendEmpty = 'Chưa có lịch sử.'
        HealthTrendLegacy = 'Cũ'
        HealthBattleTitle = 'Báo cáo dọn dẹp (từ cleanup.log)'
        HealthBattleLine = '{0} đợt · {1} thành công · {2} thất bại'
        HealthBattleNote = 'Chỉ đếm số mục và số đợt; không ước tính dung lượng giải phóng (Thùng rác và dọn lặp làm sai lệch tổng).'
    }
    en = @{
        ChooseLang  = 'Chọn ngôn ngữ / Choose language / 选择语言 / Выберите язык / 言語を選択 / 언어 선택 / 選擇語言:'
        LangFallback = 'i18n: language {0} is missing {1} key(s) ({2}); using Chinese, then English as fallback.'
        LangUnsupported = 'Unknown language "{0}"; using Chinese instead.'
        ChooseRole  = 'Who are you?'
        RoleUser    = 'Regular user'
        RoleDev     = 'Developer (adds toolchain scan, DevRadar + Claudefy install)'
        MenuTitle   = 'WINTRASH TOOLKIT'
        MenuScan    = 'Full scan - 20 leftover types (read-only + HTML report)'
        MenuGui     = 'Open graphical interface (WPF GUI)'
        MenuClean   = 'Scan & CLEAN - pick items one by one with Space'
        MenuDl      = 'Organize Downloads (preview, pick groups, undo available)'
        MenuDevScan = '[Dev] Toolchain cache scan + clean orphan caches'
        MenuRadar   = '[Dev] Install DevRadar'
        MenuClaudefy= '[Dev] Install Claudefy'
        MenuExit    = 'Exit'
        Prompt      = 'Enter a number'
        Invalid     = 'Invalid choice.'
        PressEnter  = 'Press Enter to continue...'
        Init        = 'Initializing'
        Scanning    = 'Scanning'
        PickerHelp  = '↑/↓ move  Space toggle  A all  N none  F filter severity  I ignore forever  Enter confirm  Esc cancel'
        MenuTemp    = 'Safe temp cleanup (Temp files > 24h)'
        MenuRestore = 'Restore from backup (undo previous cleanup)'
        MenuSched   = 'Configure the automatic scan schedule'
        MenuHealth = 'One-click health check (basic → deep → security audit)'
        HealthTitle = 'ONE-CLICK HEALTH CHECK'
        HealthBasic = 'Step 1 · Basic cleanup'
        HealthDeep = 'Step 2 · Deep cleanup'
        HealthAudit = 'Step 3 · Security audit'
        HealthBasicDesc = 'Low risk: empty folders, broken firewall rules / startup items / shortcuts, App Paths leftovers.'
        HealthDeepDesc = 'Medium risk: uninstall leftovers, vendor registry, browser extension leftovers, invalid PATH / env vars, Docker / WSL leftovers.'
        HealthAuditDesc = 'High risk: IFEO, Defender exclusions, native messages, URL protocols, scheduled tasks, services, root certificates. Audit only - never auto-cleaned.'
        HealthStepSummary = '{0} items · about {1} MB · {2} cleanable'
        HealthCleanable = 'cleanable'
        HealthAuditOnly = 'audit only'
        HealthRiskLow = 'Low risk'
        HealthRiskMedium = 'Medium risk'
        HealthRiskHigh = 'High risk'
        HealthCleanStep = 'Clean the {0} items of this step? [y/N]'
        HealthDone = 'Health check done: {0} items need attention.'
        HealthNothing = 'Health check done: nothing needs attention.'
        MenuSnapshot = 'Snapshot compare & rollback'
        SnapshotTitle = 'Snapshot compare & rollback center'
        SnapshotIntro = 'Every clean writes a system state snapshot; compare two of them or roll back an entire clean batch.'
        SnapshotEmpty = 'No snapshot yet. Run a clean once.'
        SnapshotDiffTitle = 'Compare the two latest snapshots'
        SnapshotAdded = '{0} items added'
        SnapshotRemoved = '{0} items gone'
        SnapshotKept = '{0} items kept'
        SnapshotSysChanged = '{0} system state changes'
        SnapshotBatchTitle = 'Clean batches that can be rolled back'
        SnapshotBatchEmpty = 'No batch to roll back.'
        SnapshotRollbackAsk = 'Roll back the whole batch {0}? Registry / scheduled tasks / PATH will be restored. [y/N]'
        SnapshotRollbackDone = 'Rollback done: {0} OK, {1} failed.'
        SnapshotNoDiff = 'At least two snapshots are needed for a comparison.'
        IgnoredHidden = '{0} items hidden by ignore list (wintrash.ignore.json)'
        DiffFirst   = 'First scan saved as baseline for future comparison.'
        DiffNew     = 'Compared to scan {0}: +{1} new items, {2} items gone'
        RestoreTitle= 'Available backups (enter number to restore, Enter to exit):'
        RestoreNothing = 'No backups found in WinTrashBackups.'
        RestoreDone = 'Restore finished: {0} OK, {1} failed.'
        TempTitle   = 'SAFE TEMP CLEANUP - only files older than 24 hours'
        TempConfirm = 'Delete {0:N0} MB of old temp files? [y/N]'
        TempDone    = 'Freed {0:N0} MB ({1} files).'
        TempNothing = 'No significant old temp files.'
        SchedCreated= 'Scan schedule created: task "{0}" ({1}).'
        SchedRemoved= 'Monthly scan schedule removed.'
        SchedAskRemove = 'Schedule already exists. Remove it? [y/N]'
        SchedTitle    = 'Scheduled scan task'
        SchedCfgTask  = 'Task name'
        SchedCfgFreq  = 'Schedule'
        SchedCfgDay   = 'Day of month'
        SchedCfgWeek  = 'Day of week'
        SchedCfgTime  = 'Time'
        SchedCfgOther = 'Scan other users'
        SchedState    = 'Task state'
        SchedExists   = 'exists'
        SchedNotExists= 'not created'
        SchedOptCreate= 'Create / update task with current settings'
        SchedOptDelete= 'Delete task'
        SchedOptFreq  = 'Change frequency'
        SchedOptDay   = 'Change day'
        SchedOptTime  = 'Change time'
        SchedOptName  = 'Change task name'
        SchedOptOther = 'Toggle scanning other users'
        SchedFreqs    = @{ monthly='Monthly'; weekly='Weekly'; daily='Daily' }
        SchedWeekdays = @{ '0'='Sunday'; '1'='Monday'; '2'='Tuesday'; '3'='Wednesday'; '4'='Thursday'; '5'='Friday'; '6'='Saturday' }
        SchedNoDay    = 'A daily schedule has no day-of-month setting.'
        QuietBadAction= '-Quiet can only be used together with -Action scan.'
        Back        = 'Back'
        MenuSwitch  = 'Change language / role'
        UpdateCheck = 'Checking for updates...'
        UpdateFound = 'New version {0} available (you have {1}). Update now? [y/N]'
        UpdateWhatsNew = 'WHAT''S NEW in {0} (notes are in Vietnamese):'
        UpdateMoreNotes = '... and {0} more lines - full notes: CHANGELOG.md on GitHub'
        UpdateDone  = 'Updated successfully - restarting...'
        UpdateFail  = 'Update failed: {0} - continuing with current version.'
        ElevateAsk  = '{0}/{1} items require Administrator. Open an Admin window to clean EVERYTHING? [y = elevate / n = clean what is possible now]'
        ElevateLaunched = 'Administrator window opened - cleanup continues there (quick re-scan, then cleans exactly what you picked).'
        SkippedAdmin = 'Skipped {0} items that require Administrator.'
        ResumeNothing = 'No items match the saved selection (they may already be cleaned).'
        MultiUserAsk = 'This machine has {0} other user(s) ({1}). Scan their profiles too? [y/N]'
        MultiUserOn  = 'Will also scan {0} other user profile(s) (AppData, Startup, Run keys, Shortcuts).'
        PickerTitle = 'SELECT ITEMS TO CLEAN (nothing is deleted until you confirm)'
        NothingFound= 'Nothing cleanable found. Your machine is clean!'
        NothingSel  = 'Nothing selected - no action taken.'
        ConfirmDel  = 'Delete {0} selected items? Everything is backed up first. [y/N]'
        ImpactTitle     = 'IMPACT PREVIEW BEFORE CLEANING [B4]'
        ImpactSummary   = 'Will clean {0} items | about {1:N0} MB'
        ImpactCats      = 'Categories: {0}'
        ImpactKinds     = 'Removal kinds: {0}'
        ImpactAdminWarn = '⚠ {0} item(s) need Administrator (elevation will be offered after confirmation)'
        ImpactBigWarn   = '⚠ Large items (>1 GB, slow to clean): {0}'
        ImpactTrace     = 'Evidence used to decide (helps you judge what to keep):'
        ImpactTraceMore = '  … {0} more, see the HTML / CSV / JSON report'
        ImpactBackup    = 'Everything is backed up before deletion: registry exported to .reg, folders/files to Recycle Bin or backup dir, scheduled tasks to XML.'
        RemoveKinds     = @{ RecycleDir='Directory → Recycle Bin'; RecycleFile='File → Recycle Bin'; RegKey='Registry key'; RegValue='Registry value'; RegKeyMulti='Registry key (multi-view)'; OfflineRegValue='Registry value (offline hive)'; ProtocolKey='URL protocol'; Service='System service'; Task='Scheduled task'; Firewall='Firewall rule'; DefenderPath='Defender exclusion (path)'; DefenderProcess='Defender exclusion (process)'; PathEntry='PATH entry'; None='Report only' }
        Cleaning    = 'Cleaning'
        CleanDone   = 'Done: {0} OK, {1} failed. Backup at: {2}'
        NeedAdmin   = '(some items need Administrator - re-run elevated for failed ones)'
        ScanNonAdminHint = '[Hint] Running without Administrator: services, scheduled tasks, machine-wide registry, firewall, Defender exclusions and other user profiles will be skipped or inaccessible (Access is denied messages are expected). For a full scan, right-click PowerShell and choose Run as administrator.'
        NeedNode    = 'Node.js >= 18 required: https://nodejs.org (or: winget install OpenJS.NodeJS.LTS)'
        Installing  = 'Installing'
        InstallOk   = 'Install finished.'
        InstallFail = 'Install failed - see log: {0}'
        NoInteract  = 'Console is not interactive - selection skipped (use -Action scan for a report).'
        DlTitle     = 'ORGANIZE DOWNLOADS - pick groups to apply'
        DlNothing   = 'No loose files to organize.'
        DlDone      = 'Organized {0} files. Undo: {1}'
        ReportSaved = 'HTML report: {0}'
        Found       = 'found'
        NoteVi      = 'Note: report frame is bilingual (EN/zh); finding details are now in Chinese (M2b).'
        MenuRam     = 'Clean RAM (soft / aggressive)'
        RamTitle    = 'CLEAN RAM - pick a mode'
        RamStatus   = 'Free RAM: {0:N0} MB / {1:N0} MB total'
        RamModeDeep = 'AGGRESSIVE - close apps you pick, then deep clean (watch out for unsaved work)'
        RamModeSoft = 'SOFT - only flush RAM junk (trim working sets, purge standby cache), closes NOTHING'
        RamKillWarn = 'WARNING: closing apps may lose unsaved work. Apps are closed GRACEFULLY first (they can prompt to save); force-kill only happens if you agree once more.'
        RamPickTitle= 'SELECT APPS TO CLOSE (nothing is closed until you confirm)'
        RamKillConfirm = 'Close {0} selected apps? [y/N]'
        RamClosed   = 'Gracefully closed {0} apps.'
        RamForceAsk = '{0} apps did not close ({1}). FORCE KILL now - unsaved work will be lost? [y/N]'
        RamForceDone= 'Force-killed {0} apps.'
        RamNoApps   = 'No windowed apps available to close.'
        RamCleaning = 'Flushing RAM junk'
        RamNeedAdmin= 'Not running as Administrator - only accessible working sets get trimmed; purging standby cache needs admin.'
        RamSwept    = 'Trimmed working sets of {0} processes ({1} not accessible).'
        RamPurged   = 'Purged system standby cache + modified pages (admin).'
        RamDone     = 'Free RAM: {0:N0} MB -> {1:N0} MB (delta {2:+#,0;-#,0;0} MB).'
        MenuLicense = 'Windows license audit (detect pirated KMS / MAS / HWID traces)'
        AdminYes   = 'Running as Administrator: every scan location is available.'
        AdminNo    = 'Running WITHOUT Administrator: services, scheduled tasks, machine-wide registry, firewall, Defender exclusions and other user profiles will be skipped.'
        AdminTip   = 'For complete results, right-click > Run as administrator (or Win+X > Terminal (Admin)) and start this script from there.'
        MenuExport = 'Export scan results (CSV + JSON, read-only scan)'
        MenuIgnore = 'Manage ignore list (view / remove permanently ignored items)'
        ExportDone = 'Exported {0} findings (CSV / JSON / HTML written)'
        IgnoreTitle= 'Permanent ignore list: {0} item(s) - enter numbers (comma separated) to remove, C clears all, 0/Enter back'
        IgnoreEmpty= 'Ignore list is empty (wintrash.ignore.json missing or has no entries).'
        IgnoreHelp = 'Enter numbers (multiple allowed, e.g. 1,3,5) to remove; C clears all; 0 or Enter goes back.'
        IgnoreCleared= 'Ignore list cleared.'
        IgnoreRemoved= 'Removed {0} ignored item(s).'
        LicTitle    = 'WINDOWS LICENSE AUDIT - read-only, changes nothing'
        LicRunning  = 'Auditing Windows activation'
        LicDetected    = 'DETECTED'
        LicNotDetected = 'NOT DETECTED'
        LicValid    = 'VALID'
        LicInvalid  = 'INVALID'
        LicClean    = 'Command-line history is clean'
        LicNotClean = 'Command-line history is NOT clean'
        LicSummaryClean = 'Verdict: {0}/{1} checks clean - no signs of activation cracks.'
        LicSummaryBad   = 'Verdict: {0}/{1} checks show signs of cracking / license tampering.'
        LicNeedAdmin = '(tip: run as Administrator for a fuller audit - services, system tasks)'
        Lic1 = 'KMS crack - rogue KMS server configuration'
        Lic2 = 'MAS / HWID - command-line history'
        Lic3 = 'KMS38 hook - activation expiry structure'
        Lic4 = 'License logic - license channel vs BIOS cross-check'
        Lic5 = 'Pirate tool folders - KMSpico / KMSAuto / KMS Online'
        Lic6 = 'Hidden tasks - rogue renewal tasks in Task Scheduler'
        Lic7 = 'Registry tampering - keys blocking license validation'
        Lic8 = 'Unsafe activation servers - hosts file + KMS port 1688'
        LicGenTitle  = 'LICENSE STATUS - genuine verification'
        LicEdition   = 'Windows edition'
        LicActStatus = 'Activation status'
        LicGenVerify = 'Microsoft verification (SLWGA)'
        LicChannel   = 'License channel'
        LicBiosKey   = 'OEM key in BIOS (OA3)'
        LicSt0 = 'Unlicensed'
        LicSt1 = 'Activated (Licensed)'
        LicSt2 = 'Not activated - initial grace period (OOB Grace)'
        LicSt3 = 'Reactivation needed - hardware changed (OOT Grace)'
        LicSt4 = 'NON-GENUINE - in grace period (Non-Genuine Grace)'
        LicSt5 = 'Notification mode - activation invalid'
        LicSt6 = 'Extended grace period'
        LicGenGenuine  = 'GENUINE - license intact'
        LicGenInvalid  = 'NOT GENUINE - invalid license'
        LicGenTampered = 'NOT GENUINE - license tampered'
        LicGenOffline  = 'Could not verify (offline) - falling back to activation status'
        LicGenApiFail  = 'Verification API unavailable - falling back to activation status'
        LicOemYes = 'Yes ({0}) - machine shipped with a Windows license'
        LicOemNo  = 'No - machine did not ship with an OEM license'
        LicUnknown = 'Unknown'
        LicVerdictGenuine    = 'Your Windows is GENUINE - nothing to worry about.'
        LicVerdictTraces     = 'Windows is genuinely activated BUT crack-tool traces remain (red items above) - clean them up to avoid security and legal risks.'
        LicVerdictNotGenuine = 'Windows does NOT have a valid license - consider buying a genuine license to avoid legal and security risks.'
        LicBuy1 = 'Buy genuine only from Microsoft official sources: microsoft.com (Microsoft Store), or use the Windows preinstalled by your PC manufacturer.'
        LicBuy2 = 'Beware of unusually cheap keys (a few USD): usually grey-market OEM/volume keys that Microsoft can revoke at any time.'
        LicBuy3 = 'Quick self-check in Windows: Settings > System > Activation.'
        LicLawVN = 'Legal note: using unlicensed software infringes copyright and may be penalized under the intellectual-property law of your jurisdiction; organizations should use properly licensed software.'
        VendorCliUsage = 'Usage: WinTrash.ps1 -Action vendor -Name <vendor keyword> (read-only report; no cleaning, no scan history)'
        VendorCliAvailable = 'Match: vendor id / display name / presence patterns (case-insensitive). {0} vendors available: {1}'
        VendorCliNoMatch = 'No vendor matched "{0}" ({1} available): {2}'
        VendorCliTitle = 'Vendor-targeted report (read-only): {0}'
        VendorCliPresent = '  ! App is still installed (presence check hit): rule scan skipped to avoid false leftovers.'
        VendorCliAbsent = '  App absent (not in uninstall table or install folders); matching leftover rules:'
        VendorCliNoHits = '    no hits'
        VendorCliHitCount = '    {0} hit(s) (read-only, not cleaned):'
        VendorCliHitLine = '      [{0}] {1} -> {2}  [{3}]{4}'
        VendorCliDone = 'Done: {0} vendor(s) matched, {1} hit(s) total (read-only).'
        AuditCliTitle = 'Startup security audit (read-only, offline)'
        AuditCliSummary = 'Checked {0} startup items (Run/RunOnce, startup folders, services, scheduled tasks): {1} flagged in {2:N2} s'
        AuditCliEmpty = 'No startup items found.'
        AuditCliNone = 'No flagged startup items.'
        AuditCliDisclaimer = 'Disclaimer: these tags are heuristic hints only, not a malware verdict; no one-click removal is offered - verify before acting.'
        AuditCliHint = 'Tip: the GUI "Health check" page runs the same audit with per-item details.'
        AuditTagUserWritable = 'User-writable folder'
        AuditTagSuspiciousCommand = 'Suspicious command line'
        AuditTagSystemServiceUserDir = 'SYSTEM service in user folder'
        AuditTagDoubleExtension = 'Double extension'
        AuditTagHidden = 'Hidden attribute'
        AuditTagRandomName = 'Likely random filename'
        AuditTagBadSignature = 'No valid digital signature'
        AuditTagSignatureUnchecked = 'Signature unchecked (time budget)'
        MenuSpace = 'See what is taking up space on C: (view only, no auto-delete)'
        MenuAppx = 'UWP / Appx orphan directory audit (read-only)'
        MenuAssoc = 'Broken fonts & file associations audit (read-only)'
        MenuRulesCheck = 'Vendor rule pack self-check (read-only)'
        MenuDiagnose = 'Create redacted diagnostics bundle (for bug reports)'
        SpaceTitle = 'C: Drive Space Analysis (size only, no automatic deletion)'
        SpaceSummary = 'Checked {0} common locations, about {1:N1} MB in total; {2:N1} MB ({3} files untouched for over {4} hours) can be selected for cleanup. Took {5:N1} s.'
        SpaceTruncated = 'Stopped early so you do not have to wait; below are the results found so far.'
        SpaceHintOnly = 'Note only'
        SpaceCleanable = 'Can be cleaned'
        SpaceReadOnly = 'Size only'
        SpaceTopTitle = 'The 20 largest files'
        SpaceTopEmpty = 'No large files found.'
        SpaceDisclaimer = 'Only old files (over 24 hours) in Temporary files from my apps / Windows system temporary files / App crash reports can be selected in the Space analysis view and go through the existing confirm / backup / Recycle Bin flow.'
        SpaceBusy = 'Checking what takes up space on drive C:...'
        SpaceCatUserTemp = 'Temporary files from my apps'
        SpaceCatWindowsTemp = 'Windows system temporary files'
        SpaceCatCrashDumps = 'App crash reports'
        SpaceCatWinUpdate = 'Windows Update downloads'
        SpaceCatDeliveryOpt = 'Windows Update shared cache'
        SpaceCatThumbCache = 'Picture and icon thumbnails'
        SpaceCatCbsLogs = 'Windows install logs'
        SpaceCatPrefetch = 'App startup cache'
        SpaceCatSysHints = 'Hibernation file and old Windows backup'
        SpaceCatFiles = '{0:N1} MB · {1} files'
        SpaceCatOldFiles = 'Can clean: {0} old files / {1:N1} MB'
        SpaceTopLine = '{0,2}. {1,9:N1} MB  [{2}]  {3}'
        AppxTitle = 'UWP / Appx Orphan Directory Audit (read-only)'
        AppxSummary = '{0} · {1} packages · {2} third-party · {3} whitelisted · {4} orphan dirs · {5:N2} s'
        AppxScopeAll = 'All users (-AllUsers)'
        AppxScopeUser = 'Current user'
        AppxDegradedAdmin = 'Not an administrator: degraded to current-user scope.'
        AppxDegradedFail = 'All-users enumeration failed: degraded to current-user scope.'
        AppxThirdPartyTitle = 'Third-party packages (excluding Microsoft.* / Windows.*)'
        AppxNone = 'No third-party Appx packages found.'
        AppxVhdxHint = '.vhdx found: hint only, never deleted (may be WSL data).'
        AppxOrphanTitle = 'Orphan package directories (%LOCALAPPDATA%\Packages reconciliation)'
        AppxOrphanNone = 'No orphan package directories found.'
        AppxDisclaimer = 'Strictly read-only: no packages or directories are deleted; GUI offers "Open folder" only.'
        AppxBusy = 'Enumerating Appx packages and orphan directories...'
        HealthScoreTitle = 'Cleanliness Score (0-100, transparent weights)'
        HealthScoreLine = 'Score {0} ({1}) · {2} findings · about {3:N1} MB'
        HealthScoreClean = 'No deductions; current scan surface looks clean.'
        HealthGradeA = 'Excellent'
        HealthGradeB = 'Good'
        HealthGradeC = 'Fair'
        HealthGradeD = 'Needs attention'
        HealthScoreAuditItems = 'Security audit items (-3 each, max 25)'
        HealthScoreHighItems = 'Other high-severity items (-2 each, max 30)'
        HealthScoreMediumItems = 'Other medium-severity items (-1 each, max 15)'
        HealthScoreLargeSize = 'Leftovers over 500 MB (-2 per 500 MB, max 10)'
        HealthScoreManyRemovable = 'More than 20 removable items (-1 per 5, max 10)'
        HealthTrendTitle = 'Last 12 Scans Trend'
        HealthTrendEmpty = 'No history yet.'
        HealthTrendLegacy = 'Legacy'
        HealthBattleTitle = 'Cleanup Report (from cleanup.log)'
        HealthBattleLine = '{0} batches · {1} succeeded · {2} failed'
        HealthBattleNote = 'Counts items and batches only; freed space is not estimated (Recycle Bin and repeat cleanups make size sums unreliable).'
    }
    zh = @{
        ChooseLang  = 'Chọn ngôn ngữ / Choose language / 选择语言 / Выберите язык / 言語を選択 / 언어 선택 / 選擇語言:'
        LangFallback = 'i18n: 语言 {0} 缺少 {1} 个键（{2}）；已回退到中文，其次英文。'
        LangUnsupported = '无法识别的语言代码 "{0}"；改用中文。'
        ChooseRole  = '您是谁？'
        RoleUser    = '普通用户'
        RoleDev     = '开发者（额外：工具链扫描，安装 DevRadar + Claudefy）'
        MenuTitle   = 'WINTRASH TOOLKIT'
        MenuScan    = '全面扫描 - 20 类残留（只读 + HTML 报告）'
        MenuGui     = '打开图形界面（WPF GUI）'
        MenuClean   = '扫描并清理 - 用空格键逐项选择'
        MenuDl      = '整理下载文件夹（预览、选组、可撤销）'
        MenuDevScan = '[Dev] 工具链缓存扫描 + 清理孤立缓存'
        MenuRadar   = '[Dev] 安装 DevRadar'
        MenuClaudefy= '[Dev] 安装 Claudefy'
        MenuExit    = '退出'
        Prompt      = '请输入编号'
        Invalid     = '无效的选择。'
        PressEnter  = '按 Enter 继续...'
        Init        = '正在初始化'
        Scanning    = '正在扫描'
        PickerHelp  = '↑/↓ 移动  空格 选择  A 全选  N 全不选  F 按级别筛选  I 永久忽略  Enter 确认  Esc 取消'
        MenuTemp    = '安全清理临时文件（超过 24 小时）'
        MenuRestore = '从备份恢复（撤销上次清理）'
        MenuSched   = '配置自动扫描计划'
        MenuHealth = '一键体检（基础清理 → 深度清理 → 安全审计）'
        HealthTitle = '一键体检报告'
        HealthBasic = '第 1 步 · 基础清理'
        HealthDeep = '第 2 步 · 深度清理'
        HealthAudit = '第 3 步 · 安全审计'
        HealthBasicDesc = '低风险：空目录、失效的防火墙规则 / 启动项 / 快捷方式、App Paths 残留。'
        HealthDeepDesc = '中风险：卸载残留、厂商注册表、浏览器扩展残留、无效 PATH / 环境变量、Docker / WSL 残留。'
        HealthAuditDesc = '高风险：映像劫持、Defender 排除项、原生消息、URL 协议、计划任务、服务、根证书。只审计，不自动清理。'
        HealthStepSummary = '{0} 项 · 约 {1} MB · 可清理 {2} 项'
        HealthCleanable = '可清理'
        HealthAuditOnly = '仅审计'
        HealthRiskLow = '低风险'
        HealthRiskMedium = '中风险'
        HealthRiskHigh = '高风险'
        HealthCleanStep = '要清理这一步的 {0} 项吗？[y/N]'
        HealthDone = '体检完成：共发现 {0} 项可处理。'
        HealthNothing = '体检完成：没有发现需要处理的项目。'
        MenuSnapshot = '快照对比与回滚'
        SnapshotTitle = '快照对比与回滚中心'
        SnapshotIntro = '每次清理都会自动落一份系统状态快照；可对比差异，或把一次清理整批回滚。'
        SnapshotEmpty = '还没有快照。先执行一次清理。'
        SnapshotDiffTitle = '对比最近两次快照'
        SnapshotAdded = '新增 {0} 项'
        SnapshotRemoved = '消失 {0} 项'
        SnapshotKept = '保留 {0} 项'
        SnapshotSysChanged = '系统状态变化 {0} 处'
        SnapshotBatchTitle = '可整批回滚的清理批次'
        SnapshotBatchEmpty = '没有可回滚的批次。'
        SnapshotRollbackAsk = '整批回滚 {0}？注册表 / 计划任务 / PATH 会被还原。[y/N]'
        SnapshotRollbackDone = '回滚完成：成功 {0} 项，失败 {1} 项。'
        SnapshotNoDiff = '至少需要两份快照才能对比。'
        IgnoredHidden = '已按忽略列表隐藏 {0} 项 (wintrash.ignore.json)'
        DiffFirst   = '首次扫描已保存，供下次对比。'
        DiffNew     = '与 {0} 的扫描相比：新增 {1} 项，消失 {2} 项'
        RestoreTitle= '可用备份（输入编号恢复，Enter 退出）：'
        RestoreNothing = 'WinTrashBackups 中没有备份。'
        RestoreDone = '恢复完成：{0} 成功，{1} 失败。'
        TempTitle   = '安全清理临时文件 - 仅删除超过 24 小时的文件'
        TempConfirm = '删除 {0:N0} MB 旧临时文件？[y/N]'
        TempDone    = '已释放 {0:N0} MB（{1} 个文件）。'
        TempNothing = '没有明显的旧临时文件。'
        SchedCreated= '已创建扫描计划：任务 "{0}"（{1}）。'
        SchedRemoved= '已删除每月扫描计划。'
        SchedAskRemove = '计划已存在。删除它？[y/N]'
        SchedTitle    = '自动扫描计划'
        SchedCfgTask  = '任务名称'
        SchedCfgFreq  = '频率'
        SchedCfgDay   = '每月第几日'
        SchedCfgWeek  = '星期几'
        SchedCfgTime  = '时间'
        SchedCfgOther = '扫描其他用户'
        SchedState    = '任务状态'
        SchedExists   = '已存在'
        SchedNotExists= '尚未创建'
        SchedOptCreate= '按当前配置创建 / 更新任务'
        SchedOptDelete= '删除任务'
        SchedOptFreq  = '修改频率'
        SchedOptDay   = '修改日期'
        SchedOptTime  = '修改时间'
        SchedOptName  = '修改任务名称'
        SchedOptOther = '切换是否扫描其他用户'
        SchedFreqs    = @{ monthly='每月'; weekly='每周'; daily='每天' }
        SchedWeekdays = @{ '0'='星期日'; '1'='星期一'; '2'='星期二'; '3'='星期三'; '4'='星期四'; '5'='星期五'; '6'='星期六' }
        SchedNoDay    = '每日计划没有「每月第几日」设置。'
        QuietBadAction= '-Quiet 只能与 -Action scan 一起使用。'
        Back        = '返回'
        MenuSwitch  = '更改语言 / 角色'
        UpdateCheck = '正在检查更新...'
        UpdateFound = '发现新版本 {0}（当前 {1}）。立即更新？[y/N]'
        UpdateWhatsNew = '{0} 版本更新内容（中文）：'
        UpdateMoreNotes = '... 还有 {0} 行 - 完整内容见 GitHub 上的 CHANGELOG.md'
        UpdateDone  = '更新成功 - 正在重新启动...'
        UpdateFail  = '更新失败：{0} - 继续使用当前版本。'
        ElevateAsk  = '{0}/{1} 项需要管理员权限。打开管理员窗口清理全部？[y = 提权 / n = 仅清理当前可行的]'
        ElevateLaunched = '已打开管理员窗口 - 清理将在那里继续（快速重扫后清理您选择的项目）。'
        SkippedAdmin = '已跳过 {0} 个需要管理员权限的项目。'
        ResumeNothing = '没有与已保存选择匹配的项目（可能已被清理）。'
        MultiUserAsk = '本机有 {0} 个其他用户（{1}）。也扫描他们的配置文件？[y/N]'
        MultiUserOn  = '将同时扫描 {0} 个其他用户的配置文件（AppData、启动项、Run 键、快捷方式）。'
        PickerTitle = '选择要清理的项目（确认前不会删除任何内容）'
        NothingFound= '未发现可清理的项目。您的电脑很干净！'
        NothingSel  = '未选择任何项目 - 不执行任何操作。'
        ConfirmDel  = '删除选中的 {0} 项？所有内容都会先备份。[y/N]'
        ImpactTitle     = '清理前影响面预览 [B4]'
        ImpactSummary   = '将清理 {0} 项 | 约 {1:N0} MB'
        ImpactCats      = '类别: {0}'
        ImpactKinds     = '删除方式: {0}'
        ImpactAdminWarn = '⚠ 有 {0} 项需要管理员权限（确认后将询问是否提权）'
        ImpactBigWarn   = '⚠ 大项（>1 GB，清理耗时较长）: {0}'
        ImpactTrace     = '溯源依据（帮助判断该不该删）:'
        ImpactTraceMore = '  … 其余 {0} 项溯源见 HTML / CSV / JSON 报告'
        ImpactBackup    = '删除前全部先备份：注册表导出 .reg，目录/文件进回收站或备份目录，计划任务导出 XML。'
        RemoveKinds     = @{ RecycleDir='目录 → 回收站'; RecycleFile='文件 → 回收站'; RegKey='注册表键'; RegValue='注册表值'; RegKeyMulti='注册表键(多视图)'; OfflineRegValue='注册表值(离线 hive)'; ProtocolKey='URL 协议'; Service='系统服务'; Task='计划任务'; Firewall='防火墙规则'; DefenderPath='Defender 排除(路径)'; DefenderProcess='Defender 排除(进程)'; PathEntry='PATH 条目'; None='仅报告' }
        Cleaning    = '正在清理'
        CleanDone   = '完成：{0} 成功，{1} 失败。备份位置：{2}'
        NeedAdmin   = '（部分项目需要管理员权限 - 失败的项目请以管理员身份重新运行）'
        ScanNonAdminHint = '【提示】当前非管理员权限：服务、计划任务、系统级注册表、防火墙、Defender 排除项、其他用户资料等位置会被跳过或无法访问（出现 Access is denied 提示属正常现象）。如需完整扫描，请右键 PowerShell 选择「以管理员身份运行」，或直接运行：powershell -ExecutionPolicy Bypass -File .\\WinTrash.ps1'
        NeedNode    = '需要 Node.js >= 18：https://nodejs.org（或：winget install OpenJS.NodeJS.LTS）'
        Installing  = '正在安装'
        InstallOk   = '安装完成。'
        InstallFail = '安装失败 - 查看日志：{0}'
        NoInteract  = '控制台不可交互 - 跳过选择（使用 -Action scan 查看报告）。'
        DlTitle     = '整理下载文件夹 - 选择要应用的分组'
        DlNothing   = '没有需要整理的零散文件。'
        DlDone      = '已整理 {0} 个文件。撤销：{1}'
        ReportSaved = 'HTML 报告：{0}'
        Found       = '发现'
        NoteVi      = '注：报告框架已双语（中/英）；发现条目的技术详情已汉化为中文（M2b）。'
        MenuRam     = '清理内存（温和 / 强力）'
        RamTitle    = '清理内存 - 选择模式'
        RamStatus   = '可用内存：{0:N0} MB / 共 {1:N0} MB'
        RamModeDeep = '强力 - 关闭您选择的应用后深度清理（注意未保存的数据）'
        RamModeSoft = '温和 - 只清理内存垃圾（压缩工作集、清空待机缓存），不关闭任何应用'
        RamKillWarn = '警告：关闭应用可能丢失未保存的数据。应用会先被温和关闭（可提示保存）；只有您再次同意才会强制结束。'
        RamPickTitle= '选择要关闭的应用（确认前不会关闭任何内容）'
        RamKillConfirm = '关闭选中的 {0} 个应用？[y/N]'
        RamClosed   = '已温和关闭 {0} 个应用。'
        RamForceAsk = '{0} 个应用未自行关闭（{1}）。立即强制结束 - 未保存数据将丢失？[y/N]'
        RamForceDone= '已强制结束 {0} 个应用。'
        RamNoApps   = '没有可关闭的窗口应用。'
        RamCleaning = '正在清理内存垃圾'
        RamNeedAdmin= '未以管理员运行 - 只能压缩可访问进程的工作集；清空待机缓存需要管理员权限。'
        RamSwept    = '已压缩 {0} 个进程的工作集（{1} 个无法访问）。'
        RamPurged   = '已清空系统待机缓存和已修改页面（管理员）。'
        RamDone     = '可用内存：{0:N0} MB -> {1:N0} MB（变化 {2:+#,0;-#,0;0} MB）。'
        MenuLicense = 'Windows 授权检查（检测盗版 KMS / MAS / HWID 痕迹）'
        AdminYes   = '当前以管理员身份运行：全部扫描位置可用。'
        AdminNo    = '当前非管理员运行：服务 / 计划任务 / 全机注册表 / 防火墙 / Defender 排除项 / 其他用户配置会被跳过。'
        AdminTip   = '需要完整结果：右键「以管理员身份运行」，或用 Win+X →「终端(管理员)」打开后运行本脚本。'
        MenuExport = '导出扫描结果（CSV + JSON，只读扫描）'
        MenuIgnore = '忽略列表管理（查看 / 移除永久忽略项）'
        ExportDone = '已导出 {0} 条发现（CSV / JSON / HTML 均已生成）'
        IgnoreTitle= '永久忽略列表：{0} 项（输入编号可移除，多个用逗号分隔；C 清空；0/Enter 返回）'
        IgnoreEmpty= '忽略列表为空（wintrash.ignore.json 不存在或没有条目）。'
        IgnoreHelp = '输入编号（如 1,3,5）移除对应条目；C 清空全部；0 或 Enter 返回。'
        IgnoreCleared= '已清空忽略列表。'
        IgnoreRemoved= '已移除 {0} 项忽略记录。'
        LicTitle    = 'WINDOWS 授权检查 - 只读，不做任何更改'
        LicRunning  = '正在检查 Windows 激活状态'
        LicDetected    = '检测到'
        LicNotDetected = '未检测到'
        LicValid    = '有效'
        LicInvalid  = '无效'
        LicClean    = '命令行历史干净'
        LicNotClean = '命令行历史不干净'
        LicSummaryClean = '结论：{0}/{1} 项检查干净 - 未发现激活破解迹象。'
        LicSummaryBad   = '结论：{0}/{1} 项检查发现破解 / 篡改授权的迹象。'
        LicNeedAdmin = '（提示：以管理员身份运行可进行更全面的检查 - 服务、系统任务）'
        Lic1 = 'KMS 破解 - 盗版 KMS 服务器配置'
        Lic2 = 'MAS / HWID - 命令行历史'
        Lic3 = 'KMS38 钩子 - 激活期限结构'
        Lic4 = '授权逻辑 - 许可渠道与 BIOS 对照'
        Lic5 = '盗版工具目录 - KMSpico / KMSAuto / KMS Online'
        Lic6 = '隐藏任务 - 计划任务中的非法续期任务'
        Lic7 = '注册表篡改 - 阻止授权验证的键值'
        Lic8 = '不安全的激活服务器 - hosts 文件 + KMS 1688 端口'
        LicGenTitle  = '授权状态 - 正版验证'
        LicEdition   = 'Windows 版本'
        LicActStatus = '激活状态'
        LicGenVerify = 'Microsoft 验证 (SLWGA)'
        LicChannel   = '许可渠道'
        LicBiosKey   = 'BIOS 中的 OEM 密钥 (OA3)'
        LicSt0 = '无许可证 (Unlicensed)'
        LicSt1 = '已激活 (Licensed)'
        LicSt2 = '未激活 - 初始宽限期 (OOB Grace)'
        LicSt3 = '需要重新激活 - 硬件已变更 (OOT Grace)'
        LicSt4 = '非正版 - 宽限期内 (Non-Genuine Grace)'
        LicSt5 = '通知模式 - 激活无效 (Notification)'
        LicSt6 = '延长宽限期 (Extended Grace)'
        LicGenGenuine  = '正版 - 许可证完好'
        LicGenInvalid  = '非正版 - 许可证无效'
        LicGenTampered = '非正版 - 许可证已被篡改 (Tampered)'
        LicGenOffline  = '无法验证（离线）- 以激活状态为准'
        LicGenApiFail  = '验证 API 不可用 - 以激活状态为准'
        LicOemYes = '有（{0}）- 机器出厂自带 Windows 授权'
        LicOemNo  = '无 - 机器出厂未附带 OEM 授权'
        LicUnknown = '未知'
        LicVerdictGenuine    = '您的 Windows 是正版授权 - 请放心使用。'
        LicVerdictTraces     = 'Windows 已正版激活，但仍残留破解工具痕迹（上方红色项目）- 建议清理以避免安全和法律风险。'
        LicVerdictNotGenuine = 'Windows 没有有效授权 - 建议购买正版授权以避免法律和安全风险。'
        LicBuy1 = '仅通过 Microsoft 官方渠道购买正版：microsoft.com（Microsoft Store），或使用电脑制造商预装的 Windows（OEM 随机版）。'
        LicBuy2 = '警惕异常低价的密钥（几十元的“企业版永久激活”）：多为灰色渠道的 OEM/批量授权密钥，Microsoft 随时可能吊销。'
        LicBuy3 = '在 Windows 中快速自查：设置 > 系统 > 激活。'
        LicLawVN = '法律提示（中国）：依据《中华人民共和国著作权法》第五十三条、《计算机软件保护条例》第二十四条，未经许可使用、复制软件属侵权行为，应承担停止侵害、赔偿损失等民事责任；情节严重的可能构成侵犯著作权罪（《刑法》第二百一十七条）。企业商用请务必使用正版授权。'
        VendorCliUsage = '用法：WinTrash.ps1 -Action vendor -Name <厂商关键字>（只读报告，不清理、不写扫描历史）'
        VendorCliAvailable = '匹配规则：厂商 ID / 显示名 / 在场判定片段（不区分大小写）。当前可用厂商 {0} 家：{1}'
        VendorCliNoMatch = '未找到匹配「{0}」的厂商（当前可用 {1} 家）：{2}'
        VendorCliTitle = '定向厂商清理（只读报告）：{0}'
        VendorCliPresent = '  ! 该应用仍安装（在场判定命中）：跳过规则扫描，避免误报残留。'
        VendorCliAbsent = '  应用已不在场（卸载表与安装目录均未命中），匹配残留规则：'
        VendorCliNoHits = '    无命中项'
        VendorCliHitCount = '    命中 {0} 项（只读，不清理）：'
        VendorCliHitLine = '      [{0}] {1} -> {2}  [{3}]{4}'
        VendorCliDone = '完成：匹配 {0} 家厂商，共 {1} 项命中（只读）。'
        AuditCliTitle = '启动项安全审计（只读，不联网）'
        AuditCliSummary = '已检查 {0} 条自启项（Run/RunOnce、启动文件夹、服务、计划任务）：{1} 条带风险提示，耗时 {2:N2} 秒'
        AuditCliEmpty = '未发现自启项。'
        AuditCliNone = '未发现带风险提示的自启项。'
        AuditCliDisclaimer = '免责声明：以上标签仅为启发式风险提示，不代表恶意软件判定；本工具不提供一键删除，请自行核实后处理。'
        AuditCliHint = '提示：图形界面「一键体检」页可运行同一审计并查看逐条详情。'
        AuditTagUserWritable = '用户可写目录'
        AuditTagSuspiciousCommand = '可疑命令行'
        AuditTagSystemServiceUserDir = 'SYSTEM 服务位于用户目录'
        AuditTagDoubleExtension = '双扩展名'
        AuditTagHidden = '隐藏属性'
        AuditTagRandomName = '疑似随机文件名'
        AuditTagBadSignature = '无有效数字签名'
        AuditTagSignatureUnchecked = '签名未校验（超出时间预算）'
        MenuSpace = '看看 C 盘哪些地方占空间（只查看，不自动删除）'
        MenuAppx = 'UWP / Appx 孤儿目录审计（只读）'
        MenuAssoc = '字体与文件关联残留审计（只读）'
        MenuRulesCheck = '厂商规则自检（列厂商、在场判定与命中数）'
        MenuDiagnose = '生成脱敏诊断包（反馈问题用）'
        SpaceTitle = 'C 盘空间分析（只看大小，不自动删除）'
        SpaceSummary = '查看了 {0} 处常见位置，约 {1:N1} MB；其中 {2:N1} MB（{3} 个超过 {4} 小时没动过的文件）可以勾选清理。用时 {5:N1} 秒。'
        SpaceTruncated = '为了不让你等太久，统计提前结束，下面是已找到的部分结果。'
        SpaceHintOnly = '只提醒'
        SpaceCleanable = '可以勾选清理'
        SpaceReadOnly = '只看大小'
        SpaceTopTitle = '最大的 20 个文件'
        SpaceTopEmpty = '没有找到比较大的文件。'
        SpaceDisclaimer = '这里只统计「我的软件临时文件」「Windows 系统临时文件」「程序崩溃记录」等常见位置；只在空间分析里勾选超过 24 小时的旧文件，清理前会再次确认，文件进回收站。'
        SpaceBusy = '正在查看 C 盘里占空间的地方…'
        SpaceCatUserTemp = '我的软件临时文件'
        SpaceCatWindowsTemp = 'Windows 系统临时文件'
        SpaceCatCrashDumps = '程序崩溃记录'
        SpaceCatWinUpdate = '系统更新下载包'
        SpaceCatDeliveryOpt = '系统更新共享缓存'
        SpaceCatThumbCache = '图片和图标缩略图'
        SpaceCatCbsLogs = '系统安装日志'
        SpaceCatPrefetch = '程序启动预读记录'
        SpaceCatSysHints = '休眠文件和旧系统备份'
        SpaceCatFiles = '{0:N1} MB · {1} 个文件'
        SpaceCatOldFiles = '可清理：{0} 个旧文件 / {1:N1} MB'
        SpaceTopLine = '{0,2}. {1,9:N1} MB  [{2}]  {3}'
        AppxTitle = 'UWP / Appx 孤儿目录审计（只读）'
        AppxSummary = '{0} · 已安装 {1} 个包 · 第三方 {2} 个 · 系统白名单 {3} 个 · 孤儿目录 {4} 个 · 耗时 {5:N2} s'
        AppxScopeAll = '所有用户（-AllUsers）'
        AppxScopeUser = '当前用户'
        AppxDegradedAdmin = '非管理员：已降级为当前用户范围，结果不完整。'
        AppxDegradedFail = '枚举所有用户失败：已降级为当前用户范围。'
        AppxThirdPartyTitle = '第三方包（不含 Microsoft.* / Windows.*）'
        AppxNone = '未发现第三方 Appx 包。'
        AppxVhdxHint = '发现 .vhdx 虚拟磁盘：仅提示，不删除（可能是 WSL 数据）。'
        AppxOrphanTitle = '孤儿包目录（%LOCALAPPDATA%\Packages 对账）'
        AppxOrphanNone = '未发现孤儿包目录。'
        AppxDisclaimer = '全程只读：不删除任何包或目录；GUI 中仅提供「打开目录」以便自行核对。'
        AppxBusy = '正在枚举 Appx 包与孤儿目录…'
        HealthScoreTitle = '清洁度评分（0–100，权重公开可解释）'
        HealthScoreLine = '当前 {0} 分（{1}）· {2} 项发现 · 约 {3:N1} MB'
        HealthScoreClean = '无扣分项，当前扫描面很干净。'
        HealthGradeA = '优秀'
        HealthGradeB = '良好'
        HealthGradeC = '一般'
        HealthGradeD = '需处理'
        HealthScoreAuditItems = '安全审计类项目（-3 / 项，上限 25）'
        HealthScoreHighItems = '其他高危项目（-2 / 项，上限 30）'
        HealthScoreMediumItems = '其他中危项目（-1 / 项，上限 15）'
        HealthScoreLargeSize = '残留体积超过 500 MB（-2 / 500 MB，上限 10）'
        HealthScoreManyRemovable = '可清理项超过 20 条（-1 / 5 条，上限 10）'
        HealthTrendTitle = '最近 12 次扫描趋势'
        HealthTrendEmpty = '暂无历史记录。'
        HealthTrendLegacy = '旧格式'
        HealthBattleTitle = '清理战报（按 cleanup.log 汇总）'
        HealthBattleLine = '累计 {0} 批清理 · 成功 {1} 项 · 失败 {2} 项'
        HealthBattleNote = '仅统计清理项数与批次数；不估算释放体积（回收站与重复清理会使体积相加失真）。'
    }
    ja = @{
        ChooseLang  = 'Chọn ngôn ngữ / Choose language / 选择语言 / Выберите язык / 言語を選択 / 언어 선택 / 選擇語言:'
        LangFallback = 'i18n: 言語 {0} に {1} 個のキーがありません（{2}）。中国語、次に英語へフォールバックしました。'
        LangUnsupported = '不明な言語コード "{0}"。中国語を使用します。'
        ChooseRole  = 'あなたはどちらですか？'
        RoleUser    = '一般ユーザー'
        RoleDev     = '開発者（ツールチェーン走査、DevRadar + Claudefy のインストールを追加）'
        MenuTitle   = 'WINTRASH TOOLKIT'
        MenuScan    = '総合スキャン - 残存物 20 種類（読み取り専用 + HTML レポート）'
        MenuGui     = 'グラフィカル画面を開く（WPF GUI）'
        MenuClean   = 'スキャンしてクリーン - Space キーで項目を選択'
        MenuDl      = 'ダウンロードを整理（プレビュー・グループ選択・取り消し可能）'
        MenuDevScan = '[Dev] ツールチェーンのキャッシュ走査 + 孤立キャッシュの削除'
        MenuRadar   = '[Dev] DevRadar をインストール'
        MenuClaudefy= '[Dev] Claudefy をインストール'
        MenuExit    = '終了'
        Prompt      = '番号を入力してください'
        Invalid     = '無効な選択です。'
        PressEnter  = 'Enter キーで続行...'
        Init        = '初期化中'
        Scanning    = 'スキャン中'
        PickerHelp  = '↑/↓ 移動  Space 選択切替  A 全選択  N 全解除  F 重要度で絞り込み  I 永久に無視  Enter 確定  Esc キャンセル'
        MenuTemp    = '一時ファイルの安全な削除（24 時間より古い Temp）'
        MenuRestore = 'バックアップから復元（前回のクリーンを元に戻す）'
        MenuSched   = '自動スキャンスケジュールの設定'
        MenuHealth = 'ワンクリック健全性チェック（基本クリーン → 詳細クリーン → セキュリティ監査）'
        HealthTitle = 'ワンクリック健全性チェック'
        HealthBasic = 'ステップ 1 · 基本クリーン'
        HealthDeep = 'ステップ 2 · 詳細クリーン'
        HealthAudit = 'ステップ 3 · セキュリティ監査'
        HealthBasicDesc = '低リスク: 空のフォルダ、無効なファイアウォール規則 / スタートアップ / ショートカット、App Paths の残留。'
        HealthDeepDesc = '中リスク: アンインストール残留、ベンダーのレジストリ、ブラウザ拡張の残留、不正な PATH / 環境変数、Docker / WSL の残留。'
        HealthAuditDesc = '高リスク: IFEO、Defender の除外項目、ネイティブメッセージ、URL プロトコル、タスクスケジューラ、サービス、ルート証明書。監査のみで自動削除は行いません。'
        HealthStepSummary = '{0} 件 · 約 {1} MB · 削除可能 {2} 件'
        HealthCleanable = '削除可能'
        HealthAuditOnly = '監査のみ'
        HealthRiskLow = '低リスク'
        HealthRiskMedium = '中リスク'
        HealthRiskHigh = '高リスク'
        HealthCleanStep = 'このステップの {0} 件を削除しますか？[y/N]'
        HealthDone = 'チェック完了: 要対応 {0} 件。'
        HealthNothing = 'チェック完了: 要対応の項目はありません。'
        MenuSnapshot = 'スナップショット比較とロールバック'
        SnapshotTitle = 'スナップショット比較・ロールバックセンター'
        SnapshotIntro = 'クリーンごとにシステム状態のスナップショットを保存します。差分を比較、またはクリーン全体をロールバックできます。'
        SnapshotEmpty = 'スナップショットはまだありません。クリーンを 1 回実行してください。'
        SnapshotDiffTitle = '直近 2 件のスナップショット比較'
        SnapshotAdded = '{0} 件追加'
        SnapshotRemoved = '{0} 件消失'
        SnapshotKept = '{0} 件保持'
        SnapshotSysChanged = 'システム状態の変化 {0} 件'
        SnapshotBatchTitle = 'ロールバックできるクリーン履歴'
        SnapshotBatchEmpty = 'ロールバックできる履歴はありません。'
        SnapshotRollbackAsk = '{0} をまとめてロールバックしますか？レジストリ / タスク / PATH を復元します。[y/N]'
        SnapshotRollbackDone = 'ロールバック完了: 成功 {0}、失敗 {1}。'
        SnapshotNoDiff = '比較にはスナップショットが 2 件以上必要です。'
        IgnoredHidden = '無視リストにより {0} 件を非表示 (wintrash.ignore.json)'
        DiffFirst   = '初回スキャンを基準として保存しました。'
        DiffNew     = 'スキャン {0} との比較: 新規 {1} 件、消えた {2} 件'
        RestoreTitle= '利用可能なバックアップ（番号で復元、Enter で終了）:'
        RestoreNothing = 'WinTrashBackups にバックアップはありません。'
        RestoreDone = '復元完了: 成功 {0} 件、失敗 {1} 件。'
        TempTitle   = '一時ファイルの安全な削除 - 24 時間より古いファイルのみ'
        TempConfirm = '古い一時ファイル {0:N0} MB を削除しますか？[y/N]'
        TempDone    = '{0:N0} MB を解放しました（{1} ファイル）。'
        TempNothing = '削除対象の古い一時ファイルはありません。'
        SchedCreated= '自動スキャンをスケジュールしました: タスク "{0}"（{1}）。'
        SchedRemoved= '自動スキャンのスケジュールを削除しました。'
        SchedAskRemove = 'スケジュールは既に存在します。削除しますか？[y/N]'
        SchedTitle    = '自動スキャンスケジュール'
        SchedCfgTask  = 'タスク名'
        SchedCfgFreq  = '頻度'
        SchedCfgDay   = '日付'
        SchedCfgWeek  = '曜日'
        SchedCfgTime  = '時刻'
        SchedCfgOther = '他のユーザーもスキャン'
        SchedState    = 'タスクの状態'
        SchedExists   = '存在'
        SchedNotExists= '未作成'
        SchedOptCreate= '現在の設定でタスクを作成 / 更新'
        SchedOptDelete= 'タスクを削除'
        SchedOptFreq  = '頻度を変更'
        SchedOptDay   = '日付を変更'
        SchedOptTime  = '時刻を変更'
        SchedOptName  = 'タスク名を変更'
        SchedOptOther = '他ユーザースキャンの切り替え'
        SchedFreqs    = @{ monthly='毎月'; weekly='毎週'; daily='毎日' }
        SchedWeekdays = @{ '0'='日曜日'; '1'='月曜日'; '2'='火曜日'; '3'='水曜日'; '4'='木曜日'; '5'='金曜日'; '6'='土曜日' }
        SchedNoDay    = '毎日のスケジュールには日付設定がありません。'
        QuietBadAction= '-Quiet は -Action scan とのみ併用できます。'
        Back        = '戻る'
        MenuSwitch  = '言語 / モードを変更'
        UpdateCheck = '更新を確認しています...'
        UpdateFound = '新しいバージョン {0} があります（現在 {1}）。今すぐ更新しますか？[y/N]'
        UpdateWhatsNew = '{0} の更新内容（ベトナム語のメモ）:'
        UpdateMoreNotes = '... 他 {0} 行 - 全文は GitHub の CHANGELOG.md を参照'
        UpdateDone  = '更新が完了しました - 再起動中...'
        UpdateFail  = '更新に失敗しました: {0} - 現在のバージョンで続行します。'
        ElevateAsk  = '{0}/{1} 件は管理者権限が必要です。管理者ウィンドウを開いてすべてクリーンしますか？[y = 昇格 / n = 今できる分だけ]'
        ElevateLaunched = '管理者ウィンドウを開きました - そこでクリーンが続行されます（再スキャン後、選択した項目をクリーン）。'
        SkippedAdmin = '管理者権限が必要な {0} 件をスキップしました。'
        ResumeNothing = '保存された選択に一致する項目がありません（既にクリーン済みの可能性）。'
        MultiUserAsk = 'この PC には他に {0} 人のユーザーがいます（{1}）。そのプロファイルもスキャンしますか？[y/N]'
        MultiUserOn  = '他 {0} 人のユーザープロファイル（AppData、スタートアップ、Run キー、ショートカット）もスキャンします。'
        PickerTitle = 'クリーンする項目の選択（確定するまで何も削除されません）'
        NothingFound= 'クリーン可能な項目は見つかりませんでした。PC はきれいです！'
        NothingSel  = '何も選択されていません - 処理は行いません。'
        ConfirmDel  = '選択した {0} 件を削除しますか？すべて先にバックアップされます。[y/N]'
        ImpactTitle     = 'クリーン前の影響プレビュー [B4]'
        ImpactSummary   = '{0} 件をクリーン | 約 {1:N0} MB'
        ImpactCats      = 'カテゴリ: {0}'
        ImpactKinds     = '削除方法: {0}'
        ImpactAdminWarn = '⚠ {0} 件は管理者権限が必要です（確定後に昇格を確認します）'
        ImpactBigWarn   = '⚠ 大きい項目（1 GB 超、時間がかかります）: {0}'
        ImpactTrace     = '判断の根拠（削除すべきか判断する材料）:'
        ImpactTraceMore = '  … 他 {0} 件は HTML / CSV / JSON レポートを参照'
        ImpactBackup    = '削除前にすべてバックアップ: レジストリは .reg に書き出し、フォルダ/ファイルはゴミ箱かバックアップ先へ、タスクは XML に書き出し。'
        RemoveKinds     = @{ RecycleDir='フォルダ → ゴミ箱'; RecycleFile='ファイル → ゴミ箱'; RegKey='レジストリ キー'; RegValue='レジストリ値'; RegKeyMulti='レジストリ キー(複数ビュー)'; OfflineRegValue='レジストリ値(オフライン hive)'; ProtocolKey='URL プロトコル'; Service='サービス'; Task='タスク スケジューラ'; Firewall='ファイアウォール規則'; DefenderPath='Defender 除外(パス)'; DefenderProcess='Defender 除外(プロセス)'; PathEntry='PATH の項目'; None='レポートのみ' }
        Cleaning    = 'クリーン中'
        CleanDone   = '完了: 成功 {0} 件、失敗 {1} 件。バックアップ: {2}'
        NeedAdmin   = '（一部の項目は管理者権限が必要 - 失敗した項目は管理者として再実行してください）'
        ScanNonAdminHint = '【ヒント】管理者権限なしで実行中: サービス、タスク スケジューラ、マシン全体のレジストリ、ファイアウォール、Defender の除外、他ユーザーのプロファイルはスキップまたはアクセス不可になります（Access is denied は正常です）。完全にスキャンするには PowerShell を右クリックして「管理者として実行」してください。'
        NeedNode    = 'Node.js 18 以上が必要です: https://nodejs.org（または: winget install OpenJS.NodeJS.LTS）'
        Installing  = 'インストール中'
        InstallOk   = 'インストールが完了しました。'
        InstallFail = 'インストールに失敗しました - ログを確認: {0}'
        NoInteract  = 'コンソールが対話モードではありません - 選択をスキップします（-Action scan でレポートを表示）。'
        DlTitle     = 'ダウンロードを整理 - 適用するグループを選択'
        DlNothing   = '整理する散在ファイルはありません。'
        DlDone      = '{0} 個のファイルを整理しました。取り消し: {1}'
        ReportSaved = 'HTML レポート: {0}'
        Found       = '件検出'
        NoteVi      = '注: レポートの枠組みはバイリンガル（英語/中国語）です。検出項目の詳細は中国語です（M2b）。'
        MenuRam     = 'メモリをクリーン（やさしい / 強力）'
        RamTitle    = 'メモリ クリーン - モードを選択'
        RamStatus   = '空きメモリ: {0:N0} MB / 合計 {1:N0} MB'
        RamModeDeep = '強力 - 選択したアプリを閉じてから深くクリーン（未保存のデータに注意）'
        RamModeSoft = 'やさしい - メモリのゴミのみ解放（ワーキング セットの圧縮、スタンバイ キャッシュの消去）。アプリは閉じません'
        RamKillWarn = '警告: アプリを閉じると未保存のデータが失われる可能性があります。まず穏やかに閉じ（保存の確認が可能）、もう一度同意した場合のみ強制終了します。'
        RamPickTitle= '閉じるアプリを選択（確定するまで何も閉じません）'
        RamKillConfirm = '選択した {0} 個のアプリを閉じますか？[y/N]'
        RamClosed   = '{0} 個のアプリを穏やかに閉じました。'
        RamForceAsk = '{0} 個のアプリが閉じませんでした（{1}）。今すぐ強制終了しますか - 未保存のデータは失われます。[y/N]'
        RamForceDone= '{0} 個のアプリを強制終了しました。'
        RamNoApps   = '閉じられるウィンドウ アプリはありません。'
        RamCleaning = 'メモリのゴミを解放中'
        RamNeedAdmin= '管理者として実行していません - アクセス可能なプロセスのワーキング セットのみ圧縮できます。スタンバイ キャッシュの消去には管理者権限が必要です。'
        RamSwept    = '{0} 個のプロセスのワーキング セットを圧縮しました（{1} 個はアクセス不可）。'
        RamPurged   = 'システムのスタンバイ キャッシュと変更済みページを消去しました（管理者）。'
        RamDone     = '空きメモリ: {0:N0} MB -> {1:N0} MB（変化 {2:+#,0;-#,0;0} MB）。'
        MenuLicense = 'Windows ライセンス監査（海賊版 KMS / MAS / HWID の痕跡を検出）'
        AdminYes   = '管理者として実行中: すべてのスキャン対象にアクセスできます。'
        AdminNo    = '管理者として実行していません: サービス、タスク スケジューラ、マシン全体のレジストリ、ファイアウォール、Defender の除外、他ユーザーのプロファイルはスキップされます。'
        AdminTip   = '完全な結果を得るには、右クリックして「管理者として実行」、または Win+X →「ターミナル(管理者)」からこのスクリプトを起動してください。'
        MenuExport = 'スキャン結果をエクスポート（CSV + JSON、読み取り専用スキャン）'
        MenuIgnore = '無視リストの管理（永久無視の項目を表示 / 削除）'
        ExportDone = '{0} 件の検出をエクスポートしました（CSV / JSON / HTML を生成）'
        IgnoreTitle= '永久無視リスト: {0} 件（番号を入力して削除、カンマ区切り可、C で全消去、0/Enter で戻る）'
        IgnoreEmpty= '無視リストは空です（wintrash.ignore.json が無いか項目がありません）。'
        IgnoreHelp = '番号（例 1,3,5）を入力して削除、C で全消去、0 または Enter で戻ります。'
        IgnoreCleared= '無視リストを全消去しました。'
        IgnoreRemoved= '{0} 件の無視記録を削除しました。'
        LicTitle    = 'WINDOWS ライセンス監査 - 読み取り専用、何も変更しません'
        LicRunning  = 'Windows のライセンス認証を監査中'
        LicDetected    = '検出'
        LicNotDetected = '未検出'
        LicValid    = '有効'
        LicInvalid  = '無効'
        LicClean    = 'コマンド ライン履歴はクリーン'
        LicNotClean = 'コマンド ライン履歴はクリーンではありません'
        LicSummaryClean = '結論: {0}/{1} 項目がクリーン - 認証回避の兆候はありません。'
        LicSummaryBad   = '結論: {0}/{1} 項目に認証回避 / ライセンス改ざんの兆候があります。'
        LicNeedAdmin = '（ヒント: 管理者として実行すると、サービスやシステム タスクまでより完全に監査できます）'
        Lic1 = 'KMS 回避 - 不正な KMS サーバー構成'
        Lic2 = 'MAS / HWID - コマンド ライン履歴'
        Lic3 = 'KMS38 フック - 認証期限の構造'
        Lic4 = 'ライセンス ロジック - ライセンス チャネルと BIOS の照合'
        Lic5 = '海賊版ツールのフォルダ - KMSpico / KMSAuto / KMS Online'
        Lic6 = '隠しタスク - タスク スケジューラ内の不正な更新タスク'
        Lic7 = 'レジストリ改ざん - ライセンス検証を妨げるキー'
        Lic8 = '安全でない認証サーバー - hosts ファイル + KMS ポート 1688'
        LicGenTitle  = 'ライセンス状態 - 正規品の確認'
        LicEdition   = 'Windows エディション'
        LicActStatus = 'ライセンス認証の状態'
        LicGenVerify = 'Microsoft の検証 (SLWGA)'
        LicChannel   = 'ライセンス チャネル'
        LicBiosKey   = 'BIOS 内の OEM キー (OA3)'
        LicSt0 = 'ライセンスなし (Unlicensed)'
        LicSt1 = '認証済み (Licensed)'
        LicSt2 = '未認証 - 初期猶予期間 (OOB Grace)'
        LicSt3 = '再認証が必要 - ハードウェア変更 (OOT Grace)'
        LicSt4 = '正規品ではない - 猶予期間内 (Non-Genuine Grace)'
        LicSt5 = '通知モード - 認証が無効 (Notification)'
        LicSt6 = '延長猶予期間 (Extended Grace)'
        LicGenGenuine  = '正規品 - ライセンスは正常'
        LicGenInvalid  = '正規品ではない - ライセンスが無効'
        LicGenTampered = '正規品ではない - ライセンスが改ざんされています (Tampered)'
        LicGenOffline  = '検証できませんでした（オフライン）- 認証状態で判断します'
        LicGenApiFail  = '検証 API が利用できません - 認証状態で判断します'
        LicOemYes = 'あり（{0}）- 出荷時に Windows ライセンスが付属'
        LicOemNo  = 'なし - 出荷時に OEM ライセンスは付属していません'
        LicUnknown = '不明'
        LicVerdictGenuine    = 'お使いの Windows は正規品です - 安心してご利用ください。'
        LicVerdictTraces     = 'Windows は正規に認証されていますが、クラック ツールの痕跡が残っています（上の赤い項目）- 安全と法的リスクを避けるため削除してください。'
        LicVerdictNotGenuine = 'Windows に有効なライセンスがありません - 法的・セキュリティ上のリスクを避けるため正規ライセンスの購入をご検討ください。'
        LicBuy1 = '正規品は Microsoft 公式の窓口（microsoft.com の Microsoft Store）でのみ購入するか、PC メーカーがプリインストールした Windows をお使いください。'
        LicBuy2 = '異常に安いキー（数百円程度）にご注意ください。多くはグレー市場の OEM / ボリューム ライセンス キーで、Microsoft がいつでも無効化できます。'
        LicBuy3 = 'Windows での簡単な自己確認: 設定 > システム > ライセンス認証。'
        LicLawVN = '法的注意: ライセンスのないソフトウェアの使用は著作権侵害にあたり、お住まいの地域の知的財産法により処罰される可能性があります。企業での利用は必ず正規ライセンスをご使用ください。'
        VendorCliUsage = '使い方：WinTrash.ps1 -Action vendor -Name <ベンダー キーワード>（読み取り専用レポート、クリーンなし、履歴なし）'
        VendorCliAvailable = '一致対象：ベンダー ID / 表示名 / 存在判定パターン（大文字小文字区別なし）。利用可能 {0} 社：{1}'
        VendorCliNoMatch = '「{0}」に一致するベンダーがありません（利用可能 {1} 社）：{2}'
        VendorCliTitle = 'ベンダー指定レポート（読み取り専用）：{0}'
        VendorCliPresent = '  ! アプリはインストール済み（存在判定一致）：誤検出を避けるためルールをスキップします。'
        VendorCliAbsent = '  アプリは不在（アンインストール一覧・インストール先なし）。残留ルールを照合：'
        VendorCliNoHits = '    ヒットなし'
        VendorCliHitCount = '    ヒット {0} 件（読み取り専用、クリーンしません）：'
        VendorCliHitLine = '      [{0}] {1} -> {2}  [{3}]{4}'
        VendorCliDone = '完了：{0} 社に一致、合計 {1} 件ヒット（読み取り専用）。'
        AuditCliTitle = 'スタートアップ セキュリティ監査（読み取り専用・オフライン）'
        AuditCliSummary = '自起動項目を {0} 件検査（Run/RunOnce、スタートアップ フォルダー、サービス、タスク）：{1} 件にリスク ヒント、{2:N2} 秒'
        AuditCliEmpty = '自起動項目は見つかりませんでした。'
        AuditCliNone = 'リスク ヒントのある自起動項目はありません。'
        AuditCliDisclaimer = '免責：上記タグはヒューリスティックなリスク ヒントでありマルウェア判定ではありません。一括削除は提供しません。ご自身で確認してください。'
        AuditCliHint = 'ヒント：GUI の「ワンクリック健全性チェック」ページでも同じ監査と詳細を確認できます。'
        AuditTagUserWritable = 'ユーザー書き込み可能フォルダー'
        AuditTagSuspiciousCommand = '疑わしいコマンド ライン'
        AuditTagSystemServiceUserDir = 'SYSTEM サービスがユーザー フォルダー内'
        AuditTagDoubleExtension = '二重拡張子'
        AuditTagHidden = '隠し属性'
        AuditTagRandomName = 'ランダム風ファイル名'
        AuditTagBadSignature = '有効なデジタル署名なし'
        AuditTagSignatureUnchecked = '署名未検証（時間予算超過）'
        MenuSpace = 'C ドライブで容量を使っている場所を確認（自動削除なし）'
        MenuAppx = 'UWP / Appx 孤児ディレクトリ監査（読み取り専用）'
        MenuAssoc = 'フォントとファイル関連付けの残存監査（読み取り専用）'
        MenuRulesCheck = 'ベンダールール自己点検（読み取り専用）'
        MenuDiagnose = '匿名化診断パックの作成（不具合報告用）'
        SpaceTitle = 'C ドライブの領域分析（サイズ確認のみ・自動削除なし）'
        SpaceSummary = '{0} か所を確認しました（合計約 {1:N1} MB）。このうち {2:N1} MB（{4} 時間以上触られていない {3} 個のファイル）を選んで削除できます。所要 {5:N1} 秒。'
        SpaceTruncated = '待たせないよう途中で終了したため、ここまでの結果を表示しています。'
        SpaceHintOnly = 'お知らせのみ'
        SpaceCleanable = '選んで削除可'
        SpaceReadOnly = 'サイズのみ'
        SpaceTopTitle = 'いちばん大きい 20 個のファイル'
        SpaceTopEmpty = '大きなファイルは見つかりませんでした。'
        SpaceDisclaimer = '「自分のアプリの一時ファイル」「Windows の一時ファイル」「アプリのクラッシュ記録」の 24 時間超ファイルだけを領域分析画面で選べ、確認・バックアップ・ごみ箱の手順を経由します。'
        SpaceBusy = 'C ドライブの容量を使用している場所を確認中…'
        SpaceCatUserTemp = '自分のアプリの一時ファイル'
        SpaceCatWindowsTemp = 'Windows の一時ファイル'
        SpaceCatCrashDumps = 'アプリのクラッシュ記録'
        SpaceCatWinUpdate = 'Windows Update のダウンロード'
        SpaceCatDeliveryOpt = 'Windows Update の共有キャッシュ'
        SpaceCatThumbCache = '画像・アイコンのサムネイル'
        SpaceCatCbsLogs = 'Windows のインストールログ'
        SpaceCatPrefetch = 'アプリ起動の読み込み記録'
        SpaceCatSysHints = '休止ファイルと古い Windows バックアップ'
        SpaceCatFiles = '{0:N1} MB · {1} 個のファイル'
        SpaceCatOldFiles = '削除可：{0} 個の古いファイル / {1:N1} MB'
        SpaceTopLine = '{0,2}. {1,9:N1} MB  [{2}]  {3}'
        AppxTitle = 'UWP / Appx 孤児ディレクトリ監査（読み取り専用）'
        AppxSummary = '{0} · インストール {1} 件 · サードパーティ {2} 件 · ホワイトリスト {3} 件 · 孤児 {4} 件 · {5:N2} s'
        AppxScopeAll = '全ユーザー（-AllUsers）'
        AppxScopeUser = '現在のユーザー'
        AppxDegradedAdmin = '管理者ではないため、現在のユーザー範囲に縮小しました。'
        AppxDegradedFail = '全ユーザーの列挙に失敗したため、現在のユーザー範囲に縮小しました。'
        AppxThirdPartyTitle = 'サードパーティ パッケージ（Microsoft.* / Windows.* を除く）'
        AppxNone = 'サードパーティ Appx パッケージはありません。'
        AppxVhdxHint = '.vhdx を検出：案内のみ、削除しません（WSL データの可能性）。'
        AppxOrphanTitle = '孤児パッケージ ディレクトリ（%LOCALAPPDATA%\Packages 照合）'
        AppxOrphanNone = '孤児パッケージ ディレクトリはありません。'
        AppxDisclaimer = '完全読み取り専用：パッケージやディレクトリは削除しません。GUI では「フォルダーを開く」のみ提供します。'
        AppxBusy = 'Appx パッケージと孤児ディレクトリを列挙中…'
        HealthScoreTitle = 'クリーン度スコア（0–100、重み公開）'
        HealthScoreLine = '現在 {0} 点（{1}）· {2} 件 · 約 {3:N1} MB'
        HealthScoreClean = '減点項目はありません。'
        HealthGradeA = '優'
        HealthGradeB = '良'
        HealthGradeC = '可'
        HealthGradeD = '要対応'
        HealthScoreAuditItems = 'セキュリティ監査項目（-3 / 件、上限 25）'
        HealthScoreHighItems = 'その他の高リスク項目（-2 / 件、上限 30）'
        HealthScoreMediumItems = 'その他の中リスク項目（-1 / 件、上限 15）'
        HealthScoreLargeSize = '残留 500 MB 超（-2 / 500 MB、上限 10）'
        HealthScoreManyRemovable = '削除可能 20 件超（-1 / 5 件、上限 10）'
        HealthTrendTitle = '直近 12 回のスキャン推移'
        HealthTrendEmpty = '履歴がありません。'
        HealthTrendLegacy = '旧形式'
        HealthBattleTitle = 'クリーンアップ戦報（cleanup.log 集計）'
        HealthBattleLine = '累計 {0} 回 · 成功 {1} 件 · 失敗 {2} 件'
        HealthBattleNote = '件数と回数のみ集計。ごみ箱や重複削除により合計が不正確になるため、解放容量は推算しません。'
    }
    ko = @{
        ChooseLang  = 'Chọn ngôn ngữ / Choose language / 选择语言 / Выберите язык / 言語を選択 / 언어 선택 / 選擇語言:'
        LangFallback = 'i18n: 언어 {0}에 키 {1}개({2})가 없습니다. 중국어, 그다음 영어로 대체했습니다.'
        LangUnsupported = '알 수 없는 언어 코드 "{0}"; 중국어를 사용합니다.'
        ChooseRole  = '어떤 사용자이신가요?'
        RoleUser    = '일반 사용자'
        RoleDev     = '개발자 (툴체인 검사, DevRadar + Claudefy 설치 추가)'
        MenuTitle   = 'WINTRASH TOOLKIT'
        MenuScan    = '전체 검사 - 잔여물 20 종 (읽기 전용 + HTML 보고서)'
        MenuGui     = '그래픽 인터페이스 열기 (WPF GUI)'
        MenuClean   = '검사 후 정리 - Space 키로 항목 선택'
        MenuDl      = '다운로드 폴더 정리 (미리보기, 그룹 선택, 실행 취소 가능)'
        MenuDevScan = '[Dev] 툴체인 캐시 검사 + 고아 캐시 정리'
        MenuRadar   = '[Dev] DevRadar 설치'
        MenuClaudefy= '[Dev] Claudefy 설치'
        MenuExit    = '종료'
        Prompt      = '번호를 입력하세요'
        Invalid     = '잘못된 선택입니다.'
        PressEnter  = 'Enter 를 눌러 계속...'
        Init        = '초기화 중'
        Scanning    = '검사 중'
        PickerHelp  = '↑/↓ 이동  Space 선택  A 전체  N 없음  F 심각도 필터  I 영구 무시  Enter 확인  Esc 취소'
        MenuTemp    = '임시 파일 안전 정리 (24시간 지난 Temp)'
        MenuRestore = '백업에서 복원 (이전 정리 되돌리기)'
        MenuSched   = '자동 검사 일정 설정'
        MenuHealth = '원클릭 상태 점검 (기본 정리 → 심화 정리 → 보안 감사)'
        HealthTitle = '원클릭 상태 점검 보고서'
        HealthBasic = '1단계 · 기본 정리'
        HealthDeep = '2단계 · 심화 정리'
        HealthAudit = '3단계 · 보안 감사'
        HealthBasicDesc = '낮은 위험: 빈 폴더, 끊어진 방화벽 규칙 / 시작 항목 / 바로 가기, App Paths 잔여물.'
        HealthDeepDesc = '중간 위험: 삭제 후 잔여물, 벤더 레지스트리, 브라우저 확장 잔여물, 잘못된 PATH / 환경 변수, Docker / WSL 잔여물.'
        HealthAuditDesc = '높은 위험: IFEO, Defender 제외 항목, 네이티브 메시지, URL 프로토콜, 예약 작업, 서비스, 루트 인증서. 감사만 수행하며 자동 정리하지 않습니다.'
        HealthStepSummary = '{0}개 · 약 {1} MB · 정리 가능 {2}개'
        HealthCleanable = '정리 가능'
        HealthAuditOnly = '감사만'
        HealthRiskLow = '낮은 위험'
        HealthRiskMedium = '중간 위험'
        HealthRiskHigh = '높은 위험'
        HealthCleanStep = '이 단계의 {0}개를 정리할까요? [y/N]'
        HealthDone = '점검 완료: 확인 필요 {0}개.'
        HealthNothing = '점검 완료: 확인할 항목이 없습니다.'
        MenuSnapshot = '스냅샷 비교 및 롤백'
        SnapshotTitle = '스냅샷 비교 및 롤백 센터'
        SnapshotIntro = '정리할 때마다 시스템 상태 스냅샷을 저장합니다. 두 스냅샷을 비교하거나 정리 전체를 롤백할 수 있습니다.'
        SnapshotEmpty = '아직 스냅샷이 없습니다. 정리를 한 번 실행하세요.'
        SnapshotDiffTitle = '최근 스냅샷 2개 비교'
        SnapshotAdded = '{0}개 추가'
        SnapshotRemoved = '{0}개 사라짐'
        SnapshotKept = '{0}개 유지'
        SnapshotSysChanged = '시스템 상태 변경 {0}건'
        SnapshotBatchTitle = '롤백 가능한 정리 기록'
        SnapshotBatchEmpty = '롤백할 정리 기록이 없습니다.'
        SnapshotRollbackAsk = '{0} 기록을 전체 롤백할까요? 레지스트리 / 작업 / PATH가 복원됩니다. [y/N]'
        SnapshotRollbackDone = '롤백 완료: 성공 {0}, 실패 {1}.'
        SnapshotNoDiff = '비교하려면 스냅샷이 2개 이상 필요합니다.'
        IgnoredHidden = '무시 목록으로 {0} 개 항목 숨김 (wintrash.ignore.json)'
        DiffFirst   = '첫 검사를 기준으로 저장했습니다.'
        DiffNew     = '검사 {0} 와 비교: 새 항목 {1} 개, 사라진 항목 {2} 개'
        RestoreTitle= '사용 가능한 백업 (번호로 복원, Enter 로 종료):'
        RestoreNothing = 'WinTrashBackups 에 백업이 없습니다.'
        RestoreDone = '복원 완료: 성공 {0} 개, 실패 {1} 개.'
        TempTitle   = '임시 파일 안전 정리 - 24시간이 지난 파일만'
        TempConfirm = '오래된 임시 파일 {0:N0} MB 를 삭제할까요? [y/N]'
        TempDone    = '{0:N0} MB 를 확보했습니다 ({1} 개 파일).'
        TempNothing = '정리할 오래된 임시 파일이 없습니다.'
        SchedCreated= '자동 검사를 예약했습니다: 작업 "{0}" ({1}).'
        SchedRemoved= '자동 검사 예약을 삭제했습니다.'
        SchedAskRemove = '예약이 이미 있습니다. 삭제할까요? [y/N]'
        SchedTitle    = '자동 검사 일정'
        SchedCfgTask  = '작업 이름'
        SchedCfgFreq  = '주기'
        SchedCfgDay   = '일(날짜)'
        SchedCfgWeek  = '요일'
        SchedCfgTime  = '시간'
        SchedCfgOther = '다른 사용자 검사'
        SchedState    = '작업 상태'
        SchedExists   = '존재함'
        SchedNotExists= '없음'
        SchedOptCreate= '현재 설정으로 작업 생성 / 갱신'
        SchedOptDelete= '작업 삭제'
        SchedOptFreq  = '주기 변경'
        SchedOptDay   = '날짜 변경'
        SchedOptTime  = '시간 변경'
        SchedOptName  = '작업 이름 변경'
        SchedOptOther = '다른 사용자 검사 켜기/끄기'
        SchedFreqs    = @{ monthly='매월'; weekly='매주'; daily='매일' }
        SchedWeekdays = @{ '0'='일요일'; '1'='월요일'; '2'='화요일'; '3'='수요일'; '4'='목요일'; '5'='금요일'; '6'='토요일' }
        SchedNoDay    = '매일 일정에는 날짜 설정이 없습니다.'
        QuietBadAction= '-Quiet 은 -Action scan 과만 함께 쓸 수 있습니다.'
        Back        = '뒤로'
        MenuSwitch  = '언어 / 모드 변경'
        UpdateCheck = '업데이트 확인 중...'
        UpdateFound = '새 버전 {0} 이 있습니다 (현재 {1}). 지금 업데이트할까요? [y/N]'
        UpdateWhatsNew = '{0} 의 업데이트 내용 (베트남어 설명):'
        UpdateMoreNotes = '... 그 외 {0} 줄 - 전체 내용은 GitHub 의 CHANGELOG.md 참조'
        UpdateDone  = '업데이트 완료 - 다시 시작하는 중...'
        UpdateFail  = '업데이트 실패: {0} - 현재 버전으로 계속합니다.'
        ElevateAsk  = '{0}/{1} 개 항목에 관리자 권한이 필요합니다. 관리자 창을 열어 모두 정리할까요? [y = 권한 상승 / n = 지금 가능한 것만]'
        ElevateLaunched = '관리자 창을 열었습니다 - 거기서 정리가 계속됩니다 (빠른 재검사 후 선택한 항목 정리).'
        SkippedAdmin = '관리자 권한이 필요한 {0} 개 항목을 건너뛰었습니다.'
        ResumeNothing = '저장된 선택과 일치하는 항목이 없습니다 (이미 정리되었을 수 있음).'
        MultiUserAsk = '이 PC 에 다른 사용자가 {0} 명 있습니다 ({1}). 그 프로필도 검사할까요? [y/N]'
        MultiUserOn  = '다른 사용자 {0} 명의 프로필 (AppData, 시작 프로그램, Run 키, 바로 가기) 도 검사합니다.'
        PickerTitle = '정리할 항목 선택 (확인하기 전에는 아무것도 삭제되지 않습니다)'
        NothingFound= '정리할 항목이 없습니다. PC 가 깨끗합니다!'
        NothingSel  = '선택한 항목이 없습니다 - 아무 동작도 하지 않습니다.'
        ConfirmDel  = '선택한 {0} 개 항목을 삭제할까요? 모두 먼저 백업됩니다. [y/N]'
        ImpactTitle     = '정리 전 영향 미리보기 [B4]'
        ImpactSummary   = '{0} 개 항목 정리 | 약 {1:N0} MB'
        ImpactCats      = '분류: {0}'
        ImpactKinds     = '삭제 방식: {0}'
        ImpactAdminWarn = '⚠ {0} 개 항목에 관리자 권한이 필요합니다 (확인 후 권한 상승을 물어봅니다)'
        ImpactBigWarn   = '⚠ 큰 항목 (1 GB 초과, 정리에 시간이 걸림): {0}'
        ImpactTrace     = '판단 근거 (삭제 여부를 결정하는 데 도움이 됩니다):'
        ImpactTraceMore = '  … 나머지 {0} 개는 HTML / CSV / JSON 보고서 참조'
        ImpactBackup    = '삭제 전 모두 백업합니다: 레지스트리는 .reg 로 내보내고, 폴더/파일은 휴지통 또는 백업 폴더로, 예약 작업은 XML 로 내보냅니다.'
        RemoveKinds     = @{ RecycleDir='폴더 → 휴지통'; RecycleFile='파일 → 휴지통'; RegKey='레지스트리 키'; RegValue='레지스트리 값'; RegKeyMulti='레지스트리 키(여러 뷰)'; OfflineRegValue='레지스트리 값(오프라인 hive)'; ProtocolKey='URL 프로토콜'; Service='서비스'; Task='작업 스케줄러'; Firewall='방화벽 규칙'; DefenderPath='Defender 제외(경로)'; DefenderProcess='Defender 제외(프로세스)'; PathEntry='PATH 항목'; None='보고서만' }
        Cleaning    = '정리 중'
        CleanDone   = '완료: 성공 {0} 개, 실패 {1} 개. 백업: {2}'
        NeedAdmin   = '(일부 항목에 관리자 권한이 필요합니다 - 실패한 항목은 관리자로 다시 실행하세요)'
        ScanNonAdminHint = '[힌트] 관리자 권한 없이 실행 중: 서비스, 작업 스케줄러, 시스템 전체 레지스트리, 방화벽, Defender 제외 항목, 다른 사용자 프로필은 건너뛰거나 접근할 수 없습니다 (Access is denied 메시지는 정상입니다). 전체 검사를 하려면 PowerShell 을 마우스 오른쪽 버튼으로 클릭하고 "관리자 권한으로 실행"을 선택하세요.'
        NeedNode    = 'Node.js 18 이상이 필요합니다: https://nodejs.org (또는: winget install OpenJS.NodeJS.LTS)'
        Installing  = '설치 중'
        InstallOk   = '설치가 완료되었습니다.'
        InstallFail = '설치 실패 - 로그 확인: {0}'
        NoInteract  = '콘솔이 대화형이 아닙니다 - 선택을 건너뜁니다 (-Action scan 으로 보고서 확인).'
        DlTitle     = '다운로드 폴더 정리 - 적용할 그룹 선택'
        DlNothing   = '정리할 흩어진 파일이 없습니다.'
        DlDone      = '{0} 개 파일을 정리했습니다. 실행 취소: {1}'
        ReportSaved = 'HTML 보고서: {0}'
        Found       = '개 발견'
        NoteVi      = '참고: 보고서 틀은 이중 언어 (영어/중국어)이며, 발견 항목의 세부 정보는 중국어입니다 (M2b).'
        MenuRam     = '메모리 정리 (부드럽게 / 강력하게)'
        RamTitle    = '메모리 정리 - 모드 선택'
        RamStatus   = '사용 가능한 메모리: {0:N0} MB / 전체 {1:N0} MB'
        RamModeDeep = '강력 - 선택한 앱을 닫은 뒤 심층 정리 (저장하지 않은 데이터 주의)'
        RamModeSoft = '부드럽게 - 메모리 쓰레기만 정리 (작업 집합 압축, 대기 캐시 비우기), 앱은 닫지 않습니다'
        RamKillWarn = '경고: 앱을 닫으면 저장하지 않은 데이터가 사라질 수 있습니다. 앱은 먼저 정상 종료되며(저장 확인 가능), 한 번 더 동의해야 강제 종료합니다.'
        RamPickTitle= '닫을 앱 선택 (확인하기 전에는 아무것도 닫지 않습니다)'
        RamKillConfirm = '선택한 {0} 개 앱을 닫을까요? [y/N]'
        RamClosed   = '{0} 개 앱을 정상적으로 닫았습니다.'
        RamForceAsk = '{0} 개 앱이 닫히지 않았습니다 ({1}). 지금 강제 종료할까요 - 저장하지 않은 데이터가 사라집니다. [y/N]'
        RamForceDone= '{0} 개 앱을 강제 종료했습니다.'
        RamNoApps   = '닫을 창 앱이 없습니다.'
        RamCleaning = '메모리 쓰레기 정리 중'
        RamNeedAdmin= '관리자로 실행하지 않았습니다 - 접근 가능한 프로세스의 작업 집합만 압축합니다. 대기 캐시 비우기는 관리자 권한이 필요합니다.'
        RamSwept    = '{0} 개 프로세스의 작업 집합을 압축했습니다 ({1} 개는 접근 불가).'
        RamPurged   = '시스템 대기 캐시와 수정된 페이지를 비웠습니다 (관리자).'
        RamDone     = '사용 가능한 메모리: {0:N0} MB -> {1:N0} MB (변화 {2:+#,0;-#,0;0} MB).'
        MenuLicense = 'Windows 라이선스 점검 (불법 KMS / MAS / HWID 흔적 탐지)'
        AdminYes   = '관리자로 실행 중: 모든 검사 위치를 사용할 수 있습니다.'
        AdminNo    = '관리자로 실행하지 않았습니다: 서비스, 작업 스케줄러, 시스템 전체 레지스트리, 방화벽, Defender 제외 항목, 다른 사용자 프로필은 건너뜁니다.'
        AdminTip   = '완전한 결과를 보려면 마우스 오른쪽 버튼으로 "관리자 권한으로 실행"하거나 Win+X → "터미널(관리자)"에서 이 스크립트를 실행하세요.'
        MenuExport = '검사 결과 내보내기 (CSV + JSON, 읽기 전용 검사)'
        MenuIgnore = '무시 목록 관리 (영구 무시 항목 보기 / 제거)'
        ExportDone = '{0} 개 발견 항목을 내보냈습니다 (CSV / JSON / HTML 생성)'
        IgnoreTitle= '영구 무시 목록: {0} 개 (번호 입력으로 제거, 쉼표 구분, C 로 전체 지우기, 0/Enter 로 뒤로)'
        IgnoreEmpty= '무시 목록이 비어 있습니다 (wintrash.ignore.json 이 없거나 항목이 없음).'
        IgnoreHelp = '번호(예 1,3,5)를 입력해 제거, C 로 전체 지우기, 0 또는 Enter 로 뒤로.'
        IgnoreCleared= '무시 목록을 전체 지웠습니다.'
        IgnoreRemoved= '{0} 개 무시 기록을 제거했습니다.'
        LicTitle    = 'WINDOWS 라이선스 점검 - 읽기 전용, 아무것도 변경하지 않습니다'
        LicRunning  = 'Windows 정품 인증 상태 점검 중'
        LicDetected    = '탐지됨'
        LicNotDetected = '탐지되지 않음'
        LicValid    = '유효'
        LicInvalid  = '무효'
        LicClean    = '명령 줄 기록이 깨끗함'
        LicNotClean = '명령 줄 기록이 깨끗하지 않음'
        LicSummaryClean = '결론: {0}/{1} 개 검사 깨끗 - 인증 우회 흔적 없음.'
        LicSummaryBad   = '결론: {0}/{1} 개 검사에서 우회 / 라이선스 변조 흔적 발견.'
        LicNeedAdmin = '(힌트: 관리자로 실행하면 서비스와 시스템 작업까지 더 완전하게 점검합니다)'
        Lic1 = 'KMS 우회 - 불법 KMS 서버 구성'
        Lic2 = 'MAS / HWID - 명령 줄 기록'
        Lic3 = 'KMS38 후크 - 인증 만료 구조'
        Lic4 = '라이선스 논리 - 라이선스 채널과 BIOS 대조'
        Lic5 = '불법 도구 폴더 - KMSpico / KMSAuto / KMS Online'
        Lic6 = '숨은 작업 - 작업 스케줄러의 불법 갱신 작업'
        Lic7 = '레지스트리 변조 - 라이선스 검증을 막는 키'
        Lic8 = '안전하지 않은 인증 서버 - hosts 파일 + KMS 포트 1688'
        LicGenTitle  = '라이선스 상태 - 정품 확인'
        LicEdition   = 'Windows 버전'
        LicActStatus = '정품 인증 상태'
        LicGenVerify = 'Microsoft 확인 (SLWGA)'
        LicChannel   = '라이선스 채널'
        LicBiosKey   = 'BIOS 의 OEM 키 (OA3)'
        LicSt0 = '라이선스 없음 (Unlicensed)'
        LicSt1 = '인증됨 (Licensed)'
        LicSt2 = '미인증 - 초기 유예 기간 (OOB Grace)'
        LicSt3 = '재인증 필요 - 하드웨어 변경 (OOT Grace)'
        LicSt4 = '정품 아님 - 유예 기간 (Non-Genuine Grace)'
        LicSt5 = '알림 모드 - 인증 무효 (Notification)'
        LicSt6 = '연장 유예 기간 (Extended Grace)'
        LicGenGenuine  = '정품 - 라이선스 정상'
        LicGenInvalid  = '정품 아님 - 라이선스 무효'
        LicGenTampered = '정품 아님 - 라이선스가 변조됨 (Tampered)'
        LicGenOffline  = '확인하지 못했습니다 (오프라인) - 인증 상태로 판단합니다'
        LicGenApiFail  = '확인 API 를 사용할 수 없습니다 - 인증 상태로 판단합니다'
        LicOemYes = '있음 ({0}) - 출하 시 Windows 라이선스 포함'
        LicOemNo  = '없음 - 출하 시 OEM 라이선스가 없습니다'
        LicUnknown = '알 수 없음'
        LicVerdictGenuine    = '사용 중인 Windows 는 정품입니다 - 안심하고 사용하세요.'
        LicVerdictTraces     = 'Windows 는 정품 인증되었지만 크랙 도구 흔적이 남아 있습니다 (위의 빨간 항목) - 보안과 법적 위험을 피하려면 정리하세요.'
        LicVerdictNotGenuine = 'Windows 에 유효한 라이선스가 없습니다 - 법적 및 보안 위험을 피하려면 정품 라이선스 구매를 고려하세요.'
        LicBuy1 = '정품은 Microsoft 공식 채널 (microsoft.com 의 Microsoft Store) 에서만 구매하거나, PC 제조사가 미리 설치한 Windows 를 사용하세요.'
        LicBuy2 = '비정상적으로 저렴한 키 (몇천 원 수준) 를 주의하세요. 대부분 회색 시장의 OEM / 볼륨 라이선스 키로, Microsoft 가 언제든 무효화할 수 있습니다.'
        LicBuy3 = 'Windows 에서 간단히 자체 확인: 설정 > 시스템 > 정품 인증.'
        LicLawVN = '법적 안내: 라이선스 없는 소프트웨어 사용은 저작권 침해이며, 거주 지역의 지식재산권법에 따라 처벌될 수 있습니다. 기업에서는 반드시 정품 라이선스를 사용하세요.'
        VendorCliUsage = '사용법: WinTrash.ps1 -Action vendor -Name <공급업체 키워드> (읽기 전용 보고, 정리 없음, 기록 없음)'
        VendorCliAvailable = '일치 대상: 공급업체 ID / 표시 이름 / 존재 판정 패턴(대소문자 구분 없음). 사용 가능 {0} 곳: {1}'
        VendorCliNoMatch = '"{0}" 과(와) 일치하는 공급업체가 없습니다(사용 가능 {1} 곳): {2}'
        VendorCliTitle = '공급업체 지정 보고서(읽기 전용): {0}'
        VendorCliPresent = '  ! 앱이 설치되어 있음(존재 판정 적중): 오탐을 피하려 규칙 검사를 건너뜁니다.'
        VendorCliAbsent = '  앱 부재(제거 목록과 설치 폴더 모두 없음), 잔재 규칙 검사:'
        VendorCliNoHits = '    적중 없음'
        VendorCliHitCount = '    {0} 건 적중(읽기 전용, 정리하지 않음):'
        VendorCliHitLine = '      [{0}] {1} -> {2}  [{3}]{4}'
        VendorCliDone = '완료: {0} 곳 일치, 총 {1} 건 적중(읽기 전용).'
        AuditCliTitle = '시작 항목 보안 감사(읽기 전용, 오프라인)'
        AuditCliSummary = '시작 항목 {0} 개 검사(Run/RunOnce, 시작 폴더, 서비스, 예약 작업): {1} 개 위험 힌트, {2:N2} 초'
        AuditCliEmpty = '시작 항목이 없습니다.'
        AuditCliNone = '위험 힌트가 있는 시작 항목이 없습니다.'
        AuditCliDisclaimer = '면책: 위 태그는 휴리스틱 위험 힌트일 뿐 악성코드 판정이 아닙니다. 일괄 삭제 기능은 없으며 직접 확인 후 처리하세요.'
        AuditCliHint = '팁: GUI "원클릭 점검" 페이지에서 같은 감사와 항목별 상세를 볼 수 있습니다.'
        AuditTagUserWritable = '사용자 쓰기 가능 폴더'
        AuditTagSuspiciousCommand = '의심스러운 명령줄'
        AuditTagSystemServiceUserDir = 'SYSTEM 서비스가 사용자 폴더에 있음'
        AuditTagDoubleExtension = '이중 확장자'
        AuditTagHidden = '숨김 속성'
        AuditTagRandomName = '무작위 파일명 의심'
        AuditTagBadSignature = '유효한 디지털 서명 없음'
        AuditTagSignatureUnchecked = '서명 미검증(시간 예산 초과)'
        MenuSpace = 'C 드라이브에서 공간을 차지하는 곳 확인(자동 삭제 없음)'
        MenuAppx = 'UWP / Appx 고아 디렉터리 감사(읽기 전용)'
        MenuAssoc = '글꼴 및 파일 연결 잔여 감사(읽기 전용)'
        MenuRulesCheck = '제조업체 규칙 자체 점검(읽기 전용)'
        MenuDiagnose = '익명화 진단 패키지 생성(문제 신고용)'
        SpaceTitle = 'C 드라이브 공간 분석(크기만 확인, 자동 삭제 없음)'
        SpaceSummary = '{0}곳을 확인했습니다(합계 약 {1:N1} MB). 그중 {2:N1} MB({4}시간 이상 변경되지 않은 {3}개 파일)를 선택해 정리할 수 있습니다. {5:N1}초 소요.'
        SpaceTruncated = '오래 기다리지 않도록 중간에 멈췄습니다. 지금까지 찾은 결과입니다.'
        SpaceHintOnly = '안내만'
        SpaceCleanable = '선택해 정리 가능'
        SpaceReadOnly = '크기만 확인'
        SpaceTopTitle = '가장 큰 파일 20개'
        SpaceTopEmpty = '큰 파일을 찾지 못했습니다.'
        SpaceDisclaimer = '「내 앱의 임시 파일」「Windows 시스템 임시 파일」「앱 충돌 기록」의 24시간 초과 파일만 공간 분석 화면에서 선택해 기존 확인·백업·휴지통 절차를 거칩니다.'
        SpaceBusy = 'C 드라이브에서 공간을 차지하는 곳을 확인 중…'
        SpaceCatUserTemp = '내 앱의 임시 파일'
        SpaceCatWindowsTemp = 'Windows 시스템 임시 파일'
        SpaceCatCrashDumps = '앱 충돌 기록'
        SpaceCatWinUpdate = 'Windows Update 다운로드'
        SpaceCatDeliveryOpt = 'Windows Update 공유 캐시'
        SpaceCatThumbCache = '이미지·아이콘 미리보기'
        SpaceCatCbsLogs = 'Windows 설치 로그'
        SpaceCatPrefetch = '앱 실행 기록'
        SpaceCatSysHints = '절전 파일과 이전 Windows 백업'
        SpaceCatFiles = '{0:N1} MB · {1}개 파일'
        SpaceCatOldFiles = '정리 가능: {0}개 오래된 파일 / {1:N1} MB'
        SpaceTopLine = '{0,2}. {1,9:N1} MB  [{2}]  {3}'
        AppxTitle = 'UWP / Appx 고아 디렉터리 감사(읽기 전용)'
        AppxSummary = '{0} · 설치 {1}개 · 서드파티 {2}개 · 화이트리스트 {3}개 · 고아 {4}개 · {5:N2} s'
        AppxScopeAll = '모든 사용자(-AllUsers)'
        AppxScopeUser = '현재 사용자'
        AppxDegradedAdmin = '관리자가 아니므로 현재 사용자 범위로 낮췄습니다.'
        AppxDegradedFail = '모든 사용자 열거 실패: 현재 사용자 범위로 낮췄습니다.'
        AppxThirdPartyTitle = '서드파티 패키지(Microsoft.* / Windows.* 제외)'
        AppxNone = '서드파티 Appx 패키지가 없습니다.'
        AppxVhdxHint = '.vhdx 발견: 안내만 하며 삭제하지 않습니다(WSL 데이터일 수 있음).'
        AppxOrphanTitle = '고아 패키지 디렉터리(%LOCALAPPDATA%\Packages 대조)'
        AppxOrphanNone = '고아 패키지 디렉터리가 없습니다.'
        AppxDisclaimer = '완전 읽기 전용: 패키지나 디렉터리를 삭제하지 않으며 GUI는 「폴더 열기」만 제공합니다.'
        AppxBusy = 'Appx 패키지와 고아 디렉터리를 열거하는 중…'
        HealthScoreTitle = '청결도 점수(0–100, 가중치 공개)'
        HealthScoreLine = '현재 {0}점({1}) · {2}개 발견 · 약 {3:N1} MB'
        HealthScoreClean = '감점 항목이 없습니다.'
        HealthGradeA = '우수'
        HealthGradeB = '양호'
        HealthGradeC = '보통'
        HealthGradeD = '조치 필요'
        HealthScoreAuditItems = '보안 감사 항목(-3 / 개, 최대 25)'
        HealthScoreHighItems = '기타 고위험 항목(-2 / 개, 최대 30)'
        HealthScoreMediumItems = '기타 중위험 항목(-1 / 개, 최대 15)'
        HealthScoreLargeSize = '잔여 500 MB 초과(-2 / 500 MB, 최대 10)'
        HealthScoreManyRemovable = '정리 가능 20개 초과(-1 / 5개, 최대 10)'
        HealthTrendTitle = '최근 12회 스캔 추이'
        HealthTrendEmpty = '기록이 없습니다.'
        HealthTrendLegacy = '구형식'
        HealthBattleTitle = '정리 전보(cleanup.log 집계)'
        HealthBattleLine = '누적 {0}회 · 성공 {1}개 · 실패 {2}개'
        HealthBattleNote = '항목 수와 회차만 집계합니다. 휴지통과 중복 정리로 합계가 왜곡될 수 있어 해제 용량은 추정하지 않습니다.'
    }

    'zh-TW' = @{
        ChooseLang  = 'Chọn ngôn ngữ / Choose language / 选择语言 / Выберите язык / 言語を選択 / 언어 선택 / 選擇語言:'
        LangFallback = 'i18n: 語言 {0} 缺少 {1} 個鍵（{2}）；已回退到中文，其次英文。'
        LangUnsupported = '無法辨識的語言代碼 "{0}"；改用中文。'
        ChooseRole  = '您是哪一種使用者？'
        RoleUser    = '一般使用者'
        RoleDev     = '開發者（額外：工具鏈掃描，安裝 DevRadar + Claudefy）'
        MenuTitle   = 'WINTRASH TOOLKIT'
        MenuScan    = '完整掃描 - 20 類殘留（唯讀 + HTML 報告）'
        MenuGui     = '開啟圖形介面（WPF GUI）'
        MenuClean   = '掃描並清理 - 用空白鍵逐項選擇'
        MenuDl      = '整理下載資料夾（預覽、選群組、可復原）'
        MenuDevScan = '[Dev] 工具鏈快取掃描 + 清理孤立快取'
        MenuRadar   = '[Dev] 安裝 DevRadar'
        MenuClaudefy= '[Dev] 安裝 Claudefy'
        MenuExit    = '離開'
        Prompt      = '請輸入編號'
        Invalid     = '無效的選擇。'
        PressEnter  = '按 Enter 繼續...'
        Init        = '正在初始化'
        Scanning    = '正在掃描'
        PickerHelp  = '↑/↓ 移動  空白鍵 選擇  A 全選  N 全不選  F 依等級篩選  I 永久忽略  Enter 確認  Esc 取消'
        MenuTemp    = '安全清理暫存檔（超過 24 小時）'
        MenuRestore = '從備份還原（復原上次清理）'
        MenuSched   = '設定自動掃描排程'
        MenuHealth = '一鍵體檢（基礎清理 → 深度清理 → 安全稽核）'
        HealthTitle = '一鍵體檢報告'
        HealthBasic = '步驟 1 · 基礎清理'
        HealthDeep = '步驟 2 · 深度清理'
        HealthAudit = '步驟 3 · 安全稽核'
        HealthBasicDesc = '低風險：空目錄、無效的防火牆規則 / 開機啟動項 / 捷徑、App Paths 殘留。'
        HealthDeepDesc = '中風險：解除安裝殘留、廠商登錄、瀏覽器擴充功能殘留、無效 PATH / 環境變數、Docker / WSL 殘留。'
        HealthAuditDesc = '高風險：映像劫持、Defender 排除項、原生訊息、URL 通訊協定、排程工作、服務、根憑證。僅稽核，不自動清理。'
        HealthStepSummary = '{0} 項 · 約 {1} MB · 可清理 {2} 項'
        HealthCleanable = '可清理'
        HealthAuditOnly = '僅稽核'
        HealthRiskLow = '低風險'
        HealthRiskMedium = '中風險'
        HealthRiskHigh = '高風險'
        HealthCleanStep = '要清理這個步驟的 {0} 項嗎？[y/N]'
        HealthDone = '體檢完成：共發現 {0} 項需要處理。'
        HealthNothing = '體檢完成：沒有發現需要處理的項目。'
        MenuSnapshot = '快照對比與回滾'
        SnapshotTitle = '快照對比與回滾中心'
        SnapshotIntro = '每次清理都會自動落一份系統狀態快照；可對比差異，或把一次清理整批回滾。'
        SnapshotEmpty = '還沒有快照。先執行一次清理。'
        SnapshotDiffTitle = '對比最近兩次快照'
        SnapshotAdded = '新增 {0} 項'
        SnapshotRemoved = '消失 {0} 項'
        SnapshotKept = '保留 {0} 項'
        SnapshotSysChanged = '系統狀態變化 {0} 處'
        SnapshotBatchTitle = '可整批回滾的清理批次'
        SnapshotBatchEmpty = '沒有可回滾的批次。'
        SnapshotRollbackAsk = '整批回滾 {0}？註冊表 / 工作排程 / PATH 會被還原。[y/N]'
        SnapshotRollbackDone = '回滾完成：成功 {0} 項，失敗 {1} 項。'
        SnapshotNoDiff = '至少需要兩份快照才能對比。'
        IgnoredHidden = '已依忽略清單隱藏 {0} 項（wintrash.ignore.json）'
        DiffFirst   = '首次掃描已儲存，供下次比對。'
        DiffNew     = '與 {0} 的掃描相比：新增 {1} 項，消失 {2} 項'
        RestoreTitle= '可用備份（輸入編號還原，Enter 離開）：'
        RestoreNothing = 'WinTrashBackups 中沒有備份。'
        RestoreDone = '還原完成：{0} 成功，{1} 失敗。'
        TempTitle   = '安全清理暫存檔 - 僅刪除超過 24 小時的檔案'
        TempConfirm = '刪除 {0:N0} MB 舊暫存檔？[y/N]'
        TempDone    = '已釋放 {0:N0} MB（{1} 個檔案）。'
        TempNothing = '沒有明顯的舊暫存檔。'
        SchedCreated= '已建立自動掃描排程：工作「{0}」（{1}）。'
        SchedRemoved= '已刪除自動掃描排程。'
        SchedAskRemove = '排程已存在。要刪除嗎？[y/N]'
        SchedTitle    = '自動掃描排程'
        SchedCfgTask  = '工作名稱'
        SchedCfgFreq  = '頻率'
        SchedCfgDay   = '每月第幾日'
        SchedCfgWeek  = '星期幾'
        SchedCfgTime  = '時間'
        SchedCfgOther = '掃描其他使用者'
        SchedState    = '工作狀態'
        SchedExists   = '已存在'
        SchedNotExists= '尚未建立'
        SchedOptCreate= '依目前設定建立 / 更新工作'
        SchedOptDelete= '刪除工作'
        SchedOptFreq  = '變更頻率'
        SchedOptDay   = '變更日期'
        SchedOptTime  = '變更時間'
        SchedOptName  = '變更工作名稱'
        SchedOptOther = '切換是否掃描其他使用者'
        SchedFreqs    = @{ monthly='每月'; weekly='每週'; daily='每天' }
        SchedWeekdays = @{ '0'='星期日'; '1'='星期一'; '2'='星期二'; '3'='星期三'; '4'='星期四'; '5'='星期五'; '6'='星期六' }
        SchedNoDay    = '每日排程沒有「每月第幾日」設定。'
        QuietBadAction= '-Quiet 只能與 -Action scan 一起使用。'
        Back        = '返回'
        MenuSwitch  = '變更語言 / 角色'
        UpdateCheck = '正在檢查更新...'
        UpdateFound = '發現新版本 {0}（目前 {1}）。要立即更新嗎？[y/N]'
        UpdateWhatsNew = '{0} 版本更新內容（越南文說明）：'
        UpdateMoreNotes = '... 還有 {0} 行 - 完整內容見 GitHub 上的 CHANGELOG.md'
        UpdateDone  = '更新成功 - 正在重新啟動...'
        UpdateFail  = '更新失敗：{0} - 繼續使用目前版本。'
        ElevateAsk  = '{0}/{1} 項需要系統管理員權限。開啟管理員視窗清理全部？[y = 提權 / n = 僅清理目前可行的]'
        ElevateLaunched = '已開啟管理員視窗 - 清理將在那裡繼續（快速重新掃描後清理您選擇的項目）。'
        SkippedAdmin = '已略過 {0} 個需要系統管理員權限的項目。'
        ResumeNothing = '沒有符合已儲存選擇的項目（可能已被清理）。'
        MultiUserAsk = '本機有 {0} 個其他使用者（{1}）。要一併掃描他們的設定檔嗎？[y/N]'
        MultiUserOn  = '將同時掃描 {0} 個其他使用者的設定檔（AppData、啟動項目、Run 機碼、捷徑）。'
        PickerTitle = '選擇要清理的項目（確認前不會刪除任何內容）'
        NothingFound= '未發現可清理的項目。您的電腦很乾淨！'
        NothingSel  = '未選擇任何項目 - 不執行任何動作。'
        ConfirmDel  = '刪除選取的 {0} 項？所有內容都會先備份。[y/N]'
        ImpactTitle     = '清理前影響面預覽 [B4]'
        ImpactSummary   = '將清理 {0} 項 | 約 {1:N0} MB'
        ImpactCats      = '類別: {0}'
        ImpactKinds     = '刪除方式: {0}'
        ImpactAdminWarn = '⚠ 有 {0} 項需要系統管理員權限（確認後將詢問是否提權）'
        ImpactBigWarn   = '⚠ 大型項目（>1 GB，清理耗時較長）: {0}'
        ImpactTrace     = '溯源依據（協助判斷是否該刪）:'
        ImpactTraceMore = '  … 其餘 {0} 項溯源見 HTML / CSV / JSON 報告'
        ImpactBackup    = '刪除前全部先備份：登錄匯出 .reg，目錄/檔案進資源回收筒或備份目錄，排程工作匯出 XML。'
        RemoveKinds     = @{ RecycleDir='目錄 → 資源回收筒'; RecycleFile='檔案 → 資源回收筒'; RegKey='登錄機碼'; RegValue='登錄值'; RegKeyMulti='登錄機碼(多檢視)'; OfflineRegValue='登錄值(離線 hive)'; ProtocolKey='URL 通訊協定'; Service='系統服務'; Task='排程工作'; Firewall='防火牆規則'; DefenderPath='Defender 排除(路徑)'; DefenderProcess='Defender 排除(處理程序)'; PathEntry='PATH 項目'; None='僅報告' }
        Cleaning    = '正在清理'
        CleanDone   = '完成：{0} 成功，{1} 失敗。備份位置：{2}'
        NeedAdmin   = '（部分項目需要系統管理員權限 - 失敗的項目請以系統管理員身分重新執行）'
        ScanNonAdminHint = '【提示】目前非系統管理員權限：服務、排程工作、系統層級登錄、防火牆、Defender 排除項目、其他使用者設定檔等位置會被略過或無法存取（出現 Access is denied 提示屬正常現象）。如需完整掃描，請以滑鼠右鍵點擊 PowerShell 並選擇「以系統管理員身分執行」。'
        NeedNode    = '需要 Node.js >= 18：https://nodejs.org（或：winget install OpenJS.NodeJS.LTS）'
        Installing  = '正在安裝'
        InstallOk   = '安裝完成。'
        InstallFail = '安裝失敗 - 查看記錄檔：{0}'
        NoInteract  = '主控台無法互動 - 略過選擇（使用 -Action scan 查看報告）。'
        DlTitle     = '整理下載資料夾 - 選擇要套用的群組'
        DlNothing   = '沒有需要整理的散落檔案。'
        DlDone      = '已整理 {0} 個檔案。復原：{1}'
        ReportSaved = 'HTML 報告：{0}'
        Found       = '發現'
        NoteVi      = '註：報告框架為雙語（英/中）；發現項目的技術細節已中文化（M2b）。'
        MenuRam     = '清理記憶體（溫和 / 強力）'
        RamTitle    = '清理記憶體 - 選擇模式'
        RamStatus   = '可用記憶體：{0:N0} MB / 共 {1:N0} MB'
        RamModeDeep = '強力 - 關閉您選擇的應用程式後深度清理（注意未儲存的資料）'
        RamModeSoft = '溫和 - 只清理記憶體垃圾（壓縮工作集、清空待命快取），不關閉任何應用程式'
        RamKillWarn = '警告：關閉應用程式可能遺失未儲存的資料。應用程式會先被溫和關閉（可提示儲存）；只有您再次同意才會強制結束。'
        RamPickTitle= '選擇要關閉的應用程式（確認前不會關閉任何內容）'
        RamKillConfirm = '關閉選取的 {0} 個應用程式？[y/N]'
        RamClosed   = '已溫和關閉 {0} 個應用程式。'
        RamForceAsk = '{0} 個應用程式未自行關閉（{1}）。立即強制結束 - 未儲存的資料將遺失？[y/N]'
        RamForceDone= '已強制結束 {0} 個應用程式。'
        RamNoApps   = '沒有可關閉的視窗應用程式。'
        RamCleaning = '正在清理記憶體垃圾'
        RamNeedAdmin= '未以系統管理員執行 - 只能壓縮可存取處理程序的工作集；清空待命快取需要系統管理員權限。'
        RamSwept    = '已壓縮 {0} 個處理程序的工作集（{1} 個無法存取）。'
        RamPurged   = '已清空系統待命快取和已修改頁面（系統管理員）。'
        RamDone     = '可用記憶體：{0:N0} MB -> {1:N0} MB（變化 {2:+#,0;-#,0;0} MB）。'
        MenuLicense = 'Windows 授權檢查（偵測盜版 KMS / MAS / HWID 痕跡）'
        AdminYes   = '目前以系統管理員身分執行：全部掃描位置皆可用。'
        AdminNo    = '目前非系統管理員執行：服務 / 排程工作 / 全機登錄 / 防火牆 / Defender 排除項目 / 其他使用者設定會被略過。'
        AdminTip   = '需要完整結果：以滑鼠右鍵點擊並選擇「以系統管理員身分執行」，或用 Win+X →「終端機(系統管理員)」開啟後執行本腳本。'
        MenuExport = '匯出掃描結果（CSV + JSON，唯讀掃描）'
        MenuIgnore = '忽略清單管理（檢視 / 移除永久忽略項目）'
        ExportDone = '已匯出 {0} 筆發現（CSV / JSON / HTML 均已產生）'
        IgnoreTitle= '永久忽略清單：{0} 項（輸入編號可移除，多個用逗號分隔；C 清空；0/Enter 返回）'
        IgnoreEmpty= '忽略清單為空（wintrash.ignore.json 不存在或沒有項目）。'
        IgnoreHelp = '輸入編號（如 1,3,5）移除對應項目；C 清空全部；0 或 Enter 返回。'
        IgnoreCleared= '已清空忽略清單。'
        IgnoreRemoved= '已移除 {0} 筆忽略記錄。'
        LicTitle    = 'WINDOWS 授權檢查 - 唯讀，不做任何變更'
        LicRunning  = '正在檢查 Windows 啟用狀態'
        LicDetected    = '偵測到'
        LicNotDetected = '未偵測到'
        LicValid    = '有效'
        LicInvalid  = '無效'
        LicClean    = '命令列歷程乾淨'
        LicNotClean = '命令列歷程不乾淨'
        LicSummaryClean = '結論：{0}/{1} 項檢查乾淨 - 未發現啟用破解跡象。'
        LicSummaryBad   = '結論：{0}/{1} 項檢查發現破解 / 篡改授權的跡象。'
        LicNeedAdmin = '（提示：以系統管理員身分執行可進行更全面的檢查 - 服務、系統排程工作）'
        Lic1 = 'KMS 破解 - 盜版 KMS 伺服器設定'
        Lic2 = 'MAS / HWID - 命令列歷程'
        Lic3 = 'KMS38 掛鉤 - 啟用期限結構'
        Lic4 = '授權邏輯 - 授權通道與 BIOS 對照'
        Lic5 = '盜版工具目錄 - KMSpico / KMSAuto / KMS Online'
        Lic6 = '隱藏工作 - 排程工作內的非法續期工作'
        Lic7 = '登錄篡改 - 阻止授權驗證的機碼值'
        Lic8 = '不安全的啟用伺服器 - hosts 檔案 + KMS 1688 連接埠'
        LicGenTitle  = '授權狀態 - 正版驗證'
        LicEdition   = 'Windows 版本'
        LicActStatus = '啟用狀態'
        LicGenVerify = 'Microsoft 驗證 (SLWGA)'
        LicChannel   = '授權通道'
        LicBiosKey   = 'BIOS 中的 OEM 金鑰 (OA3)'
        LicSt0 = '無授權 (Unlicensed)'
        LicSt1 = '已啟用 (Licensed)'
        LicSt2 = '未啟用 - 初始寬限期 (OOB Grace)'
        LicSt3 = '需要重新啟用 - 硬體已變更 (OOT Grace)'
        LicSt4 = '非正版 - 寬限期內 (Non-Genuine Grace)'
        LicSt5 = '通知模式 - 啟用無效 (Notification)'
        LicSt6 = '延長寬限期 (Extended Grace)'
        LicGenGenuine  = '正版 - 授權完好'
        LicGenInvalid  = '非正版 - 授權無效'
        LicGenTampered = '非正版 - 授權已被篡改 (Tampered)'
        LicGenOffline  = '無法驗證（離線）- 以啟用狀態為準'
        LicGenApiFail  = '驗證 API 無法使用 - 以啟用狀態為準'
        LicOemYes = '有（{0}）- 機器出廠內建 Windows 授權'
        LicOemNo  = '無 - 機器出廠未附帶 OEM 授權'
        LicUnknown = '未知'
        LicVerdictGenuine    = '您的 Windows 為正版授權 - 請安心使用。'
        LicVerdictTraces     = 'Windows 已正版啟用，但仍殘留破解工具痕跡（上方紅色項目）- 建議清除以避免安全與法律風險。'
        LicVerdictNotGenuine = 'Windows 沒有有效授權 - 建議購買正版授權以避免法律與安全風險。'
        LicBuy1 = '僅透過 Microsoft 官方管道購買正版：microsoft.com（Microsoft Store），或使用電腦製造商預先安裝的 Windows（OEM 隨機版）。'
        LicBuy2 = '請警惕異常低價的金鑰（數百元以下）：多為灰色管道的 OEM/大量授權金鑰，Microsoft 隨時可能撤銷。'
        LicBuy3 = '在 Windows 中快速自行檢查：設定 > 系統 > 啟用。'
        LicLawVN = '法律提示：未經授權使用軟體可能構成著作權侵權，並可能依您所在地區的智慧財產權法受罰；企業使用請務必取得合法授權。'
        VendorCliUsage = '用法：WinTrash.ps1 -Action vendor -Name <廠商關鍵字>（唯讀報告，不清理、不寫掃描歷史）'
        VendorCliAvailable = '比對規則：廠商 ID / 顯示名稱 / 在場判定片段（不分大小寫）。目前可用廠商 {0} 家：{1}'
        VendorCliNoMatch = '找不到符合「{0}」的廠商（目前可用 {1} 家）：{2}'
        VendorCliTitle = '定向廠商清理（唯讀報告）：{0}'
        VendorCliPresent = '  ! 該應用仍安裝（在場判定命中）：略過規則掃描，避免誤報殘留。'
        VendorCliAbsent = '  應用已不在場（卸載表與安裝目錄皆未命中），比對殘留規則：'
        VendorCliNoHits = '    無命中項'
        VendorCliHitCount = '    命中 {0} 項（唯讀，不清理）：'
        VendorCliHitLine = '      [{0}] {1} -> {2}  [{3}]{4}'
        VendorCliDone = '完成：比對 {0} 家廠商，共 {1} 項命中（唯讀）。'
        AuditCliTitle = '自啟項安全稽核（唯讀，不連網）'
        AuditCliSummary = '已檢查 {0} 條自啟項（Run/RunOnce、啟動資料夾、服務、排程工作）：{1} 條具風險提示，耗時 {2:N2} 秒'
        AuditCliEmpty = '未發現自啟項。'
        AuditCliNone = '未發現具風險提示的自啟項。'
        AuditCliDisclaimer = '免責聲明：以上標籤僅為啟發式風險提示，不代表惡意程式判定；本工具不提供一鍵刪除，請自行核實後處理。'
        AuditCliHint = '提示：圖形介面「一鍵體檢」頁可執行相同稽核並查看逐條詳情。'
        AuditTagUserWritable = '使用者可寫目錄'
        AuditTagSuspiciousCommand = '可疑命令列'
        AuditTagSystemServiceUserDir = 'SYSTEM 服務位於使用者目錄'
        AuditTagDoubleExtension = '雙副檔名'
        AuditTagHidden = '隱藏屬性'
        AuditTagRandomName = '疑似隨機檔名'
        AuditTagBadSignature = '無有效數位簽章'
        AuditTagSignatureUnchecked = '簽章未校驗（超出時間預算）'
        MenuSpace = '看看 C 碟哪些地方占空間（只查看，不自動刪除）'
        MenuAppx = 'UWP / Appx 孤兒目錄稽核（唯讀）'
        MenuAssoc = '字型與檔案關聯殘留稽核（唯讀）'
        MenuRulesCheck = '廠商規則自我檢查（唯讀）'
        MenuDiagnose = '產生去識別化診斷包（回報問題用）'
        SpaceTitle = 'C 碟空間分析（只看大小，不自動刪除）'
        SpaceSummary = '查看了 {0} 處常見位置，約 {1:N1} MB；其中 {2:N1} MB（{3} 個超過 {4} 小時沒動過的檔案）可以勾選清理。耗時 {5:N1} 秒。'
        SpaceTruncated = '為了不讓你等太久，統計提前結束，下面是已找到的部分結果。'
        SpaceHintOnly = '只提醒'
        SpaceCleanable = '可以勾選清理'
        SpaceReadOnly = '只看大小'
        SpaceTopTitle = '最大的 20 個檔案'
        SpaceTopEmpty = '沒有找到比較大的檔案。'
        SpaceDisclaimer = '這裡只統計「我的軟體暫存檔」「Windows 系統暫存檔」「程式當機紀錄」等常見位置；僅可在空間分析檢視勾選超過 24 小時的舊檔，並走確認、備份與回收桶流程。'
        SpaceBusy = '正在查看 C 碟裡占空間的地方…'
        SpaceCatUserTemp = '我的軟體暫存檔'
        SpaceCatWindowsTemp = 'Windows 系統暫存檔'
        SpaceCatCrashDumps = '程式當機紀錄'
        SpaceCatWinUpdate = '系統更新下載檔'
        SpaceCatDeliveryOpt = '系統更新共用快取'
        SpaceCatThumbCache = '圖片與圖示縮圖'
        SpaceCatCbsLogs = '系統安裝紀錄'
        SpaceCatPrefetch = '程式啟動預讀紀錄'
        SpaceCatSysHints = '休眠檔與舊系統備份'
        SpaceCatFiles = '{0:N1} MB · {1} 個檔案'
        SpaceCatOldFiles = '可清理：{0} 個舊檔 / {1:N1} MB'
        SpaceTopLine = '{0,2}. {1,9:N1} MB  [{2}]  {3}'
        AppxTitle = 'UWP / Appx 孤兒目錄稽核（唯讀）'
        AppxSummary = '{0} · 已安裝 {1} 個套件 · 第三方 {2} 個 · 系統白名單 {3} 個 · 孤兒目錄 {4} 個 · 耗時 {5:N2} s'
        AppxScopeAll = '所有使用者（-AllUsers）'
        AppxScopeUser = '目前使用者'
        AppxDegradedAdmin = '非管理員：已降級為目前使用者範圍，結果不完整。'
        AppxDegradedFail = '列舉所有使用者失敗：已降級為目前使用者範圍。'
        AppxThirdPartyTitle = '第三方套件（不含 Microsoft.* / Windows.*）'
        AppxNone = '未發現第三方 Appx 套件。'
        AppxVhdxHint = '發現 .vhdx 虛擬磁碟：僅提示，不刪除（可能是 WSL 資料）。'
        AppxOrphanTitle = '孤兒套件目錄（%LOCALAPPDATA%\Packages 對帳）'
        AppxOrphanNone = '未發現孤兒套件目錄。'
        AppxDisclaimer = '全程唯讀：不刪除任何套件或目錄；GUI 僅提供「開啟目錄」供自行核對。'
        AppxBusy = '正在列舉 Appx 套件與孤兒目錄…'
        HealthScoreTitle = '整潔度評分（0–100，權重公開可解釋）'
        HealthScoreLine = '目前 {0} 分（{1}）· {2} 項發現 · 約 {3:N1} MB'
        HealthScoreClean = '無扣分的項目，目前掃描範圍相當乾淨。'
        HealthGradeA = '優秀'
        HealthGradeB = '良好'
        HealthGradeC = '普通'
        HealthGradeD = '需處理'
        HealthScoreAuditItems = '安全稽核類項目（-3 / 項，上限 25）'
        HealthScoreHighItems = '其他高風險項目（-2 / 項，上限 30）'
        HealthScoreMediumItems = '其他中風險項目（-1 / 項，上限 15）'
        HealthScoreLargeSize = '殘留體積超過 500 MB（-2 / 500 MB，上限 10）'
        HealthScoreManyRemovable = '可清理項目超過 20 條（-1 / 5 條，上限 10）'
        HealthTrendTitle = '最近 12 次掃描趨勢'
        HealthTrendEmpty = '尚無歷史紀錄。'
        HealthTrendLegacy = '舊格式'
        HealthBattleTitle = '清理戰報（依 cleanup.log 彙總）'
        HealthBattleLine = '累計 {0} 批清理 · 成功 {1} 項 · 失敗 {2} 項'
        HealthBattleNote = '僅統計清理項數與批次的次數；不估算釋放體積（回收桶與重複清理會使加總失真）。'
    }
    ru = @{
        ChooseLang  = 'Chọn ngôn ngữ / Choose language / 选择语言 / Выберите язык / 言語を選択 / 언어 선택 / 選擇語言:'
        LangFallback = 'i18n: в языке {0} отсутствуют {1} ключ(ей) ({2}); используется китайский, затем английский.'
        LangUnsupported = 'Неизвестный язык "{0}"; используется китайский.'
        ChooseRole  = 'Кто вы?'
        RoleUser    = 'Обычный пользователь'
        RoleDev     = 'Разработчик (плюс сканирование тулчейнов, DevRadar + Claudefy)'
        MenuTitle   = 'WINTRASH TOOLKIT'
        MenuScan    = 'Полное сканирование - 20 типов остатков (только чтение + HTML)'
        MenuGui     = 'Открыть графический интерфейс (WPF GUI)'
        MenuClean   = 'Сканировать и ОЧИСТИТЬ - выбор пунктов пробелом'
        MenuDl      = 'Организация Downloads (предпросмотр, выбор групп, откат)'
        MenuDevScan = '[Dev] Кэши тулчейнов + очистка кэшей-сирот'
        MenuRadar   = '[Dev] Установить DevRadar'
        MenuClaudefy= '[Dev] Установить Claudefy'
        MenuExit    = 'Выход'
        Prompt      = 'Введите номер'
        Invalid     = 'Неверный выбор.'
        PressEnter  = 'Нажмите Enter для продолжения...'
        Init        = 'Инициализация'
        Scanning    = 'Сканирование'
        PickerHelp  = '↑/↓ перемещение  Пробел выбор  A все  N ничего  F фильтр  I игнорировать  Enter подтвердить  Esc отмена'
        MenuTemp    = 'Безопасная очистка Temp (файлы старше 24 ч)'
        MenuRestore = 'Восстановление из бэкапа (откат прошлой очистки)'
        MenuSched   = 'Настройка расписания автосканирования'
        MenuHealth = 'Проверка состояния в один клик (базовая очистка → глубокая очистка → аудит безопасности)'
        HealthTitle = 'ОТЧЁТ ПРОВЕРКИ СОСТОЯНИЯ'
        HealthBasic = 'Шаг 1 · Базовая очистка'
        HealthDeep = 'Шаг 2 · Глубокая очистка'
        HealthAudit = 'Шаг 3 · Аудит безопасности'
        HealthBasicDesc = 'Низкий риск: пустые папки, битые правила брандмауэра / автозагрузки / ярлыки, остатки App Paths.'
        HealthDeepDesc = 'Средний риск: остатки после удаления программ, реестр вендоров, расширения браузеров, неверные PATH / переменные среды, остатки Docker / WSL.'
        HealthAuditDesc = 'Высокий риск: IFEO, исключения Defender, native-сообщения, URL-протоколы, задачи планировщика, службы, корневые сертификаты. Только аудит - автоматическая очистка не выполняется.'
        HealthStepSummary = '{0} элементов · около {1} MB · очищается {2}'
        HealthCleanable = 'очищается'
        HealthAuditOnly = 'только аудит'
        HealthRiskLow = 'Низкий риск'
        HealthRiskMedium = 'Средний риск'
        HealthRiskHigh = 'Высокий риск'
        HealthCleanStep = 'Очистить {0} элементов этого шага? [y/N]'
        HealthDone = 'Проверка завершена: {0} элементов требуют внимания.'
        HealthNothing = 'Проверка завершена: ничего не требует внимания.'
        MenuSnapshot = 'Сравнение снимков и откат'
        SnapshotTitle = 'Центр сравнения снимков и отката'
        SnapshotIntro = 'Каждая очистка сохраняет снимок состояния системы; сравните два снимка или откатите очистку целиком.'
        SnapshotEmpty = 'Снимков пока нет. Выполните очистку один раз.'
        SnapshotDiffTitle = 'Сравнение двух последних снимков'
        SnapshotAdded = 'добавлено {0}'
        SnapshotRemoved = 'пропало {0}'
        SnapshotKept = 'сохранено {0}'
        SnapshotSysChanged = 'изменений состояния системы {0}'
        SnapshotBatchTitle = 'Очистки, которые можно откатить'
        SnapshotBatchEmpty = 'Нет очисток для отката.'
        SnapshotRollbackAsk = 'Откатить очистку {0} целиком? Реестр / задачи / PATH будут восстановлены. [y/N]'
        SnapshotRollbackDone = 'Откат завершён: {0} успешно, {1} с ошибкой.'
        SnapshotNoDiff = 'Для сравнения нужно минимум два снимка.'
        IgnoredHidden = 'Скрыто {0} пунктов по списку игнорирования (wintrash.ignore.json)'
        DiffFirst   = 'Первое сканирование сохранено для будущего сравнения.'
        DiffNew     = 'По сравнению со сканом {0}: +{1} новых, {2} исчезло'
        RestoreTitle= 'Доступные бэкапы (номер для восстановления, Enter - выход):'
        RestoreNothing = 'Бэкапов в WinTrashBackups нет.'
        RestoreDone = 'Восстановление: {0} OK, {1} ошибок.'
        TempTitle   = 'БЕЗОПАСНАЯ ОЧИСТКА TEMP - только файлы старше 24 часов'
        TempConfirm = 'Удалить {0:N0} МБ старых временных файлов? [y/N]'
        TempDone    = 'Освобождено {0:N0} МБ ({1} файлов).'
        TempNothing = 'Значимых старых временных файлов нет.'
        SchedCreated= 'Расписание сканирования создано: задача "{0}" ({1}).'
        SchedRemoved= 'Расписание удалено.'
        SchedAskRemove = 'Расписание уже существует. Удалить? [y/N]'
        SchedTitle    = 'Расписание автосканирования'
        SchedCfgTask  = 'Имя задачи'
        SchedCfgFreq  = 'Периодичность'
        SchedCfgDay   = 'День месяца'
        SchedCfgWeek  = 'День недели'
        SchedCfgTime  = 'Время'
        SchedCfgOther = 'Сканировать других пользователей'
        SchedState    = 'Состояние задачи'
        SchedExists   = 'существует'
        SchedNotExists= 'не создана'
        SchedOptCreate= 'Создать / обновить задачу по текущим настройкам'
        SchedOptDelete= 'Удалить задачу'
        SchedOptFreq  = 'Изменить периодичность'
        SchedOptDay   = 'Изменить день'
        SchedOptTime  = 'Изменить время'
        SchedOptName  = 'Изменить имя задачи'
        SchedOptOther = 'Переключить сканирование других пользователей'
        SchedFreqs    = @{ monthly='Ежемесячно'; weekly='Еженедельно'; daily='Ежедневно' }
        SchedWeekdays = @{ '0'='Воскресенье'; '1'='Понедельник'; '2'='Вторник'; '3'='Среда'; '4'='Четверг'; '5'='Пятница'; '6'='Суббота' }
        SchedNoDay    = 'У ежедневного расписания нет дня месяца.'
        QuietBadAction= '-Quiet можно использовать только вместе с -Action scan.'
        Back        = 'Назад'
        MenuSwitch  = 'Сменить язык / роль'
        UpdateCheck = 'Проверка обновлений...'
        UpdateFound = 'Доступна новая версия {0} (у вас {1}). Обновить сейчас? [y/N]'
        UpdateWhatsNew = 'ЧТО НОВОГО в версии {0} (описание на вьетнамском):'
        UpdateMoreNotes = '... и ещё {0} строк - полный список: CHANGELOG.md на GitHub'
        UpdateDone  = 'Обновление выполнено - перезапуск...'
        UpdateFail  = 'Ошибка обновления: {0} - продолжаем с текущей версией.'
        ElevateAsk  = '{0}/{1} пунктов требуют прав администратора. Открыть окно администратора для полной очистки? [y / n = очистить возможное]'
        ElevateLaunched = 'Окно администратора открыто - очистка продолжится там (пересканирование, затем очистка выбранного).'
        SkippedAdmin = 'Пропущено пунктов, требующих администратора: {0}.'
        ResumeNothing = 'Нет пунктов, соответствующих сохранённому выбору (возможно, уже очищены).'
        MultiUserAsk = 'На машине есть другие пользователи: {0} ({1}). Сканировать и их профили? [y/N]'
        MultiUserOn  = 'Будут просканированы профили других пользователей: {0} (AppData, автозагрузка, Run-ключи, ярлыки).'
        PickerTitle = 'ВЫБЕРИТЕ ПУНКТЫ ДЛЯ ОЧИСТКИ (ничего не удаляется до подтверждения)'
        NothingFound= 'Ничего для очистки не найдено. Ваш компьютер чист!'
        NothingSel  = 'Ничего не выбрано - действий не выполнено.'
        ConfirmDel  = 'Удалить выбранные пункты ({0})? Всё сначала резервируется. [y/N]'
        ImpactTitle     = 'ПРЕДПРОСМОТР ВОЗДЕЙСТВИЯ ПЕРЕД ОЧИСТКОЙ [B4]'
        ImpactSummary   = 'Будет очищено {0} пунктов | около {1:N0} MB'
        ImpactCats      = 'Категории: {0}'
        ImpactKinds     = 'Способы удаления: {0}'
        ImpactAdminWarn = '⚠ {0} пунктов требуют прав администратора (после подтверждения будет предложено повышение)'
        ImpactBigWarn   = '⚠ Крупные пункты (>1 ГБ, очистка долгая): {0}'
        ImpactTrace     = 'Основание для вывода (помогает решить, удалять ли):'
        ImpactTraceMore = '  … ещё {0}, смотрите отчёт HTML / CSV / JSON'
        ImpactBackup    = 'Всё резервируется перед удалением: реестр экспортируется в .reg, папки/файлы — в корзину или каталог бэкапа, задачи — в XML.'
        RemoveKinds     = @{ RecycleDir='Папка → корзина'; RecycleFile='Файл → корзина'; RegKey='Ключ реестра'; RegValue='Значение реестра'; RegKeyMulti='Ключ реестра (неск. view)'; OfflineRegValue='Значение реестра (offline hive)'; ProtocolKey='URL-протокол'; Service='Служба'; Task='Планировщик задач'; Firewall='Правило брандмауэра'; DefenderPath='Исключение Defender (путь)'; DefenderProcess='Исключение Defender (процесс)'; PathEntry='Запись PATH'; None='Только отчёт' }
        Cleaning    = 'Очистка'
        CleanDone   = 'Готово: {0} OK, {1} ошибок. Бэкап: {2}'
        NeedAdmin   = '(некоторым пунктам нужны права администратора)'
        ScanNonAdminHint = '[Подсказка] Запуск без прав администратора: службы, задачи, системный реестр, брандмауэр, исключения Defender и профили других пользователей будут пропущены или недоступны (ошибки Access is denied — это нормально). Для полной проверки запустите PowerShell от имени администратора.'
        NeedNode    = 'Требуется Node.js >= 18: https://nodejs.org (или: winget install OpenJS.NodeJS.LTS)'
        Installing  = 'Установка'
        InstallOk   = 'Установка завершена.'
        InstallFail = 'Ошибка установки - см. лог: {0}'
        NoInteract  = 'Консоль неинтерактивна - выбор пропущен (используйте -Action scan).'
        DlTitle     = 'ОРГАНИЗАЦИЯ DOWNLOADS - выберите группы'
        DlNothing   = 'Нет файлов для организации.'
        DlDone      = 'Организовано файлов: {0}. Откат: {1}'
        ReportSaved = 'HTML-отчёт: {0}'
        Found       = 'найдено'
        NoteVi      = 'Примечание: каркас отчёта двуязычен (кит./англ.); детали находок переведены на китайский (M2b).'
        MenuRam     = 'Очистка ОЗУ (мягкая / жёсткая)'
        RamTitle    = 'ОЧИСТКА ОЗУ - выберите режим'
        RamStatus   = 'Свободно ОЗУ: {0:N0} МБ / всего {1:N0} МБ'
        RamModeDeep = 'ЖЁСТКИЙ - закрыть выбранные вами приложения, затем глубокая очистка (берегите несохранённые данные)'
        RamModeSoft = 'МЯГКИЙ - только чистка мусора ОЗУ (сжатие рабочих наборов, сброс standby-кэша), НИЧЕГО не закрывает'
        RamKillWarn = 'ВНИМАНИЕ: закрытие приложений может привести к потере несохранённых данных. Сначала приложения закрываются МЯГКО (успеют предложить сохранение); принудительное завершение - только после вашего повторного согласия.'
        RamPickTitle= 'ВЫБЕРИТЕ ПРИЛОЖЕНИЯ ДЛЯ ЗАКРЫТИЯ (ничего не закрывается до подтверждения)'
        RamKillConfirm = 'Закрыть выбранные приложения ({0})? [y/N]'
        RamClosed   = 'Мягко закрыто приложений: {0}.'
        RamForceAsk = 'Не закрылись сами: {0} ({1}). ПРИНУДИТЕЛЬНО завершить - несохранённые данные будут потеряны? [y/N]'
        RamForceDone= 'Принудительно завершено: {0}.'
        RamNoApps   = 'Оконных приложений для закрытия нет.'
        RamCleaning = 'Чистка мусора ОЗУ'
        RamNeedAdmin= 'Нет прав администратора - сжимаются только доступные рабочие наборы; сброс standby-кэша требует admin.'
        RamSwept    = 'Сжаты рабочие наборы {0} процессов (недоступно: {1}).'
        RamPurged   = 'Сброшены системный standby-кэш и изменённые страницы (admin).'
        RamDone     = 'Свободно ОЗУ: {0:N0} МБ -> {1:N0} МБ (изменение {2:+#,0;-#,0;0} МБ).'
        MenuLicense = 'Проверка лицензии Windows (следы пиратского KMS / MAS / HWID)'
        AdminYes   = 'Запуск с правами администратора: доступны все области сканирования.'
        AdminNo    = 'Запуск БЕЗ прав администратора: службы, задания, общий реестр, брандмауэр, Defender и другие профили будут пропущены.'
        AdminTip   = 'Для полного результата: правый клик > Запуск от имени администратора (или Win+X > Терминал (администратор)).'
        MenuExport = 'Экспорт результатов (CSV + JSON, только чтение)'
        MenuIgnore = 'Управление списком игнорирования (просмотр / удаление)'
        ExportDone = 'Экспортировано {0} находок (CSV / JSON / HTML).'
        IgnoreTitle= 'Список игнорирования: {0} — номера через запятую для удаления, C — очистить, 0/Enter — назад'
        IgnoreEmpty= 'Список игнорирования пуст (wintrash.ignore.json отсутствует).'
        IgnoreHelp = 'Введите номера (например 1,3,5) для удаления; C — очистить всё; 0 или Enter — назад.'
        IgnoreCleared= 'Список игнорирования очищен.'
        IgnoreRemoved= 'Удалено записей: {0}.'
        LicTitle    = 'ПРОВЕРКА ЛИЦЕНЗИИ WINDOWS - только чтение, ничего не меняет'
        LicRunning  = 'Проверка активации Windows'
        LicDetected    = 'ОБНАРУЖЕНО'
        LicNotDetected = 'НЕ ОБНАРУЖЕНО'
        LicValid    = 'КОРРЕКТНО'
        LicInvalid  = 'НЕКОРРЕКТНО'
        LicClean    = 'История командной строки чиста'
        LicNotClean = 'История командной строки НЕ чиста'
        LicSummaryClean = 'Итог: {0}/{1} проверок чисты - признаков взлома активации нет.'
        LicSummaryBad   = 'Итог: {0}/{1} проверок выявили признаки взлома / вмешательства в лицензию.'
        LicNeedAdmin = '(совет: запустите от имени администратора для более полной проверки - службы, системные задачи)'
        Lic1 = 'KMS-взлом - конфигурация пиратского KMS-сервера'
        Lic2 = 'MAS / HWID - история командной строки'
        Lic3 = 'KMS38-хук - структура срока активации'
        Lic4 = 'Логика лицензии - сверка канала лицензирования и BIOS'
        Lic5 = 'Папки пиратских утилит - KMSpico / KMSAuto / KMS Online'
        Lic6 = 'Скрытые задачи - задачи нелегального продления в планировщике'
        Lic7 = 'Вмешательство в реестр - ключи, блокирующие проверку лицензии'
        Lic8 = 'Небезопасные серверы активации - файл hosts + порт KMS 1688'
        LicGenTitle  = 'СТАТУС ЛИЦЕНЗИИ - проверка подлинности'
        LicEdition   = 'Редакция Windows'
        LicActStatus = 'Статус активации'
        LicGenVerify = 'Проверка Microsoft (SLWGA)'
        LicChannel   = 'Канал лицензирования'
        LicBiosKey   = 'OEM-ключ в BIOS (OA3)'
        LicSt0 = 'Нет лицензии (Unlicensed)'
        LicSt1 = 'Активирована (Licensed)'
        LicSt2 = 'Не активирована - начальный льготный период (OOB Grace)'
        LicSt3 = 'Требуется повторная активация - изменено оборудование (OOT Grace)'
        LicSt4 = 'НЕ подлинная - льготный период (Non-Genuine Grace)'
        LicSt5 = 'Режим уведомлений - активация недействительна'
        LicSt6 = 'Продлённый льготный период (Extended Grace)'
        LicGenGenuine  = 'ПОДЛИННАЯ - лицензия не повреждена'
        LicGenInvalid  = 'НЕ ПОДЛИННАЯ - лицензия недействительна'
        LicGenTampered = 'НЕ ПОДЛИННАЯ - лицензия изменена (Tampered)'
        LicGenOffline  = 'Проверить не удалось (offline) - ориентируемся на статус активации'
        LicGenApiFail  = 'API проверки недоступен - ориентируемся на статус активации'
        LicOemYes = 'Есть ({0}) - машина поставлялась с лицензией Windows'
        LicOemNo  = 'Нет - машина поставлялась без OEM-лицензии'
        LicUnknown = 'Не определено'
        LicVerdictGenuine    = 'Ваша Windows ПОДЛИННАЯ - можно спокойно пользоваться.'
        LicVerdictTraces     = 'Windows активирована подлинно, НО остались следы инструментов взлома (красные пункты выше) - удалите их, чтобы избежать рисков безопасности и юридических рисков.'
        LicVerdictNotGenuine = 'У Windows НЕТ действительной лицензии - рассмотрите покупку подлинной лицензии, чтобы избежать юридических рисков и рисков безопасности.'
        LicBuy1 = 'Покупайте подлинную лицензию только из официальных источников Microsoft: microsoft.com (Microsoft Store), либо используйте Windows, предустановленную производителем ПК.'
        LicBuy2 = 'Остерегайтесь подозрительно дешёвых ключей (несколько долларов): обычно это серые OEM/корпоративные ключи, которые Microsoft может отозвать в любой момент.'
        LicBuy3 = 'Быстрая самопроверка в Windows: Параметры > Система > Активация.'
        LicLawVN = 'Юридическая справка: использование нелицензионного ПО нарушает авторские права и может преследоваться по закону об интеллектуальной собственности вашей юрисдикции; организациям следует использовать легальные лицензии.'
        VendorCliUsage = 'Использование: WinTrash.ps1 -Action vendor -Name <ключевое слово> (только отчёт, без очистки и истории)'
        VendorCliAvailable = 'Сопоставление: ID / отображаемое имя / шаблоны наличия (без учёта регистра). Доступно поставщиков: {0}: {1}'
        VendorCliNoMatch = 'Не найдено поставщика по «{0}» (доступно {1}): {2}'
        VendorCliTitle = 'Отчёт по выбранному поставщику (только чтение): {0}'
        VendorCliPresent = '  ! Приложение установлено (сработал признак наличия): правила пропущены, чтобы избежать ложных срабатываний.'
        VendorCliAbsent = '  Приложение отсутствует (нет в списке удалённых и папках установки); проверка правил:'
        VendorCliNoHits = '    совпадений нет'
        VendorCliHitCount = '    найдено {0} (только чтение, не удаляется):'
        VendorCliHitLine = '      [{0}] {1} -> {2}  [{3}]{4}'
        VendorCliDone = 'Готово: сопоставлено поставщиков {0}, всего совпадений {1} (только чтение).'
        AuditCliTitle = 'Аудит автозапуска по безопасности (только чтение, без сети)'
        AuditCliSummary = 'Проверено элементов автозапуска: {0} (Run/RunOnce, папки автозагрузки, службы, задачи): {1} с признаками риска, {2:N2} с'
        AuditCliEmpty = 'Элементы автозапуска не найдены.'
        AuditCliNone = 'Элементов автозапуска с признаками риска не найдено.'
        AuditCliDisclaimer = 'Отказ от ответственности: метки являются лишь эвристическими подсказками риска, а не вердиктом о вредоносном ПО; удаление в один клик не предусмотрено — проверяйте самостоятельно.'
        AuditCliHint = 'Совет: страница «Проверка в один клик» в GUI запускает тот же аудит с подробностями по каждому элементу.'
        AuditTagUserWritable = 'Папка, доступная пользователю для записи'
        AuditTagSuspiciousCommand = 'Подозрительная командная строка'
        AuditTagSystemServiceUserDir = 'Служба SYSTEM в пользовательской папке'
        AuditTagDoubleExtension = 'Двойное расширение'
        AuditTagHidden = 'Скрытый атрибут'
        AuditTagRandomName = 'Похоже на случайное имя файла'
        AuditTagBadSignature = 'Нет действительной цифровой подписи'
        AuditTagSignatureUnchecked = 'Подпись не проверена (превышен бюджет времени)'
        MenuSpace = 'Посмотреть, что занимает место на диске C: (без автоудаления)'
        MenuAppx = 'Аудит осиротевших каталогов UWP / Appx (только чтение)'
        MenuAssoc = 'Аудит шрифтов и ассоциаций файлов (только чтение)'
        MenuRulesCheck = 'Самопроверка правил поставщиков (только чтение)'
        MenuDiagnose = 'Создать обезличенный диагностический пакет'
        SpaceTitle = 'Анализ диска C: (только размер, без автоудаления)'
        SpaceSummary = 'Проверено {0} мест, всего около {1:N1} МБ; из них {2:N1} МБ ({3} файлов старше {4} ч) можно выбрать для уборки. Заняло {5:N1} с.'
        SpaceTruncated = 'Чтобы не заставлять вас ждать, подсчёт остановлен раньше; ниже найденная часть результатов.'
        SpaceHintOnly = 'Только подсказка'
        SpaceCleanable = 'Можно убрать'
        SpaceReadOnly = 'Только размер'
        SpaceTopTitle = '20 самых крупных файлов'
        SpaceTopEmpty = 'Крупных файлов не найдено.'
        SpaceDisclaimer = 'В разделе анализа диска можно выбрать только файлы старше 24 часов в «Временные файлы моих программ» / «Временные файлы Windows» / «Записи о сбоях программ»; дальше идут подтверждение, резервная копия и корзина.'
        SpaceBusy = 'Проверяем, что занимает место на диске C:...'
        SpaceCatUserTemp = 'Временные файлы моих программ'
        SpaceCatWindowsTemp = 'Временные файлы Windows'
        SpaceCatCrashDumps = 'Записи о сбоях программ'
        SpaceCatWinUpdate = 'Загрузки Windows Update'
        SpaceCatDeliveryOpt = 'Общий кэш Windows Update'
        SpaceCatThumbCache = 'Миниатюры картинок и значков'
        SpaceCatCbsLogs = 'Журналы установки Windows'
        SpaceCatPrefetch = 'Записи о запуске программ'
        SpaceCatSysHints = 'Файл гибернации и старая копия Windows'
        SpaceCatFiles = '{0:N1} МБ · {1} файлов'
        SpaceCatOldFiles = 'Можно убрать: {0} старых файлов / {1:N1} МБ'
        SpaceTopLine = '{0,2}. {1,9:N1} МБ  [{2}]  {3}'
        AppxTitle = 'Аудит осиротевших каталогов UWP / Appx (только чтение)'
        AppxSummary = '{0} · пакетов {1} · сторонних {2} · в белом списке {3} · сирот {4} · {5:N2} с'
        AppxScopeAll = 'Все пользователи (-AllUsers)'
        AppxScopeUser = 'Текущий пользователь'
        AppxDegradedAdmin = 'Не администратор: выполнен переход на область текущего пользователя.'
        AppxDegradedFail = 'Не удалось перечислить всех пользователей: переход на текущего пользователя.'
        AppxThirdPartyTitle = 'Сторонние пакеты (кроме Microsoft.* / Windows.*)'
        AppxNone = 'Сторонние пакеты Appx не найдены.'
        AppxVhdxHint = 'Найден .vhdx: только подсказка, удаление не выполняется (возможно, данные WSL).'
        AppxOrphanTitle = 'Осиротевшие каталоги пакетов (сверка %LOCALAPPDATA%\Packages)'
        AppxOrphanNone = 'Осиротевших каталогов пакетов нет.'
        AppxDisclaimer = 'Строго только чтение: пакеты и каталоги не удаляются; в GUI доступна только «Открыть папку».'
        AppxBusy = 'Перечисление пакетов Appx и сирот...'
        HealthScoreTitle = 'Оценка чистоты (0–100, веса открыты)'
        HealthScoreLine = 'Сейчас {0} баллов ({1}) · {2} находок · ~{3:N1} МБ'
        HealthScoreClean = 'Вычетов нет, текущая область сканирования чистая.'
        HealthGradeA = 'Отлично'
        HealthGradeB = 'Хорошо'
        HealthGradeC = 'Удовлетворительно'
        HealthGradeD = 'Требует внимания'
        HealthScoreAuditItems = 'Пункты аудита безопасности (-3 за пункт, макс. 25)'
        HealthScoreHighItems = 'Прочие высокорисковые (-2 за пункт, макс. 30)'
        HealthScoreMediumItems = 'Прочие среднерисковые (-1 за пункт, макс. 15)'
        HealthScoreLargeSize = 'Остатки свыше 500 МБ (-2 за 500 МБ, макс. 10)'
        HealthScoreManyRemovable = 'Более 20 удаляемых пунктов (-1 за 5, макс. 10)'
        HealthTrendTitle = 'Тренд последних 12 сканирований'
        HealthTrendEmpty = 'История пока пуста.'
        HealthTrendLegacy = 'Старый формат'
        HealthBattleTitle = 'Отчёт об уборке (по cleanup.log)'
        HealthBattleLine = 'Всего {0} пакетов · успешно {1} · с ошибкой {2}'
        HealthBattleNote = 'Учитываются только количество пунктов и пакетов; объём освобождённого места не оценивается (корзина и повторная уборка искажают сумму).'
    }
}

# ════════════════════ LANGUAGE RUNTIME (B5) ════════════════════
# Ngôn ngữ hỗ trợ + chiến lược fallback:
#   - Thứ tự hiển thị trong menu: zh, en, vi, ru, ja, ko, zh-TW
#   - Khoá thiếu -> lấy từ 'zh' trước, sau đó 'en' (không bao giờ để trống)
#   - Cảnh báo console chỉ in 1 lần cho mỗi ngôn ngữ
$script:LangOrder = @('zh', 'en', 'vi', 'ru', 'ja', 'ko', 'zh-TW')
$script:LangNames = @{
    'zh'    = '中文'
    'en'    = 'English'
    'vi'    = 'Tiếng Việt'
    'ru'    = 'Русский'
    'ja'    = '日本語'
    'ko'    = '한국어'
    'zh-TW' = '繁體中文'
}
$script:LangFallbackChain = @('zh', 'en')
$script:LangResolved = @{}
$script:LangMissing = @{}
$script:LangUnknown = @{}
$script:LangNotified = @{}
$script:LangNoNotice = $false   # B6: -Quiet (JSON-only output) sets this to suppress notices

function Get-LangCode {
    # Chuẩn hoá mã ngôn ngữ: 'zh-tw' / 'zh_Hant' / 'ja-JP' -> mã chuẩn trong $script:LangOrder
    param([string]$Code)
    if (-not $Code) { return '' }
    $c = $Code.Trim()
    switch -Regex ($c) {
        '^(zh|cmn)[-_](tw|hk|hant|cht)$' { return 'zh-TW' }
        '^(zh|cmn)[-_](cn|sg|hans)?$'    { return 'zh' }
        '^(ja|jpn)([-_].*)?$'             { return 'ja' }
        '^(ko|kor)([-_].*)?$'             { return 'ko' }
        '^(vi|vie)([-_].*)?$'             { return 'vi' }
        '^(ru|rus)([-_].*)?$'             { return 'ru' }
        '^(en|eng)([-_].*)?$'             { return 'en' }
    }
    return $c
}

function Get-LangName {
    param([string]$Code)
    $c = Get-LangCode -Code $Code
    if ($script:LangNames.ContainsKey($c)) { return $script:LangNames[$c] }
    return $Code
}

function Merge-LangHashtable {
    # Hợp nhất bảng ngôn ngữ với bảng gốc 'en'.
    #   khoá có trong $Own  -> dùng bản dịch của ngôn ngữ đó
    #   khoá thiếu          -> lấy theo $Fallbacks (cùng đường dẫn), cuối cùng là bản 'en'
    # Bảng con (ví dụ RemoveKinds) được hợp nhất đệ quy theo cùng quy tắc.
    param(
        [hashtable]$Base,
        [hashtable]$Own,
        [string]$Code,
        [System.Collections.Generic.List[string]]$Missing,
        [object[]]$Fallbacks = @()
    )
    $out = @{}
    if ($null -eq $Base) { return $out }
    foreach ($k in @($Base.Keys)) {
        $refVal = $Base[$k]
        $hasOwn = ($null -ne $Own -and $Own.ContainsKey($k))
        $ownVal = $null
        if ($hasOwn) { $ownVal = $Own[$k] }
        if ($hasOwn -and $null -ne $ownVal) {
            if ($refVal -is [hashtable] -and $ownVal -is [hashtable]) {
                $out[$k] = Merge-LangHashtable -Base $refVal -Own $ownVal -Code $Code -Missing $Missing -Fallbacks $Fallbacks
            } else {
                $out[$k] = $ownVal
            }
            continue
        }
        $fbVal = $null
        $found = $false
        foreach ($fb in $Fallbacks) {
            if ($fb -is [hashtable] -and $fb.ContainsKey($k)) {
                $cand = $fb[$k]
                if ($null -ne $cand) { $fbVal = $cand; $found = $true; break }
            }
        }
        if (-not $found) { $fbVal = $refVal }
        if ($refVal -is [hashtable]) {
            $childFallbacks = @()
            foreach ($fb in $Fallbacks) {
                if ($fb -is [hashtable] -and $fb.ContainsKey($k) -and $fb[$k] -is [hashtable]) {
                    $childFallbacks += , $fb[$k]
                }
            }
            if ($fbVal -is [hashtable]) {
                $out[$k] = Merge-LangHashtable -Base $refVal -Own $fbVal -Code $Code -Missing $Missing -Fallbacks $childFallbacks
            } else {
                $out[$k] = $refVal
            }
        } else {
            $out[$k] = $fbVal
        }
        if ($null -ne $Missing) { [void]$Missing.Add([string]$k) }
    }
    return $out
}

function Get-LangTable {
    # Bảng ngôn ngữ đã chuẩn hoá (luôn đủ khoá của 'en'):
    #   khoá có trong $i18n[$Code] -> bản dịch của $Code
    #   khoá thiếu                 -> 'zh' trước, sau đó 'en'
    param([string]$Code)
    $c = Get-LangCode -Code $Code
    if (-not $c) { $c = 'zh' }
    if ($script:LangResolved.ContainsKey($c)) { return $script:LangResolved[$c] }
    if (-not $i18n.ContainsKey($c)) {
        $script:LangUnknown[$c] = $true
        $c = 'zh'
        if ($script:LangResolved.ContainsKey($c)) { return $script:LangResolved[$c] }
    }
    $own = $i18n[$c]
    $fallbacks = @()
    foreach ($fb in $script:LangFallbackChain) {
        if ($fb -eq $c) { continue }
        if ($i18n.ContainsKey($fb)) { $fallbacks += , $i18n[$fb] }
    }
    $missing = New-Object 'System.Collections.Generic.List[string]'
    $resolved = Merge-LangHashtable -Base $i18n['en'] -Own $own -Code $c -Missing $missing -Fallbacks $fallbacks
    if ($missing.Count -gt 0) { $script:LangMissing[$c] = @($missing) }
    $script:LangResolved[$c] = $resolved
    return $resolved
}

function Write-LangFallbackNotice {
    # Cảnh báo 1 lần trên console khi ngôn ngữ thiếu khoá hoặc mã ngôn ngữ lạ
    param([string]$Code, [hashtable]$L)
    if ($script:LangNoNotice) { return }
    $c = Get-LangCode -Code $Code
    if (-not $c) { return }
    if ($script:LangNotified.ContainsKey($c)) { return }
    $miss = @()
    if ($script:LangMissing.ContainsKey($c)) { $miss = @($script:LangMissing[$c]) }
    $unknown = $script:LangUnknown.ContainsKey($c)
    if (-not $unknown -and $miss.Count -eq 0) { return }
    $msg = ''
    if ($null -ne $L) {
        if ($unknown -and $L.ContainsKey('LangUnsupported')) { $msg = [string]$L.LangUnsupported }
        elseif ($miss.Count -gt 0 -and $L.ContainsKey('LangFallback')) { $msg = [string]$L.LangFallback }
    }
    if (-not $msg) {
        if ($unknown) { $msg = 'Unknown language "{0}"; using Chinese instead.' }
        else { $msg = 'i18n: language {0} is missing {1} key(s) ({2}); using Chinese, then English as fallback.' }
    }
    $script:LangNotified[$c] = $true
    if ($unknown) {
        Write-Host ($msg -f $c) -ForegroundColor Yellow
    } else {
        Write-Host ($msg -f $c, $miss.Count, ($miss -join ', ')) -ForegroundColor Yellow
    }
}
# ════════════════════════ CONSOLE HELPERS ════════════════════════

function Test-Interactive {
    if ($script:QuietMode) { return $false }   # [B6] chế độ im lặng không bao giờ hỏi
    try { return -not [Console]::IsInputRedirected } catch { return $false }
}

$script:spinIdx = 0
function Get-SpinFrame {
    $frames = '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'
    $script:spinIdx++
    return $frames[$script:spinIdx % $frames.Count]
}

# Terminal hiện đại (Windows Terminal, ConEmu, PS7...) hỗ trợ true-color ANSI:
# dùng RGB thật để màu KHÔNG bị theme remap (tránh tích xanh hóa... tím).
# Console cũ fallback về ConsoleColor thường.
$script:ansiOk = [bool]($env:WT_SESSION -or $env:TERM_PROGRAM -or ($env:ConEmuANSI -eq 'ON') -or $PSVersionTable.PSVersion.Major -ge 7)
$script:trueColors = @{
    'Green'    = '0;200;83'
    'Red'      = '239;83;80'
    'Yellow'   = '255;202;40'
    'Cyan'     = '38;198;218'
    'Blue'     = '66;165;245'
    'Gray'     = '189;189;189'
    'DarkGray' = '130;130;130'
    'White'    = '255;255;255'
}

function Get-SeverityColor {
    param([string]$Severity)
    switch ($Severity) {
        'High'   { return [ConsoleColor]::Red }
        'Medium' { return [ConsoleColor]::Yellow }
        default  { return [ConsoleColor]::Blue }
    }
}

function Write-C {
    # Write-Host có màu: true-color ANSI nếu terminal hỗ trợ, ngược lại ConsoleColor
    param([string]$Text, [ConsoleColor]$Color = [ConsoleColor]::Gray, [switch]$NoNewline)
    $colorName = [string]$Color
    if ($script:ansiOk -and $script:trueColors.ContainsKey($colorName)) {
        $e = [char]27
        Write-Host ("{0}[38;2;{1}m{2}{0}[0m" -f $e, $script:trueColors[$colorName], $Text) -NoNewline:$NoNewline
    } else {
        Write-Host $Text -ForegroundColor $Color -NoNewline:$NoNewline
    }
}

function Show-Banner {
    # Banner ASCII chữ to HASOFTWARE - hiển thị khi khởi động
    param([string]$Tagline = '')
    $redirected = $false
    try { $redirected = [Console]::IsOutputRedirected } catch {}
    if ($redirected) {
        Write-Host '=== HASOFTWARE CN ==='   # [WinTrash-CN] 非交互模式也带 CN 标识
        if ($Tagline) { Write-Host $Tagline }
        return
    }
    # Font khối 5 dòng, mỗi chữ 5 cột - ghép bằng code để không sai pixel
    $glyphs = @{
        'H' = @('#   #', '#   #', '#####', '#   #', '#   #')
        'A' = @(' ### ', '#   #', '#####', '#   #', '#   #')
        'S' = @(' ####', '#    ', ' ### ', '    #', '#### ')
        'O' = @(' ### ', '#   #', '#   #', '#   #', ' ### ')
        'F' = @('#####', '#    ', '#### ', '#    ', '#    ')
        'T' = @('#####', '  #  ', '  #  ', '  #  ', '  #  ')
        'W' = @('#   #', '#   #', '# # #', '## ##', '#   #')
        'R' = @('#### ', '#   #', '#### ', '#  # ', '#   #')
        'E' = @('#####', '#    ', '#### ', '#    ', '#####')
        'C' = @(' ####', '#    ', '#    ', '#    ', ' ####')
        'N' = @('#   #', '##  #', '# # #', '#  ##', '#   #')
        ' ' = @('     ', '     ', '     ', '     ', '     ')   # [WinTrash-CN] 空格字形（缺了它 HASOFTWARE CN 会抛 NullArray）
    }
    # [WinTrash-CN] Logo 末尾加 CN 标识；窗口过窄时自动退回只显示 HASOFTWARE
    $text = 'HASOFTWARE CN'
    $needWidth = ($text.Length * 6) + 4
    $consoleWidth = 120
    try { $consoleWidth = [Console]::WindowWidth } catch {}
    if ($consoleWidth -lt $needWidth) { $text = 'HASOFTWARE' }
    Write-Host ''
    for ($row = 0; $row -lt 5; $row++) {
        $line = ''
        foreach ($ch in $text.ToCharArray()) {
            $g = $null
            $key = [string]$ch
            if ($glyphs.ContainsKey($key)) { $g = $glyphs[$key] }
            if ($null -eq $g) { $g = $glyphs[' '] }   # 未知字符按空格处理，绝不抛 NullArray
            $line += $g[$row] + ' '
        }
        $line = $line.Replace('#', [string][char]0x2588)   # khối đặc █
        # Gradient cyan -> xanh lá theo từng dòng
        $rgb = switch ($row) {
            0 { '0;229;255' } 1 { '0;216;212' } 2 { '0;204;170' } 3 { '0;202;125' } default { '0;200;83' }
        }
        if ($script:ansiOk) {
            $e = [char]27
            Write-Host ("  {0}[38;2;{1}m{2}{0}[0m" -f $e, $rgb, $line)
        } else {
            Write-Host ('  ' + $line) -ForegroundColor Cyan
        }
    }
    if ($Tagline) {
        Write-C ('  ' + $Tagline) -Color DarkGray
        Write-Host ''
    }
    Write-Host ''
}

function Write-StatusLine {
    # In dòng trạng thái đè tại chỗ (kiểu npm/cargo) - KHÔNG dùng Write-Progress
    # -Persist: dòng chốt (giữ lại + xuống dòng). Khi output bị redirect (pipeline/CI):
    # các frame spinner bị bỏ qua, chỉ in dòng chốt để log sạch.
    param([string]$Text, [ConsoleColor]$Color = [ConsoleColor]::DarkGray, [switch]$Persist)
    if ($env:WINTRASH_GUI -eq '1') { return }
    $redirected = $false
    try { $redirected = [Console]::IsOutputRedirected } catch {}
    if ($redirected) {
        if ($Persist -and $Text) { Write-Host $Text -ForegroundColor $Color }
        return
    }
    $w = 120
    try { $w = [Console]::WindowWidth - 1 } catch {}
    if ($Text.Length -gt $w) { $Text = $Text.Substring(0, $w - 1) + '…' }
    Write-Host "`r" -NoNewline
    Write-C ($Text.PadRight($w)) -Color $Color -NoNewline
    if ($Persist) { Write-Host '' }
}

$script:scanStatus = $null        # hashtable đồng bộ chia sẻ với luồng spinner nền
$script:activeSpinner = $null     # handle spinner đang chạy (để dọn khi có sự cố)

function Clear-Screen {
    # Xóa TRIỆT ĐỂ màn hình: viewport + scrollback (ESC[3J) + đưa con trỏ về (0,0).
    # Clear-Host thường chỉ xóa viewport -> đuôi log cũ vẫn lộ ra khi vẽ đè.
    if ($script:ansiOk) {
        $e = [char]27
        [Console]::Write("$e[2J$e[3J$e[H")
    }
    try { [Console]::Clear() } catch { Clear-Host }
    try { [Console]::SetCursorPosition(0, 0) } catch {}
}

function Clear-PendingInput {
    # Nuốt các phím bấm thừa còn nằm trong buffer (Enter bấm liên tục khi đang dọn...)
    # để chúng không "tự trả lời" các prompt kế tiếp làm nhảy màn hình
    try { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } } catch {}
}

function Start-ScanSpinner {
    <# Spinner chạy trên RUNSPACE NỀN riêng - quay đều 80ms/frame kể cả khi
       luồng chính đang bận quét (hết cảnh spinner đứng hình ở module lâu).
       Luồng nền là NGƯỜI GHI DUY NHẤT của dòng trạng thái; luồng chính chỉ
       cập nhật text qua hashtable đồng bộ. Trả về handle để Stop. #>
    param([string]$Text)
    if ($env:WINTRASH_GUI -eq '1') { return $null }
    if ($script:QuietMode) { return $null }   # [B6] spinner ghi thẳng console, che Write-Host không được
    $redirected = $false
    try { $redirected = [Console]::IsOutputRedirected } catch {}
    if ($redirected) { return $null }   # pipeline/CI: không animation

    $hash = [hashtable]::Synchronized(@{ Active = $true; Text = $Text; Prefix = $Text; Suspend = $false; Suspended = $false })
    $script:scanStatus = $hash
    $width = 120
    try { $width = [Console]::WindowWidth - 1 } catch {}

    $ps = [PowerShell]::Create()
    [void]$ps.AddScript({
        param($h, $width, $ansiOk)
        $frames = '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'
        $e = [char]27
        $i = 0
        while ($h.Active) {
            # Handshake "tạm ngưng": luồng chính cần in dòng kết quả -> spinner
            # tự xóa dòng của mình, báo Suspended rồi đứng chờ (không ghi gì)
            if ($h.Suspend) {
                if (-not $h.Suspended) {
                    [Console]::Write("`r" + (' ' * $width) + "`r")
                    $h.Suspended = $true
                }
                Start-Sleep -Milliseconds 15
                continue
            }
            $h.Suspended = $false
            $line = '{0} {1}' -f $frames[$i % $frames.Count], [string]$h.Text
            if ($line.Length -gt $width) { $line = $line.Substring(0, $width - 1) + [char]0x2026 }
            $line = $line.PadRight($width)
            if ($ansiOk) { [Console]::Write("`r$e[38;2;38;198;218m$line$e[0m") }
            else { [Console]::Write("`r$line") }
            $i++
            Start-Sleep -Milliseconds 80
        }
        # Tự dọn dòng của mình trước khi kết thúc -> không race với luồng chính
        [Console]::Write("`r" + (' ' * $width) + "`r")
    }).AddArgument($hash).AddArgument($width).AddArgument($script:ansiOk)
    $async = $ps.BeginInvoke()
    $handle = @{ PS = $ps; Async = $async; Hash = $hash }
    $script:activeSpinner = $handle
    return $handle
}

function Stop-ScanSpinner {
    param($Handle)
    $script:scanStatus = $null
    $script:activeSpinner = $null
    if ($null -eq $Handle) { return }
    $Handle.Hash.Active = $false
    # Chờ luồng nền vẽ xong frame cuối + tự xóa dòng rồi mới trả quyền ghi console
    [void]$Handle.Async.AsyncWaitHandle.WaitOne(1000)
    try { $Handle.PS.EndInvoke($Handle.Async) } catch {}
    $Handle.PS.Dispose()
}

function Stop-LeakedSpinner {
    # Lưới an toàn: nếu spinner nền còn sống sót (module ném lỗi giữa chừng...)
    # thì dập nó trước khi vẽ màn hình mới - tránh 2 luồng ghi console chồng nhau
    if ($script:activeSpinner) { Stop-ScanSpinner -Handle $script:activeSpinner }
}

function Invoke-WithSpinnerPaused {
    # In output qua "cửa sổ nhường": yêu cầu spinner nền tạm ngưng + xóa dòng,
    # chờ nó xác nhận, chạy $Body (in các dòng persist), rồi cho spinner chạy tiếp
    param($Handle, [scriptblock]$Body)
    if ($null -eq $Handle) { & $Body; return }
    $Handle.Hash.Suspend = $true
    $deadline = [datetime]::Now.AddMilliseconds(500)
    while (-not $Handle.Hash.Suspended -and [datetime]::Now -lt $deadline) { Start-Sleep -Milliseconds 10 }
    try { & $Body } finally { $Handle.Hash.Suspend = $false }
}

function Show-Spinner {
    # Spinner ngắn mang tính khởi động (cosmetic)
    param([string]$Label, [int]$Cycles = 8)
    if ($script:QuietMode) { return }   # [B6] không vẽ animation khởi động
    $frames = '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'
    for ($n = 0; $n -lt $Cycles; $n++) {
        Write-Host "`r" -NoNewline
        Write-C ("{0} {1}..." -f $frames[$n % $frames.Count], $Label) -Color Cyan -NoNewline
        Start-Sleep -Milliseconds 70
    }
    Write-Host "`r" -NoNewline
    Write-C ("√ {0}    " -f $Label) -Color Green
}

function Invoke-WithSpinner {
    # Chạy lệnh ngoài (npm/npx) với spinner động; output ghi ra file log
    param([string]$CommandLine, [string]$Label, [string]$LogFile)
    $frames = '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'
    $proc = Start-Process -FilePath 'cmd.exe' -ArgumentList ('/c ' + $CommandLine + ' > "' + $LogFile + '" 2>&1') -PassThru -WindowStyle Hidden
    $n = 0
    while (-not $proc.HasExited) {
        Write-Host ("`r{0} {1}... " -f $frames[$n % $frames.Count], $Label) -NoNewline -ForegroundColor Cyan
        Start-Sleep -Milliseconds 120
        $n++
    }
    Write-Host ("`r" + (' ' * ([Console]::WindowWidth - 1)) + "`r") -NoNewline
    return $proc.ExitCode
}

function Show-CheckboxMenu {
    <# Danh sách checkbox tương tác: trả về mảng index các mục được chọn.
       ↑/↓ di chuyển, Space chọn, A chọn hết, N bỏ hết, Enter xác nhận, Esc hủy #>
    param(
        [string[]]$Labels,
        [string]$Title,
        [string]$Help,
        [string[]]$Severities,   # tùy chọn: cột mức độ tô màu (High đỏ / Medium vàng / Info xanh dương)
        [switch]$AllowIgnore     # cho phép phím I: ẩn mục vĩnh viễn (ghi vào wintrash.ignore.json)
    )
    $script:pickerIgnored = @()
    if (-not (Test-Interactive)) { return $null }
    $count = $Labels.Count
    if ($count -eq 0) { return @() }

    $checked = New-Object bool[] $count
    $ignoredFlag = New-Object bool[] $count
    $hasSev = ($null -ne $Severities -and $Severities.Count -eq $count)
    $sevFilters = @($null, 'High', 'Medium', 'Info')   # phím F xoay vòng
    $filterIdx = 0
    $cursor = 0
    $offset = 0
    $winH = [Math]::Max(5, [Console]::WindowHeight - 10)
    $width = [Console]::WindowWidth - 1
    $sevColWidth = if ($hasSev) { 7 } else { 0 }   # 'Medium' + 1 space

    # ---- Các hàm vẽ cục bộ: KHÔNG BAO GIỜ xuống dòng -> không bao giờ cuộn màn hình ----
    function Get-PickerView {
        $filter = $sevFilters[$filterIdx]
        $v = [System.Collections.Generic.List[int]]::new()
        for ($j = 0; $j -lt $count; $j++) {
            if ($ignoredFlag[$j]) { continue }
            if ($hasSev -and $filter -and $Severities[$j] -ne $filter) { continue }
            $v.Add($j)
        }
        return , $v
    }
    function Draw-PickerRow {
        param([int]$RowVisual)
        if ($RowVisual -lt 0 -or $RowVisual -ge $winH) { return }
        [Console]::SetCursorPosition(0, $top + $RowVisual)
        $vIdx = $offset + $RowVisual
        if ($vIdx -ge $view.Count) {
            Write-Host (' ' * $width) -NoNewline
            return
        }
        $idx = $view[$vIdx]
        $mark = if ($checked[$idx]) { '[x]' } else { '[ ]' }
        $ptr = if ($vIdx -eq $cursor) { '>' } else { ' ' }
        $stateColor = if ($vIdx -eq $cursor) { [ConsoleColor]::White } elseif ($checked[$idx]) { [ConsoleColor]::Green } else { [ConsoleColor]::Gray }
        $markColor = if ($checked[$idx]) { [ConsoleColor]::Green } else { $stateColor }
        $labelMax = $width - 7 - $sevColWidth
        $label = $Labels[$idx]
        if ($label.Length -gt $labelMax) { $label = $label.Substring(0, $labelMax - 1) + '…' }
        Write-C (' {0} ' -f $ptr) -Color Cyan -NoNewline
        Write-C $mark -Color $markColor -NoNewline
        Write-Host ' ' -NoNewline
        if ($hasSev) {
            Write-C ('{0,-6} ' -f $Severities[$idx]) -Color (Get-SeverityColor -Severity $Severities[$idx]) -NoNewline
        }
        Write-C $label -Color $stateColor -NoNewline
        $used = 7 + $sevColWidth + $label.Length
        if ($used -lt $width) { Write-Host (' ' * ($width - $used)) -NoNewline }
    }
    function Draw-PickerStatus {
        [Console]::SetCursorPosition(0, $top + $winH)
        $selCount = @($checked | Where-Object { $_ }).Count
        $ignCount = @($ignoredFlag | Where-Object { $_ }).Count
        $filter = $sevFilters[$filterIdx]
        $filterText = if ($filter) { " | F:$filter" } else { '' }
        $ignText = if ($ignCount -gt 0) { " | I:$ignCount" } else { '' }
        $status = ' {0}/{1} | √ {2}{3}{4}' -f ([Math]::Min($cursor + 1, $view.Count)), $view.Count, $selCount, $filterText, $ignText
        if ($status.Length -gt $width) { $status = $status.Substring(0, $width) }
        Write-C ($status.PadRight($width)) -Color Cyan -NoNewline
    }
    function Draw-PickerAll {
        for ($r = 0; $r -lt $winH; $r++) { Draw-PickerRow -RowVisual $r }
        Draw-PickerStatus
    }

    Write-Host ''
    Write-Host $Title -ForegroundColor Cyan
    Write-Host $Help -ForegroundColor DarkGray
    # Dành sẵn vùng vẽ cố định (cuộn buffer đúng MỘT lần tại đây) - từ đó về sau
    # mọi thao tác chỉ vẽ đè tại chỗ, màn hình đứng yên tuyệt đối
    for ($r = 0; $r -le $winH; $r++) { Write-Host '' }
    $top = [Console]::CursorTop - ($winH + 1)

    $view = Get-PickerView
    $prevCursorVisible = $true
    try { $prevCursorVisible = [Console]::CursorVisible } catch {}
    try {
        try { [Console]::CursorVisible = $false } catch {}   # ẩn con trỏ nháy khi tương tác
        Draw-PickerAll

        while ($true) {
            $key = [Console]::ReadKey($true)
            $oldCursor = $cursor
            $needFull = $false
            $rebuild = $false
            $touchRow = $false

            switch ($key.Key) {
                'UpArrow'   { if ($cursor -gt 0) { $cursor-- } else { $cursor = [Math]::Max(0, $view.Count - 1) } }
                'DownArrow' { if ($cursor -lt $view.Count - 1) { $cursor++ } else { $cursor = 0 } }
                'PageUp'    { $cursor = [Math]::Max(0, $cursor - $winH) }
                'PageDown'  { $cursor = [Math]::Min([Math]::Max(0, $view.Count - 1), $cursor + $winH) }
                'Home'      { $cursor = 0 }
                'End'       { $cursor = [Math]::Max(0, $view.Count - 1) }
                'Spacebar'  {
                    if ($view.Count -gt 0) {
                        $orig = $view[$cursor]
                        $checked[$orig] = -not $checked[$orig]
                        $touchRow = $true
                    }
                }
                'A'         { foreach ($orig in $view) { $checked[$orig] = $true }; $needFull = $true }
                'N'         { foreach ($orig in $view) { $checked[$orig] = $false }; $needFull = $true }
                'F'         { if ($hasSev) { $filterIdx = ($filterIdx + 1) % $sevFilters.Count; $cursor = 0; $offset = 0; $rebuild = $true } }
                'I'         {
                    if ($AllowIgnore -and $view.Count -gt 0) {
                        $orig = $view[$cursor]
                        $ignoredFlag[$orig] = $true
                        $checked[$orig] = $false
                        $rebuild = $true
                    }
                }
                'Enter'     {
                    $result = [System.Collections.Generic.List[int]]::new()
                    $ign = [System.Collections.Generic.List[int]]::new()
                    for ($j = 0; $j -lt $count; $j++) {
                        if ($checked[$j]) { $result.Add($j) }
                        if ($ignoredFlag[$j]) { $ign.Add($j) }
                    }
                    $script:pickerIgnored = $ign.ToArray()
                    # Bọc dấu phẩy: mảng RỖNG trả thẳng sẽ bị pipeline unwrap thành $null
                    # -> caller nhầm với sentinel "console không tương tác" (return $null ở trên)
                    return , $result.ToArray()
                }
                'Escape'    {
                    $ign = [System.Collections.Generic.List[int]]::new()
                    for ($j = 0; $j -lt $count; $j++) { if ($ignoredFlag[$j]) { $ign.Add($j) } }
                    $script:pickerIgnored = $ign.ToArray()
                    return , @()
                }
            }

            if ($rebuild) {
                $view = Get-PickerView
                if ($view.Count -eq 0 -and $sevFilters[$filterIdx]) { $filterIdx = 0; $view = Get-PickerView }
                if ($cursor -ge $view.Count) { $cursor = [Math]::Max(0, $view.Count - 1) }
                $needFull = $true
            }
            # Cuộn cửa sổ khi con trỏ chạm mép -> phải vẽ lại cả khung
            if ($view.Count -gt 0) {
                if ($cursor -lt $offset) { $offset = $cursor; $needFull = $true }
                elseif ($cursor -ge $offset + $winH) { $offset = $cursor - $winH + 1; $needFull = $true }
            }

            if ($needFull) {
                Draw-PickerAll
            } elseif ($touchRow) {
                # Space: chỉ vẽ lại đúng 1 dòng + thanh trạng thái
                Draw-PickerRow -RowVisual ($cursor - $offset)
                Draw-PickerStatus
            } elseif ($cursor -ne $oldCursor) {
                # Di chuyển trong cùng trang: chỉ vẽ lại 2 dòng (cũ + mới)
                Draw-PickerRow -RowVisual ($oldCursor - $offset)
                Draw-PickerRow -RowVisual ($cursor - $offset)
                Draw-PickerStatus
            }
        }
    }
    finally {
        try { [Console]::CursorVisible = $prevCursorVisible } catch {}
        try {
            [Console]::SetCursorPosition(0, [Math]::Min($top + $winH, [Console]::BufferHeight - 1))
            Write-Host ''
        } catch {}
    }
}

# ════════════════════════ SHARED HELPERS ════════════════════════

function Test-IsAdmin {
    $p = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Remove-Diacritics {
    param([string]$Text)
    $normalized = $Text.Normalize([System.Text.NormalizationForm]::FormD)
    $sb = [System.Text.StringBuilder]::new()
    foreach ($c in $normalized.ToCharArray()) {
        if ([System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) {
            [void]$sb.Append($c)
        }
    }
    return $sb.ToString().Replace([char]0x0111, 'd').Replace([char]0x0110, 'D')
}

function Get-NameTokens {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return @() }
    $Text = Remove-Diacritics -Text $Text
    $tokens = [regex]::Matches($Text.ToLowerInvariant(), '[a-z0-9]{3,}') | ForEach-Object { $_.Value }
    $stopWords = @('the', 'for', 'and', 'inc', 'llc', 'ltd', 'corp', 'corporation',
                   'company', 'software', 'technologies', 'version', 'bit', 'x64', 'x86',
                   'win', 'windows', 'app', 'application', 'setup', 'edition', 'update')
    return @($tokens | Where-Object { $stopWords -notcontains $_ })
}

function Resolve-CommandPath {
    param([string]$CommandLine)
    if ([string]::IsNullOrWhiteSpace($CommandLine)) { return $null }
    $cmd = [Environment]::ExpandEnvironmentVariables($CommandLine.Trim())
    if ($cmd -match '%[^%]+%') { return $null }
    if ($cmd.StartsWith('"')) {
        $m = [regex]::Match($cmd, '^"([^"]+)"')
        if ($m.Success) { return $m.Groups[1].Value }
        return $null
    }
    $tokens = $cmd -split ' '
    $invalidChars = [System.IO.Path]::GetInvalidPathChars() + @([char]'"', [char]'<', [char]'>', [char]'|', [char]'*', [char]'?')
    $candidate = ''
    foreach ($tok in $tokens) {
        $candidate = if ($candidate) { "$candidate $tok" } else { $tok }
        # Gặp ký tự không hợp lệ trong đường dẫn (vd: nháy kép giữa lệnh cmd /c "...")
        # thì dừng ghép - phần sau chắc chắn là tham số, không phải đường dẫn
        if ($candidate.IndexOfAny($invalidChars) -ge 0) { break }
        if (Test-Path -LiteralPath $candidate -PathType Leaf -ErrorAction SilentlyContinue) { return $candidate }
        if (Test-Path -LiteralPath "$candidate.exe" -PathType Leaf -ErrorAction SilentlyContinue) { return "$candidate.exe" }
    }
    $m = [regex]::Match($cmd, '^([A-Za-z]:\\.+?\.(exe|bat|cmd|com))(\s|$)', 'IgnoreCase')
    if ($m.Success) { return $m.Groups[1].Value }
    $first = $tokens[0]
    if ($first -match '^[A-Za-z]:\\' -and $first.IndexOfAny($invalidChars) -lt 0) { return $first }
    return $null
}

function Test-ExeMissing {
    param([string]$ExePath)
    if ([string]::IsNullOrWhiteSpace($ExePath)) { return $false }
    $invalidChars = [System.IO.Path]::GetInvalidPathChars() + @([char]'"', [char]'<', [char]'>', [char]'|', [char]'*', [char]'?')
    if ($ExePath.IndexOfAny($invalidChars) -ge 0) { return $false }
    return -not ( (Test-Path -LiteralPath $ExePath -ErrorAction SilentlyContinue) -or (Test-Path -LiteralPath "$ExePath.exe" -ErrorAction SilentlyContinue) )
}

function Expand-SafePath {
    # [WinTrash-CN] Expand an env-var path safely - never hand an unexpanded
    # '%PLACEHOLDER%' to the filesystem.
    # Two real-world traps this guards against:
    #  1) Machines whose ProfileList\ProgramData = '%SystemDrive%\ProgramData'.
    #     %SystemDrive% is NOT a defined environment variable, so ExpandEnvironmentVariables
    #     leaves it literal; Test-Path / Get-ChildItem then resolve it as a RELATIVE path
    #     against the CWD and create a bogus '%SystemDrive%' tree there.
    #  2) Standard vars like %APPDATA% / %USERPROFILE% / %ProgramFiles% missing from the
    #     environment block (broken user env) - GetFolderPath still knows the real path.
    # Falls back to the Known Folder API for the common placeholders and returns $null
    # if anything is still unexpanded, so callers skip the entry instead of probing a
    # relative path.
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
    $trimmed = $Path.Trim()
    # A placeholder that is NOT at the head of the path cannot be spliced with an
    # absolute root: expanding it yields nonsense such as
    #   'C:\Users\me\Desktop\C:\Program Files (x86)\a.exe'
    # (installers do write such broken shortcuts). Reject it BEFORE expansion,
    # because after expansion the '%' markers are gone and the garbage would pass
    # every later check. Placeholders that do not expand locally are handled below.
    if ($trimmed -match '%[^%]+%' -and $trimmed -notmatch '^%[^%]+%') { return $null }
    $p = [Environment]::ExpandEnvironmentVariables($trimmed)
    if ($p -notmatch '%[^%]+%') { return $p }
    # Still unexpanded (the variable does not exist on this machine): fall through to
    # the Known Folder API. A head placeholder we cannot resolve means no safe path.
    if ($p -notmatch '^%[^%]+%') { return $null }
    # Known Folder API name per placeholder, plus a hard fallback for the
    # system-wide ones that a broken ProfileList takes down with it.
    $known = @{
        'APPDATA'            = 'ApplicationData'
        'LOCALAPPDATA'       = 'LocalApplicationData'
        'PROGRAMDATA'        = 'CommonApplicationData'
        'PROGRAMFILES'       = 'ProgramFiles'
        'PROGRAMFILES(X86)'  = 'ProgramFilesX86'
        'COMMONPROGRAMFILES' = 'CommonProgramFiles'
        'USERPROFILE'        = 'UserProfile'
    }
    $fallback = @{
        'PROGRAMDATA'      = 'C:\ProgramData'
        'PROGRAMFILES'     = 'C:\Program Files'
        'PROGRAMFILES(X86)' = 'C:\Program Files (x86)'
        'COMMONPROGRAMFILES' = 'C:\Program Files\Common Files'
    }
    foreach ($name in @($known.Keys)) {
        $token = '%' + $name + '%'
        if ($p.IndexOf($token, [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
        $resolved = ''
        try { $resolved = [string][Environment]::GetFolderPath($known[$name]) } catch { $resolved = '' }
        if ([string]::IsNullOrWhiteSpace($resolved) -or $resolved -match '%[^%]+%') {
            $resolved = ''
            try { $resolved = [string][Environment]::GetEnvironmentVariable($name) } catch { $resolved = '' }
        }
        if ([string]::IsNullOrWhiteSpace($resolved) -or $resolved -match '%[^%]+%') {
            if ($fallback.ContainsKey($name)) { $resolved = $fallback[$name] }
        }
        if ([string]::IsNullOrWhiteSpace($resolved) -or $resolved -match '%[^%]+%') { continue }
        $p = [regex]::Replace($p, [regex]::Escape($token), $resolved.TrimEnd('\'), [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    }
    if ($p -match '%[^%]+%') { return $null }
    return $p
}

function Get-SafeFolderPath {
    # [WinTrash-CN] Resolve a well-known Windows folder without trusting $env:.
    # On machines with a broken user environment block (APPDATA / USERPROFILE /
    # ProgramFiles missing) the raw env vars are empty and every Join-Path built on
    # them fails with 'cannot bind argument to parameter Path because it is null'.
    # The Known Folder API still knows the real locations, so fall back to it, then to
    # a hardcoded root as the last resort.
    param([Parameter(Mandatory = $true)][string]$Name)
    $envName = @{
        'AppData'        = 'APPDATA'
        'LocalAppData'   = 'LOCALAPPDATA'
        'ProgramData'    = 'ProgramData'
        'ProgramFiles'   = 'ProgramFiles'
        'ProgramFilesX86' = 'ProgramFiles(x86)'
        'UserProfile'    = 'USERPROFILE'
        'SystemRoot'     = 'SystemRoot'
    }
    $knownName = @{
        'AppData'        = 'ApplicationData'
        'LocalAppData'   = 'LocalApplicationData'
        'ProgramData'    = 'CommonApplicationData'
        'ProgramFiles'   = 'ProgramFiles'
        'ProgramFilesX86' = 'ProgramFilesX86'
        'UserProfile'    = 'UserProfile'
        'SystemRoot'     = 'Windows'
    }
    $hard = @{
        'ProgramData'    = 'C:\ProgramData'
        'ProgramFiles'   = 'C:\Program Files'
        'ProgramFilesX86' = 'C:\Program Files (x86)'
        'SystemRoot'     = 'C:\Windows'
    }
    $v = ''
    try { $v = [string][Environment]::GetEnvironmentVariable($envName[$Name]) } catch { $v = '' }
    if ([string]::IsNullOrWhiteSpace($v) -or $v -match '%[^%]+%') {
        $v = ''
        try { $v = [string][Environment]::GetFolderPath($knownName[$Name]) } catch { $v = '' }
    }
    if ([string]::IsNullOrWhiteSpace($v) -or $v -match '%[^%]+%') {
        if ($hard.ContainsKey($Name)) { $v = $hard[$Name] }
    }
    if ([string]::IsNullOrWhiteSpace($v) -or $v -match '%[^%]+%') { return '' }
    return $v.TrimEnd('\')
}

function Test-PathSafe {
    # [WinTrash-CN] Test-Path 遇到无权限目录会抛 "Access is denied" 并在控制台打印红色报错，
    # -ErrorAction 无效（是 cmdlet 的 terminate 路径）。返回：
    #   Exists = $true/$false   PathDenied = $true 表示"访问被拒"，不能据此判断路径不存在
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return @{ Exists = $false; Denied = $false } }
    try {
        return @{ Exists = (Test-Path -LiteralPath $Path -ErrorAction Stop); Denied = $false }
    } catch {
        return @{ Exists = $false; Denied = $true }
    }
}

function Invoke-PreCleanRestorePoint {
    # [S4] 清理前创建系统还原点（opt-in：只有用户明确勾选 / 传 -RestorePoint 才调用）。
    # 绝不抛错、绝不阻断清理：系统保护关闭 / 24h 频率限制 / 非管理员 -> 返回 WasFail 让调用方只警告。
    # 返回 @{ Ok = bool; Skipped = bool; Message = string }
    param([string]$Description = '')
    if (-not (Test-IsAdmin)) {
        return @{ Ok = $false; Skipped = $true; Message = '非管理员权限，无法创建系统还原点' }
    }
    if ([string]::IsNullOrWhiteSpace($Description)) {
        $Description = ('WinTrash 清理前 ({0})' -f (Get-Date -Format 'yyyy-MM-dd HH:mm'))
    }
    try {
        $cmd = Get-Command Checkpoint-Computer -ErrorAction SilentlyContinue
        if ($null -ne $cmd) {
            Checkpoint-Computer -Description $Description -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
        } else {
            # pwsh 7 等环境下没有 Checkpoint-Computer -> 借 Windows PowerShell 5.1 执行一次（仅勾选时走这里）
            $descEsc = $Description.Replace("'", "''")
            $ps5 = Join-Path (Get-SafeFolderPath -Name 'SystemRoot') 'System32\WindowsPowerShell\v1.0\powershell.exe'
            if (-not (Test-Path -LiteralPath $ps5)) { $ps5 = 'powershell.exe' }
            $out = & $ps5 -NoProfile -ExecutionPolicy Bypass -Command ("Checkpoint-Computer -Description '{0}' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop" -f $descEsc) 2>&1
            if ($LASTEXITCODE -ne 0) {
                $msg = (($out | Out-String).Trim() -replace '\s+', ' ')
                if (-not $msg) { $msg = 'Checkpoint-Computer 退出码 ' + $LASTEXITCODE }
                throw $msg
            }
        }
        return @{ Ok = $true; Skipped = $false; Message = '' }
    } catch {
        return @{ Ok = $false; Skipped = $false; Message = [string]$_.Exception.Message }
    }
}

function Get-RawRegValue {
    param([string]$Hive, [string]$SubKey, [string]$ValueName)
    $root = if ($Hive -eq 'HKLM') { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }
    $key = $root.OpenSubKey($SubKey)
    if ($null -eq $key) { return $null }
    try { return $key.GetValue($ValueName, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) }
    finally { $key.Close() }
}

function Get-DirSizeMB {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return -1 }
    $sum = (Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction SilentlyContinue |
        Measure-Object Length -Sum).Sum
    if ($null -eq $sum) { return 0 }
    return [math]::Round($sum / 1MB, 0)
}

function ConvertTo-RegExePath {
    # 'HKLM:\SOFTWARE\X' hoặc 'Registry::HKEY_LOCAL_MACHINE\...' -> dạng reg.exe hiểu được
    param([string]$PSPath)
    $p = $PSPath -replace '^Microsoft\.PowerShell\.Core\\Registry::', '' -replace '^Registry::', ''
    $p = $p -replace '^HKLM:\\', 'HKEY_LOCAL_MACHINE\' -replace '^HKCU:\\', 'HKEY_CURRENT_USER\'
    return $p
}

$script:appFingerprint = $null
function Get-AppFingerprint {
    if ($script:appFingerprint) { return $script:appFingerprint }
    $uninstallPaths = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $installedApps = Get-ItemProperty $uninstallPaths -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName }
    $knownTokens = New-Object 'System.Collections.Generic.HashSet[string]'
    $knownLocations = [System.Collections.Generic.List[string]]::new()
    foreach ($app in $installedApps) {
        foreach ($t in (Get-NameTokens -Text $app.DisplayName)) { [void]$knownTokens.Add($t) }
        if ($app.Publisher) { foreach ($t in (Get-NameTokens -Text $app.Publisher)) { [void]$knownTokens.Add($t) } }
        if ($app.InstallLocation -and $app.InstallLocation.Trim()) {
            $knownLocations.Add($app.InstallLocation.Trim().TrimEnd('\').ToLowerInvariant())
        }
        foreach ($field in @($app.UninstallString, $app.DisplayIcon)) {
            if ([string]::IsNullOrWhiteSpace($field)) { continue }
            $pathPart = $field.Trim()
            if ($pathPart.StartsWith('"')) {
                $m = [regex]::Match($pathPart, '^"([^"]+)"')
                if ($m.Success) { $pathPart = $m.Groups[1].Value }
            } else { $pathPart = ($pathPart -split ',')[0].Trim() }
            if ($pathPart -match '^[A-Za-z]:\\') {
                $parent = Split-Path $pathPart -Parent -ErrorAction SilentlyContinue
                if ($parent) { $knownLocations.Add($parent.TrimEnd('\').ToLowerInvariant()) }
            }
        }
    }
    foreach ($proc in (Get-Process -ErrorAction SilentlyContinue)) {
        foreach ($t in (Get-NameTokens -Text $proc.Name)) { [void]$knownTokens.Add($t) }
        try {
            if ($proc.Path) {
                $procDir = Split-Path $proc.Path -Parent
                if ($procDir) { $knownLocations.Add($procDir.TrimEnd('\').ToLowerInvariant()) }
            }
        } catch {}
    }
    $script:appFingerprint = @{ Tokens = $knownTokens; Locations = $knownLocations }
    return $script:appFingerprint
}

function Test-NameMatchesInstalledApp {
    param([string]$Name)
    $fp = Get-AppFingerprint
    foreach ($ft in @(Get-NameTokens -Text $Name)) {
        if ($fp.Tokens.Contains($ft)) { return $true }
        foreach ($kt in $fp.Tokens) {
            if ($ft.StartsWith($kt) -or ($kt.Length -ge 4 -and $ft.Contains($kt))) { return $true }
            if ($kt.StartsWith($ft) -or ($ft.Length -ge 4 -and $kt.Contains($ft))) { return $true }
        }
    }
    return $false
}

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

# ════════════════════════ 20 MODULE QUÉT ════════════════════════

function Invoke-ScanPath {
    foreach ($scope in 'Machine', 'User') {
        $subKey = if ($scope -eq 'Machine') { 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' } else { 'Environment' }
        $hive = if ($scope -eq 'Machine') { 'HKLM' } else { 'HKCU' }
        $rawPath = Get-RawRegValue -Hive $hive -SubKey $subKey -ValueName 'Path'
        if ([string]::IsNullOrEmpty($rawPath)) { continue }
        $seen = @{}
        $pos = 0
        foreach ($entry in ($rawPath -split ';')) {
            $pos++
            $rd = @{ Scope = $scope; Position = $pos }
            if ([string]::IsNullOrWhiteSpace($entry)) {
                Add-Finding -Category 'Path' -Name "$scope #$pos" -Target '<空>' -Detail '空条目（多余的 ;）' -RemoveKind 'PathEntry' -RemoveData $rd
                continue
            }
            $expanded = Expand-SafePath -Path $entry.Trim().Trim('"')
            if (-not $expanded) { continue }
            $norm = $expanded.TrimEnd('\', '/').ToLowerInvariant()
            if ($seen.ContainsKey($norm)) {
                Add-Finding -Category 'Path' -Name "$scope #$pos" -Target $entry.Trim() -Detail "与条目 #$($seen[$norm])" -RemoveKind 'PathEntry' -RemoveData $rd
            } else { $seen[$norm] = $pos }
            # [WinTrash-CN] 用 Test-PathSafe：「无法访问」≠「不存在」，不判死链，也避免
            # 无权限目录（systemprofile\...\WindowsApps 等）刷红色 Access denied 报错
            $chk = Test-PathSafe -Path $expanded
            if (-not $chk.Exists -and -not $chk.Denied) {
                Add-Finding -Category 'Path' -Name "$scope #$pos" -Target $entry.Trim() -Detail '目录不存在' -RemoveKind 'PathEntry' -RemoveData $rd
            }
        }
    }
}

function Invoke-ScanEnvVars {
    foreach ($loc in @(
        @{ Scope = 'Machine'; Hive = 'HKLM'; SubKey = 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' },
        @{ Scope = 'User';    Hive = 'HKCU'; SubKey = 'Environment' })) {
        $root = if ($loc.Hive -eq 'HKLM') { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }
        $key = $root.OpenSubKey($loc.SubKey)
        if ($null -eq $key) { continue }
        try {
            foreach ($name in $key.GetValueNames()) {
                if ($name -in 'Path', 'PATHEXT', 'PSModulePath', 'OS', 'TEMP', 'TMP') { continue }
                $value = [string]$key.GetValue($name)
                if ($value -notmatch '^[A-Za-z]:\\' -or $value.Contains(';')) { continue }
                $expanded = Expand-SafePath -Path $value
                if (-not $expanded) { continue }
                $chk = Test-PathSafe -Path $expanded
                if (-not $chk.Exists -and -not $chk.Denied) {
                    Add-Finding -Category 'EnvVars' -Name "$($loc.Scope): $name" -Target $value -Detail '环境变量指向不存在的路径' `
                        -RemoveKind 'RegValue' -RemoveData @{ PSPath = ("{0}:\{1}" -f $loc.Hive, $loc.SubKey); Value = $name }
                }
            }
        } finally { $key.Close() }
    }
}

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

function Invoke-ScanServices {
    foreach ($svc in (Get-CimInstance Win32_Service -ErrorAction SilentlyContinue)) {
        if ([string]::IsNullOrWhiteSpace($svc.PathName)) { continue }
        $exe = Resolve-CommandPath -CommandLine $svc.PathName
        if ($exe -and (Test-ExeMissing -ExePath $exe)) {
            Add-Finding -Category 'Services' -Name $svc.Name -Target $exe `
                -Detail ("服务文件已丢失（{0} / {1}）" -f $svc.StartMode, $svc.State) `
                -RemoveKind 'Service' -RemoveData @{ Name = $svc.Name } -Source ('服务键: HKLM\SYSTEM\CurrentControlSet\Services\' + $svc.Name)
        }
    }
}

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

function Invoke-ScanTasks {
    foreach ($task in (Get-ScheduledTask -ErrorAction SilentlyContinue)) {
        foreach ($taskAction in $task.Actions) {
            if (-not ($taskAction.PSObject.Properties.Name -contains 'Execute')) { continue }
            if ([string]::IsNullOrWhiteSpace($taskAction.Execute)) { continue }
            $exec = Expand-SafePath -Path $taskAction.Execute.Trim('"')
            if (-not $exec) { continue }
            if ($exec -notmatch '^[A-Za-z]:\\') { continue }
            if (Test-ExeMissing -ExePath $exec) {
                Add-Finding -Category 'Tasks' -Name ($task.TaskPath + $task.TaskName) -Target $exec `
                    -Detail ("状态: {0}" -f $task.State) `
                    -RemoveKind 'Task' -RemoveData @{ TaskPath = $task.TaskPath; TaskName = $task.TaskName }
            }
        }
    }
}

function Invoke-ScanUninstall {
    $uninstallPaths = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($app in (Get-ItemProperty $uninstallPaths -ErrorAction SilentlyContinue)) {
        if (-not $app.DisplayName -or -not $app.UninstallString) { continue }
        if ($app.UninstallString -match 'msiexec') { continue }
        $exe = Resolve-CommandPath -CommandLine $app.UninstallString
        if ($exe -and (Test-ExeMissing -ExePath $exe)) {
            $psPath = $app.PSPath -replace '^Microsoft\.PowerShell\.Core\\', ''
            Add-Finding -Category 'Uninstall' -Name $app.DisplayName -Target $exe `
                -Detail '卸载程序已丢失——“添加/删除程序”中的幽灵条目' `
                -RemoveKind 'RegKey' -RemoveData @{ PSPath = $psPath } -Source ('卸载表键: ' + $psPath)
        }
    }
}

function Invoke-ScanAppPaths {
    # Gộp các bản "song sinh" giữa view 64-bit và WOW6432Node (nhiều key App Paths
    # là bản chiếu của nhau - xóa bản này bản kia biến mất theo): mỗi cặp
    # (tên key + exe đích) chỉ ra MỘT finding, khi xóa sẽ quét cả các view
    $merged = [ordered]@{}
    foreach ($base in @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths')) {
        if (-not (Test-Path $base)) { continue }
        foreach ($sub in (Get-ChildItem -Path $base -ErrorAction SilentlyContinue)) {
            $default = ($sub | Get-ItemProperty -ErrorAction SilentlyContinue).'(default)'
            if ([string]::IsNullOrWhiteSpace($default)) { continue }
            $exe = Expand-SafePath -Path $default.Trim('"')
            if (-not $exe) { continue }
            if ($exe -match '^[A-Za-z]:\\' -and (Test-ExeMissing -ExePath $exe)) {
                $mergeKey = '{0}|{1}' -f $sub.PSChildName.ToLowerInvariant(), $exe.ToLowerInvariant()
                if (-not $merged.Contains($mergeKey)) {
                    $merged[$mergeKey] = @{
                        Name  = $sub.PSChildName
                        Target = $exe
                        Paths = [System.Collections.Generic.List[string]]::new()
                    }
                }
                $merged[$mergeKey].Paths.Add((Join-Path $base $sub.PSChildName))
            }
        }
    }
    foreach ($m in $merged.Values) {
        Add-Finding -Category 'AppPaths' -Name $m.Name -Target $m.Target `
            -Detail ("失效的 App Path（{0} 个注册表视图）" -f $m.Paths.Count) `
            -RemoveKind 'RegKeyMulti' -RemoveData @{ Paths = $m.Paths.ToArray() } -Source ('App Paths 键: ' + ($m.Paths -join '；'))
    }
}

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

function Invoke-ScanFirewall {
    try {
        $filters = Get-NetFirewallApplicationFilter -ErrorAction Stop |
            Where-Object { $_.Program -and $_.Program -ne 'Any' -and $_.Program -notmatch '^System$' }
        $checked = @{}
        $ruleMap = $null
        foreach ($f in $filters) {
            $exe = Expand-SafePath -Path $f.Program
            if (-not $exe) { continue }
            if ($exe -notmatch '^[A-Za-z]:\\') { continue }
            $exeKey = $exe.ToLowerInvariant()
            if ($checked.ContainsKey($exeKey)) {
                if (-not $checked[$exeKey]) { continue }
            } else {
                $checked[$exeKey] = Test-ExeMissing -ExePath $exe
                if (-not $checked[$exeKey]) { continue }
            }
            if ($null -eq $ruleMap) {
                $ruleMap = @{}
                foreach ($r in @(Get-NetFirewallRule -ErrorAction SilentlyContinue)) {
                    if ($r.InstanceID) { $ruleMap[[string]$r.InstanceID] = $r }
                }
            }
            $rule = $ruleMap[[string]$f.InstanceID]
            $ruleName = if ($rule) { $rule.DisplayName } else { $f.InstanceID }
            $ruleId = if ($rule) { $rule.Name } else { $f.InstanceID }
            Add-Finding -Category 'Firewall' -Name $ruleName -Target $exe -Detail '指向已丢失程序的防火墙规则' -Severity 'Info' `
                -RemoveKind 'Firewall' -RemoveData @{ RuleName = $ruleId }
        }
    } catch {
        Write-Warning "无法扫描防火墙：$($_.Exception.Message)"
    }
}

function Invoke-ScanDefender {
    try { $pref = Get-MpPreference -ErrorAction Stop } catch { return }
    foreach ($path in @($pref.ExclusionPath)) {
        if ([string]::IsNullOrWhiteSpace($path) -or $path -like 'N/A*') { continue }
        $expanded = Expand-SafePath -Path $path
        if (-not $expanded) { continue }
        $chk = Test-PathSafe -Path $expanded
        if (-not $chk.Exists -and -not $chk.Denied) {
            Add-Finding -Category 'Defender' -Name '失效的 ExclusionPath' -Target $path `
                -Detail '排除项指向不存在的路径——毫无意义的杀毒盲区' -Severity 'Medium' `
                -RemoveKind 'DefenderPath' -RemoveData @{ Value = $path }
        }
    }
    foreach ($proc in @($pref.ExclusionProcess)) {
        if ([string]::IsNullOrWhiteSpace($proc) -or $proc -like 'N/A*') { continue }
        $expanded = Expand-SafePath -Path $proc
        if (-not $expanded) { continue }
        if ($expanded -match '^[A-Za-z]:\\' -and (Test-ExeMissing -ExePath $expanded)) {
            Add-Finding -Category 'Defender' -Name '失效的 ExclusionProcess' -Target $proc `
                -Detail '进程排除项对应的 exe 已不存在' -Severity 'Medium' `
                -RemoveKind 'DefenderProcess' -RemoveData @{ Value = $proc }
        }
    }
    if (@($pref.ExclusionPath) -like 'N/A*') {
        Write-Warning 'Defender 对非管理员隐藏排除项——请以管理员身份运行以完整扫描。'
    }
}

function Invoke-ScanCerts {
    $toolCaPatterns = @('PortSwigger', 'Burp', 'Fiddler', 'Charles', 'mitmproxy', 'Proxyman',
                        'NetFilter', 'AdGuard', 'HTTP Toolkit', 'OWASP Zed', 'ZAP')
    $publicCAs = 'Microsoft|Windows|DigiCert|GlobalSign|VeriSign|Sectigo|COMODO|Comodo|Entrust|Go Daddy|GoDaddy|Starfield|thawte|Thawte|Baltimore|USERTRUST|USERTrust|UTN-|QuoVadis|ISRG|SSL Corporation|SSL\.com|Certum|Unizeto|Buypass|IdenTrust|Actalis|SECOM|StartCom|AddTrust|AAA Certificate|Hellenic|Amazon|Digital Signature Trust|SecureTrust|Symantec|GeoTrust|Telia|Trustwave|XRamp|DST Root'
    foreach ($storePath in 'Cert:\CurrentUser\Root', 'Cert:\LocalMachine\Root') {
        foreach ($cert in (Get-ChildItem -Path $storePath -ErrorAction SilentlyContinue)) {
            $subject = [string]$cert.Subject
            $matchedTool = $null
            foreach ($pat in $toolCaPatterns) {
                if ($subject -match [regex]::Escape($pat)) { $matchedTool = $pat; break }
            }
            if ($matchedTool) {
                Add-Finding -Category 'Certs' -Name ("工具 Root CA：{0}" -f $matchedTool) `
                    -Target ("{0}（{1} 过期）" -f $subject, $cert.NotAfter.ToString('yyyy-MM-dd')) `
                    -Detail ("Store: {0} | 指纹: {1}——若已卸载该工具，请用 certmgr.msc 手动删除（不自动删除）" -f $storePath, $cert.Thumbprint) -Severity 'Medium'
            }
            elseif ($storePath -eq 'Cert:\CurrentUser\Root' -and $cert.Subject -eq $cert.Issuer -and $subject -notmatch $publicCAs) {
                Add-Finding -Category 'Certs' -Name '异常自签名 Root CA（用户 store）' `
                    -Target ("{0}（{1} 过期）" -f $subject, $cert.NotAfter.ToString('yyyy-MM-dd')) `
                    -Detail ("指纹: {0}——请确认是否有意安装（dotnet/IIS 生成的开发证书属正常）" -f $cert.Thumbprint) -Severity 'Info'
            }
        }
    }
}

function Invoke-ScanIFEO {
    $base = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options')
    if ($null -eq $base) { return }
    try {
        foreach ($subName in $base.GetSubKeyNames()) {
            # [WinTrash-CN] 无权限子键（系统/安全软件的自保护项）会让 OpenSubKey 抛
            # "Requested registry access is not allowed"，非管理员全盘扫描时刷红色报错 -> 跳过
            $sub = $null
            try { $sub = $base.OpenSubKey($subName) } catch { continue }
            if ($null -eq $sub) { continue }
            try {
                $debugger = [string]$sub.GetValue('Debugger')
                if ([string]::IsNullOrWhiteSpace($debugger)) { continue }
                $exe = Resolve-CommandPath -CommandLine $debugger
                $psPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\$subName"
                if ($exe -and (Test-ExeMissing -ExePath $exe)) {
                    Add-Finding -Category 'IFEO' -Name $subName -Target $debugger `
                        -Detail 'Debugger 劫持指向已丢失的 exe——残留文件或旧恶意软件痕迹' `
                        -RemoveKind 'RegValue' -RemoveData @{ PSPath = $psPath; Value = 'Debugger' }
                } else {
                    Add-Finding -Category 'IFEO' -Name $subName -Target $debugger `
                        -Detail 'Debugger 仍在挂接——请确认是有意设置（如 vsjitdebugger）' -Severity 'Info'
                }
            } finally { $sub.Close() }
        }
    } finally { $base.Close() }
}

function Invoke-ScanNativeMsg {
    $bases = @(
        'HKCU:\SOFTWARE\Google\Chrome\NativeMessagingHosts',
        'HKLM:\SOFTWARE\Google\Chrome\NativeMessagingHosts',
        'HKLM:\SOFTWARE\WOW6432Node\Google\Chrome\NativeMessagingHosts',
        'HKCU:\SOFTWARE\Microsoft\Edge\NativeMessagingHosts',
        'HKLM:\SOFTWARE\Microsoft\Edge\NativeMessagingHosts',
        'HKCU:\SOFTWARE\Mozilla\NativeMessagingHosts',
        'HKLM:\SOFTWARE\Mozilla\NativeMessagingHosts'
    )
    foreach ($base in $bases) {
        if (-not (Test-Path $base)) { continue }
        foreach ($sub in (Get-ChildItem -Path $base -ErrorAction SilentlyContinue)) {
            $manifest = ($sub | Get-ItemProperty -ErrorAction SilentlyContinue).'(default)'
            if ([string]::IsNullOrWhiteSpace($manifest)) { continue }
            $manifest = Expand-SafePath -Path $manifest.Trim('"')
            if (-not $manifest) { continue }
            $keyPath = Join-Path $base $sub.PSChildName
            if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) {
                Add-Finding -Category 'NativeMsg' -Name $sub.PSChildName -Target $manifest `
                    -Detail "Manifest JSON 已丢失——注册于 $base" `
                    -RemoveKind 'RegKey' -RemoveData @{ PSPath = $keyPath }
                continue
            }
            try {
                $json = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json
                if ($json.path) {
                    $exePath = [string]$json.path
                    if ($exePath -notmatch '^[A-Za-z]:\\') { $exePath = Join-Path (Split-Path $manifest -Parent) $exePath }
                    if (Test-ExeMissing -ExePath $exePath) {
                        Add-Finding -Category 'NativeMsg' -Name $sub.PSChildName -Target $exePath `
                            -Detail "manifest 中的 exe 已丢失——注册于 $base" `
                            -RemoveKind 'RegKey' -RemoveData @{ PSPath = $keyPath }
                    }
                }
            } catch {}
        }
    }
}

function Invoke-ScanProtocols {
    $classesRoot = [Microsoft.Win32.Registry]::ClassesRoot
    foreach ($name in $classesRoot.GetSubKeyNames()) {
        if ($name.StartsWith('.')) { continue }
        # [WinTrash-CN] 无权限的协议注册项（安全软件/系统自保护）会让 OpenSubKey 抛异常 -> 跳过
        $key = $null
        try { $key = $classesRoot.OpenSubKey($name) } catch { continue }
        if ($null -eq $key) { continue }
        try {
            if ($null -eq $key.GetValue('URL Protocol', $null)) { continue }
            $cmdKey = $null
            try { $cmdKey = $key.OpenSubKey('shell\open\command') } catch { $cmdKey = $null }
            if ($null -eq $cmdKey) { continue }
            try {
                $command = [string]$cmdKey.GetValue('')
                if ([string]::IsNullOrWhiteSpace($command)) { continue }
                $exe = Resolve-CommandPath -CommandLine $command
                if ($exe -and $exe -match '^[A-Za-z]:\\' -and (Test-ExeMissing -ExePath $exe)) {
                    # HKCR là VIEW GỘP của HKCU+HKLM Classes - phải xóa ở hive thật,
                    # xóa qua HKCR sẽ vỡ giữa chừng ("subkey does not exist")
                    Add-Finding -Category 'Protocols' -Name "$name`://" -Target $exe `
                        -Detail '协议 handler 指向已丢失的 exe' `
                        -RemoveKind 'ProtocolKey' -RemoveData @{ Name = $name }
                }
            } finally { $cmdKey.Close() }
        } finally { $key.Close() }
    }
}

function Invoke-ScanVendorReg {
    $skipKeys = @(
        'Microsoft', 'Classes', 'Policies', 'WOW6432Node', 'Clients', 'RegisteredApplications',
        'ODBC', 'OpenSSH', 'Intel', 'AMD', 'NVIDIA Corporation', 'Wow6432Node', 'GNU',
        'Windows', 'WindowsNT', 'Netscape', 'Mozilla', 'MozillaPlugins', 'mozilla.org',
        'Google', 'Chromium', 'Python', 'JavaSoft', 'Khronos', 'OEM', 'Partner', 'Realtek',
        'Synaptics', 'Waves Audio', 'DTS', 'Dolby', 'ASUS', 'Dell', 'HP', 'Lenovo', 'MSI'
    )
    foreach ($rootInfo in @(
        @{ Label = 'HKCU'; Key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('SOFTWARE') },
        @{ Label = 'HKLM'; Key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE') })) {
        $root = $rootInfo.Key
        if ($null -eq $root) { continue }
        try {
            foreach ($name in $root.GetSubKeyNames()) {
                if ($skipKeys -contains $name) { continue }
                if (Test-NameMatchesInstalledApp -Name $name) { continue }
                # [WinTrash-CN] 无权限厂商键（安全软件自保护）抛异常 -> 跳过，避免红色报错
                $sub = $null
                try { $sub = $root.OpenSubKey($name) } catch { continue }
                if ($null -eq $sub) { continue }
                try { $subCount = $sub.SubKeyCount; $valCount = $sub.ValueCount } finally { $sub.Close() }
                $sev = if ($subCount -eq 0 -and $valCount -eq 0) { 'Info' } else { 'Medium' }
                Add-Finding -Category 'VendorReg' -Name $name -Target ("{0}\Software\{1}" -f $rootInfo.Label, $name) `
                    -Detail ("不匹配任何已安装应用（{0} 个子键，{1} 个值）" -f $subCount, $valCount) -Severity $sev `
                    -RemoveKind 'RegKey' -RemoveData @{ PSPath = ("{0}:\SOFTWARE\{1}" -f $rootInfo.Label, $name) }
            }
        } finally { $root.Close() }
    }
}

function Invoke-ScanDocker {
    # Tàn dư Docker Desktop/CLI. Còn cài -> chỉ báo kho dữ liệu lớn + lệnh dọn chính chủ
    # (Info, không cho xóa - giống DevTrash); đã gỡ -> thư mục dữ liệu và đăng ký WSL
    # distro docker-desktop* là tàn dư. Service com.docker.service mất binary đã có
    # module Services bắt, không lặp lại ở đây.
    # Hai tầng phát hiện: Desktop (exe/uninstall key) riêng, engine/CLI riêng.
    # Service docker/com.docker.service với binary CÒN SỐNG = Docker Engine đang chạy
    # (kể cả không có Desktop lẫn CLI trên PATH - ProgramData\Docker khi đó chứa image
    # đang dùng, tuyệt đối không được coi là tàn dư); binary mất thì module Services
    # đã bắt service, ở đây vẫn tính là "đã gỡ" để báo thư mục sót.
    $programFiles = Get-SafeFolderPath -Name 'ProgramFiles'
    $localAppData = Get-SafeFolderPath -Name 'LocalAppData'
    $appData = Get-SafeFolderPath -Name 'AppData'
    $programData = Get-SafeFolderPath -Name 'ProgramData'
    $userProfile = Get-SafeFolderPath -Name 'UserProfile'
    $desktopInstalled = (Test-Path -LiteralPath (Join-Path $programFiles 'Docker\Docker\Docker Desktop.exe')) -or
                        (Test-Path -LiteralPath (Join-Path $localAppData 'Programs\Docker\Docker\Docker Desktop.exe')) -or
                        (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Docker Desktop') -or
                        (Test-Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Docker Desktop')
    $svcAlive = $false
    foreach ($s in @(Get-CimInstance Win32_Service -Filter "Name='docker' OR Name='com.docker.service'" -ErrorAction SilentlyContinue)) {
        $exe = Resolve-CommandPath -CommandLine $s.PathName
        if ($exe -and -not (Test-ExeMissing -ExePath $exe)) { $svcAlive = $true }
    }
    $dockerInstalled = $desktopInstalled -or $svcAlive -or ($null -ne (Get-Command docker -ErrorAction SilentlyContinue))
    # Key Lxss docker-desktop* CHỈ do Docker Desktop tạo - Desktop đã gỡ thì chắc chắn
    # là tàn dư, kể cả khi máy còn docker CLI standalone / Docker Engine khác
    if (-not $desktopInstalled) {
        $lxss = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
        if (Test-Path $lxss) {
            foreach ($key in (Get-ChildItem -Path $lxss -ErrorAction SilentlyContinue)) {
                $name = [string](Get-ItemProperty -Path $key.PSPath -ErrorAction SilentlyContinue).DistributionName
                if ($name -notmatch '^docker-desktop') { continue }
                Add-Finding -Category 'Docker' -Name ("WSL distro: {0}" -f $name) -Target ($lxss + '\' + $key.PSChildName) `
                    -Detail ("已卸载 Docker Desktop 残留的 WSL distro 注册——删除该注册表项即从 wsl 注销（先备份 .reg）；若它是默认 distro，请用以下命令重设：wsl --set-default <名称>") `
                    -Severity 'High' -RemoveKind 'RegKey' -RemoveData @{ PSPath = ($lxss + '\' + $key.PSChildName) }
            }
        }
    }
    $dataDirs = @(
        (Join-Path $appData 'Docker'),
        (Join-Path $appData 'Docker Desktop'),
        (Join-Path $localAppData 'Docker'),
        (Join-Path $localAppData 'DockerDesktop'),
        (Join-Path $programData 'Docker'),
        (Join-Path $programData 'DockerDesktop'),
        (Join-Path $userProfile '.docker')
    )
    if ($dockerInstalled) {
        # Một dạng Docker vẫn hiện diện: chỉ nhắc kho >= 1 GB để dọn bằng lệnh chính chủ
        foreach ($dir in $dataDirs) {
            $size = Get-DirSizeMB -Path $dir
            if ($size -lt 1024) { continue }
            Add-Finding -Category 'Docker' -Name 'Docker 数据仓库（仍在安装）' -Target $dir -SizeMB $size `
                -Detail 'Docker 仍安装中——请勿手动删除；用官方命令清理镜像/缓存：docker system prune（加 -a 可同时清除未使用的镜像）' `
                -Severity 'Info'
        }
        return
    }
    foreach ($dir in $dataDirs) {
        $size = Get-DirSizeMB -Path $dir
        if ($size -lt 0) { continue }
        if ((Split-Path $dir -Leaf) -eq '.docker') {
            # Cấu hình + credential: đăng nhập registry (auths), cert/key TLS, context tới
            # engine từ xa - CLI chạy trong WSL/máy khác vẫn dùng được, không dám gọi "an toàn"
            Add-Finding -Category 'Docker' -Name '.docker（配置/凭据）' -Target $dir -SizeMB $size `
                -Detail '包含 registry 登录凭据、TLS 证书、远程 engine context——仅在确定不再以任何形式使用 Docker 时才删除' `
                -Severity 'Medium' -RemoveKind 'RecycleDir' -RemoveData @{ Path = $dir }
            continue
        }
        Add-Finding -Category 'Docker' -Name (Split-Path $dir -Leaf) -Target $dir -SizeMB $size `
            -Detail 'Docker 已卸载但数据目录仍残留——属垃圾文件，可安全删除' -Severity 'High' `
            -RemoveKind 'RecycleDir' -RemoveData @{ Path = $dir }
    }
    # Thư mục cài đặt sót trong Program Files (exe chính đã mất nhưng folder còn)
    $installDir = Join-Path $programFiles 'Docker'
    if (Test-Path -LiteralPath $installDir) {
        Add-Finding -Category 'Docker' -Name 'Docker (Program Files)' -Target $installDir `
            -SizeMB (Get-DirSizeMB -Path $installDir) `
            -Detail '卸载 Docker Desktop 后残留的安装目录' -Severity 'High' `
            -RemoveKind 'RecycleDir' -RemoveData @{ Path = $installDir }
    }
}

function Invoke-ScanWSL {
    # Tàn dư WSL: đăng ký distro trỏ thư mục đã mất, dữ liệu distro (ext4.vhdx - có thể
    # nhiều GB) không còn đăng ký, thư mục lxss legacy (WSL1 trước 1709). Distro đăng ký
    # hợp lệ KHÔNG bị đụng tới. Distro docker-desktop* nhường module Docker xử lý.
    $lxss = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
    $registered = [System.Collections.Generic.List[string]]::new()
    if (Test-Path $lxss) {
        foreach ($key in (Get-ChildItem -Path $lxss -ErrorAction SilentlyContinue)) {
            if ($key.PSChildName -notmatch '^\{[0-9A-Fa-f-]+\}$') { continue }   # distro luôn là subkey GUID
            $props = Get-ItemProperty -Path $key.PSPath -ErrorAction SilentlyContinue
            $name = [string]$props.DistributionName
            if ($name -match '^docker-desktop') { continue }
            $base = [string]$props.BasePath
            # Chuẩn hóa prefix đường dẫn dài: \\?\C:\... -> C:\..., \\?\UNC\srv\share -> \\srv\share
            if ($base -match '^\\\\\?\\UNC\\') { $base = '\\' + $base.Substring(8) }
            elseif ($base -match '^\\\\\?\\') { $base = $base.Substring(4) }
            if ([string]::IsNullOrWhiteSpace($base)) { continue }
            if (Test-Path -LiteralPath $base) {
                $registered.Add($base.TrimEnd('\').ToLowerInvariant())
            } else {
                # Cả Ổ ĐĨA không thấy (USB/ổ ngoài chưa cắm, BitLocker chưa mở khóa, share
                # mất mạng - hay gặp với distro wsl --import chuyển khỏi ổ C) thì distro có
                # thể vẫn sống -> KHÔNG kết luận mồ côi, chỉ báo Info không cho xóa
                $driveRoot = $null
                try { $driveRoot = [System.IO.Path]::GetPathRoot($base) } catch {}
                if ($driveRoot -and -not (Test-Path -LiteralPath $driveRoot)) {
                    Add-Finding -Category 'WSL' -Name ("distro 所在磁盘无法访问：{0}" -f $name) -Target $base `
                        -Detail '存放 distro 的磁盘当前不可见（未插入？BitLocker 未解锁？）——不做结论，不删除' `
                        -Severity 'Info'
                } else {
                    Add-Finding -Category 'WSL' -Name ("孤儿 distro：{0}" -f $name) -Target $base `
                        -Detail '在 Lxss 中已注册但数据目录丢失（磁盘仍可访问）——distro 已损坏，wsl 无法再启动它' `
                        -RemoveKind 'RegKey' -RemoveData @{ PSPath = ($lxss + '\' + $key.PSChildName) }
                }
            }
        }
        # Con trỏ distro mặc định trỏ GUID không còn đăng ký -> lệnh `wsl` trần sẽ lỗi
        # cho tới khi người dùng tự đặt lại (chỉ báo, không tự sửa)
        $defaultGuid = [string](Get-ItemProperty -Path $lxss -ErrorAction SilentlyContinue).DefaultDistribution
        if ($defaultGuid -and -not (Test-Path ($lxss + '\' + $defaultGuid))) {
            Add-Finding -Category 'WSL' -Name 'DefaultDistribution 指向不存在的 distro' -Target ($lxss + '\DefaultDistribution') `
                -Detail ("默认指针 = {0}，但已无此注册项——请用以下命令重设：wsl --set-default <distro 名称>" -f $defaultGuid) `
                -Severity 'Info'
        }
    }
    # Dữ liệu distro trên đĩa mà WSL không còn đăng ký (unregister/gỡ sót lại vhdx)
    $candidates = [System.Collections.Generic.List[object]]::new()
    $localAppData = Get-SafeFolderPath -Name 'LocalAppData'
    $wslRoot = Join-Path $localAppData 'wsl'
    if (Test-Path -LiteralPath $wslRoot) {
        foreach ($dir in (Get-ChildItem -LiteralPath $wslRoot -Directory -ErrorAction SilentlyContinue)) {
            if (-not (Test-Path -LiteralPath (Join-Path $dir.FullName 'ext4.vhdx'))) { continue }
            if ($registered -contains $dir.FullName.TrimEnd('\').ToLowerInvariant()) { continue }
            $candidates.Add(@{ Remove = $dir.FullName; Pkg = $null })
        }
    }
    $pkgRoot = Join-Path $localAppData 'Packages'
    if (Test-Path -LiteralPath $pkgRoot) {
        foreach ($pkg in (Get-ChildItem -LiteralPath $pkgRoot -Directory -ErrorAction SilentlyContinue)) {
            $state = Join-Path $pkg.FullName 'LocalState'
            if (-not (Test-Path -LiteralPath (Join-Path $state 'ext4.vhdx'))) { continue }
            if ($registered -contains $state.TrimEnd('\').ToLowerInvariant()) { continue }
            # Gói Store đã gỡ mà còn dữ liệu -> cả thư mục gói là tàn dư
            $candidates.Add(@{ Remove = $pkg.FullName; Pkg = $pkg.Name })
        }
    }
    if ($candidates.Count -gt 0) {
        # Gói Store còn cài thì KHÔNG coi là tàn dư (app còn đó, chạy lại sẽ dùng tiếp);
        # Get-AppxPackage lỗi (thiếu module Appx trên pwsh, chính sách chặn WinPSCompat...)
        # -> không xác định được -> bỏ qua nhóm gói cho an toàn NHƯNG báo Info để kết quả
        # quét giữa 2 engine không lệch nhau âm thầm
        $families = $null
        $pkgCandidates = @($candidates | Where-Object { $_.Pkg })
        if ($pkgCandidates.Count -gt 0) {
            try { $families = @((Get-AppxPackage -ErrorAction Stop).PackageFamilyName) } catch { $families = $null }
            if ($null -eq $families) {
                Add-Finding -Category 'WSL' -Name '无法确定 Store 应用包状态' `
                    -Target ("Packages 中有 {0} 个目录含 ext4.vhdx" -f $pkgCandidates.Count) `
                    -Detail 'Get-AppxPackage 出错——为安全起见跳过该组；请用 Windows PowerShell 5.1 重新扫描以完整检查' `
                    -Severity 'Info'
            }
        }
        foreach ($c in $candidates) {
            if ($c.Pkg) {
                if ($null -eq $families) { continue }
                if ($families -contains $c.Pkg) { continue }
            }
            Add-Finding -Category 'WSL' -Name '已无注册的 distro 数据' -Target $c.Remove `
                -SizeMB (Get-DirSizeMB -Path $c.Remove) `
                -Detail '存在 ext4.vhdx 但 WSL 未在此注册任何 distro（已注销/卸载残留）——删除前请仔细确认' `
                -Severity 'Medium' -RemoveKind 'RecycleDir' -RemoveData @{ Path = $c.Remove }
        }
    }
    # Thư mục WSL1 legacy (%LOCALAPPDATA%\lxss - kiến trúc cũ trước Windows 1709)
    $legacy = Join-Path $localAppData 'lxss'
    if ((Test-Path -LiteralPath $legacy) -and ($registered -notcontains $legacy.TrimEnd('\').ToLowerInvariant())) {
        Add-Finding -Category 'WSL' -Name 'WSL1 旧版目录（lxss）' -Target $legacy -SizeMB (Get-DirSizeMB -Path $legacy) `
            -Detail '旧版 WSL1 架构（早于 Windows 1709）——现行 WSL 不再使用；删除前请仔细确认' `
            -Severity 'Medium' -RemoveKind 'RecycleDir' -RemoveData @{ Path = $legacy }
    }
}

# ════════════════════════ BROWSER EXT（浏览器扩展残留：Chromium + Firefox） ════════════════════════
# 扫描 Chromium 系浏览器扩展残留：孤儿扩展目录（磁盘有、Preferences 无登记）、
# 幽灵登记（Preferences 有目录缺失）、旧版本堆积、扩展关联数据（IndexedDB / Local Extension Settings）。
# v1 只读 Preferences，永不改写（有 HMAC 校验，误写会重置浏览器设置）；删除一律走 RecycleDir。
# Firefox 段 [B1]：对照 extensions.json / prefs.js uuids 判孤儿与幽灵登记，同样只读。

function Get-BrowserExtRegisteredIds {
    param([string]$ProfileDir)
    $ids = @{}
    foreach ($name in 'Preferences', 'Secure Preferences') {
        $p = Join-Path $ProfileDir $name
        if (-not (Test-Path -LiteralPath $p)) { continue }
        try {
            $json = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            $settings = $null
            try { $settings = $json.extensions.settings } catch {}
            if ($null -eq $settings) { continue }
            foreach ($prop in $settings.PSObject.Properties) {
                $id = [string]$prop.Name
                if ($id -match '^[a-p]{32}$') { $ids[$id] = [string]$prop.Value.location }
            }
        } catch {}
    }
    return $ids
}

function Get-BrowserExtOrphanData {
    param([string]$ProfileDir, [string]$ExtId)
    $paths = [System.Collections.Generic.List[string]]::new()
    $les = Join-Path $ProfileDir ('Local Extension Settings\' + $ExtId)
    if (Test-Path -LiteralPath $les) { $paths.Add($les) }
    $idb = Join-Path $ProfileDir ('IndexedDB\chrome-extension_' + $ExtId + '_0.indexeddb.leveldb')
    if (Test-Path -LiteralPath $idb) { $paths.Add($idb) }
    return $paths.ToArray()
}

# ─────────────────────── B1: Firefox 扩展残留 ───────────────────────
# Firefox 与 Chromium 结构不同：登记库是 Profiles\<p>\extensions.json（addons 数组，
# location 字段如 'app-profile'）；扩展存储按 prefs.js 的 extensions.webextensions.uuids
# 映射到 storage\default\moz-extension+++<uuid>。同样只读，永不改写 prefs.js / extensions.json。

function ConvertFrom-FirefoxExtensionsJson {
    # 解析 extensions.json 文本 → @{ <addonId> = <location> }（解析失败返回空表）
    param([string]$JsonText)
    $map = @{}
    if ([string]::IsNullOrWhiteSpace($JsonText)) { return $map }
    try {
        $json = $JsonText | ConvertFrom-Json
        if ($null -ne $json.addons) {
            foreach ($a in @($json.addons)) {
                if ($null -eq $a -or -not $a.id) { continue }
                $map[[string]$a.id] = [string]$a.location
            }
        }
    } catch {}
    return $map
}

function Get-FirefoxWebExtUuidsFromPrefs {
    # 解析 prefs.js 文本 → @{ <addonId> = <uuid（小写、去花括号）> }（解析失败返回空表）
    param([string]$PrefsText)
    $map = @{}
    if ([string]::IsNullOrWhiteSpace($PrefsText)) { return $map }
    $m = [regex]::Match($PrefsText, 'user_pref\("extensions\.webextensions\.uuids",\s*"(.*?)"\);')
    if (-not $m.Success) { return $map }
    try {
        $obj = [regex]::Unescape($m.Groups[1].Value) | ConvertFrom-Json
        foreach ($p in $obj.PSObject.Properties) {
            $uuid = ([string]$p.Value).Trim('{', '}').ToLowerInvariant()
            if ($uuid) { $map[[string]$p.Name] = $uuid }
        }
    } catch {}
    return $map
}

function Invoke-ScanFirefoxExt {
    $appData = Get-SafeFolderPath -Name 'AppData'
    if (-not $appData) { return }
    $firefoxRoot = Join-Path $appData 'Mozilla\Firefox'
    if (-not (Test-Path -LiteralPath $firefoxRoot)) { return }
    $programFiles = Get-SafeFolderPath -Name 'ProgramFiles'
    $programFilesX86 = Get-SafeFolderPath -Name 'ProgramFilesX86'
    $localAppData = Get-SafeFolderPath -Name 'LocalAppData'
    $exeCandidates = @(
        (Join-Path $programFiles 'Mozilla Firefox\firefox.exe'),
        (Join-Path $programFilesX86 'Mozilla Firefox\firefox.exe'),
        (Join-Path $localAppData 'Mozilla Firefox\firefox.exe'))
    $exeAlive = $false
    foreach ($exePath in $exeCandidates) { if ($exePath -and (Test-Path -LiteralPath $exePath)) { $exeAlive = $true; break } }
    $running = @(Get-Process -Name 'firefox' -ErrorAction SilentlyContinue).Count -gt 0
    if (-not $exeAlive) {
        $dup = @($script:findings | Where-Object { $_.Target -eq $firefoxRoot }).Count -gt 0
        if (-not $dup) {
            Add-Finding -Category 'BrowserExt' -Name 'Firefox（浏览器已卸载）' -Target $firefoxRoot -Detail 'Firefox 本体已卸载但 %APPDATA%\Mozilla\Firefox 整个数据目录仍残留——含全部 Profile 与扩展数据，可整体删除' -Severity 'High' -SizeMB (Get-DirSizeMB -Path $firefoxRoot) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $firefoxRoot } -Source ('Firefox 主程序 exe 未找到: ' + (($exeCandidates | Where-Object { $_ }) -join ', '))
        }
        return
    }
    $profilesRoot = Join-Path $firefoxRoot 'Profiles'
    if (-not (Test-Path -LiteralPath $profilesRoot)) { return }
    foreach ($profile in (Get-ChildItem -LiteralPath $profilesRoot -Directory -ErrorAction SilentlyContinue)) {
        $extDir = Join-Path $profile.FullName 'extensions'
        $extJson = Join-Path $profile.FullName 'extensions.json'
        $prefsJs = Join-Path $profile.FullName 'prefs.js'
        $hasProfileData = (Test-Path -LiteralPath $extJson) -or (Test-Path -LiteralPath $prefsJs) -or (Test-Path -LiteralPath $extDir)
        if (-not $hasProfileData) { continue }
        $lock = Join-Path $profile.FullName 'parent.lock'
        if ((Test-Path -LiteralPath $lock) -and $running) {
            Add-Finding -Category 'BrowserExt' -Name ("Firefox {0}" -f $profile.Name) -Target $profile.FullName -Detail 'Profile 正在使用中（Firefox 进程存活）——本次跳过扩展检查，关闭 Firefox 后重新扫描' -Severity 'Info' -Source 'parent.lock 存在且 Firefox 进程存活'
            continue
        }
        $registered = @{}
        if (Test-Path -LiteralPath $extJson) {
            try { $registered = ConvertFrom-FirefoxExtensionsJson -JsonText (Get-Content -LiteralPath $extJson -Raw -Encoding UTF8) } catch { $registered = @{} }
        }
        # A) 孤儿 .xpi / 解包扩展目录：磁盘有、extensions.json 无登记
        if (Test-Path -LiteralPath $extDir) {
            $knownNames = @{}
            foreach ($id in $registered.Keys) { $knownNames[$id] = $true }
            foreach ($loc in $registered.Values) { $knownNames[[System.IO.Path]::GetFileName([string]$loc)] = $true }
            $entries = @(Get-ChildItem -LiteralPath $extDir -ErrorAction SilentlyContinue | Where-Object { ($_.PSIsContainer -and $_.Name -ne 'tmp') -or $_.Extension -eq '.xpi' })
            foreach ($entry in $entries) {
                if ($knownNames.ContainsKey($entry.Name)) { continue }
                Add-Finding -Category 'BrowserExt' -Name ("Firefox {0}: {1}" -f $profile.Name, $entry.Name) -Target $entry.FullName -Detail '扩展文件存在但 Firefox extensions.json 无登记（卸载残留 / 未知来源）——可在 about:addons 核实后删除' -Severity 'Medium' -SizeMB (Get-DirSizeMB -Path $entry.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $entry.FullName } -Source ('extensions.json 无此登记: ' + $entry.Name)
            }
            $tmpDir = Join-Path $extDir 'tmp'
            if (Test-Path -LiteralPath $tmpDir) {
                $tmpItems = @(Get-ChildItem -LiteralPath $tmpDir -Force -ErrorAction SilentlyContinue)
                if ($tmpItems.Count -gt 0) {
                    Add-Finding -Category 'BrowserExt' -Name ("Firefox {0}: extensions\tmp 残留" -f $profile.Name) -Target $tmpDir -Detail '扩展安装中断留下的临时文件——Firefox 会重建该目录，可删除' -Severity 'Medium' -SizeMB (Get-DirSizeMB -Path $tmpDir) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $tmpDir } -Source 'Firefox 扩展安装临时目录（extensions\tmp）非空'
                }
            }
        }
        # B) 幽灵登记：extensions.json 有 app-profile 登记、对应文件缺失（只报告，不改写）
        foreach ($id in $registered.Keys) {
            if ([string]$registered[$id] -ne 'app-profile') { continue }
            if (-not (Test-Path -LiteralPath (Join-Path $extDir ($id + '.xpi'))) -and -not (Test-Path -LiteralPath (Join-Path $extDir $id))) {
                Add-Finding -Category 'BrowserExt' -Name ("Firefox {0}: {1}" -f $profile.Name, $id) -Target ("{0}\extensions.json (addons)" -f $profile.FullName) -Detail 'extensions.json 有扩展登记但对应文件缺失（幽灵登记）——本工具只报告不改写 extensions.json' -Severity 'Medium' -Source ('extensions.json 有登记（app-profile）但文件缺失: ' + $id)
            }
        }
        # C) 孤儿扩展存储：storage 下 moz-extension+++<uuid>，uuids 映射无此 UUID
        $uuids = @{}
        if (Test-Path -LiteralPath $prefsJs) {
            try { $uuids = Get-FirefoxWebExtUuidsFromPrefs -PrefsText (Get-Content -LiteralPath $prefsJs -Raw -Encoding UTF8) } catch { $uuids = @{} }
        }
        if ($uuids.Count -gt 0) {
            foreach ($rootName in 'storage\default', 'storage\permanent') {
                $sd = Join-Path $profile.FullName $rootName
                if (-not (Test-Path -LiteralPath $sd)) { continue }
                foreach ($dir in (Get-ChildItem -LiteralPath $sd -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'moz-extension+++*' })) {
                    $uuid = $dir.Name.Substring('moz-extension+++'.Length).Trim('{', '}').ToLowerInvariant()
                    if (-not $uuid) { continue }
                    $hit = $false
                    foreach ($v in $uuids.Values) { if ($v -eq $uuid) { $hit = $true; break } }
                    if ($hit) { continue }
                    Add-Finding -Category 'BrowserExt' -Name ("Firefox {0}: {1}" -f $profile.Name, $dir.Name) -Target $dir.FullName -Detail '扩展存储目录（IndexedDB / 本地存储）对应的扩展已不在 uuids 登记中——卸载残留，可删除' -Severity 'Medium' -SizeMB (Get-DirSizeMB -Path $dir.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $dir.FullName } -Source 'prefs.js extensions.webextensions.uuids 无此 UUID'
                }
            }
        }
    }
}
function Invoke-ScanBrowserExt {
    $localAppData = Get-SafeFolderPath -Name 'LocalAppData'
    $appData = Get-SafeFolderPath -Name 'AppData'
    $programFiles = Get-SafeFolderPath -Name 'ProgramFiles'
    $programFilesX86 = Get-SafeFolderPath -Name 'ProgramFilesX86'
    $systemRoot = Get-SafeFolderPath -Name 'SystemRoot'
    $browsers = @(
        @{ Name = 'Chrome'; Proc = 'chrome'; UserData = (Join-Path $localAppData 'Google\Chrome\User Data');
           Exe = @((Join-Path $programFiles 'Google\Chrome\Application\chrome.exe'), (Join-Path $programFilesX86 'Google\Chrome\Application\chrome.exe')) }
        @{ Name = 'Edge'; Proc = 'msedge'; UserData = (Join-Path $localAppData 'Microsoft\Edge\User Data');
           Exe = @((Join-Path $programFiles 'Microsoft\Edge\Application\msedge.exe'), (Join-Path $programFilesX86 'Microsoft\Edge\Application\msedge.exe'), (Join-Path $systemRoot 'System32\msedge.exe')) }
        @{ Name = 'Brave'; Proc = 'brave'; UserData = (Join-Path $localAppData 'BraveSoftware\Brave-Browser\User Data');
           Exe = @((Join-Path $programFiles 'BraveSoftware\Brave-Browser\Application\brave.exe'), (Join-Path $programFilesX86 'BraveSoftware\Brave-Browser\Application\brave.exe'), (Join-Path $localAppData 'BraveSoftware\Brave-Browser\Application\brave.exe')) }
        @{ Name = 'Vivaldi'; Proc = 'vivaldi'; UserData = (Join-Path $localAppData 'Vivaldi\User Data');
           Exe = @((Join-Path $programFiles 'Vivaldi\Application\vivaldi.exe'), (Join-Path $localAppData 'Vivaldi\Application\vivaldi.exe')) }
        @{ Name = 'Opera'; Proc = 'opera'; UserData = (Join-Path $appData 'Opera Software\Opera Stable');
           Exe = @((Join-Path $programFiles 'Opera\opera.exe'), (Join-Path $localAppData 'Programs\Opera\opera.exe')) }
        # [S2] 国产 Chromium 浏览器（360 安全 / 360 极速 / QQ 浏览器 / 2345）：
        # Cn=$true 启用三条防误报规则（见下方 canJudgeOrphan / 已卸载不报）。
        @{ Name = '360安全浏览器'; Proc = '360se'; Cn = $true; UserData = (Join-Path $appData '360se6\User Data');
           Exe = @((Join-Path $programFiles '360\360se6\Application\360se.exe'), (Join-Path $programFilesX86 '360\360se6\Application\360se.exe'), (Join-Path $appData '360se6\Application\360se.exe')) }
        @{ Name = '360极速浏览器'; Proc = '360chrome'; Cn = $true; UserData = (Join-Path $localAppData '360Chrome\Chrome\User Data');
           Exe = @((Join-Path $programFiles '360\360Chrome\Chrome\Application\360chrome.exe'), (Join-Path $programFilesX86 '360\360Chrome\Chrome\Application\360chrome.exe'), (Join-Path $localAppData '360Chrome\Chrome\Application\360chrome.exe')) }
        @{ Name = 'QQ浏览器'; Proc = 'QQBrowser'; Cn = $true; UserData = (Join-Path $localAppData 'Tencent\QQBrowser\User Data');
           Exe = @((Join-Path $programFiles 'Tencent\QQBrowser\QQBrowser.exe'), (Join-Path $programFilesX86 'Tencent\QQBrowser\QQBrowser.exe')) }
        @{ Name = '2345浏览器'; Proc = '2345Explorer'; Cn = $true; UserData = (Join-Path $localAppData '2345Explorer\User Data');
           Exe = @((Join-Path $programFiles '2345Soft\2345Explorer\2345Explorer.exe'), (Join-Path $programFilesX86 '2345Soft\2345Explorer\2345Explorer.exe')) }
    )
    foreach ($b in $browsers) {
        $ud = $b.UserData
        if (-not $ud -or -not (Test-Path -LiteralPath $ud)) { continue }
        $exeAlive = $false
        foreach ($exePath in $b.Exe) { if ($exePath -and (Test-Path -LiteralPath $exePath)) { $exeAlive = $true; break } }
        $running = @(Get-Process -Name $b.Proc -ErrorAction SilentlyContinue).Count -gt 0
        if (-not $exeAlive) {
            # [S2] 国产浏览器安装路径多变：找不到 exe 不代表已卸载，绝不报"浏览器已卸载"；
            # 主程序已卸载的场景由 CnVendor 的文件夹规则覆盖
            if ($b.Cn) { continue }
            $dup = @($script:findings | Where-Object { $_.Target -eq $ud }).Count -gt 0
            if (-not $dup) {
                Add-Finding -Category 'BrowserExt' -Name ("{0}（浏览器已卸载）" -f $b.Name) -Target $ud -Detail '浏览器本体已卸载但用户数据目录仍残留——含全部 Profile 与扩展数据，可整体删除' -Severity 'High' -SizeMB (Get-DirSizeMB -Path $ud) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $ud } -Source '浏览器主程序 exe 不存在（Program Files / LocalAppData 判定）'
            }
            continue
        }
        $profiles = @(Get-ChildItem -LiteralPath $ud -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'Default' -or $_.Name -match '^Profile \d+$' -or $_.Name -eq 'System Profile' })
        foreach ($profile in $profiles) {
            $lock = @(@('lockfile', 'SingletonLock') | ForEach-Object { Join-Path $profile.FullName $_ } | Where-Object { Test-Path -LiteralPath $_ })
            if ($lock.Count -gt 0 -and $running) {
                Add-Finding -Category 'BrowserExt' -Name ("{0} {1}" -f $b.Name, $profile.Name) -Target $profile.FullName -Detail 'Profile 正在使用中（浏览器进程存活）——本次跳过扩展检查，关闭浏览器后重新扫描' -Severity 'Info' -Source 'lockfile/SingletonLock 存在且浏览器进程存活'
                continue
            }
            $extRoot = Join-Path $profile.FullName 'Extensions'
            $registered = Get-BrowserExtRegisteredIds -ProfileDir $profile.FullName
            $onDisk = @()
            if (Test-Path -LiteralPath $extRoot) {
                $onDisk = @(Get-ChildItem -LiteralPath $extRoot -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^[a-p]{32}$' })
            }
            # [S2] 国产浏览器可能使用别的登记文件：Preferences 解析不出任何登记（Count=0）
            # 时不能判孤儿目录（否则所有扩展都会被误报成孤儿）；旧版本堆积不依赖登记表，照常判定
            $canJudgeOrphan = (-not $b.Cn) -or ($registered.Count -gt 0)
            foreach ($extDir in $onDisk) {
                $id = $extDir.Name
                $shortId = $id.Substring(0, 8)
                $versions = @(Get-ChildItem -LiteralPath $extDir.FullName -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
                if (-not $registered.ContainsKey($id)) {
                    if ($canJudgeOrphan) {
                        Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}…" -f $b.Name, $profile.Name, $shortId) -Target $extDir.FullName -Detail '扩展目录存在但浏览器 Preferences 无登记（卸载残留 / 策略移除 / 切换 Profile）——可安全删除' -Severity 'High' -SizeMB (Get-DirSizeMB -Path $extDir.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $extDir.FullName } -Source 'Preferences / Secure Preferences extensions.settings 无此 ID'
                        foreach ($dp in (Get-BrowserExtOrphanData -ProfileDir $profile.FullName -ExtId $id)) {
                            Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}… 扩展数据" -f $b.Name, $profile.Name, $shortId) -Target $dp -Detail '孤儿扩展的关联存储（IndexedDB / 扩展本地设置）——随扩展目录一并清理' -Severity 'Medium' -SizeMB (Get-DirSizeMB -Path $dp) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $dp } -Source '随孤儿扩展目录判定（Preferences 无登记）'
                        }
                    }
                    if ($versions.Count -gt 1) {
                        $newest = $versions[0].Name
                        foreach ($v in ($versions | Select-Object -Skip 1)) {
                            Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}… v{3}" -f $b.Name, $profile.Name, $shortId, $v.Name) -Target $v.FullName -Detail ("旧版本扩展目录（浏览器只加载最新版本 {0}）——可安全删除" -f $newest) -Severity 'Info' -SizeMB (Get-DirSizeMB -Path $v.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $v.FullName } -Source ("目录内并存多版本，最新版 {0}，此为旧版" -f $newest)
                        }
                    }
                } elseif ($versions.Count -gt 1) {
                    $newest = $versions[0].Name
                    foreach ($v in ($versions | Select-Object -Skip 1)) {
                        Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}… v{3}" -f $b.Name, $profile.Name, $shortId, $v.Name) -Target $v.FullName -Detail ("旧版本扩展目录（浏览器只加载最新版本 {0}）——可安全删除" -f $newest) -Severity 'Info' -SizeMB (Get-DirSizeMB -Path $v.FullName) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $v.FullName } -Source ("Preferences 登记最新版 {0}，此为旧版" -f $newest)
                    }
                }
            }
            if ($registered.Count -gt 0) {
                foreach ($id in $registered.Keys) {
                    # 只对用户自商店安装的扩展（location=1）判幽灵：组件/策略/外部扩展本就没有 Extensions 目录
                    if ([string]$registered[$id] -ne '1') { continue }
                    if (-not (Test-Path -LiteralPath (Join-Path $extRoot $id))) {
                        Add-Finding -Category 'BrowserExt' -Name ("{0} {1}: {2}…" -f $b.Name, $profile.Name, $id.Substring(0, 8)) -Target ("{0}\Preferences (extensions.settings)" -f $profile.FullName) -Detail 'Preferences 有扩展登记但扩展目录缺失（幽灵登记）——本工具只报告不改写 Preferences（HMAC 校验，误写会重置浏览器设置）' -Severity 'Medium' -Source 'Preferences 已登记（location=1）但 Extensions 目录缺失'
                    }
                }
            }
        }
    }
}
# ════════════════════════ CN VENDOR（中国软件残留规则包） ════════════════════════
# 数据驱动：内置规则 JSON 见下方 $script:CnVendorRulesJson；可选外部覆盖文件 wintrash.cn-rules.json（脚本同目录）。
# 判定：先查应用是否仍安装（卸载表 DisplayName 正则 + exe/目录存在性），appAbsent 才上报；
# 上报即候选，仍走人工勾选 + 备份删除管线。新增厂商只需改数据，不改代码。

$script:CnVendorRulesJson = @'
{
  "schema": 1,
  "vendors": [
    {"vendor":"WeChat","display":"微信","presence":{"namePatterns":["微信","WeChat","Weixin"],"folders":["%ProgramFiles%\\Tencent\\WeChat","%ProgramFiles(x86)%\\Tencent\\WeChat"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\WeChat","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\WeChat","severity":"High"},{"type":"folder","path":"%APPDATA%\\Tencent\\WeChatAppEx","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\WeChat","severity":"High"}]},
    {"vendor":"QQ","display":"QQ / TIM","presence":{"namePatterns":["QQ(?!浏览器)","TIM","QQNT"],"folders":["%ProgramFiles%\\Tencent\\QQNT","%ProgramFiles(x86)%\\Tencent\\QQNT"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQ","severity":"High"},{"type":"folder","path":"%APPDATA%\\Tencent\\QQNT","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQ","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\QQ","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\QQNT","severity":"High"}]},
    {"vendor":"WeCom","display":"企业微信","presence":{"namePatterns":["企业微信","WXWork","WeCom"],"folders":["%ProgramFiles%\\WXWork","%ProgramFiles(x86)%\\WXWork"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\WXWork","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\WXWork","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\WXWork","severity":"High"}]},
    {"vendor":"TencentMeeting","display":"腾讯会议","presence":{"namePatterns":["腾讯会议","Tencent Meeting","wemeet","WeMeet"],"folders":["%ProgramFiles%\\Tencent\\WeMeet","%ProgramFiles(x86)%\\Tencent\\WeMeet"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\WeMeet","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\WeMeet","severity":"High"}]},
    {"vendor":"QQMusic","display":"QQ 音乐","presence":{"namePatterns":["QQ音乐","QQMusic"],"folders":["%ProgramFiles%\\Tencent\\QQMusic","%ProgramFiles(x86)%\\Tencent\\QQMusic"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQMusic","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQMusic","severity":"High"}]},
    {"vendor":"QQBrowser","display":"QQ 浏览器","presence":{"namePatterns":["QQ浏览器","QQBrowser"],"folders":["%ProgramFiles%\\Tencent\\QQBrowser","%ProgramFiles(x86)%\\Tencent\\QQBrowser"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQBrowser","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQBrowser","severity":"High"}]},
    {"vendor":"TencentVideo","display":"腾讯视频","presence":{"namePatterns":["腾讯视频","QQLive"],"folders":["%ProgramFiles%\\Tencent\\QQLive","%ProgramFiles(x86)%\\Tencent\\QQLive"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQLive","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQLive","severity":"High"}]},
    {"vendor":"QQInput","display":"QQ 拼音输入法","presence":{"namePatterns":["QQ拼音","QQPinyin"],"folders":["%ProgramFiles%\\Tencent\\QQPinyin","%ProgramFiles(x86)%\\Tencent\\QQPinyin"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQPinyin","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQPinyin","severity":"Medium"}]},
    {"vendor":"QQPCMgr","display":"腾讯电脑管家","presence":{"namePatterns":["电脑管家","QQPCMgr"],"folders":["%ProgramFiles%\\Tencent\\QQPCMgr","%ProgramFiles(x86)%\\Tencent\\QQPCMgr"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQPCMgr","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\Tencent\\QQPCMgr","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\QQPCMgr","severity":"Medium"}]},
    {"vendor":"DingTalk","display":"钉钉","presence":{"namePatterns":["钉钉","DingTalk"],"folders":["%ProgramFiles%\\DingDing","%ProgramFiles(x86)%\\DingDing"]},"rules":[{"type":"folder","path":"%APPDATA%\\DingTalk","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\DingTalk","severity":"High"},{"type":"folder","path":"%ProgramData%\\DingTalk","severity":"Medium"}]},
    {"vendor":"Feishu","display":"飞书 / Lark","presence":{"namePatterns":["飞书","Feishu","Lark"],"folders":["%ProgramFiles%\\Lark","%ProgramFiles(x86)%\\Lark"]},"rules":[{"type":"folder","path":"%APPDATA%\\Feishu","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Feishu","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Lark","severity":"High"}]},
    {"vendor":"WPS","display":"WPS / 金山","presence":{"namePatterns":["WPS","Kingsoft","金山"],"folders":["%ProgramFiles%\\Kingsoft","%ProgramFiles(x86)%\\Kingsoft"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Kingsoft","severity":"High","note":"含 WPS 配置与云文档缓存"},{"type":"folder","path":"%APPDATA%\\Kingsoft","severity":"High"},{"type":"folder","path":"%ProgramData%\\Kingsoft","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Kingsoft","severity":"High"},{"type":"registryKey","hive":"HKLM","path":"Software\\Kingsoft","severity":"Medium"}]},
    {"vendor":"Thunder","display":"迅雷","presence":{"namePatterns":["迅雷","Thunder","XLDownload"],"folders":["%ProgramFiles%\\Thunder Network","%ProgramFiles(x86)%\\Thunder Network"]},"rules":[{"type":"folder","path":"%APPDATA%\\Thunder Network","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Thunder Network","severity":"High"},{"type":"folder","path":"%ProgramData%\\Thunder Network","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Thunder Network","severity":"High"}]},
    {"vendor":"BaiduNetdisk","display":"百度网盘","presence":{"namePatterns":["百度网盘","BaiduNetdisk"],"folders":["%ProgramFiles%\\Baidu\\BaiduNetdisk","%ProgramFiles(x86)%\\Baidu\\BaiduNetdisk"]},"rules":[{"type":"folder","path":"%APPDATA%\\baidu\\BaiduNetdisk","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\baidu\\BaiduNetdisk","severity":"High"}]},
    {"vendor":"AliyunDrive","display":"阿里云盘","presence":{"namePatterns":["阿里云盘","aDrive"],"folders":["%ProgramFiles%\\aDrive","%ProgramFiles(x86)%\\aDrive"]},"rules":[{"type":"folder","path":"%APPDATA%\\aDrive","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\aDrive","severity":"High"}]},
    {"vendor":"123pan","display":"123 云盘","presence":{"namePatterns":["123云盘","123pan"],"folders":["%ProgramFiles%\\123pan","%ProgramFiles(x86)%\\123pan"]},"rules":[{"type":"folder","path":"%APPDATA%\\123pan","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\123pan","severity":"High"}]},
    {"vendor":"Weiyun","display":"腾讯微云","presence":{"namePatterns":["微云","Weiyun"],"folders":["%ProgramFiles%\\Tencent\\Weiyun","%ProgramFiles(x86)%\\Tencent\\Weiyun"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\Weiyun","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\Weiyun","severity":"Medium"}]},
    {"vendor":"Nutstore","display":"坚果云","presence":{"namePatterns":["坚果云","Nutstore"],"folders":["%ProgramFiles%\\Nutstore","%ProgramFiles(x86)%\\Nutstore"]},"rules":[{"type":"folder","path":"%APPDATA%\\Nutstore","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Nutstore","severity":"High"}]},
    {"vendor":"ToDesk","display":"ToDesk","presence":{"namePatterns":["ToDesk"],"folders":["%ProgramFiles%\\ToDesk","%ProgramFiles(x86)%\\ToDesk"]},"rules":[{"type":"folder","path":"%APPDATA%\\ToDesk","severity":"High"},{"type":"service","name":"ToDesk_Service","severity":"High"}]},
    {"vendor":"Sunlogin","display":"向日葵","presence":{"namePatterns":["向日葵","Sunlogin","Oray"],"folders":["%ProgramFiles%\\Oray\\SunLogin","%ProgramFiles(x86)%\\Oray\\SunLogin"]},"rules":[{"type":"folder","path":"%ProgramData%\\Oray","severity":"Medium"},{"type":"service","name":"SunloginService","severity":"High"}]},
    {"vendor":"Doubao","display":"豆包","presence":{"namePatterns":["豆包","Doubao"],"folders":["%ProgramFiles%\\Doubao","%ProgramFiles(x86)%\\Doubao"]},"rules":[{"type":"folder","path":"%APPDATA%\\Doubao","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\Doubao","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\Doubao","severity":"Medium"},{"type":"protocol","name":"doubao","severity":"Medium"}]},
    {"vendor":"LDPlayer","display":"雷电模拟器","presence":{"namePatterns":["雷电","LDPlayer","leidian"],"folders":["%ProgramFiles%\\LDPlayer","%ProgramFiles(x86)%\\LDPlayer"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\leidian","severity":"High"},{"type":"folder","path":"%APPDATA%\\leidian","severity":"High"},{"type":"registryKey","hive":"HKCU","path":"Software\\leidian","severity":"High"}]},
    {"vendor":"MuMu","display":"MuMu 模拟器","presence":{"namePatterns":["MuMu","Nemu"],"folders":["%ProgramFiles%\\Netease\\MuMuPlayer-12.0","%ProgramFiles%\\Netease\\MuMuPlayer"]},"rules":[{"type":"registryKey","hive":"HKCU","path":"Software\\Nemu","severity":"High"},{"type":"folder","path":"%ProgramData%\\Netease\\MuMuPlayer-12.0","severity":"Medium"}]},
    {"vendor":"Microvirt","display":"逍遥模拟器","presence":{"namePatterns":["逍遥","Microvirt","MEmu"],"folders":["%ProgramFiles%\\Microvirt","%ProgramFiles(x86)%\\Microvirt"]},"rules":[{"type":"folder","path":"%ProgramData%\\Microvirt","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Microvirt","severity":"Medium"}]},
    {"vendor":"Nox","display":"夜神模拟器","presence":{"namePatterns":["夜神","Nox"],"folders":["%ProgramFiles%\\Nox","%ProgramFiles(x86)%\\Nox"]},"rules":[{"type":"folder","path":"%ProgramData%\\Nox","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Nox","severity":"Medium"}]},
    {"vendor":"360","display":"360 全家桶","presence":{"namePatterns":["360安全","360杀毒","360压缩","360浏览器","360软件管家","360驱动"],"folders":["%ProgramFiles%\\360","%ProgramFiles(x86)%\\360"]},"rules":[{"type":"registryKey","hive":"HKCU","path":"Software\\360Safe","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\360zip","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\360safe","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\360safe","severity":"Medium"}]},
    {"vendor":"Huorong","display":"火绒安全","presence":{"namePatterns":["火绒","Huorong"],"folders":["%ProgramFiles%\\Huorong","%ProgramFiles(x86)%\\Huorong"]},"rules":[{"type":"folder","path":"%ProgramData%\\Huorong","severity":"Medium"},{"type":"registryKey","hive":"HKLM","path":"Software\\Huorong","severity":"Medium"}]},
    {"vendor":"KingsoftAntivirus","display":"金山毒霸","presence":{"namePatterns":["金山毒霸","duba","Kingsoft Antivirus"],"folders":["%ProgramFiles%\\Kingsoft\\Antivirus","%ProgramFiles(x86)%\\Kingsoft\\Antivirus"]},"rules":[{"type":"folder","path":"%ProgramData%\\Kingsoft\\antivirus","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\kingsoft\\antivirus","severity":"Medium"}]},
    {"vendor":"SogouInput","display":"搜狗输入法","presence":{"namePatterns":["搜狗输入法","Sogou"],"folders":["%ProgramFiles%\\SogouInput","%ProgramFiles(x86)%\\SogouInput"]},"rules":[{"type":"folder","path":"%APPDATA%\\SogouInput","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\SogouInput","severity":"High"},{"type":"folder","path":"%ProgramData%\\SogouInput","severity":"Medium"}]},
    {"vendor":"SogouExplorer","display":"搜狗浏览器","presence":{"namePatterns":["搜狗浏览器","SogouExplorer"],"folders":["%ProgramFiles%\\SogouExplorer","%ProgramFiles(x86)%\\SogouExplorer"]},"rules":[{"type":"folder","path":"%APPDATA%\\SogouExplorer","severity":"High"},{"type":"folder","path":"%LOCALAPPDATA%\\SogouExplorer","severity":"High"}]},
    {"vendor":"BaiduIME","display":"百度输入法","presence":{"namePatterns":["百度输入法","BaiduInput"],"folders":["%ProgramFiles%\\Baidu\\BaiduInput","%ProgramFiles(x86)%\\Baidu\\BaiduInput"]},"rules":[{"type":"folder","path":"%APPDATA%\\Baidu\\BaiduInput","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Baidu\\BaiduInput","severity":"Medium"}]},
    {"vendor":"YoudaoDict","display":"有道词典","presence":{"namePatterns":["有道词典","Youdao"],"folders":["%ProgramFiles%\\Youdao\\Dict","%ProgramFiles(x86)%\\Youdao\\Dict"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Youdao\\Dict","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\Youdao","severity":"Medium"}]},
    {"vendor":"YoudaoNote","display":"有道云笔记","presence":{"namePatterns":["有道云笔记","YNote"],"folders":["%ProgramFiles%\\Youdao\\YNote","%ProgramFiles(x86)%\\Youdao\\YNote"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\YNote","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\YNote","severity":"Medium"}]},
    {"vendor":"EvernoteCN","display":"印象笔记","presence":{"namePatterns":["印象笔记","Evernote","Yinxiang"],"folders":["%ProgramFiles%\\Evernote","%ProgramFiles(x86)%\\Evernote"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Yinxiang","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\Evernote","severity":"Medium"}]},
    {"vendor":"Yuque","display":"语雀","presence":{"namePatterns":["语雀","Yuque"],"folders":["%ProgramFiles%\\Yuque","%ProgramFiles(x86)%\\Yuque"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Yuque","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\Yuque","severity":"Medium"}]},
    {"vendor":"2345","display":"2345 全家桶","presence":{"namePatterns":["2345"],"folders":["%ProgramFiles%\\2345Soft","%ProgramFiles(x86)%\\2345Soft"]},"rules":[{"type":"folder","path":"%APPDATA%\\2345Explorer","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\2345Explorer","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\2345Soft","severity":"Medium"}]},
    {"vendor":"DriverGenius","display":"驱动精灵","presence":{"namePatterns":["驱动精灵","DriverGenius"],"folders":["%ProgramFiles%\\DriverGenius","%ProgramFiles(x86)%\\DriverGenius"]},"rules":[{"type":"folder","path":"%APPDATA%\\DriverGenius","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\DriverGenius","severity":"Medium"}]},
    {"vendor":"Maxthon","display":"傲游浏览器","presence":{"namePatterns":["傲游","Maxthon"],"folders":["%ProgramFiles%\\Maxthon","%ProgramFiles(x86)%\\Maxthon"]},"rules":[{"type":"folder","path":"%APPDATA%\\Maxthon3","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Maxthon3","severity":"Medium"}]},
    {"vendor":"Quark","display":"夸克","presence":{"namePatterns":["夸克","Quark"],"folders":["%ProgramFiles%\\Quark","%ProgramFiles(x86)%\\Quark"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Quark","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\Quark","severity":"Medium"}]},
    {"vendor":"UCBrowser","display":"UC 浏览器","presence":{"namePatterns":["UC浏览器","UCBrowser"],"folders":["%ProgramFiles%\\UCBrowser","%ProgramFiles(x86)%\\UCBrowser"]},"rules":[{"type":"folder","path":"%APPDATA%\\UCBrowser","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\UCBrowser","severity":"Medium"}]},
    {"vendor":"Bilibili","display":"哔哩哔哩","presence":{"namePatterns":["哔哩哔哩","bilibili"],"folders":["%ProgramFiles%\\bilibili","%ProgramFiles(x86)%\\bilibili"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\bilibili","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\bilibili","severity":"Medium"}]},
    {"vendor":"JianyingPro","display":"剪映","presence":{"namePatterns":["剪映","Jianying"],"folders":["%ProgramFiles%\\JianyingPro","%ProgramFiles(x86)%\\JianyingPro"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\JianyingPro","severity":"Medium"},{"type":"folder","path":"%APPDATA%\\JianyingPro","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\JianyingPro\\User Data","severity":"High","note":"含草稿工程"}]},
    {"vendor":"NetEaseCloudMusic","display":"网易云音乐","presence":{"namePatterns":["网易云音乐","CloudMusic"],"folders":["%ProgramFiles%\\Netease\\CloudMusic","%ProgramFiles(x86)%\\Netease\\CloudMusic"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\Netease\\CloudMusic","severity":"High"},{"type":"folder","path":"%APPDATA%\\Netease\\CloudMusic","severity":"High"},{"type":"folder","path":"%ProgramData%\\Netease\\CloudMusic","severity":"Medium"}]},
    {"vendor":"Douyu","display":"斗鱼","presence":{"namePatterns":["斗鱼","Douyu"],"folders":["%ProgramFiles%\\Douyu","%ProgramFiles(x86)%\\Douyu"]},"rules":[{"type":"folder","path":"%APPDATA%\\douyu","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\douyu","severity":"Medium"}]},
    {"vendor":"AliWangwang","display":"阿里旺旺","presence":{"namePatterns":["阿里旺旺","AliWangWang","千牛"],"folders":["%ProgramFiles%\\AliWangWang","%ProgramFiles(x86)%\\AliWangWang"]},"rules":[{"type":"folder","path":"%APPDATA%\\AliWangWang","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\AliWangWang","severity":"Medium"}]},
    {"vendor":"Douyin","display":"抖音","presence":{"namePatterns":["抖音","Douyin"],"folders":["%ProgramFiles%\\Douyin","%ProgramFiles(x86)%\\Douyin"]},"rules":[{"type":"folder","path":"%APPDATA%\\Douyin","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Douyin","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Douyin","severity":"Medium"}]},
    {"vendor":"Kuaishou","display":"快手","presence":{"namePatterns":["快手","Kuaishou"],"folders":["%ProgramFiles%\\Kuaishou","%ProgramFiles(x86)%\\Kuaishou"]},"rules":[{"type":"folder","path":"%APPDATA%\\Kuaishou","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Kuaishou","severity":"Medium"}]},
    {"vendor":"Xiaohongshu","display":"小红书","presence":{"namePatterns":["小红书","Xiaohongshu","RedNote"],"folders":["%ProgramFiles%\\Xiaohongshu","%LOCALAPPDATA%\\Xiaohongshu"]},"rules":[{"type":"folder","path":"%APPDATA%\\xhslive","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\xhslive","severity":"Medium"}]},
    {"vendor":"Iqiyi","display":"爱奇艺","presence":{"namePatterns":["爱奇艺","iQIYI","Qiyi"],"folders":["%ProgramFiles%\\IQIYI","%ProgramFiles(x86)%\\IQIYI"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\IQIYI","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\IQIYI","severity":"Medium"}]},
    {"vendor":"Youku","display":"优酷","presence":{"namePatterns":["优酷","Youku"],"folders":["%ProgramFiles%\\Youku","%ProgramFiles(x86)%\\Youku"]},"rules":[{"type":"folder","path":"%APPDATA%\\Youku","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Youku","severity":"Medium"}]},
    {"vendor":"MangoTV","display":"芒果 TV","presence":{"namePatterns":["芒果TV","MangoTV"],"folders":["%ProgramFiles%\\MangoTV","%ProgramFiles(x86)%\\MangoTV"]},"rules":[{"type":"folder","path":"%APPDATA%\\MangoTV","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\MangoTV","severity":"Medium"}]},
    {"vendor":"Kugou","display":"酷狗音乐","presence":{"namePatterns":["酷狗","Kugou"],"folders":["%ProgramFiles%\\KuGou","%ProgramFiles(x86)%\\KuGou"]},"rules":[{"type":"folder","path":"%APPDATA%\\KuGou8","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\KuGou8","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\KuGou8","severity":"Medium"}]},
    {"vendor":"Kuwo","display":"酷我音乐","presence":{"namePatterns":["酷我","Kuwo"],"folders":["%ProgramFiles%\\Kuwo","%ProgramFiles(x86)%\\Kuwo"]},"rules":[{"type":"folder","path":"%APPDATA%\\kuwo","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\kuwo","severity":"Medium"}]},
    {"vendor":"MiguMusic","display":"咪咕音乐","presence":{"namePatterns":["咪咕音乐","MiguMusic"],"folders":["%ProgramFiles%\\MiguMusic","%ProgramFiles(x86)%\\MiguMusic"]},"rules":[{"type":"folder","path":"%APPDATA%\\MiguMusic","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\MiguMusic","severity":"Medium"}]},
    {"vendor":"IflytekInput","display":"讯飞输入法","presence":{"namePatterns":["讯飞输入法","iFlytek Input"],"folders":["%ProgramFiles%\\iFlytek\\iFlytekInput","%ProgramFiles(x86)%\\iFlytek\\iFlytekInput"]},"rules":[{"type":"folder","path":"%APPDATA%\\iFlytek","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\iFlytek","severity":"Medium"}]},
    {"vendor":"WeChatInput","display":"微信输入法","presence":{"namePatterns":["微信输入法","WeChat Input"],"folders":["%ProgramFiles%\\Tencent\\WeChatInput","%ProgramFiles(x86)%\\Tencent\\WeChatInput"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\WeChatInput","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\WeChatInput","severity":"Medium"}]},
    {"vendor":"LuDaShi","display":"鲁大师","presence":{"namePatterns":["鲁大师","Ludashi"],"folders":["%ProgramFiles%\\Ludashi","%ProgramFiles(x86)%\\Ludashi"]},"rules":[{"type":"folder","path":"%APPDATA%\\Ludashi","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\Ludashi","severity":"Medium"}]},
    {"vendor":"DriverLife","display":"驱动人生","presence":{"namePatterns":["驱动人生","DriverLife"],"folders":["%ProgramFiles%\\DriverLife","%ProgramFiles(x86)%\\DriverLife"]},"rules":[{"type":"folder","path":"%APPDATA%\\DriverLife","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\DriverLife","severity":"Medium"}]},
    {"vendor":"LenovoPCMgr","display":"联想电脑管家","presence":{"namePatterns":["联想电脑管家","Lenovo PC Manager"],"folders":["%ProgramFiles%\\Lenovo\\PCManager","%ProgramFiles(x86)%\\Lenovo\\PCManager"]},"rules":[{"type":"folder","path":"%APPDATA%\\Lenovo\\PCManager","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\Lenovo\\PCManager","severity":"Medium"}]},
    {"vendor":"HuaweiPCMgr","display":"华为电脑管家","presence":{"namePatterns":["华为电脑管家","Huawei PCManager"],"folders":["%ProgramFiles%\\Huawei\\PCManager","%ProgramFiles(x86)%\\Huawei\\PCManager"]},"rules":[{"type":"folder","path":"%APPDATA%\\Huawei\\PCManager","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\Huawei\\PCManager","severity":"Medium"}]},
    {"vendor":"WeGame","display":"WeGame","presence":{"namePatterns":["WeGame","腾讯游戏平台"],"folders":["%ProgramFiles%\\Tencent\\WeGame","%ProgramFiles(x86)%\\Tencent\\WeGame"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\WeGame","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\WeGame","severity":"Medium"}]},
    {"vendor":"UUAccelerator","display":"网易 UU 加速器","presence":{"namePatterns":["UU加速器","UU Accelerator"],"folders":["%ProgramFiles%\\Netease\\UU","%ProgramFiles(x86)%\\Netease\\UU"]},"rules":[{"type":"folder","path":"%APPDATA%\\Netease\\UU","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Netease\\UU","severity":"Medium"}]},
    {"vendor":"TianyiCloud","display":"天翼云盘","presence":{"namePatterns":["天翼云盘","TianyiCloud"],"folders":["%ProgramFiles%\\TianyiCloud","%ProgramFiles(x86)%\\TianyiCloud"]},"rules":[{"type":"folder","path":"%APPDATA%\\TianyiCloud","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\TianyiCloud","severity":"Medium"}]},
    {"vendor":"Pan115","display":"115 网盘","presence":{"namePatterns":["115网盘","115Browser"],"folders":["%ProgramFiles%\\115","%ProgramFiles(x86)%\\115"]},"rules":[{"type":"folder","path":"%APPDATA%\\115","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\115","severity":"Medium"}]},
    {"vendor":"TencentDocs","display":"腾讯文档","presence":{"namePatterns":["腾讯文档","Tencent Docs"],"folders":["%ProgramFiles%\\Tencent\\Docs","%ProgramFiles(x86)%\\Tencent\\Docs"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\Docs","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\Docs","severity":"Medium"}]},
    {"vendor":"KingsoftDocs","display":"金山文档","presence":{"namePatterns":["金山文档","Kingsoft Docs","WPS 云文档"],"folders":["%ProgramFiles%\\Kingsoft\\Docs","%ProgramFiles(x86)%\\Kingsoft\\Docs"]},"rules":[{"type":"folder","path":"%APPDATA%\\Kingsoft\\Docs","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Kingsoft\\Docs","severity":"Medium"}]},
    {"vendor":"SiYuan","display":"思源笔记","presence":{"namePatterns":["思源笔记","SiYuan"],"folders":["%ProgramFiles%\\SiYuan","%ProgramFiles(x86)%\\SiYuan"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\SiYuan","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\SiYuan","severity":"Medium"}]},
    {"vendor":"Pgyer","display":"贝锐蒲公英","presence":{"namePatterns":["蒲公英","PgyVisitor","Oray Pgy"],"folders":["%ProgramFiles%\\Oray\\PgyVisitor","%ProgramFiles(x86)%\\Oray\\PgyVisitor"]},"rules":[{"type":"folder","path":"%APPDATA%\\Oray\\PgyVisitor","severity":"Medium"},{"type":"service","name":"PgyVisitorService","severity":"Medium"}]},
    {"vendor":"AnyDesk","display":"AnyDesk","presence":{"namePatterns":["AnyDesk"],"folders":["%ProgramFiles%\\AnyDesk","%ProgramFiles(x86)%\\AnyDesk"]},"rules":[{"type":"folder","path":"%APPDATA%\\AnyDesk","severity":"Medium"},{"type":"service","name":"AnyDesk","severity":"Medium"}]},
    {"vendor":"RustDesk","display":"RustDesk","presence":{"namePatterns":["RustDesk"],"folders":["%ProgramFiles%\\RustDesk","%ProgramFiles(x86)%\\RustDesk"]},"rules":[{"type":"folder","path":"%APPDATA%\\RustDesk","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\RustDesk","severity":"Medium"}]},
    {"vendor":"Ximalaya","display":"喜马拉雅","presence":{"namePatterns":["喜马拉雅","Ximalaya"],"folders":["%ProgramFiles%\\Ximalaya","%ProgramFiles(x86)%\\Ximalaya"]},"rules":[{"type":"folder","path":"%APPDATA%\\Ximalaya","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Ximalaya","severity":"Medium"}]},
    {"vendor":"QQPlayer","display":"QQ 影音","presence":{"namePatterns":["QQ影音","QQPlayer"],"folders":["%ProgramFiles%\\Tencent\\QQPlayer","%ProgramFiles(x86)%\\Tencent\\QQPlayer"]},"rules":[{"type":"folder","path":"%APPDATA%\\Tencent\\QQPlayer","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\QQPlayer","severity":"Medium"}]},
    {"vendor":"FormatFactory","display":"格式工厂","presence":{"namePatterns":["格式工厂","FormatFactory"],"folders":["%ProgramFiles%\\FreeTime\\FormatFactory","%ProgramFiles(x86)%\\FreeTime\\FormatFactory"]},"rules":[{"type":"folder","path":"%APPDATA%\\FreeTime\\FormatFactory","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\FreeTime\\FormatFactory","severity":"Medium"}]},
    {"vendor":"Meitu","display":"美图秀秀","presence":{"namePatterns":["美图秀秀","MeituXiuxiu"],"folders":["%ProgramFiles%\\Meitu\\MeituXiuxiu","%ProgramFiles(x86)%\\Meitu\\MeituXiuxiu"]},"rules":[{"type":"folder","path":"%APPDATA%\\Meitu","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Meitu","severity":"Medium"}]},
    {"vendor":"Wondershare","display":"万兴喵影 / 万兴","presence":{"namePatterns":["万兴喵影","Filmora","Wondershare"],"folders":["%ProgramFiles%\\Wondershare","%ProgramFiles(x86)%\\Wondershare"]},"rules":[{"type":"folder","path":"%APPDATA%\\Wondershare","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Wondershare","severity":"Medium"}]},
    {"vendor":"FoxitPDF","display":"福昕 PDF","presence":{"namePatterns":["福昕","Foxit"],"folders":["%ProgramFiles%\\Foxit Software","%ProgramFiles(x86)%\\Foxit Software"]},"rules":[{"type":"folder","path":"%APPDATA%\\Foxit Software","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Foxit Software","severity":"Medium"}]},
    {"vendor":"TeamViewer","display":"TeamViewer","presence":{"namePatterns":["TeamViewer"],"folders":["%ProgramFiles%\\TeamViewer","%ProgramFiles(x86)%\\TeamViewer"]},"rules":[{"type":"folder","path":"%APPDATA%\\TeamViewer","severity":"Medium"},{"type":"service","name":"TeamViewer","severity":"Medium"}]},
    {"vendor":"Zoom","display":"Zoom","presence":{"namePatterns":["Zoom"],"folders":["%ProgramFiles%\\Zoom","%ProgramFiles(x86)%\\Zoom"]},"rules":[{"type":"folder","path":"%APPDATA%\\Zoom","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Zoom","severity":"Medium"}]},
    {"vendor":"miHoYo","display":"米哈游 / 原神","presence":{"namePatterns":["米哈游","miHoYo","原神","崩坏"],"folders":["%ProgramFiles%\\miHoYo","%ProgramFiles(x86)%\\miHoYo"]},"rules":[{"type":"folder","path":"%APPDATA%\\miHoYo","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\miHoYo","severity":"Medium"}]},
    {"vendor":"JD","display":"京东","presence":{"namePatterns":["京东","JD.com","京麦"],"folders":["%ProgramFiles%\\JD","%ProgramFiles(x86)%\\JD"]},"rules":[{"type":"folder","path":"%APPDATA%\\JD","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\JD","severity":"Medium"}]},
    {"vendor":"PDD","display":"拼多多","presence":{"namePatterns":["拼多多","Pinduoduo"],"folders":["%ProgramFiles%\\Pinduoduo","%ProgramFiles(x86)%\\Pinduoduo"]},"rules":[{"type":"folder","path":"%APPDATA%\\Pinduoduo","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Pinduoduo","severity":"Medium"}]},
    {"vendor":"HuaweiAppGallery","display":"华为应用市场","presence":{"namePatterns":["华为应用市场","AppGallery"],"folders":["%ProgramFiles%\\Huawei\\AppGallery","%ProgramFiles(x86)%\\Huawei\\AppGallery"]},"rules":[{"type":"folder","path":"%APPDATA%\\Huawei\\AppGallery","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Huawei\\AppGallery","severity":"Medium"}]},
    {"vendor":"LenovoDriver","display":"联想驱动管理","presence":{"namePatterns":["联想驱动管理","Lenovo Driver"],"folders":["%ProgramFiles%\\Lenovo\\Driver","%ProgramFiles(x86)%\\Lenovo\\Driver"]},"rules":[{"type":"folder","path":"%ProgramData%\\Lenovo\\Driver","severity":"Medium"},{"type":"registryKey","hive":"HKLM","path":"Software\\Lenovo\\Driver","severity":"Medium"}]},
    {"vendor":"HonorPCMgr","display":"荣耀电脑管家","presence":{"namePatterns":["荣耀电脑管家","Honor PCManager"],"folders":["%ProgramFiles%\\Honor\\PCManager","%ProgramFiles(x86)%\\Honor\\PCManager"]},"rules":[{"type":"folder","path":"%APPDATA%\\Honor\\PCManager","severity":"Medium"},{"type":"folder","path":"%ProgramData%\\Honor\\PCManager","severity":"Medium"}]},
    {"vendor":"SteamCN","display":"Steam 客户端","presence":{"namePatterns":["Steam"],"folders":["%ProgramFiles%\\Steam","%ProgramFiles(x86)%\\Steam"]},"rules":[{"type":"folder","path":"%APPDATA%\\Steam","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Valve\\Steam","severity":"Medium"}]},
    {"vendor":"EpicGames","display":"Epic 客户端","presence":{"namePatterns":["Epic Games","EpicGamesLauncher"],"folders":["%ProgramFiles%\\Epic Games","%ProgramFiles(x86)%\\Epic Games"]},"rules":[{"type":"folder","path":"%LOCALAPPDATA%\\EpicGamesLauncher","severity":"Medium"},{"type":"registryKey","hive":"HKCU","path":"Software\\Epic Games","severity":"Medium"}]},
    {"vendor":"XunleiPlayer","display":"迅雷影音","presence":{"namePatterns":["迅雷影音","Xunlei Player"],"folders":["%ProgramFiles%\\Thunder Network\\Xunlei Player","%ProgramFiles(x86)%\\Thunder Network\\Xunlei Player"]},"rules":[{"type":"folder","path":"%APPDATA%\\Thunder Network\\Xunlei Player","severity":"Medium"},{"type":"folder","path":"%LOCALAPPDATA%\\Thunder Network\\Xunlei Player","severity":"Medium"}]}
  ]
}
'@

$script:cnInstalledNames = $null
function Get-CnInstalledNames {
    if ($null -ne $script:cnInstalledNames) { return $script:cnInstalledNames }
    $names = [System.Collections.Generic.List[string]]::new()
    foreach ($p in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*')) {
        foreach ($app in (Get-ItemProperty $p -ErrorAction SilentlyContinue)) {
            if ($app.DisplayName) { $names.Add([string]$app.DisplayName) }
        }
    }
    $script:cnInstalledNames = $names.ToArray()
    return $script:cnInstalledNames
}

function Test-CnVendorPresent {
    param($Vendor)
    if ($null -eq $Vendor) { return $false }
    foreach ($pat in @($Vendor.presence.namePatterns)) {
        if (-not $pat) { continue }
        foreach ($n in (Get-CnInstalledNames)) {
            try { if ($n -match [string]$pat) { return $true } } catch { }
        }
    }
    foreach ($f in @($Vendor.presence.folders)) {
        $expanded = if ($f) { Expand-SafePath -Path ([string]$f) } else { $null }
        if ($expanded -and (Test-Path -LiteralPath $expanded)) { return $true }
    }
    # [S5 schema v2] presence.registryKeys：任一注册表键存在即视为「仍安装」
    foreach ($rk in @($Vendor.presence.registryKeys)) {
        if (-not $rk) { continue }
        $ps = ConvertTo-CnPresenceRegPath -Spec ([string]$rk)
        if ($ps -and (Test-Path -LiteralPath $ps)) { return $true }
    }
    return $false
}

function ConvertTo-ComparePath {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
    $p = $Path.Trim().TrimEnd('\')
    if ($p -match '^(HKCU|HKLM)\\(.+)$') { $p = ('{0}:\{1}' -f $Matches[1], $Matches[2]) }
    return $p.ToLowerInvariant()
}

function Test-FindingPathCovered {
    param([string]$Path)
    $target = ConvertTo-ComparePath $Path
    foreach ($f in $script:findings) {
        $t = ConvertTo-ComparePath ([string]$f.Target)
        if (-not $t) { continue }
        if ($target -eq $t) { return $true }
        if ($target.StartsWith($t + '\')) { return $true }
    }
    return $false
}

function Test-CnRemoveDup {
    param([string]$Kind, [string]$Name)
    foreach ($f in $script:findings) {
        if ([string]$f.RemoveKind -ne $Kind) { continue }
        if ($f.RemoveData -and [string]$f.RemoveData.Name -eq $Name) { return $true }
    }
    return $false
}

function Invoke-ScanCnVendor {
    # [S5] 读取配置（schema 2 与内置合并 / schema 1 整体覆盖），逐厂商判定在场后执行规则
    $cfg = Get-CnVendorRulesConfig
    foreach ($v in @($cfg.Vendors)) {
        if ($null -eq $v) { continue }
        if ($v.disabled -eq $true) { continue }
        if (Test-CnVendorPresent -Vendor $v) { continue }
        $label = if ($v.display) { [string]$v.display } else { [string]$v.vendor }
        foreach ($r in @($v.rules)) {
            if ($null -eq $r) { continue }
            $hit = Get-CnVendorRuleHit -Rule $r -Label $label -Dedupe
            if ($null -eq $hit) { continue }
            Add-Finding -Category 'CnVendor' -Name ([string]$hit.Name) -Target ([string]$hit.Target) -Detail ([string]$hit.Detail) -Severity ([string]$hit.Severity) -SizeMB ([double]$hit.SizeMB) -RemoveKind ([string]$hit.RemoveKind) -RemoveData $hit.RemoveData -Source ([string]$hit.Source) -Vendor $label
        }
    }
}

# ════════════════════════ [S5] SCHEMA v2 规则引擎 ════════════════════════
# schema 2（外部 wintrash.cn-rules.json）与内置合并：
#   - 同名 vendor 覆盖内置；新 vendor 追加；"disabled": [id,...] 或 vendor 上 disabled:true 禁用内置
#   - "replace": true 时退回整体替换（仅用文件里的厂商）
# schema 1 文件保持旧语义（整体替换）只读兼容，编辑器可一键「转为 v2（合并）」。
# 规则类型：folder / file / registryKey / service / protocol / shortcut /
#           envVar / firewallRule / task / fileAssoc / shellExt（全部映射到现有 RemoveKind）

function Get-CnVendorRulesFile {
    return (Join-Path (Get-WtDataDir) 'wintrash.cn-rules.json')
}

function Get-CnVendorBuiltinConfig {
    try { return ($script:CnVendorRulesJson | ConvertFrom-Json) } catch { return $null }
}

function Get-CnRegPSPaths {
    # 把 (hive, 子键路径) 转成 PowerShell 注册表路径候选列表；HKCR 同时给 HKLM / HKCU 两个 Classes 视图
    param([string]$Hive, [string]$SubPath)
    $sub = ([string]$SubPath).Trim().TrimStart('\').TrimEnd('\')
    if (-not $sub) { return @() }
    $h = ([string]$Hive).Trim().ToUpperInvariant().Replace('_', '')
    if ($h -eq 'HKCU' -or $h -eq 'HKEY_CURRENT_USER') { return @('HKCU:\' + $sub) }
    if ($h -eq 'HKLM' -or $h -eq 'HKEY_LOCAL_MACHINE') { return @('HKLM:\' + $sub) }
    if ($h -eq 'HKCR' -or $h -eq 'HKEY_CLASSES_ROOT') {
        return @(('HKLM:\Software\Classes\' + $sub), ('HKCU:\Software\Classes\' + $sub))
    }
    return @('HKLM:\' + $sub)
}

function Get-CnPresenceRegPaths {
    # presence.registryKeys 的规格串（如 "HKCU\Software\Foo" / "HKLM:\Software\Bar"）-> 候选 PS 路径
    param([string]$Spec)
    if ([string]::IsNullOrWhiteSpace($Spec)) { return @() }
    $s = ([string]$Spec).Trim()
    if ($s -match '^(HKCU|HKLM|HKCR|HKEY_CURRENT_USER|HKEY_LOCAL_MACHINE|HKEY_CLASSES_ROOT):?\\(.+)$') {
        return @(Get-CnRegPSPaths -Hive $Matches[1] -SubPath $Matches[2])
    }
    return @()
}

function ConvertTo-CnPresenceRegPath {
    param([string]$Spec)
    $paths = @(Get-CnPresenceRegPaths -Spec $Spec)
    if ($paths.Count -gt 0) { return [string]$paths[0] }
    return ''
}

function Get-CnShortcutTarget {
    param([string]$Path)
    try {
        $ws = New-Object -ComObject WScript.Shell
        $sc = $ws.CreateShortcut($Path)
        return [string]$sc.TargetPath
    } catch { return '' }
}

function Get-CnVendorRulesConfig {
    # 返回 @{ Vendors; Disabled; Mode('builtin'|'merge'|'replace'|'legacy'); Schema; Replace; ExtVendors; File; FileExists; Invalid }
    param([string]$File = '')
    if ([string]::IsNullOrWhiteSpace($File)) { $File = Get-CnVendorRulesFile }
    $builtin = Get-CnVendorBuiltinConfig
    $builtinVendors = @()
    if ($null -ne $builtin -and $null -ne $builtin.vendors) { $builtinVendors = @($builtin.vendors | Where-Object { $null -ne $_ }) }
    $ext = $null
    $fileExists = $false
    if (Test-Path -LiteralPath $File) {
        $fileExists = $true
        try { $ext = Get-Content -LiteralPath $File -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $ext = $null }
    }
    if ($null -eq $ext) {
        return @{ Vendors = $builtinVendors; Disabled = @(); Mode = 'builtin'; Schema = 0; Replace = $false; ExtVendors = @(); File = $File; FileExists = $fileExists; Invalid = $fileExists }
    }
    $schema = 1
    if ($null -ne $ext.schema) { try { $schema = [int]$ext.schema } catch { $schema = 1 } }
    $extVendors = @()
    if ($null -ne $ext.vendors) { $extVendors = @($ext.vendors | Where-Object { $null -ne $_ }) }
    if ($schema -lt 2) {
        # schema 1 兼容：整体替换内置规则（旧语义，只读）
        return @{ Vendors = $extVendors; Disabled = @(); Mode = 'legacy'; Schema = $schema; Replace = $true; ExtVendors = $extVendors; File = $File; FileExists = $true; Invalid = $false }
    }
    $replaceFlag = $false
    if ($null -ne $ext.replace) { $replaceFlag = [bool]$ext.replace }
    if ($replaceFlag) {
        $active = @($extVendors | Where-Object { $_.disabled -ne $true })
        return @{ Vendors = $active; Disabled = @(); Mode = 'replace'; Schema = $schema; Replace = $true; ExtVendors = $extVendors; File = $File; FileExists = $true; Invalid = $false }
    }
    $disabled = [System.Collections.Generic.List[string]]::new()
    foreach ($d in @($ext.disabled)) {
        if (-not $d) { continue }
        $ds = [string]$d
        if ($disabled -notcontains $ds) { [void]$disabled.Add($ds) }
    }
    $overrides = @{}
    foreach ($ev in $extVendors) {
        $id = [string]$ev.vendor
        if (-not $id) { continue }
        $overrides[$id.ToLowerInvariant()] = $ev
        if ($ev.disabled -eq $true -and $disabled -notcontains $id) { [void]$disabled.Add($id) }
    }
    $merged = [System.Collections.Generic.List[object]]::new()
    $seen = @{}
    foreach ($bv in $builtinVendors) {
        $id = [string]$bv.vendor
        if (-not $id) { continue }
        $k = $id.ToLowerInvariant()
        $seen[$k] = $true
        if ($disabled -contains $id) { continue }
        if ($overrides.ContainsKey($k)) { [void]$merged.Add($overrides[$k]) } else { [void]$merged.Add($bv) }
    }
    foreach ($ev in $extVendors) {
        $k = ([string]$ev.vendor).ToLowerInvariant()
        if (-not $k -or $seen.ContainsKey($k)) { continue }
        if ($ev.disabled -eq $true) { continue }
        [void]$merged.Add($ev)
    }
    return @{ Vendors = $merged.ToArray(); Disabled = $disabled.ToArray(); Mode = 'merge'; Schema = $schema; Replace = $false; ExtVendors = $extVendors; File = $File; FileExists = $true; Invalid = $false }
}

function Get-CnVendorRuleHit {
    # 单条规则的命中判定（只读）；命中返回统一结构，不命中返回 $null。
    # -Dedupe：扫描模式下去重（路径已被覆盖 / 同服务或协议已报过）。
    param($Rule, [string]$Label, [switch]$Dedupe)
    if ($null -eq $Rule) { return $null }
    $kind = [string]$Rule.type
    if (-not $kind) { return $null }
    $sev = if ($Rule.severity) { [string]$Rule.severity } else { 'Medium' }
    $note = if ($Rule.note) { [string]$Rule.note } else { '' }
    $suffix = if ($note) { '——' + $note } else { '' }
    switch ($kind) {
        'folder' {
            $path = Expand-SafePath -Path ([string]$Rule.path)
            if (-not $path) { return $null }
            if (-not (Test-Path -LiteralPath $path)) { return $null }
            if ($Dedupe -and (Test-FindingPathCovered -Path $path)) { return $null }
            $lastWrite = ''
            try { $lastWrite = (Get-Item -LiteralPath $path).LastWriteTime.ToString('yyyy-MM-dd') } catch { $lastWrite = '' }
            return @{
                RemoveKind = 'RecycleDir'; RemoveData = @{ Path = $path }
                Name = ('{0}: {1}' -f $Label, (Split-Path $path -Leaf))
                Target = $path
                Detail = ('应用已卸载后的残留目录' + $suffix)
                Source = ('在场判定: 卸载表与安装目录均未命中；目录最后写入 ' + $lastWrite)
                Severity = $sev; SizeMB = (Get-DirSizeMB -Path $path)
            }
        }
        'file' {
            $path = Expand-SafePath -Path ([string]$Rule.path)
            if (-not $path) { return $null }
            if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
            $mb = 0.0
            try { $mb = [math]::Round((Get-Item -LiteralPath $path).Length / 1MB, 2) } catch { $mb = 0.0 }
            return @{
                RemoveKind = 'RecycleFile'; RemoveData = @{ Path = $path }
                Name = ('{0}: {1}' -f $Label, (Split-Path $path -Leaf))
                Target = $path
                Detail = ('应用已卸载后的残留文件' + $suffix)
                Source = '在场判定: 卸载表与安装目录均未命中（规则命中残留文件）'
                Severity = $sev; SizeMB = $mb
            }
        }
        'shortcut' {
            $path = Expand-SafePath -Path ([string]$Rule.path)
            if (-not $path) { return $null }
            if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
            $tgt = Get-CnShortcutTarget -Path $path
            if ([string]::IsNullOrWhiteSpace($tgt)) { return $null }
            $expandedTgt = Expand-SafePath -Path $tgt
            if (-not $expandedTgt) { return $null }
            if (Test-Path -LiteralPath $expandedTgt) { return $null }   # 目标仍存在 = 快捷方式有效，不报
            return @{
                RemoveKind = 'RecycleFile'; RemoveData = @{ Path = $path }
                Name = ('{0}: {1}' -f $Label, (Split-Path $path -Leaf))
                Target = $path
                Detail = ('应用已卸载后的残留快捷方式（目标已不存在：' + $tgt + '）' + $suffix)
                Source = '在场判定: 卸载表与安装目录均未命中；快捷方式目标缺失'
                Severity = $sev; SizeMB = 0
            }
        }
        'registryKey' {
            foreach ($psPath in @(Get-CnRegPSPaths -Hive ([string]$Rule.hive) -SubPath ([string]$Rule.path))) {
                if (-not (Test-Path -LiteralPath $psPath)) { continue }
                if ($Dedupe -and (Test-FindingPathCovered -Path $psPath)) { continue }
                return @{
                    RemoveKind = 'RegKey'; RemoveData = @{ PSPath = $psPath }
                    Name = ('{0}: {1}' -f $Label, [string]$Rule.path)
                    Target = $psPath
                    Detail = ('应用已卸载后的残留注册表项' + $suffix)
                    Source = '在场判定: 卸载表与安装目录均未命中（规则命中残留键）'
                    Severity = $sev; SizeMB = 0
                }
            }
            return $null
        }
        'fileAssoc' {
            $sub = ([string]$Rule.path).Trim().TrimStart('\')
            if (-not $sub) { return $null }
            if ($sub -notmatch '^(?i)Software\\Classes(\\|$)') { $sub = 'Software\Classes\' + $sub }
            foreach ($psPath in @(Get-CnRegPSPaths -Hive ([string]$Rule.hive) -SubPath $sub)) {
                if (-not (Test-Path -LiteralPath $psPath)) { continue }
                if ($Dedupe -and (Test-FindingPathCovered -Path $psPath)) { continue }
                return @{
                    RemoveKind = 'RegKey'; RemoveData = @{ PSPath = $psPath }
                    Name = ('{0}: 文件关联 {1}' -f $Label, [string]$Rule.path)
                    Target = $psPath
                    Detail = ('应用已卸载后的残留文件关联' + $suffix)
                    Source = '在场判定: 卸载表与安装目录均未命中（规则命中文件关联键）'
                    Severity = $sev; SizeMB = 0
                }
            }
            return $null
        }
        'shellExt' {
            foreach ($psPath in @(Get-CnRegPSPaths -Hive ([string]$Rule.hive) -SubPath ([string]$Rule.path))) {
                if (-not (Test-Path -LiteralPath $psPath)) { continue }
                if ($Dedupe -and (Test-FindingPathCovered -Path $psPath)) { continue }
                return @{
                    RemoveKind = 'RegKey'; RemoveData = @{ PSPath = $psPath }
                    Name = ('{0}: 右键扩展 {1}' -f $Label, [string]$Rule.path)
                    Target = $psPath
                    Detail = ('应用已卸载后的残留右键扩展' + $suffix)
                    Source = '在场判定: 卸载表与安装目录均未命中（规则命中 Shell 扩展键）'
                    Severity = $sev; SizeMB = 0
                }
            }
            return $null
        }
        'service' {
            $svcName = [string]$Rule.name
            if (-not $svcName) { return $null }
            if ($Dedupe -and (Test-CnRemoveDup -Kind 'Service' -Name $svcName)) { return $null }
            $svc = $null
            try { $svc = Get-CimInstance Win32_Service -Filter ("Name='" + ($svcName -replace "'", "''") + "'") -ErrorAction SilentlyContinue } catch { $svc = $null }
            if ($null -eq $svc) { return $null }
            return @{
                RemoveKind = 'Service'; RemoveData = @{ Name = $svcName }
                Name = ('{0}: 服务 {1}' -f $Label, $svcName)
                Target = ('服务 ' + $svcName)
                Detail = ('应用已卸载后残留的系统服务' + $suffix)
                Source = ('在场判定: 卸载表与安装目录均未命中；服务键仍存在: ' + $svcName)
                Severity = $sev; SizeMB = 0
            }
        }
        'protocol' {
            $proto = [string]$Rule.name
            if (-not $proto) { return $null }
            if ($Dedupe -and (Test-CnRemoveDup -Kind 'ProtocolKey' -Name $proto)) { return $null }
            $present = (Test-Path ('HKCU:\Software\Classes\' + $proto)) -or (Test-Path ('HKLM:\Software\Classes\' + $proto))
            if (-not $present) { return $null }
            return @{
                RemoveKind = 'ProtocolKey'; RemoveData = @{ Name = $proto }
                Name = ('{0}: 协议 {1}://' -f $Label, $proto)
                Target = ('协议 ' + $proto)
                Detail = ('应用已卸载后残留的 URL 协议注册' + $suffix)
                Source = ('在场判定: 卸载表与安装目录均未命中；协议键仍存在: ' + $proto)
                Severity = $sev; SizeMB = 0
            }
        }
        'firewallRule' {
            $ruleName = [string]$Rule.name
            if (-not $ruleName) { return $null }
            $fw = $null
            try { $fw = Get-NetFirewallRule -Name $ruleName -ErrorAction Stop } catch { $fw = $null }
            if ($null -eq $fw) { return $null }
            $display = [string]$ruleName
            try { if ($fw.DisplayName) { $display = [string]$fw.DisplayName } } catch { }
            return @{
                RemoveKind = 'Firewall'; RemoveData = @{ RuleName = $ruleName }
                Name = ('{0}: 防火墙规则 {1}' -f $Label, $display)
                Target = ('防火墙规则 ' + $ruleName)
                Detail = ('应用已卸载后残留的防火墙规则' + $suffix)
                Source = ('在场判定: 卸载表与安装目录均未命中；防火墙规则仍存在: ' + $ruleName)
                Severity = $sev; SizeMB = 0
            }
        }
        'task' {
            $taskName = [string]$Rule.name
            if (-not $taskName) { return $null }
            $taskPath = if ($Rule.path) { [string]$Rule.path } else { '\' }
            if (-not $taskPath.StartsWith('\')) { $taskPath = '\' + $taskPath }
            if (-not $taskPath.EndsWith('\')) { $taskPath = $taskPath + '\' }
            $tk = $null
            try { $tk = Get-ScheduledTask -TaskName $taskName -TaskPath $taskPath -ErrorAction Stop } catch { $tk = $null }
            if ($null -eq $tk) { return $null }
            return @{
                RemoveKind = 'Task'; RemoveData = @{ TaskPath = $taskPath; TaskName = $taskName }
                Name = ('{0}: 计划任务 {1}' -f $Label, $taskName)
                Target = ('计划任务 ' + $taskPath + $taskName)
                Detail = ('应用已卸载后残留的计划任务' + $suffix)
                Source = ('在场判定: 卸载表与安装目录均未命中；计划任务仍存在: ' + $taskPath + $taskName)
                Severity = $sev; SizeMB = 0
            }
        }
        'envVar' {
            $valName = [string]$Rule.name
            if (-not $valName) { return $null }
            $hive = ([string]$Rule.hive).ToUpperInvariant()
            $psPath = if ($hive -eq 'HKLM' -or $hive -eq 'HKEY_LOCAL_MACHINE') { 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' } else { 'HKCU:\Environment' }
            $val = $null
            try { $val = (Get-ItemProperty -Path $psPath -Name $valName -ErrorAction Stop).$valName } catch { $val = $null }
            if ($null -eq $val) { return $null }
            $valStr = [string]$val
            if ([string]::IsNullOrWhiteSpace($valStr)) { return $null }
            if ($valStr -notmatch '[\\/]') { return $null }      # 非路径型变量不按残留处理
            $expandedVal = Expand-SafePath -Path $valStr
            if (-not $expandedVal) { return $null }
            if (Test-Path -LiteralPath $expandedVal) { return $null }
            return @{
                RemoveKind = 'RegValue'; RemoveData = @{ PSPath = $psPath; Value = $valName }
                Name = ('{0}: 环境变量 {1}' -f $Label, $valName)
                Target = ($psPath + ' :: ' + $valName)
                Detail = ('应用已卸载后残留的环境变量（指向不存在的路径：' + $valStr + '）' + $suffix)
                Source = '在场判定: 卸载表与安装目录均未命中；环境变量值路径缺失'
                Severity = $sev; SizeMB = 0
            }
        }
    }
    return $null
}

function Get-CnVendorRuleTargetText {
    # 单条规则目标的可读描述（试跑逐条反馈用）
    param($Rule)
    if ($null -eq $Rule) { return '' }
    $kind = [string]$Rule.type
    $hive = [string]$Rule.hive
    $path = [string]$Rule.path
    $name = [string]$Rule.name
    switch ($kind) {
        'registryKey' { if ($hive -and $path) { return ($hive + '\' + $path) } return ($hive + $path) }
        'fileAssoc' { if ($hive -and $path) { return ($hive + '\' + $path) } return ($hive + $path) }
        'shellExt' { if ($hive -and $path) { return ($hive + '\' + $path) } return ($hive + $path) }
        'envVar' { if ($hive -and $name) { return ($hive + ' :: ' + $name) } return $name }
        'task' {
            $tp = if ($path) { $path } else { '\' }
            if (-not $tp.StartsWith('\')) { $tp = '\' + $tp }
            if (-not $tp.EndsWith('\')) { $tp = $tp + '\' }
            return ($tp + $name)
        }
        'service' { return $name }
        'protocol' { return $name }
        'firewallRule' { return $name }
    }
    if ($path) { return $path }
    return $name
}

function Invoke-CnVendorRuleTest {
    # 规则试跑（只读）：不写 findings、不改系统；返回在场判定 + 逐条规则命中/未命中结果 + 命中项
    param($Vendor, [string]$Label = '')
    if ($null -eq $Vendor) { return $null }
    if (-not $Label) { $Label = if ($Vendor.display) { [string]$Vendor.display } else { [string]$Vendor.vendor } }
    $present = Test-CnVendorPresent -Vendor $Vendor
    $hits = [System.Collections.Generic.List[object]]::new()
    $results = [System.Collections.Generic.List[object]]::new()
    $idx = 0
    foreach ($r in @($Vendor.rules)) {
        if ($null -eq $r) { continue }
        $idx++
        $hit = $null
        try { $hit = Get-CnVendorRuleHit -Rule $r -Label $Label } catch { $hit = $null }
        $isHit = ($null -ne $hit)
        $sev = if ($r.severity) { [string]$r.severity } else { 'Medium' }
        $rr = [pscustomobject]@{
            Index = $idx
            Type = [string]$r.type
            Target = (Get-CnVendorRuleTargetText -Rule $r)
            Severity = $sev
            Hit = $isHit
            HitName = ''
            HitTarget = ''
            SizeMB = 0.0
        }
        if ($isHit) {
            $rr.HitName = [string]$hit.Name
            $rr.HitTarget = [string]$hit.Target
            $rr.SizeMB = [double]$hit.SizeMB
            if (-not $present) {
                [void]$hits.Add([pscustomobject]@{
                    Type = [string]$r.type
                    Name = [string]$hit.Name
                    Target = [string]$hit.Target
                    Severity = [string]$hit.Severity
                    RemoveKind = [string]$hit.RemoveKind
                    SizeMB = [double]$hit.SizeMB
                    Detail = [string]$hit.Detail
                })
            }
        }
        [void]$results.Add($rr)
    }
    return [pscustomobject]@{ Vendor = [string]$Vendor.vendor; Label = $Label; Present = $present; Hits = $hits.ToArray(); RuleResults = $results.ToArray(); RuleCount = $idx }
}

# ════════════════════════ [E8] 规则自检（-Action rules，只读） ════════════════════════
function Get-CnVendorRulesCheck {
    param([string]$File = '', [switch]$IncludeHits)
    $cfg = Get-CnVendorRulesConfig -File $File
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($v in @($cfg.Vendors)) {
        if ($null -eq $v) { continue }
        $label = if ($v.display) { [string]$v.display } else { [string]$v.vendor }
        $rulesN = 0; $hitsN = 0; $present = $false
        if ($IncludeHits) {
            $r = Invoke-CnVendorRuleTest -Vendor $v -Label $label
            if ($null -eq $r) { continue }
            $rulesN = @($r.RuleResults).Count
            $hitsN = @($r.Hits).Count
            $present = [bool]$r.Present
        } else {
            $rulesN = @($v.rules).Count
            $present = Test-CnVendorPresent -Vendor $v
        }
        [void]$rows.Add([pscustomobject]@{
            Vendor  = [string]$v.vendor
            Display = $label
            Present = $present
            Rules   = $rulesN
            Hits    = $hitsN
            Disabled = ([bool]$v.disabled)
        })
    }
    return [pscustomobject]@{
        Mode         = [string]$cfg.Mode
        Schema       = [int]$cfg.Schema
        Invalid      = [bool]$cfg.Invalid
        Total        = $rows.Count
        PresentCount = @($rows | Where-Object { $_.Present }).Count
        HitTotal     = @($rows | Measure-Object Hits -Sum).Sum
        Rows         = $rows.ToArray()
    }
}

function Show-CnVendorRulesCheck {
    param($Result, [switch]$OnlyHits)
    if ($null -eq $Result) { return }
    Write-Host ('厂商规则自检：共 {0} 家，仍安装 {1} 家，可清理命中 {2} 条（模式 {3}）。' -f [int]$Result.Total, [int]$Result.PresentCount, [int]$Result.HitTotal, [string]$Result.Mode) -ForegroundColor Cyan
    if ([bool]$Result.Invalid) { Write-Host '注意：外部规则文件解析失败，已回退内置规则。' -ForegroundColor Yellow }
    $lines = @($Result.Rows | Where-Object { (-not $OnlyHits) -or ($_.Hits -gt 0) })
    foreach ($r in $lines) {
        $state = if ($r.Present) { '仍安装' } else { '未安装' }
        $color = if ($r.Hits -gt 0) { 'Yellow' } elseif ($r.Present) { 'DarkGray' } else { 'Gray' }
        Write-Host ('  {0,-22} {1,-10} 规则 {2,2}  命中 {3,2}  {4}' -f $r.Display, $state, [int]$r.Rules, [int]$r.Hits, $r.Vendor) -ForegroundColor $color
    }
    Write-Host '只读自检：不写扫描历史、不删除任何项目。' -ForegroundColor DarkGray
}

function Invoke-FlowVendorRules {
    param($L)
    $res = Get-CnVendorRulesCheck -IncludeHits
    Show-CnVendorRulesCheck -Result $res -OnlyHits
    return $res
}
# ════════════════════════ SHELLEXT（右键菜单 / 覆盖图标残留） ════════════════════════
# 扫描 Explorer shell 扩展残留：
#   [S1-a] 6 个 ContextMenuHandlers 位置（* / Directory / Directory\Background /
#          AllFilesystemObjects / Drive / Folder）里登记的 handler -> CLSID -> InprocServer32
#          的 DLL 已不存在（程序卸载后菜单项残留，右键变卡 / 弹报错）。
#   [S1-b] ShellIconOverlayIdentifiers（网盘同步盘的覆盖图标）登记的 CLSID 指向缺失 DLL
#          —— 典型是同步盘卸载后资源管理器每次刷新都去加载不存在的处理程序。
# v1 只做只读判定 + 备份后删除注册表项/值：
#   - handler 只删 ContextMenuHandlers\<名字> 子键，不删 CLSID（同一 CLSID 可能被多处共用）；
#   - 覆盖图标只删 ShellIconOverlayIdentifiers 下的值，不删 CLSID；
#   - DLL 存在的一律不报；InprocServer32 缺失 / 非 CLSID 值一律跳过。
# 三处注册表视图：HKLM 64 位 Classes、HKLM Wow6432Node Classes、HKCU Classes
# （不碰 HKCR 合并视图 —— 删除时会中途失败）。同名同 DLL 在不同视图合并成一条 RegKeyMulti。
# 性能提示：全部用 .NET RegistryKey 直接读写。本机实测 PowerShell 注册表 provider 的
# Test-Path 在「长路径不存在」时要 2–5 秒/次，同样查询 .NET API 只要 1–3ms。

function ConvertTo-ShellExtDllPath {
    # InprocServer32 默认值 -> 磁盘路径。可能是：
    #   "C:\Program Files\X\x.dll"
    #   C:\PROGRA~1\X\x.dll /somearg
    #   %SystemRoot%\system32\x.dll
    # 解析不出可信路径则返回 $null（宁可不报）
    param([string]$Raw)
    if ([string]::IsNullOrWhiteSpace($Raw)) { return $null }
    $s = $Raw.Trim()
    if ($s.StartsWith('"')) {
        $m = [regex]::Match($s, '^"([^"]+)"')
        if (-not $m.Success) { return $null }
        $s = $m.Groups[1].Value
    } else {
        $m = [regex]::Match($s, '^(.*?\.dll)(\s|$|,)', 'IgnoreCase')
        if ($m.Success) { $s = $m.Groups[1].Value } else { return $null }
    }
    $s = $s.Trim()
    if (-not $s) { return $null }
    $expanded = Expand-SafePath -Path $s
    if (-not $expanded) { return $null }
    $expanded = $expanded.Trim()
    if ($expanded.StartsWith('\\?\')) { $expanded = $expanded.Substring(4) }
    if ($expanded -notmatch '^[A-Za-z]:\\' -and -not $expanded.StartsWith('\\')) { return $null }
    return $expanded
}

function Get-ShellExtClsidDll {
    # 按视图顺序找 CLSID 的 InprocServer32 默认值（引用可能跨视图：HKCU handler 引用 HKLM 的 CLSID）
    param([string]$Clsid, [object[]]$Views)
    if ($Clsid -notmatch '^\{[0-9A-Fa-f\-]{36}\}$') { return $null }
    foreach ($v in $Views) {
        $k = $null
        try { $k = $v.Hive.OpenSubKey(($v.Sub + '\CLSID\' + $Clsid + '\InprocServer32')) } catch { $k = $null }
        if ($null -eq $k) { continue }
        $val = ''
        try { $val = [string]$k.GetValue('') } finally { $k.Close() }
        if (-not [string]::IsNullOrWhiteSpace($val)) { return $val }
    }
    return $null
}

function Test-ShellExtDllMissing {
    # 供单测使用的纯判定：路径合法但磁盘不存在 = $true；合法且存在 = $false；无法判定 = $null
    param([string]$Raw)
    $p = ConvertTo-ShellExtDllPath -Raw $Raw
    if (-not $p) { return $null }
    return (-not (Test-Path -LiteralPath $p -ErrorAction SilentlyContinue))
}

function Invoke-ScanShellExt {
    $views = @(
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Sub = 'SOFTWARE\Classes'; PS = 'HKLM:\SOFTWARE\Classes' },
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Sub = 'SOFTWARE\WOW6432Node\Classes'; PS = 'HKLM:\SOFTWARE\WOW6432Node\Classes' },
        @{ Hive = [Microsoft.Win32.Registry]::CurrentUser; Sub = 'SOFTWARE\Classes'; PS = 'HKCU:\SOFTWARE\Classes' }
    )
    $shellexRels = @(
        '*\shellex\ContextMenuHandlers',
        'Directory\shellex\ContextMenuHandlers',
        'Directory\Background\shellex\ContextMenuHandlers',
        'AllFilesystemObjects\shellex\ContextMenuHandlers',
        'Drive\shellex\ContextMenuHandlers',
        'Folder\shellex\ContextMenuHandlers'
    )
    $merged = [ordered]@{}
    foreach ($v in $views) {
        foreach ($rel in $shellexRels) {
            $baseKey = $null
            try { $baseKey = $v.Hive.OpenSubKey(($v.Sub + '\' + $rel)) } catch { $baseKey = $null }
            if ($null -eq $baseKey) { continue }
            try {
                foreach ($hName in @($baseKey.GetSubKeyNames())) {
                    if (-not $hName) { continue }
                    $h = $null
                    try { $h = $baseKey.OpenSubKey($hName) } catch { $h = $null }
                    if ($null -eq $h) { continue }
                    $clsid = ''
                    try { $clsid = [string]$h.GetValue('') } finally { $h.Close() }
                    if ($clsid -notmatch '^\{[0-9A-Fa-f\-]{36}\}$') { continue }
                    $dllRaw = Get-ShellExtClsidDll -Clsid $clsid -Views $views
                    if (-not $dllRaw) { continue }
                    $dllPath = ConvertTo-ShellExtDllPath -Raw $dllRaw
                    if (-not $dllPath) { continue }
                    if (Test-Path -LiteralPath $dllPath -ErrorAction SilentlyContinue) { continue }
                    $key = '{0}|{1}|{2}' -f $rel.ToLowerInvariant(), $hName.ToLowerInvariant(), $dllPath.ToLowerInvariant()
                    if (-not $merged.Contains($key)) {
                        $merged[$key] = @{
                            Rel     = $rel
                            Name    = $hName
                            Clsid   = $clsid
                            DllPath = $dllPath
                            Paths   = [System.Collections.Generic.List[string]]::new()
                        }
                    }
                    $merged[$key].Paths.Add(($v.PS + '\' + $rel + '\' + $hName))
                }
            } finally { $baseKey.Close() }
        }
    }
    foreach ($m in $merged.Values) {
        $kindText = if ($m.Rel -eq '*\shellex\ContextMenuHandlers') { '文件右键菜单' } else { '对象右键菜单' }
        if ($m.Rel.StartsWith('*\')) { $target = '*\' + $m.Name }
        elseif ($m.Rel.StartsWith('Directory\Background')) { $target = 'Directory\Background\' + $m.Name }
        else { $target = $m.Rel.Split('\')[0] + '\' + $m.Name }
        $detail = ('{0}扩展指向的 DLL 已不存在（{1}）—— 对应程序已卸载，菜单项加载失败/拖慢右键菜单' -f $kindText, $m.DllPath)
        $source = ('handler: {0} → CLSID {1} → DLL 缺失' -f ($m.Paths -join '；'), $m.Clsid)
        if ($m.Paths.Count -gt 1) {
            Add-Finding -Category 'ShellExt' -Name $m.Name -Target $target -Detail $detail -Severity 'Medium' `
                -RemoveKind 'RegKeyMulti' -RemoveData @{ Paths = $m.Paths.ToArray() } -Source $source
        } else {
            Add-Finding -Category 'ShellExt' -Name $m.Name -Target $target -Detail $detail -Severity 'Medium' `
                -RemoveKind 'RegKey' -RemoveData @{ PSPath = $m.Paths[0] } -Source $source
        }
    }

    # [S1-b] 覆盖图标（Explorer 命名空间下，不是 Classes）
    $overlayViews = @(
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers'; PS = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers' },
        @{ Hive = [Microsoft.Win32.Registry]::CurrentUser; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers'; PS = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers' }
    )
    foreach ($ov in $overlayViews) {
        $ok = $null
        try { $ok = $ov.Hive.OpenSubKey($ov.Sub) } catch { $ok = $null }
        if ($null -eq $ok) { continue }
        try {
            foreach ($valName in @($ok.GetValueNames())) {
                if (-not $valName) { continue }
                $clsid = [string]$ok.GetValue($valName, '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                if ($clsid -notmatch '^\{[0-9A-Fa-f\-]{36}\}$') { continue }
                $dllRaw = Get-ShellExtClsidDll -Clsid $clsid -Views $views
                if (-not $dllRaw) { continue }
                $dllPath = ConvertTo-ShellExtDllPath -Raw $dllRaw
                if (-not $dllPath) { continue }
                if (Test-Path -LiteralPath $dllPath -ErrorAction SilentlyContinue) { continue }
                Add-Finding -Category 'ShellExt' -Name ('覆盖图标: ' + $valName.Trim()) `
                    -Target ('ShellIconOverlayIdentifiers\' + $valName.Trim()) `
                    -Detail ('资源管理器覆盖图标指向的 DLL 已不存在（{0}）—— 同步盘/网盘卸载残留，会让资源管理器反复加载失败' -f $dllPath) `
                    -Severity 'Medium' -RemoveKind 'RegValue' -RemoveData @{ PSPath = $ov.PS; Value = $valName } `
                    -Source ('ShellIconOverlayIdentifiers 值 {0} → CLSID {1} → DLL 缺失' -f $valName, $clsid)
            }
        } finally { $ok.Close() }
    }
}
# ════════════════════════ NETCONFIG（代理 / PAC 残留） ════════════════════════
# S3：VPN / 加速器 / 抓包工具卸载后，代理设置仍指向已经不在的本地端口或本地 PAC 文件，
# 表现为「浏览器打不开网页 / 设置里代理关不掉」。本模块只报告两类可确定的残留：
#   [S3-a] ProxyEnable=1 且 ProxyServer 只指向回环（127.0.0.1 / localhost / ::1），
#          且端口 200ms 内连不上（真死） -> Info，默认不勾选。
#   [S3-b] AutoConfigURL 指向不存在的本地 file:/// 文件，或指向连不上的回环 http 端口 -> Medium。
# 不探测任何非回环地址（不联网）；不做 Winsock LSP / HKCU\Network 持久映射 / WinHTTP。
# 删除走 RegValues（先导出 .reg 备份再删值）。

function Test-LocalTcpAlive {
    # 回环端口 200ms 探测。连上 = $true；拒绝/超时 = $false。只用于本机地址。
    param([string]$HostName, [int]$Port, [int]$TimeoutMs = 200)
    if ($Port -le 0 -or $Port -gt 65535) { return $false }
    if ([string]::IsNullOrWhiteSpace($HostName)) { return $false }
    $client = $null
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $iar = $client.BeginConnect($HostName, $Port, $null, $null)
        if (-not $iar.AsyncWaitHandle.WaitOne($TimeoutMs, $false)) { return $false }
        $client.EndConnect($iar)
        return $true
    } catch {
        return $false
    } finally {
        if ($null -ne $client) { try { $client.Close() } catch { } }
    }
}

function Test-IsLoopbackHost {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return $false }
    $n = $Name.Trim().Trim('[', ']').ToLowerInvariant()
    return ($n -eq '127.0.0.1' -or $n -eq 'localhost' -or $n -eq '::1')
}

function Get-ProxyServerEndpoints {
    # ProxyServer 形如 "127.0.0.1:7890" 或 "http=127.0.0.1:7890;https=127.0.0.1:7890;socks=127.0.0.1:1080"
    # -> @( @{ Host = '127.0.0.1'; Port = 7890 }, ... )
    param([string]$ProxyServer)
    $list = [System.Collections.Generic.List[object]]::new()
    if ([string]::IsNullOrWhiteSpace($ProxyServer)) { return $list.ToArray() }
    foreach ($part in ($ProxyServer -split ';')) {
        $s = $part.Trim()
        if (-not $s) { continue }
        $val = if ($s -match '=') { ($s -split '=', 2)[1] } else { $s }
        $val = $val.Trim().TrimEnd('/')
        if ($val -match '^\[([^\]]+)\]:(\d{1,5})$') {
            $list.Add(@{ Host = $Matches[1]; Port = [int]$Matches[2] })
        } elseif ($val -match '^(.+):(\d{1,5})$') {
            $list.Add(@{ Host = $Matches[1].Trim(); Port = [int]$Matches[2] })
        } elseif ($val -match '^([^:]+)$') {
            $list.Add(@{ Host = $val.Trim(); Port = 80 })
        }
    }
    return $list.ToArray()
}

function Get-PacLocalTarget {
    # AutoConfigURL -> 本机可判定的目标：
    #   file:///C:/x.pac 或 C:\x.pac   -> @{ Kind='file'; Path='C:\x.pac' }
    #   http://127.0.0.1:8080/x.pac    -> @{ Kind='loopback'; Host='127.0.0.1'; Port=8080 }
    # 远程 URL / 解析不出 -> $null（不联网探测）
    param([string]$AutoConfigUrl)
    if ([string]::IsNullOrWhiteSpace($AutoConfigUrl)) { return $null }
    $u = $AutoConfigUrl.Trim()
    if ($u -match '^file:///(.+)$') {
        $p = [System.Uri]::UnescapeDataString($Matches[1])
        if ($p -match '^[A-Za-z]:') { return @{ Kind = 'file'; Path = ($p -replace '/', '\') } }
        return @{ Kind = 'file'; Path = ('\\' + ($p -replace '/', '\')) }
    }
    if ($u -match '^[A-Za-z]:\\') { return @{ Kind = 'file'; Path = $u } }
    if ($u -match '^https?://(\[[^\]]+\]|[^/:]+)(?::(\d{1,5}))?') {
        $h = $Matches[1]
        $port = if ($Matches[2]) { [int]$Matches[2] } else { 80 }
        if (Test-IsLoopbackHost -Name $h) { return @{ Kind = 'loopback'; Host = $h.Trim('[', ']'); Port = $port } }
    }
    return $null
}

function Test-PacLocalDead {
    # 本地 PAC 目标是否失效（文件不存在 / 回环端口连不上）。远程地址返回 $null（不判定）
    param([string]$AutoConfigUrl)
    $t = Get-PacLocalTarget -AutoConfigUrl $AutoConfigUrl
    if ($null -eq $t) { return $null }
    if ($t.Kind -eq 'file') { return (-not (Test-Path -LiteralPath $t.Path -ErrorAction SilentlyContinue)) }
    return (-not (Test-LocalTcpAlive -HostName $t.Host -Port $t.Port))
}

function Test-LoopbackProxyDead {
    # ProxyServer 是否「全是回环且全部连不上」。混有非回环地址、或任一端口存活 -> $false（不报）
    param([string]$ProxyServer)
    $eps = @(Get-ProxyServerEndpoints -ProxyServer $ProxyServer)
    if ($eps.Count -eq 0) { return $false }
    foreach ($ep in $eps) { if (-not (Test-IsLoopbackHost -Name ([string]$ep.Host))) { return $false } }
    foreach ($ep in $eps) {
        if (Test-LocalTcpAlive -HostName ([string]$ep.Host) -Port ([int]$ep.Port)) { return $false }
    }
    return $true
}

function Invoke-ScanNetConfig {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    if (-not (Test-Path -Path $key)) { return }
    $p = Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue
    if ($null -eq $p) { return }

    $proxyEnable = 0
    try { $proxyEnable = [int]$p.ProxyEnable } catch { $proxyEnable = 0 }
    $proxyServer = [string]$p.ProxyServer
    if ($proxyEnable -eq 1 -and -not [string]::IsNullOrWhiteSpace($proxyServer)) {
        if (Test-LoopbackProxyDead -ProxyServer $proxyServer) {
            Add-Finding -Category 'NetConfig' -Name ('失效的本地代理: ' + $proxyServer) `
                -Target ($key + ' (ProxyEnable / ProxyServer)') `
                -Detail ('系统代理仍开启并指向本机端口，但该端口没有程序在监听 —— 通常是 VPN / 加速器 / 抓包工具退出或卸载后的残留，浏览器会因此打不开网页。若仍在使用代理软件，请保留此项') `
                -Severity 'Info' -RemoveKind 'RegValues' `
                -RemoveData @{ PSPath = $key; Values = @('ProxyEnable', 'ProxyServer') } `
                -Source ('ProxyEnable=1 且 ProxyServer={0} 回环端口探测无响应（200ms）' -f $proxyServer)
        }
    }

    $pac = [string]$p.AutoConfigURL
    if (-not [string]::IsNullOrWhiteSpace($pac)) {
        $dead = Test-PacLocalDead -AutoConfigUrl $pac
        if ($dead -eq $true) {
            $isFile = $pac.Trim() -match '^file:///|^[A-Za-z]:\\'
            $what = if ($isFile) { '本地 PAC 文件已不存在' } else { 'PAC 地址指向的本机端口没有程序在监听' }
            Add-Finding -Category 'NetConfig' -Name ('失效的自动代理脚本 (PAC): ' + $pac) `
                -Target ($key + ' (AutoConfigURL)') `
                -Detail ($what + ' —— 通常是代理工具卸载后的残留，浏览器每次启动都会尝试加载失败') `
                -Severity 'Medium' -RemoveKind 'RegValues' `
                -RemoveData @{ PSPath = $key; Values = @('AutoConfigURL') } `
                -Source ('AutoConfigURL={0} 本地判定失效' -f $pac)
        }
    }
}
# ════════════════════════════ [M3] UWP / APPX ORPHAN AUDIT (按需 · 只读) ════════════════════════════
# 不进入 $scanModules，默认全量扫描耗时不受影响（由 -Action appx / 体检页按钮按需触发）。
# 管理员用 Get-AppxPackage -AllUsers；非管理员降级为当前用户并明确标注。
# 枚举失败逐项跳过，不抛异常中断；Microsoft.* / Windows.* 系统包白名单；
# WSL vhdx 仅提示不删除；全程只读，GUI 只提供「打开目录」。

function Test-AppxSystemPackage {
    param([string]$Name)
    if (-not $Name) { return $false }
    return ($Name -match '^(Microsoft\.|Windows\.|MicrosoftWindows\.)')
}

function Get-AppxVhdxHints {
    # 只看两处常见位置的一层 *.vhdx，不递归整个包目录（避免 10s 预算被撑爆）
    param([string]$InstallLocation, [string]$PackageFamilyName)
    $hits = New-Object System.Collections.Generic.List[string]
    $dirs = @()
    if ($InstallLocation -and (Test-Path -LiteralPath $InstallLocation -ErrorAction SilentlyContinue)) { $dirs += $InstallLocation }
    if ($PackageFamilyName) {
        $local = Get-SafeFolderPath -Name 'LocalAppData'
        $state = Join-Path (Join-Path $local 'Packages') (Join-Path $PackageFamilyName 'LocalState')
        if (Test-Path -LiteralPath $state -ErrorAction SilentlyContinue) { $dirs += $state }
    }
    foreach ($d in $dirs) {
        try {
            foreach ($f in [System.IO.Directory]::EnumerateFiles($d, '*.vhdx', [System.IO.SearchOption]::TopDirectoryOnly)) {
                [void]$hits.Add($f)
            }
        } catch { }
    }
    return $hits.ToArray()
}

function Get-AppxPackages {
    # -Entries / -PackagesRoot / -OrphanNames 仅供测试注入，生产调用不传
    param([switch]$AllUsers, [object[]]$Entries = $null, [string]$PackagesRoot = $null, [string[]]$OrphanNames = $null)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $admin = Test-IsAdmin
    $wantAll = [bool]$AllUsers -and $admin
    $degraded = $false
    $reason = ''
    $errors = New-Object System.Collections.Generic.List[string]
    if ([bool]$AllUsers -and -not $admin) {
        $degraded = $true
        $reason = 'NotAdministrator'
    }
    $raw = @()
    if ($null -ne $Entries) {
        $raw = @($Entries)
    } else {
        try {
            if ($wantAll) { $raw = @(Get-AppxPackage -AllUsers -ErrorAction Stop) }
            else { $raw = @(Get-AppxPackage -ErrorAction Stop) }
        } catch {
            $errors.Add($_.Exception.Message)
            if ($wantAll) {
                # -AllUsers 枚举失败 -> 降级当前用户，不中断
                $degraded = $true
                $reason = 'AllUsersFailed'
                try { $raw = @(Get-AppxPackage -ErrorAction Stop) } catch { $errors.Add($_.Exception.Message); $raw = @() }
            }
        }
    }
    $families = @{}
    $packages = New-Object System.Collections.Generic.List[object]
    $whitelisted = 0
    foreach ($p in $raw) {
        if ($null -eq $p) { continue }
        $name = [string]$p.Name
        $family = [string]$p.PackageFamilyName
        if ($family) { $families[$family] = $true }
        $isSystem = Test-AppxSystemPackage -Name $name
        if ($isSystem) { $whitelisted++; continue }
        $loc = [string]$p.InstallLocation
        $vhdx = @(Get-AppxVhdxHints -InstallLocation $loc -PackageFamilyName $family)
        [void]$packages.Add([pscustomobject]@{
            Name = $name
            PackageFullName = [string]$p.PackageFullName
            PackageFamilyName = $family
            Publisher = [string]$p.Publisher
            InstallLocation = $loc
            Installed = [bool]($loc -and (Test-Path -LiteralPath $loc -ErrorAction SilentlyContinue))
            HasVhdx = ($vhdx.Count -gt 0)
            VhdxPaths = $vhdx
        })
    }
    # 对账 %LOCALAPPDATA%\Packages\<PackageFamilyName>：存在目录但无已安装包 -> 孤儿目录（只提示）
    $orphans = New-Object System.Collections.Generic.List[object]
    $pkgRoot = if ($PackagesRoot) { $PackagesRoot } else { Join-Path (Get-SafeFolderPath -Name 'LocalAppData') 'Packages' }
    if ($null -ne $OrphanNames) {
        foreach ($n in @($OrphanNames)) {
            if ($families.ContainsKey([string]$n)) { continue }
            [void]$orphans.Add([pscustomobject]@{ Name = [string]$n; Path = (Join-Path $pkgRoot ([string]$n)); HasVhdx = $false; VhdxPaths = @() })
        }
    } elseif (Test-Path -LiteralPath $pkgRoot -ErrorAction SilentlyContinue) {
        try {
            foreach ($d in [System.IO.Directory]::EnumerateDirectories($pkgRoot, '*', [System.IO.SearchOption]::TopDirectoryOnly)) {
                $fn = Split-Path $d -Leaf
                if ($families.ContainsKey($fn)) { continue }
                $vhdx = @(Get-AppxVhdxHints -InstallLocation '' -PackageFamilyName $fn)
                [void]$orphans.Add([pscustomobject]@{
                    Name = $fn; Path = $d; HasVhdx = ($vhdx.Count -gt 0); VhdxPaths = $vhdx
                })
            }
        } catch { $errors.Add($_.Exception.Message) }
    }
    $sw.Stop()
    return [pscustomobject]@{
        Admin = $admin
        Scope = $(if ($wantAll) { 'AllUsers' } else { 'CurrentUser' })
        Degraded = $degraded
        DegradeReason = $reason
        Total = $raw.Count
        ThirdParty = $packages.Count
        Whitelisted = $whitelisted
        Orphans = $orphans.Count
        Packages = $packages.ToArray()
        OrphanDirs = $orphans.ToArray()
        Errors = $errors.ToArray()
        Elapsed = [math]::Round($sw.Elapsed.TotalSeconds, 2)
    }
}

function Show-AppxReport {
    param([hashtable]$L, $Result = $null)
    if ($null -eq $Result) { $Result = Get-AppxPackages -AllUsers }
    $scopeLbl = if ([string]$Result.Scope -eq 'AllUsers') { [string]$L.AppxScopeAll } else { [string]$L.AppxScopeUser }
    Write-Host ([string]$L.AppxTitle) -ForegroundColor Cyan
    Write-Host (([string]$L.AppxSummary) -f $scopeLbl, [int]$Result.Total, [int]$Result.ThirdParty, [int]$Result.Whitelisted, [int]$Result.Orphans, [double]$Result.Elapsed) -ForegroundColor Cyan
    if ([bool]$Result.Degraded) {
        $msg = if ([string]$Result.DegradeReason -eq 'AllUsersFailed') { [string]$L.AppxDegradedFail } else { [string]$L.AppxDegradedAdmin }
        Write-Host ('  ! ' + $msg) -ForegroundColor Yellow
    }
    foreach ($e in @($Result.Errors)) { Write-Host ('  ! ' + $e) -ForegroundColor DarkGray }
    Write-Host ''
    Write-Host ([string]$L.AppxThirdPartyTitle) -ForegroundColor Cyan
    if (@($Result.Packages).Count -eq 0) {
        Write-Host ('  ' + [string]$L.AppxNone) -ForegroundColor DarkGray
    } else {
        foreach ($p in @($Result.Packages)) {
            Write-Host ('  · ' + [string]$p.Name + '  [' + [string]$p.Publisher + ']') -ForegroundColor White
            if ([string]$p.InstallLocation) { Write-Host ('      ' + [string]$p.InstallLocation) -ForegroundColor DarkGray }
            if ([bool]$p.HasVhdx) { Write-Host ('      ! ' + [string]$L.AppxVhdxHint) -ForegroundColor Yellow }
        }
    }
    Write-Host ''
    Write-Host ([string]$L.AppxOrphanTitle) -ForegroundColor Cyan
    if (@($Result.OrphanDirs).Count -eq 0) {
        Write-Host ('  ' + [string]$L.AppxOrphanNone) -ForegroundColor DarkGray
    } else {
        foreach ($o in @($Result.OrphanDirs)) {
            Write-Host ('  · ' + [string]$o.Name + '  ->  ' + [string]$o.Path) -ForegroundColor Yellow
            if ([bool]$o.HasVhdx) { Write-Host ('      ! ' + [string]$L.AppxVhdxHint) -ForegroundColor Yellow }
        }
    }
    Write-Host ''
    Write-Host ([string]$L.AppxDisclaimer) -ForegroundColor DarkGray
}

function Invoke-FlowAppx {
    param([hashtable]$L)
    # [M3] CLI 等价入口：按需只读审计，不写 findings、不清理
    $spinnerHandle = Start-ScanSpinner -Text ([string]$L.AppxBusy)
    try { $res = Get-AppxPackages -AllUsers } finally { Stop-ScanSpinner -Handle $spinnerHandle }
    Show-AppxReport -L $L -Result $res
}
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

# ════════════════════════ REMOVAL ENGINE ════════════════════════

function Remove-SelectedFindings {
    param([object[]]$Selected, [hashtable]$L, [scriptblock]$Progress = $null, [switch]$RestorePoint)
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

# ════════════════════════ FLOWS ════════════════════════

# [M11] Serial = $true 表示模块依赖 WMI / 服务 / 系统级查询，必须串行执行；
# 其余纯文件 / 注册表模块在 2-4 路并发 runspace 中执行，各自写本 runspace 的
# $script:findings，主线程合并结果（-NoParallel 可整体回退串行）。
$scanModules = @(
    @{ Name = 'Path';      Fn = { Invoke-ScanPath } },
    @{ Name = 'EnvVars';   Fn = { Invoke-ScanEnvVars } },
    @{ Name = 'Folders';   Fn = { Invoke-ScanFolders } },
    @{ Name = 'Services';  Fn = { Invoke-ScanServices }; Serial = $true },
    @{ Name = 'Startup';   Fn = { Invoke-ScanStartup } },
    @{ Name = 'Tasks';     Fn = { Invoke-ScanTasks }; Serial = $true },
    @{ Name = 'Uninstall'; Fn = { Invoke-ScanUninstall } },
    @{ Name = 'AppPaths';  Fn = { Invoke-ScanAppPaths } },
    @{ Name = 'Shortcuts'; Fn = { Invoke-ScanShortcuts } },
    @{ Name = 'Firewall';  Fn = { Invoke-ScanFirewall }; Serial = $true },
    @{ Name = 'Defender';  Fn = { Invoke-ScanDefender }; AdminExtra = $true; Serial = $true },
    @{ Name = 'Certs';     Fn = { Invoke-ScanCerts } },
    @{ Name = 'IFEO';      Fn = { Invoke-ScanIFEO }; AdminExtra = $true },
    @{ Name = 'NativeMsg'; Fn = { Invoke-ScanNativeMsg } },
    @{ Name = 'Protocols'; Fn = { Invoke-ScanProtocols } },
    @{ Name = 'VendorReg'; Fn = { Invoke-ScanVendorReg } },
    @{ Name = 'Docker';    Fn = { Invoke-ScanDocker }; Serial = $true },
    @{ Name = 'WSL';       Fn = { Invoke-ScanWSL }; Serial = $true },
    @{ Name = 'BrowserExt'; Fn = { Invoke-ScanBrowserExt } },
    @{ Name = 'CnVendor';  Fn = { Invoke-ScanCnVendor }; Serial = $true },
    @{ Name = 'ShellExt';  Fn = { Invoke-ScanShellExt } },
    @{ Name = 'NetConfig'; Fn = { Invoke-ScanNetConfig } }
)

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
    # 整批回滚：统一委托给 [M6] 回滚核心（注册表 / 计划任务 / PATH / 环境变量 / 服务 / 防火墙）
    param([string]$Dir, [scriptblock]$Progress = $null)
    return Invoke-WtBackupRollbackCore -Dir $Dir -Progress $Progress
}
# ════════════════════════ [M6] 回滚闭环补全 ════════════════════════
# 备份目录除了 .reg / .xml / PATH_*.txt 外，另存结构化清单：
#   services_manifest.json  服务启动类型 / 可执行路径 / 依赖（回滚不自动拉起服务）
#   firewall_rules.json     防火墙规则完整字段（回滚用 New-NetFirewallRule 回建）
#   env_manifest.json       PATH 之外的环境变量条目（回滚按条目写回）
# 旧备份目录没有这些清单时，仍按原逻辑回滚（.reg / 计划任务 / PATH），完全兼容。

function Write-WtBackupManifest {
    param([string]$Dir, [string]$Name, [object[]]$Items)
    if ([string]::IsNullOrWhiteSpace($Dir) -or [string]::IsNullOrWhiteSpace($Name)) { return $false }
    if ($null -eq $Items -or $Items.Count -eq 0) { return $false }
    try {
        $json = @($Items) | ConvertTo-Json -Depth 5
        [System.IO.File]::WriteAllText((Join-Path $Dir $Name), $json, (New-Object System.Text.UTF8Encoding($false)))
        return $true
    } catch { return $false }
}

function Get-WtBackupManifest {
    param([string]$Dir, [string]$Name)
    $path = Join-Path $Dir $Name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return @() }
    try {
        $raw = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -eq $raw) { return @() }
        return @($raw | ForEach-Object { $_ })
    } catch { return @() }
}

function Get-WtServiceStartArg {
    # Win32_Service.StartMode -> sc.exe start= 参数
    param([string]$StartMode)
    switch (([string]$StartMode).ToLowerInvariant()) {
        'auto'    { return 'auto' }
        'manual'  { return 'demand' }
        'disabled' { return 'disabled' }
        'boot'    { return 'boot' }
        'system'  { return 'system' }
        default   { return 'demand' }
    }
}

function Get-WtFirewallRebuildParams {
    # 把 firewall_rules.json 的一条记录映射成 New-NetFirewallRule 的 splat 参数。
    # 只保留非空字段；Profile / InterfaceType 拆成数组；Program 与 ServiceName 互斥。
    param([object]$Rule)
    if ($null -eq $Rule) { return @{} }
    $p = @{}
    $textFields = @{
        Name = 'Name'; DisplayName = 'DisplayName'; Description = 'Description'
        Direction = 'Direction'; Action = 'Action'; Protocol = 'Protocol'
        LocalPort = 'LocalPort'; RemotePort = 'RemotePort'
        LocalAddress = 'LocalAddress'; RemoteAddress = 'RemoteAddress'
        Program = 'Program'; Group = 'Group'; EdgeTraversalPolicy = 'EdgeTraversalPolicy'
    }
    foreach ($k in $textFields.Keys) {
        $v = [string]$Rule.($textFields[$k])
        if (-not [string]::IsNullOrWhiteSpace($v) -and $v -ne 'Any' -and $v -ne '*') {
            # Protocol=Any / Port=Any 属于通配值，不传可让 New-NetFirewallRule 采用默认 Any
            if ($k -eq 'Protocol' -and $v -eq 'Any') { continue }
            if (($k -eq 'LocalPort' -or $k -eq 'RemotePort' -or $k -eq 'LocalAddress' -or $k -eq 'RemoteAddress') -and $v -eq '*') { continue }
            if ($k -eq 'Program' -and (-not [string]::IsNullOrWhiteSpace([string]$Rule.ServiceName))) { continue }
            $p[$k] = $v
        }
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$Rule.ServiceName)) { $p['Service'] = [string]$Rule.ServiceName }
    $en = [string]$Rule.Enabled
    if ($en -match '^(True|1|Enabled)$') { $p['Enabled'] = 'True' }
    elseif ($en -match '^(False|0|Disabled)$') { $p['Enabled'] = 'False' }
    foreach ($multi in @('Profile', 'InterfaceType')) {
        $v = [string]$Rule.$multi
        if ([string]::IsNullOrWhiteSpace($v) -or $v -eq 'Any') { continue }
        $parts = @($v -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne 'Any' })
        if ($parts.Count -gt 0) { $p[$multi] = $parts }
    }
    return $p
}

function Get-WtEnvVarRestorePlan {
    # PATH 之外环境变量按条目还原；Path 交给 PATH_*.txt 整串还原，避免互相覆盖
    param([object[]]$Entries)
    $plan = [System.Collections.Generic.List[object]]::new()
    $seen = @{}
    foreach ($e in @($Entries)) {
        if ($null -eq $e) { continue }
        $scope = [string]$e.Scope
        $name = [string]$e.Name
        if ($scope -notin @('Machine', 'User')) { continue }
        if ([string]::IsNullOrWhiteSpace($name) -or $name -ieq 'Path') { continue }
        $key = $scope + '|' + $name.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        [void]$plan.Add([pscustomobject]@{
            Scope = $scope
            Name  = $name
            Value = [string]$e.Value
            Kind  = if ([string]$e.Kind -eq 'String') { 'String' } else { 'ExpandString' }
        })
    }
    return $plan.ToArray()
}

function Restore-WtEnvVarEntries {
    param([string]$Dir, [scriptblock]$Progress = $null)
    $ok = 0; $fail = 0
    $entries = Get-WtEnvVarRestorePlan -Entries (Get-WtBackupManifest -Dir $Dir -Name 'env_manifest.json')
    foreach ($e in $entries) {
        try {
            $subKey = if ($e.Scope -eq 'Machine') { 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' } else { 'Environment' }
            $root = if ($e.Scope -eq 'Machine') { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }
            $key = $root.OpenSubKey($subKey, $true)
            if ($null -eq $key) { throw 'env key missing' }
            try {
                $kind = if ($e.Kind -eq 'String') { [Microsoft.Win32.RegistryValueKind]::String } else { [Microsoft.Win32.RegistryValueKind]::ExpandString }
                $key.SetValue($e.Name, $e.Value, $kind)
            } finally { $key.Close() }
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   env ' + $e.Scope + ': ' + $e.Name) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL env ' + $e.Scope + ': ' + $e.Name) } }
        }
    }
    return @{ Ok = $ok; Fail = $fail }
}

function Restore-WtServiceConfigs {
    # 只还原服务项与启动配置，绝不 Start-Service（避免回滚时意外拉起服务）
    param([string]$Dir, [scriptblock]$Progress = $null)
    $ok = 0; $fail = 0
    $services = Get-WtBackupManifest -Dir $Dir -Name 'services_manifest.json'
    foreach ($s in $services) {
        $name = [string]$s.Name
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        try {
            $startArg = Get-WtServiceStartArg -StartMode ([string]$s.StartMode)
            $exists = $null
            try { $exists = Get-CimInstance Win32_Service -Filter ("Name='{0}'" -f ($name -replace "'", "''")) -ErrorAction Stop } catch { $exists = $null }
            if ($null -eq $exists) {
                $binPath = [string]$s.PathName
                if ([string]::IsNullOrWhiteSpace($binPath)) { throw 'no ImagePath in manifest' }
                & sc.exe create $name ("binPath= " + $binPath) ("start= " + $startArg) | Out-Null
                if ($LASTEXITCODE -ne 0) { throw ('sc create exit ' + $LASTEXITCODE) }
            } else {
                & sc.exe config $name ("start= " + $startArg) | Out-Null
                if ($LASTEXITCODE -ne 0) { throw ('sc config start exit ' + $LASTEXITCODE) }
            }
            $binPath = [string]$s.PathName
            if (-not [string]::IsNullOrWhiteSpace($binPath)) {
                & sc.exe config $name ("binPath= " + $binPath) | Out-Null
                if ($LASTEXITCODE -ne 0) { throw ('sc config binPath exit ' + $LASTEXITCODE) }
            }
            $deps = @($s.Dependencies | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) })
            if ($deps.Count -gt 0) {
                & sc.exe config $name ("depend= " + ($deps -join '/')) | Out-Null
            }
            $display = [string]$s.DisplayName
            if (-not [string]::IsNullOrWhiteSpace($display)) {
                & sc.exe config $name ('displayName= "' + ($display -replace '"', '\"') + '"') | Out-Null
            }
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   service ' + $name) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL service ' + $name + ' - ' + $_.Exception.Message) } }
        }
    }
    return @{ Ok = $ok; Fail = $fail }
}

function Restore-WtFirewallRules {
    param([string]$Dir, [scriptblock]$Progress = $null)
    $ok = 0; $fail = 0
    $rules = Get-WtBackupManifest -Dir $Dir -Name 'firewall_rules.json'
    foreach ($r in $rules) {
        $name = [string]$r.Name
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        try {
            $existing = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
            if ($existing) {
                $ok++
                if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   firewall ' + $name + ' (exists)') } }
                continue
            }
            $params = Get-WtFirewallRebuildParams -Rule $r
            New-NetFirewallRule @params -ErrorAction Stop | Out-Null
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   firewall ' + $name) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL firewall ' + $name + ' - ' + $_.Exception.Message) } }
        }
    }
    return @{ Ok = $ok; Fail = $fail }
}

function Invoke-WtBackupRollbackCore {
    # 统一回滚核心：CLI (-Action restore / snapshot)、GUI「恢复备份」与「回滚中心」共用
    # 兼容旧备份：没有 *.json 清单时只做传统的 .reg / 计划任务 / PATH 还原
    param([string]$Dir, [scriptblock]$Progress = $null)
    $ok = 0; $fail = 0
    if ([string]::IsNullOrWhiteSpace($Dir) -or -not (Test-Path -LiteralPath $Dir)) {
        return [pscustomobject]@{ Ok = 0; Fail = 1; Detail = 'missing-dir' }
    }
    # 1. 导入所有 .reg（含注册表键、环境变量值、服务键 service_*.reg）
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
    # 2. 计划任务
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
    # 3. PATH（整串还原）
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
    # 4. PATH 之外的环境变量（按条目）
    $r = Restore-WtEnvVarEntries -Dir $Dir -Progress $Progress
    $ok += [int]$r.Ok; $fail += [int]$r.Fail
    # 5. 服务配置（不自动拉起服务）
    $r = Restore-WtServiceConfigs -Dir $Dir -Progress $Progress
    $ok += [int]$r.Ok; $fail += [int]$r.Fail
    # 6. 防火墙规则回建
    $r = Restore-WtFirewallRules -Dir $Dir -Progress $Progress
    $ok += [int]$r.Ok; $fail += [int]$r.Fail
    return [pscustomobject]@{ Ok = $ok; Fail = $fail }
}
# ════════════════════════════ HEALTH CHECK (C2) ════════════════════════════
# [WinTrash-CN][C2] 一键体检：把扫描结果分成三步（基础清理 / 深度清理 / 安全审计）
# 本模块只做「分组 + 风险评级」，不写 console —— GUI 与 CLI 共用同一套逻辑。

function Get-HealthSteps {
    # 三步体检的定义（分类 -> 步骤）。改这里 = 改体检的分组策略。
    return @(
        [pscustomobject]@{
            Id = 'basic'
            Categories = @('Folders', 'Firewall', 'Startup', 'Shortcuts', 'AppPaths')
            Risk = 'Low'
            Cleanable = $true
        }
        [pscustomobject]@{
            Id = 'deep'
            Categories = @('Uninstall', 'CnVendor', 'VendorReg', 'BrowserExt', 'Path', 'EnvVars', 'Docker', 'WSL')
            Risk = 'Medium'
            Cleanable = $true
        }
        [pscustomobject]@{
            Id = 'audit'
            Categories = @('IFEO', 'Defender', 'NativeMsg', 'Protocols', 'Tasks', 'Services', 'Certs')
            Risk = 'High'
            Cleanable = $false
        }
    )
}

function Get-HealthStepItems {
    param($Step, [object[]]$Items)
    if ($null -eq $Step) { return @() }
    $set = @{}
    foreach ($c in @($Step.Categories)) { $set[[string]$c] = $true }
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($it in @($Items)) {
        if ($null -eq $it) { continue }
        if ($set.ContainsKey([string]$it.Category)) { [void]$out.Add($it) }
    }
    return $out.ToArray()
}

function Get-HealthStepSummary {
    param($Step, [object[]]$Items)
    $list = @(Get-HealthStepItems -Step $Step -Items $Items)
    $size = 0.0
    $high = 0; $medium = 0; $info = 0; $removable = 0
    foreach ($it in $list) {
        $size += [double]$it.SizeMB
        $sev = [string]$it.Severity
        if ($sev -eq 'High') { $high++ } elseif ($sev -eq 'Medium') { $medium++ } else { $info++ }
        if ([string]$it.RemoveKind -ne 'None') { $removable++ }
    }
    return [pscustomobject]@{
        Id = [string]$Step.Id
        Risk = [string]$Step.Risk
        Cleanable = [bool]$Step.Cleanable
        Count = $list.Count
        SizeMB = [math]::Round($size, 1)
        High = $high
        Medium = $medium
        Info = $info
        Removable = $removable
        Categories = @($Step.Categories)
        Items = $list
    }
}

function Get-HealthReport {
    param([object[]]$Items)
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($s in @(Get-HealthSteps)) {
        [void]$out.Add((Get-HealthStepSummary -Step $s -Items $Items))
    }
    return $out.ToArray()
}

function Get-HealthRiskLabel {
    # 语言无关的兜底：GUI / CLI 各自传自己的语言表进来
    param([string]$Risk, [hashtable]$L)
    if ($null -ne $L) {
        if ($Risk -eq 'Low' -and $L.ContainsKey('HealthRiskLow')) { return [string]$L.HealthRiskLow }
        if ($Risk -eq 'Medium' -and $L.ContainsKey('HealthRiskMedium')) { return [string]$L.HealthRiskMedium }
        if ($Risk -eq 'High' -and $L.ContainsKey('HealthRiskHigh')) { return [string]$L.HealthRiskHigh }
    }
    return $Risk
}

function Get-HealthStepTitle {
    param($Step, [hashtable]$L)
    $id = [string]$Step.Id
    if ($null -ne $L) {
        if ($id -eq 'basic' -and $L.ContainsKey('HealthBasic')) { return [string]$L.HealthBasic }
        if ($id -eq 'deep' -and $L.ContainsKey('HealthDeep')) { return [string]$L.HealthDeep }
        if ($id -eq 'audit' -and $L.ContainsKey('HealthAudit')) { return [string]$L.HealthAudit }
    }
    return $id
}

function Get-HealthStepDesc {
    param($Step, [hashtable]$L)
    $id = [string]$Step.Id
    if ($null -ne $L) {
        if ($id -eq 'basic' -and $L.ContainsKey('HealthBasicDesc')) { return [string]$L.HealthBasicDesc }
        if ($id -eq 'deep' -and $L.ContainsKey('HealthDeepDesc')) { return [string]$L.HealthDeepDesc }
        if ($id -eq 'audit' -and $L.ContainsKey('HealthAuditDesc')) { return [string]$L.HealthAuditDesc }
    }
    return ''
}

# ════════════════════════════ [M9] 0–100 清洁度评分与趋势 ════════════════════════════
# 权重公开、可解释；只依据当前扫描结果，不编造释放体积。
# 规则：
#   1) 安全审计类（IFEO/Defender/NativeMsg/Protocols/Tasks/Services/Certs）每条 -3，上限 25
#   2) 其余高危项每条 -2，上限 30
#   3) 其余中危项每条 -1，上限 15
#   4) 残留体积超过 500 MB，每 500 MB -2，上限 10
#   5) 可清理项超过 20 条，每 5 条 -1，上限 10
function Get-HealthScore {
    param([object[]]$Items)
    $auditCats = @('IFEO', 'Defender', 'NativeMsg', 'Protocols', 'Tasks', 'Services', 'Certs')
    $auditHigh = 0; $auditMed = 0; $high = 0; $med = 0
    $sizeMB = 0.0; $removable = 0; $count = 0
    foreach ($it in @($Items)) {
        if ($null -eq $it) { continue }
        $count++
        $sizeMB += [double]$it.SizeMB
        if ([string]$it.RemoveKind -ne 'None') { $removable++ }
        $sev = [string]$it.Severity
        if ($auditCats -contains [string]$it.Category) {
            if ($sev -eq 'High') { $auditHigh++ } elseif ($sev -eq 'Medium') { $auditMed++ }
        } elseif ($sev -eq 'High') { $high++ }
        elseif ($sev -eq 'Medium') { $med++ }
    }
    $details = New-Object System.Collections.Generic.List[object]
    $pAudit = [math]::Min(25, 3 * ($auditHigh + $auditMed))
    $pHigh = [math]::Min(30, 2 * $high)
    $pMed = [math]::Min(15, 1 * $med)
    $pSize = if ($sizeMB -gt 500) { [math]::Min(10, 2 * [int][math]::Floor($sizeMB / 500.0)) } else { 0 }
    $pRem = if ($removable -gt 20) { [math]::Min(10, [int][math]::Floor(($removable - 20) / 5.0)) } else { 0 }
    if ($pAudit -gt 0) { [void]$details.Add([pscustomobject]@{ Id = 'AuditItems'; Count = ($auditHigh + $auditMed); Points = $pAudit }) }
    if ($pHigh -gt 0) { [void]$details.Add([pscustomobject]@{ Id = 'HighItems'; Count = $high; Points = $pHigh }) }
    if ($pMed -gt 0) { [void]$details.Add([pscustomobject]@{ Id = 'MediumItems'; Count = $med; Points = $pMed }) }
    if ($pSize -gt 0) { [void]$details.Add([pscustomobject]@{ Id = 'LargeSize'; Count = [math]::Round($sizeMB, 1); Points = $pSize }) }
    if ($pRem -gt 0) { [void]$details.Add([pscustomobject]@{ Id = 'ManyRemovable'; Count = $removable; Points = $pRem }) }
    $penalty = $pAudit + $pHigh + $pMed + $pSize + $pRem
    $score = [math]::Max(0, 100 - $penalty)
    $grade = if ($score -ge 90) { 'A' } elseif ($score -ge 70) { 'B' } elseif ($score -ge 50) { 'C' } else { 'D' }
    return [pscustomobject]@{
        Score = [int]$score; Grade = [string]$grade; Penalty = [int]$penalty
        Details = $details.ToArray(); Count = $count; High = ($auditHigh + $auditMed + $high)
        Medium = ($auditMed + $med); SizeMB = [math]::Round($sizeMB, 1); Removable = $removable
    }
}

function Get-HealthScoreDetailLabel {
    param([string]$Id, [hashtable]$L)
    $key = switch ($Id) {
        'AuditItems'    { 'HealthScoreAuditItems' }
        'HighItems'     { 'HealthScoreHighItems' }
        'MediumItems'   { 'HealthScoreMediumItems' }
        'LargeSize'     { 'HealthScoreLargeSize' }
        'ManyRemovable' { 'HealthScoreManyRemovable' }
        default         { '' }
    }
    if ($key -and $null -ne $L -and $L.ContainsKey($key)) { return [string]$L[$key] }
    return $Id
}

function Get-ScanHistoryTrend {
    # 读取最近 Max 次扫描记录；旧版文件缺 Count/SizeMB/High/Score 时兼容（Score=$null, Legacy=$true）
    param([int]$Max = 12, [string]$Root = $null)
    if (-not $Root) { $Root = Join-Path (Get-WtDataDir) 'ScanHistory' }
    if (-not (Test-Path -LiteralPath $Root -ErrorAction SilentlyContinue)) { return @() }
    $files = @(Get-ChildItem -LiteralPath $Root -Filter 'scan_*.json' -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First ([int]$Max))
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($f in $files) {
        try {
            $raw = Get-Content -LiteralPath $f.FullName -Raw | ConvertFrom-Json
            $ids = @($raw.Ids)
            $props = $raw.PSObject.Properties
            $legacy = ($props.Match('Score').Count -eq 0)
            $cnt = if ($props.Match('Count').Count -gt 0) { [int]$raw.Count } else { $ids.Count }
            $mb = if ($props.Match('SizeMB').Count -gt 0) { [double]$raw.SizeMB } else { 0.0 }
            $hi = if ($props.Match('High').Count -gt 0) { [int]$raw.High } else { 0 }
            $sc = if ($legacy) { $null } else { [int]$raw.Score }
            [void]$rows.Add([pscustomobject]@{ Date = [string]$raw.Date; Count = $cnt; SizeMB = $mb; High = $hi; Score = $sc; Legacy = $legacy })
        } catch { }
    }
    $rows.Reverse()
    return $rows.ToArray()
}

function Get-CleanBattleReport {
    # [M9] 清理战报：只从 cleanup.log 汇总「清理项数 + 批次数」，不编造释放体积
    # （回收站 / 覆盖 / 同一路径多次清理都会让体积相加失真）
    param([string]$Root = $null)
    if (-not $Root) { $Root = Join-Path (Get-WtDataDir) 'WinTrashBackups' }
    $ok = 0; $fail = 0; $batches = 0; $last = ''
    if (Test-Path -LiteralPath $Root -ErrorAction SilentlyContinue) {
        try {
            foreach ($d in (Get-ChildItem -LiteralPath $Root -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)) {
                $logPath = Join-Path $d.FullName 'cleanup.log'
                if (-not (Test-Path -LiteralPath $logPath)) { continue }
                $batches++
                if (-not $last) { $last = [string]$d.Name }
                foreach ($line in (Get-Content -LiteralPath $logPath -ErrorAction SilentlyContinue)) {
                    if ($line -match '^OK\s+\[') { $ok++ }
                    elseif ($line -match '^FAIL\s+\[') { $fail++ }
                }
            }
        } catch { }
    }
    return [pscustomobject]@{ Batches = $batches; Ok = $ok; Fail = $fail; LastBatch = $last }
}

function Show-HealthScoreReport {
    param([hashtable]$L, $Score = $null, $Trend = $null, $Battle = $null)
    if ($null -eq $Score) { $Score = Get-HealthScore -Items @($script:findings) }
    if ($null -eq $Trend) { $Trend = @(Get-ScanHistoryTrend -Max 12) }
    if ($null -eq $Battle) { $Battle = Get-CleanBattleReport }
    $gradeKey = 'HealthGrade' + [string]$Score.Grade
    $gradeLbl = if ($L.ContainsKey($gradeKey)) { [string]$L[$gradeKey] } else { [string]$Score.Grade }
    Write-Host ''
    Write-Host ([string]$L.HealthScoreTitle) -ForegroundColor Cyan
    Write-Host (([string]$L.HealthScoreLine) -f [int]$Score.Score, $gradeLbl, [int]$Score.Count, [double]$Score.SizeMB) -ForegroundColor Cyan
    foreach ($d in @($Score.Details)) {
        Write-Host ('  - ' + (Get-HealthScoreDetailLabel -Id ([string]$d.Id) -L $L) + ': -' + [int]$d.Points) -ForegroundColor DarkGray
    }
    if (@($Score.Details).Count -eq 0) { Write-Host ('  ' + [string]$L.HealthScoreClean) -ForegroundColor Green }
    Write-Host ''
    Write-Host ([string]$L.HealthTrendTitle) -ForegroundColor Cyan
    if (@($Trend).Count -eq 0) {
        Write-Host ('  ' + [string]$L.HealthTrendEmpty) -ForegroundColor DarkGray
    } else {
        foreach ($r in @($Trend)) {
            $sc = if ($null -eq $r.Score) { [string]$L.HealthTrendLegacy } else { ('{0}' -f [int]$r.Score) }
            Write-Host (('  {0,-18} score {1,-4} | {2,4} items | {3,8:N1} MB | High {4}') -f [string]$r.Date, $sc, [int]$r.Count, [double]$r.SizeMB, [int]$r.High) -ForegroundColor Gray
        }
    }
    Write-Host ''
    Write-Host ([string]$L.HealthBattleTitle) -ForegroundColor Cyan
    Write-Host (([string]$L.HealthBattleLine) -f [int]$Battle.Batches, [int]$Battle.Ok, [int]$Battle.Fail) -ForegroundColor Gray
    Write-Host ([string]$L.HealthBattleNote) -ForegroundColor DarkGray
}
# ════════════════════════ [S5] 规则编辑器模型（纯逻辑，GUI 与测试共用） ════════════════════════
# 编辑器状态 = 厂商列表（含内置/自定义/覆盖/禁用标记）+ 每个厂商的在场判定字段与规则表。
# 保存时只把「自定义 / 覆盖 / 禁用」部分写入 wintrash.cn-rules.json（schema 2，与内置合并）。
$script:CnRuleTypes = @('folder', 'file', 'registryKey', 'service', 'protocol', 'shortcut', 'envVar', 'firewallRule', 'task', 'fileAssoc', 'shellExt')
$script:CnRuleSeverities = @('High', 'Medium', 'Info')
$script:CnRuleNameTypes = @('service', 'protocol', 'envVar', 'firewallRule', 'task')
$script:CnRuleHiveTypes = @('registryKey', 'fileAssoc', 'shellExt', 'envVar')

function Split-CnRuleListText {
    # 编辑器里的多值文本框：分号（半角/全角）或换行分隔
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return @() }
    $out = [System.Collections.Generic.List[string]]::new()
    foreach ($part in @([regex]::Split($Text, '[;；\r\n]+'))) {
        $t = ([string]$part).Trim()
        # 区分大小写去重（-notcontains 会把仅大小写不同的 namePatterns 如 wemeet/WeMeet 吞掉）
        if ($t -and ($out -cnotcontains $t)) { [void]$out.Add($t) }
    }
    return $out.ToArray()
}

function Join-CnRuleListText {
    param($List)
    $vals = @($List | Where-Object { $null -ne $_ -and [string]$_ -ne '' } | ForEach-Object { [string]$_ })
    return ($vals -join '; ')
}

function ConvertTo-CnRuleRecord {
    # 规则 JSON 对象 -> 编辑器行（文本列，便于 DataGrid 直接编辑）
    param($Rule)
    return [pscustomobject]@{
        Type     = [string]$Rule.type
        Hive     = [string]$Rule.hive
        Path     = [string]$Rule.path
        Name     = [string]$Rule.name
        Severity = $(if ($Rule.severity) { [string]$Rule.severity } else { 'Medium' })
        Note     = [string]$Rule.note
    }
}

function ConvertFrom-CnRuleRecord {
    # 编辑器行 -> 规则 JSON 对象（有序字典）；按类型只输出相关字段，空行返回 $null
    param($Record)
    if ($null -eq $Record) { return $null }
    $t = ([string]$Record.Type).Trim()
    $path = ([string]$Record.Path).Trim()
    $name = ([string]$Record.Name).Trim()
    $hive = ([string]$Record.Hive).Trim()
    if (-not $t -and -not $path -and -not $name) { return $null }
    $o = [ordered]@{ type = $t }
    if ($script:CnRuleHiveTypes -contains $t) {
        if ($hive) { $o['hive'] = $hive.ToUpperInvariant() }
    }
    if ($script:CnRuleNameTypes -contains $t) {
        if ($name) { $o['name'] = $name }
        if ($t -eq 'task' -and $path) { $o['path'] = $path }
    } else {
        if ($path) { $o['path'] = $path }
    }
    $sev = ([string]$Record.Severity).Trim()
    if (-not $sev) { $sev = 'Medium' }
    $o['severity'] = $sev
    $note = ([string]$Record.Note).Trim()
    if ($note) { $o['note'] = $note }
    return $o
}

function Get-CnVendorFingerprint {
    # 厂商内容指纹：用于判断内置厂商是否被编辑过（被编辑则存为覆盖项）
    param($Vendor)
    if ($null -eq $Vendor) { return '' }
    $ruleParts = @(@($Vendor.rules) | Where-Object { $null -ne $_ } | ForEach-Object {
        ([string]$_.type + '|' + [string]$_.hive + '|' + [string]$_.path + '|' + [string]$_.name + '|' + [string]$_.severity + '|' + [string]$_.note)
    })
    $pats = @($Vendor.presence.namePatterns) -join ';'
    $flds = @($Vendor.presence.folders) -join ';'
    $regs = @($Vendor.presence.registryKeys) -join ';'
    return ([string]$Vendor.vendor + '::' + [string]$Vendor.display + '::' + $pats + '::' + $flds + '::' + $regs + '::' + ($ruleParts -join '||'))
}

function ConvertTo-CnEditorVendor {
    # 厂商 JSON 对象 -> 编辑器条目
    param($Vendor, [string]$Origin = 'builtin', [bool]$Enabled = $true)
    $rules = [System.Collections.Generic.List[object]]::new()
    foreach ($r in @($Vendor.rules)) {
        if ($null -ne $r) { [void]$rules.Add((ConvertTo-CnRuleRecord -Rule $r)) }
    }
    $presence = $Vendor.presence
    return [pscustomobject]@{
        Vendor       = [string]$Vendor.vendor
        Display      = [string]$Vendor.display
        Enabled      = $Enabled
        Origin       = $Origin
        NamePatterns = (Join-CnRuleListText -List @($presence.namePatterns))
        Folders      = (Join-CnRuleListText -List @($presence.folders))
        RegistryKeys = (Join-CnRuleListText -List @($presence.registryKeys))
        Rules        = $rules
        BuiltinKey   = ''
    }
}

function ConvertFrom-CnEditorVendor {
    # 编辑器条目 -> 厂商对象（有序字典）；可直接传给 Test-CnVendorPresent / Invoke-CnVendorRuleTest
    param($Item)
    $presence = [ordered]@{}
    $pats = @(Split-CnRuleListText -Text ([string]$Item.NamePatterns))
    if ($pats.Count -gt 0) { $presence['namePatterns'] = $pats }
    $folders = @(Split-CnRuleListText -Text ([string]$Item.Folders))
    if ($folders.Count -gt 0) { $presence['folders'] = $folders }
    $regs = @(Split-CnRuleListText -Text ([string]$Item.RegistryKeys))
    if ($regs.Count -gt 0) { $presence['registryKeys'] = $regs }
    $rules = [System.Collections.Generic.List[object]]::new()
    foreach ($rec in $Item.Rules) {
        $conv = ConvertFrom-CnRuleRecord -Record $rec
        if ($null -ne $conv) { [void]$rules.Add($conv) }
    }
    return [ordered]@{
        vendor   = ([string]$Item.Vendor).Trim()
        display  = ([string]$Item.Display).Trim()
        presence = $presence
        rules    = @($rules.ToArray())
    }
}

function New-CnRuleEditorState {
    # 从内置 + 当前外部规则文件构建编辑器状态
    param([string]$File = '')
    $cfg = Get-CnVendorRulesConfig -File $File
    $builtin = Get-CnVendorBuiltinConfig
    $builtinList = @()
    if ($null -ne $builtin -and $null -ne $builtin.vendors) { $builtinList = @($builtin.vendors | Where-Object { $null -ne $_ }) }
    $builtinMap = @{}
    foreach ($bv in $builtinList) {
        $k = ([string]$bv.vendor).ToLowerInvariant()
        if ($k) { $builtinMap[$k] = $bv }
    }
    $items = [System.Collections.Generic.List[object]]::new()
    if ($cfg.Mode -eq 'legacy') {
        foreach ($v in @($cfg.Vendors)) {
            if ($null -ne $v) { [void]$items.Add((ConvertTo-CnEditorVendor -Vendor $v -Origin 'legacy')) }
        }
    } elseif ($cfg.Mode -eq 'replace') {
        foreach ($v in @($cfg.Vendors)) {
            if ($null -eq $v) { continue }
            $k = ([string]$v.vendor).ToLowerInvariant()
            $org = if ($builtinMap.ContainsKey($k)) { 'override' } else { 'custom' }
            [void]$items.Add((ConvertTo-CnEditorVendor -Vendor $v -Origin $org))
        }
    } else {
        $extMap = @{}
        foreach ($ev in @($cfg.ExtVendors)) {
            if ($null -ne $ev -and $ev.vendor) { $extMap[([string]$ev.vendor).ToLowerInvariant()] = $ev }
        }
        $seen = @{}
        foreach ($bv in $builtinList) {
            $id = [string]$bv.vendor
            $k = $id.ToLowerInvariant()
            $seen[$k] = $true
            $disabledNow = (@($cfg.Disabled) -contains $id)
            $it = $null
            if ($disabledNow) {
                if ($extMap.ContainsKey($k)) { $it = ConvertTo-CnEditorVendor -Vendor $extMap[$k] -Origin 'override' -Enabled $false }
                else { $it = ConvertTo-CnEditorVendor -Vendor $bv -Origin 'builtin' -Enabled $false }
            } elseif ($extMap.ContainsKey($k)) {
                $it = ConvertTo-CnEditorVendor -Vendor $extMap[$k] -Origin 'override' -Enabled $true
            } else {
                $it = ConvertTo-CnEditorVendor -Vendor $bv -Origin 'builtin' -Enabled $true
            }
            $it.BuiltinKey = (Get-CnVendorFingerprint -Vendor $bv)
            [void]$items.Add($it)
        }
        foreach ($ev in @($cfg.ExtVendors)) {
            if ($null -eq $ev) { continue }
            $k = ([string]$ev.vendor).ToLowerInvariant()
            if (-not $k -or $seen.ContainsKey($k)) { continue }
            $seen[$k] = $true
            [void]$items.Add((ConvertTo-CnEditorVendor -Vendor $ev -Origin 'custom' -Enabled ($ev.disabled -ne $true)))
        }
    }
    $effectiveFile = if ($File) { $File } else { Get-CnVendorRulesFile }
    return [pscustomobject]@{
        File        = $effectiveFile
        Mode        = [string]$cfg.Mode
        Legacy      = ($cfg.Mode -eq 'legacy')
        Replace     = [bool]$cfg.Replace
        InvalidFile = [bool]$cfg.Invalid
        BuiltinMap  = $builtinMap
        Items       = $items
        Dirty       = $false
    }
}

function Convert-CnLegacyStateToV2 {
    # schema v1 文件（整体替换）转为 v2 合并：文件里的厂商成为覆盖/自定义项，内置重新补回并生效
    param($State)
    if ($null -eq $State) { return }
    $byKey = @{}
    foreach ($it in $State.Items) {
        if ($null -eq $it) { continue }
        $k = ([string]$it.Vendor).ToLowerInvariant()
        if ($k -and -not $byKey.ContainsKey($k)) { $byKey[$k] = $it }
    }
    $newItems = [System.Collections.Generic.List[object]]::new()
    $seen = @{}
    $builtin = Get-CnVendorBuiltinConfig
    if ($null -ne $builtin -and $null -ne $builtin.vendors) {
        foreach ($bv in @($builtin.vendors)) {
            if ($null -eq $bv) { continue }
            $k = ([string]$bv.vendor).ToLowerInvariant()
            if (-not $k -or $seen.ContainsKey($k)) { continue }
            $seen[$k] = $true
            if ($byKey.ContainsKey($k)) {
                $it = $byKey[$k]
                $it.Origin = 'override'
                $it.BuiltinKey = (Get-CnVendorFingerprint -Vendor $bv)
                [void]$newItems.Add($it)
            } else {
                $it = ConvertTo-CnEditorVendor -Vendor $bv -Origin 'builtin' -Enabled $true
                $it.BuiltinKey = (Get-CnVendorFingerprint -Vendor $bv)
                [void]$newItems.Add($it)
            }
        }
    }
    foreach ($it in $State.Items) {
        if ($null -eq $it) { continue }
        $k = ([string]$it.Vendor).ToLowerInvariant()
        if (-not $k -or $seen.ContainsKey($k)) { continue }
        $seen[$k] = $true
        $it.Origin = 'custom'
        [void]$newItems.Add($it)
    }
    $State.Items = $newItems
    $State.Legacy = $false
    $State.Replace = $false
    $State.Mode = 'merge'
    $State.Dirty = $true
}

function Get-CnRuleEditorErrors {
    # 保存前校验：返回错误信息数组（空数组 = 通过）
    param($State)
    $errs = [System.Collections.Generic.List[string]]::new()
    if ($null -eq $State) { return @('state missing') }
    $seen = @{}
    $idx = 0
    foreach ($it in $State.Items) {
        $idx++
        $id = ([string]$it.Vendor).Trim()
        if (-not $id) { [void]$errs.Add(('vendor #{0}: vendor id required' -f $idx)); continue }
        $k = $id.ToLowerInvariant()
        if ($seen.ContainsKey($k)) { [void]$errs.Add(('vendor "{0}": duplicate vendor id' -f $id)) } else { $seen[$k] = $true }
        if (-not $it.Enabled) { continue }
        if ($it.Origin -eq 'legacy') { [void]$errs.Add(('vendor "{0}": schema v1 is read-only, convert to v2 first' -f $id)); continue }
        if ($it.Origin -eq 'builtin') {
            # 未编辑的内置项不写盘、无需校验；被编辑过的内置项按普通覆盖项校验
            $curFp = Get-CnVendorFingerprint -Vendor (ConvertFrom-CnEditorVendor -Item $it)
            if ($curFp -eq [string]$it.BuiltinKey) { continue }
        }
        foreach ($pat in @(Split-CnRuleListText -Text ([string]$it.NamePatterns))) {
            try { $null = [regex]::new($pat) } catch { [void]$errs.Add(('vendor "{0}": invalid namePattern "{1}"' -f $id, $pat)) }
        }
        foreach ($rk in @(Split-CnRuleListText -Text ([string]$it.RegistryKeys))) {
            if (@(Get-CnPresenceRegPaths -Spec $rk).Count -eq 0) {
                [void]$errs.Add(('vendor "{0}": presence.registryKeys must start with HKCU\ or HKLM\: "{1}"' -f $id, $rk))
            }
        }
        $ri = 0
        foreach ($rec in $it.Rules) {
            if ($null -eq $rec) { continue }
            $ri++
            $t = ([string]$rec.Type).Trim()
            $path = ([string]$rec.Path).Trim()
            $name = ([string]$rec.Name).Trim()
            if (-not $t -and -not $path -and -not $name) { continue }
            if ($script:CnRuleTypes -notcontains $t) {
                [void]$errs.Add(('vendor "{0}" rule #{1}: unknown type "{2}"' -f $id, $ri, $t)); continue
            }
            $sev = ([string]$rec.Severity).Trim()
            if (-not $sev) { $sev = 'Medium' }
            if ($script:CnRuleSeverities -notcontains $sev) {
                [void]$errs.Add(('vendor "{0}" rule #{1}: severity must be High/Medium/Info' -f $id, $ri))
            }
            if ($script:CnRuleNameTypes -contains $t) {
                if (-not $name) { [void]$errs.Add(('vendor "{0}" rule #{1}: {2} requires name' -f $id, $ri, $t)) }
            } elseif (-not $path) {
                [void]$errs.Add(('vendor "{0}" rule #{1}: {2} requires path' -f $id, $ri, $t))
            }
            $hv = ([string]$rec.Hive).Trim().ToUpperInvariant()
            if ($script:CnRuleHiveTypes -contains $t) {
                if ($t -eq 'envVar') {
                    if ($hv -and -not (@('HKLM', 'HKCU') -contains $hv)) {
                        [void]$errs.Add(('vendor "{0}" rule #{1}: envVar hive must be HKLM/HKCU' -f $id, $ri))
                    }
                } elseif ($hv -and -not (@('HKLM', 'HKCU', 'HKCR') -contains $hv)) {
                    [void]$errs.Add(('vendor "{0}" rule #{1}: hive must be HKLM/HKCU/HKCR' -f $id, $ri))
                }
            }
        }
    }
    return $errs.ToArray()
}

function ConvertTo-CnRulesPayload {
    # 生成写入外部文件的 JSON 对象（schema 2 合并模式只含自定义/覆盖/禁用；replace 模式保留全量）
    param($State)
    $vendors = [System.Collections.Generic.List[object]]::new()
    $disabled = [System.Collections.Generic.List[string]]::new()
    if ($null -eq $State) { return [ordered]@{ schema = 2; replace = $false; disabled = @(); vendors = @() } }
    if ($State.Replace) {
        foreach ($it in $State.Items) {
            if ($it.Enabled) { [void]$vendors.Add((ConvertFrom-CnEditorVendor -Item $it)) }
        }
        return [ordered]@{ schema = 2; replace = $true; vendors = @($vendors.ToArray()) }
    }
    foreach ($it in $State.Items) {
        $id = ([string]$it.Vendor).Trim()
        if (-not $id) { continue }
        $k = $id.ToLowerInvariant()
        $isBuiltin = $State.BuiltinMap.ContainsKey($k)
        if ($isBuiltin) {
            if (-not $it.Enabled) { [void]$disabled.Add($id); continue }
            if ($it.Origin -eq 'builtin') {
                $now = Get-CnVendorFingerprint -Vendor (ConvertFrom-CnEditorVendor -Item $it)
                if ($now -ne [string]$it.BuiltinKey) { $it.Origin = 'override' }
            }
            if ($it.Origin -eq 'override') { [void]$vendors.Add((ConvertFrom-CnEditorVendor -Item $it)) }
        } else {
            if (-not $it.Enabled) { continue }
            [void]$vendors.Add((ConvertFrom-CnEditorVendor -Item $it))
        }
    }
    return [ordered]@{ schema = 2; replace = $false; disabled = @($disabled.ToArray()); vendors = @($vendors.ToArray()) }
}

function ConvertTo-CnRulesJson {
    param($State)
    $payload = ConvertTo-CnRulesPayload -State $State
    return ($payload | ConvertTo-Json -Depth 12)
}

function Save-CnRulesState {
    # 校验 -> 写临时文件 -> 原子替换；返回 @{ Ok; Error; Errors; Path; Json }
    param($State)
    $errs = @(Get-CnRuleEditorErrors -State $State)
    if ($errs.Count -gt 0) { return @{ Ok = $false; Error = ($errs -join '; '); Errors = $errs } }
    $file = [string]$State.File
    if (-not $file) { $file = Get-CnVendorRulesFile }
    $tmp = ''
    try {
        $json = ConvertTo-CnRulesJson -State $State
        $dir = Split-Path -Parent $file
        if ($dir -and -not (Test-Path -LiteralPath $dir)) { throw ('directory not found: ' + $dir) }
        $tmp = Join-Path $dir ('wintrash.cn-rules.' + [guid]::NewGuid().ToString('N') + '.tmp')
        [System.IO.File]::WriteAllText($tmp, $json, (New-Object System.Text.UTF8Encoding($true)))
        Move-Item -LiteralPath $tmp -Destination $file -Force -ErrorAction Stop
        $State.File = $file
        $State.Dirty = $false
        $State.Legacy = $false
        $State.InvalidFile = $false
        return @{ Ok = $true; Error = ''; Errors = @(); Path = $file; Json = $json }
    } catch {
        if ($tmp -and (Test-Path -LiteralPath $tmp)) { try { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue } catch { } }
        return @{ Ok = $false; Error = [string]$_.Exception.Message; Errors = @([string]$_.Exception.Message) }
    }
}
# ════════════════════════ [M2] 启动项安全审计（只读） ════════════════════════
# 独立按需审计模块：不参与默认全量扫描、不改扫描结果表、不写 findings、不联网。
# 对象：Run/RunOnce（HKLM/HKCU 含 WOW6432Node）、当前+公共启动文件夹 .lnk、
#       Win32_Service、计划任务全部 Action。标签仅作风险提示，不提供一键删除。
# 签名校验：只查不在 SystemRoot / Program Files / Program Files (x86) 且存在的 exe，
#           按 exe 去重，总预算默认 4 秒；超预算标「未校验」，不联网做吊销检查。

function Test-AuditPathUnder {
    # Path 是否位于 Root 之下（大小写不敏感、按目录边界匹配）
    param([string]$Path, [string]$Root)
    if ([string]::IsNullOrWhiteSpace($Path) -or [string]::IsNullOrWhiteSpace($Root)) { return $false }
    $p = ([string]$Path).Trim().TrimEnd('\').ToLowerInvariant()
    $r = ([string]$Root).Trim().TrimEnd('\').ToLowerInvariant()
    if (-not $p -or -not $r) { return $false }
    if ($p -eq $r) { return $true }
    return $p.StartsWith($r + '\')
}

function ConvertTo-AuditExecutable {
    # 从命令行 / 服务 PathName 提取可执行文件路径
    param([string]$Command)
    if ([string]::IsNullOrWhiteSpace($Command)) { return '' }
    $cmd = ([string]$Command).Trim()
    if ($cmd.StartsWith('\\?\')) { $cmd = $cmd.Substring(4) }
    if ($cmd -match '(?i)^\\?SystemRoot\\') {
        $tail = $cmd.Substring($Matches[0].Length)
        $cmd = (Join-Path ([string]$env:SystemRoot) $tail)
    }
    if ($cmd.StartsWith('"')) {
        $m = [regex]::Match($cmd, '^"([^"]+)"')
        if (-not $m.Success) { return '' }
        $cand = $m.Groups[1].Value
    } else {
        $m = [regex]::Match($cmd, '^(.+?\.(exe|com|bat|cmd|vbs|js|ps1|scr|dll))(\s|$)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
        if ($m.Success) { $cand = $m.Groups[1].Value }
        else { $cand = ($cmd -split '\s+')[0] }
    }
    $cand = ([string]$cand).Trim().Trim('"')
    if (-not $cand) { return '' }
    $cand = [Environment]::ExpandEnvironmentVariables($cand)
    if ($cand -match '%[^%]+%') { return '' }
    return $cand
}

function Get-AuditUserWritableRoots {
    $roots = [System.Collections.Generic.List[string]]::new()
    $cands = @()
    foreach ($v in @($env:TEMP, $env:TMP)) { if ($v) { $cands += [string]$v } }
    try { $cands += [string][System.IO.Path]::GetTempPath() } catch { }
    try { $cands += (Join-Path (Get-SafeFolderPath -Name 'AppData') '') } catch { }
    try { $cands += (Get-SafeFolderPath -Name 'LocalAppData') } catch { }
    try {
        $prof = Get-SafeFolderPath -Name 'UserProfile'
        if ($prof) { $cands += (Join-Path $prof 'Downloads') }
    } catch { }
    if ($env:SystemDrive) { $cands += ([string]$env:SystemDrive + '\$Recycle.Bin') }
    foreach ($c in $cands) {
        if ([string]::IsNullOrWhiteSpace($c)) { continue }
        $t = ([string]$c).Trim()
        if ($t -and -not ($roots -contains $t)) { [void]$roots.Add($t) }
    }
    return $roots.ToArray()
}

function Test-AuditUserWritable {
    # 可执行文件位于用户可写目录（TEMP / APPDATA / LOCALAPPDATA / 下载 / 回收站）
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    $roots = @(Get-AuditUserWritableRoots)
    foreach ($r in $roots) {
        if (Test-AuditPathUnder -Path $Path -Root $r) { return $true }
    }
    return $false
}

function Test-AuditSystemPath {
    # 系统目录 / Program Files：不查签名、不按用户可写目录标记
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    foreach ($r in @((Get-SafeFolderPath -Name 'SystemRoot'), (Get-SafeFolderPath -Name 'ProgramFiles'), (Get-SafeFolderPath -Name 'ProgramFilesX86'))) {
        if ($r -and (Test-AuditPathUnder -Path $Path -Root $r)) { return $true }
    }
    return $false
}

function Get-AuditCommandFlags {
    # 可疑命令行参数（返回命中的标志描述列表）
    param([string]$Command)
    $flags = [System.Collections.Generic.List[string]]::new()
    if ([string]::IsNullOrWhiteSpace($Command)) { return @() }
    $c = [string]$Command
    if ($c -match '(?i)(^|\s)-(enc|ec|encodedcommand)\b') { [void]$flags.Add('-EncodedCommand') }
    if ($c -match '(?i)(^|\s)-(w|windowstyle)\s+hidden\b') { [void]$flags.Add('-WindowStyle Hidden') }
    if ($c -match '(?i)(^|\s)-(ep|executionpolicy)\s+bypass\b') { [void]$flags.Add('-ExecutionPolicy Bypass') }
    if ($c -match '(?i)frombase64string') { [void]$flags.Add('FromBase64String') }
    return $flags.ToArray()
}

function Test-AuditDoubleExtension {
    # 双扩展名（如 invoice.pdf.exe）
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    $leaf = [System.IO.Path]::GetFileName([string]$Path)
    if (-not $leaf) { return $false }
    return [bool]($leaf -match '(?i)\.(pdf|doc|docx|xls|xlsx|ppt|pptx|txt|rtf|jpg|jpeg|png|gif|bmp|mp3|mp4|avi|mkv|zip|rar|7z|tar|gz)\.(exe|scr|bat|cmd|vbs|vbe|js|jse|wsf|wsh|ps1|com|pif|hta|jar|lnk)$')
}

function Test-AuditRandomName {
    # 疑似随机文件名（保守）：去扩展名后 ≥10 位、仅字母数字、字母数字混合、含大小写且数字 ≥2 位
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    $leaf = [System.IO.Path]::GetFileName([string]$Path)
    if (-not $leaf) { return $false }
    $base = [System.IO.Path]::GetFileNameWithoutExtension($leaf)
    if ($base.Length -lt 10) { return $false }
    if ($base -notmatch '^[A-Za-z0-9]+$') { return $false }
    if ($base -notmatch '[A-Za-z]' -or $base -notmatch '[0-9]') { return $false }
    # 大小写混合检查必须用 -cnotmatch（-notmatch 默认不区分大小写）
    if ($base -cnotmatch '[A-Z]' -or $base -cnotmatch '[a-z]') { return $false }
    $digits = ([regex]::Matches($base, '[0-9]')).Count
    return ($digits -ge 2)
}

function Test-AuditHiddenFile {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    try {
        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
        $attr = [System.IO.File]::GetAttributes($Path)
        return [bool]($attr -band [System.IO.FileAttributes]::Hidden)
    } catch { return $false }
}

function New-AuditSignatureContext {
    # 测试可注入：FakeClock 返回当前已用秒数；Signer 返回状态字符串（如 Valid / NotSigned）
    param([double]$BudgetSeconds = 4.0, [scriptblock]$Signer = $null, [scriptblock]$FakeClock = $null)
    $sw = $null
    if ($null -eq $FakeClock) { $sw = [System.Diagnostics.Stopwatch]::StartNew() }
    return @{
        Budget = $BudgetSeconds; Cache = @{}; Stopwatch = $sw; FakeClock = $FakeClock
        Signer = $Signer; Checked = 0; Unchecked = 0; Reused = 0
    }
}

function Get-AuditSignatureStatus {
    # 返回 @{ Code = 'Valid'|'Invalid'|'Unchecked'|'Skipped'; Detail = <原始状态字符串> }
    param([string]$Path, [hashtable]$Context)
    if ($null -eq $Context) { $Context = New-AuditSignatureContext }
    if ([string]::IsNullOrWhiteSpace($Path)) { return @{ Code = 'Skipped'; Detail = 'no-path' } }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return @{ Code = 'Skipped'; Detail = 'missing' } }
    if (Test-AuditSystemPath -Path $Path) { return @{ Code = 'Skipped'; Detail = 'system-path' } }
    $key = ([string]$Path).ToLowerInvariant()
    if ($Context.Cache.ContainsKey($key)) {
        $Context.Reused = [int]$Context.Reused + 1
        return $Context.Cache[$key]
    }
    $now = 0.0
    if ($null -ne $Context.FakeClock) { try { $now = [double](& $Context.FakeClock) } catch { $now = 0.0 } }
    elseif ($null -ne $Context.Stopwatch) { $now = [double]$Context.Stopwatch.Elapsed.TotalSeconds }
    if ($now -ge [double]$Context.Budget) {
        $Context.Unchecked = [int]$Context.Unchecked + 1
        return @{ Code = 'Unchecked'; Detail = 'budget' }
    }
    $status = ''
    try {
        if ($null -ne $Context.Signer) {
            $status = [string](& $Context.Signer $Path)
        } else {
            $sig = Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop
            $status = [string]$sig.Status
        }
    } catch {
        $status = 'UnknownError'
    }
    if ([string]::IsNullOrWhiteSpace($status)) { $status = 'UnknownError' }
    $Context.Checked = [int]$Context.Checked + 1
    $res = $null
    if ($status -eq 'Valid') { $res = @{ Code = 'Valid'; Detail = $status } }
    else { $res = @{ Code = 'Invalid'; Detail = $status } }
    $Context.Cache[$key] = $res
    return $res
}

function Get-AuditEntryTags {
    # 单个自启条目 -> 风险标签数组（每项 @{ Id; Detail }）；不修改任何系统状态
    param($Entry, [hashtable]$Context = $null)
    $tags = [System.Collections.Generic.List[object]]::new()
    if ($null -eq $Entry) { return @() }
    if ($null -eq $Context) { $Context = New-AuditSignatureContext }
    $cmd = [string]$Entry.Command
    $exe = [string]$Entry.Executable
    if (-not $exe) { $exe = ConvertTo-AuditExecutable -Command $cmd }
    if ($exe -and (Test-AuditUserWritable -Path $exe)) {
        [void]$tags.Add([pscustomobject]@{ Id = 'UserWritable'; Detail = $exe })
    }
    $flags = @(Get-AuditCommandFlags -Command $cmd)
    if ($flags.Count -gt 0) {
        [void]$tags.Add([pscustomobject]@{ Id = 'SuspiciousCommand'; Detail = ($flags -join ', ') })
    }
    if ([string]$Entry.Source -eq 'Service' -and ([string]$Entry.Account -match '(?i)(SYSTEM|LocalSystem)') -and $exe -and (Test-AuditUserWritable -Path $exe)) {
        [void]$tags.Add([pscustomobject]@{ Id = 'SystemServiceUserDir'; Detail = [string]$Entry.Account })
    }
    if ($exe -and (Test-AuditDoubleExtension -Path $exe)) {
        [void]$tags.Add([pscustomobject]@{ Id = 'DoubleExtension'; Detail = (Split-Path $exe -Leaf) })
    }
    $hidden = $false
    if ($exe -and (Test-AuditHiddenFile -Path $exe)) { $hidden = $true }
    if ($Entry.EntryFile -and (Test-AuditHiddenFile -Path ([string]$Entry.EntryFile))) { $hidden = $true }
    if ($hidden) {
        [void]$tags.Add([pscustomobject]@{ Id = 'Hidden'; Detail = (Split-Path $exe -Leaf) })
    }
    if ($exe -and (Test-AuditRandomName -Path $exe)) {
        [void]$tags.Add([pscustomobject]@{ Id = 'RandomName'; Detail = (Split-Path $exe -Leaf) })
    }
    if ($exe -and (Test-Path -LiteralPath $exe -PathType Leaf) -and -not (Test-AuditSystemPath -Path $exe)) {
        $sig = Get-AuditSignatureStatus -Path $exe -Context $Context
        if ($sig.Code -eq 'Invalid') {
            [void]$tags.Add([pscustomobject]@{ Id = 'BadSignature'; Detail = [string]$sig.Detail })
        } elseif ($sig.Code -eq 'Unchecked') {
            [void]$tags.Add([pscustomobject]@{ Id = 'SignatureUnchecked'; Detail = ('budget {0:N1}s' -f [double]$Context.Budget) })
        }
    }
    return $tags.ToArray()
}

function Get-AuditTagLabel {
    # 标签 ID -> 当前语言文案（i18n 键：AuditTag<Id>）；缺失时返回 ID
    param([string]$Id, [hashtable]$L)
    $key = 'AuditTag' + [string]$Id
    if ($null -ne $L -and $L.ContainsKey($key)) { return [string]$L[$key] }
    return [string]$Id
}

function Get-StartupAuditEntries {
    # 采集本机自启项（只读）
    $entries = [System.Collections.Generic.List[object]]::new()
    # 1) Run / RunOnce（含 HKLM WOW6432Node）
    $runSpecs = @(
        @{ Hive = [Microsoft.Win32.Registry]::CurrentUser; Source = 'HKCU Run'; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Run' },
        @{ Hive = [Microsoft.Win32.Registry]::CurrentUser; Source = 'HKCU RunOnce'; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce' },
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Source = 'HKLM Run'; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Run' },
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Source = 'HKLM RunOnce'; Sub = 'SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce' },
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Source = 'HKLM Run (WOW6432)'; Sub = 'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run' },
        @{ Hive = [Microsoft.Win32.Registry]::LocalMachine; Source = 'HKLM RunOnce (WOW6432)'; Sub = 'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce' }
    )
    foreach ($spec in $runSpecs) {
        $key = $null
        try { $key = $spec.Hive.OpenSubKey($spec.Sub) } catch { $key = $null }
        if ($null -eq $key) { continue }
        try {
            foreach ($vn in @($key.GetValueNames())) {
                $val = ''
                try { $val = [string]$key.GetValue($vn) } catch { $val = '' }
                [void]$entries.Add([pscustomobject]@{
                    Source = [string]$spec.Source; Name = [string]$vn; Command = $val
                    Executable = (ConvertTo-AuditExecutable -Command $val); Account = ''; EntryFile = ''
                })
            }
        } finally { $key.Close() }
    }
    # 2) 启动文件夹 .lnk（当前用户 + 公共）
    foreach ($folder in @([Environment]::GetFolderPath('Startup'), [Environment]::GetFolderPath('CommonStartup'))) {
        if ([string]::IsNullOrWhiteSpace($folder)) { continue }
        if (-not (Test-Path -LiteralPath $folder)) { continue }
        foreach ($f in @(Get-ChildItem -LiteralPath $folder -Filter '*.lnk' -File -ErrorAction SilentlyContinue)) {
            $tgt = ''
            try { $tgt = Get-CnShortcutTarget -Path $f.FullName } catch { $tgt = '' }
            [void]$entries.Add([pscustomobject]@{
                Source = 'Startup'; Name = [string]$f.Name; Command = $tgt
                Executable = (ConvertTo-AuditExecutable -Command $tgt); Account = ''; EntryFile = [string]$f.FullName
            })
        }
    }
    # 3) 服务
    try {
        foreach ($svc in @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue)) {
            if ($null -eq $svc) { continue }
            $p = [string]$svc.PathName
            if ([string]::IsNullOrWhiteSpace($p)) { continue }
            [void]$entries.Add([pscustomobject]@{
                Source = 'Service'; Name = [string]$svc.Name; Command = $p
                Executable = (ConvertTo-AuditExecutable -Command $p); Account = [string]$svc.StartName; EntryFile = ''
            })
        }
    } catch { }
    # 4) 计划任务
    try {
        foreach ($task in @(Get-ScheduledTask -ErrorAction SilentlyContinue)) {
            if ($null -eq $task) { continue }
            $taskLabel = ([string]$task.TaskPath + [string]$task.TaskName)
            $acct = ''
            try { $acct = [string]$task.Principal.UserId } catch { $acct = '' }
            foreach ($act in @($task.Actions)) {
                if ($null -eq $act) { continue }
                $exeAct = ''
                try { $exeAct = [string]$act.Execute } catch { $exeAct = '' }
                if ([string]::IsNullOrWhiteSpace($exeAct)) { continue }
                $argText = ''
                try { $argText = [string]$act.Arguments } catch { $argText = '' }
                $cmd = ($exeAct + ' ' + $argText).Trim()
                [void]$entries.Add([pscustomobject]@{
                    Source = 'Task'; Name = $taskLabel; Command = $cmd
                    Executable = (ConvertTo-AuditExecutable -Command $cmd); Account = $acct; EntryFile = ''
                })
            }
        }
    } catch { }
    return $entries.ToArray()
}

function Invoke-StartupAudit {
    # 执行只读审计；-Entries 可传入自定义条目（测试用，跳过系统采集）
    param([double]$BudgetSeconds = 4.0, [object[]]$Entries = $null, [scriptblock]$Signer = $null)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $list = @()
    if ($null -ne $Entries) { $list = @($Entries) } else { $list = @(Get-StartupAuditEntries) }
    $ctx = New-AuditSignatureContext -BudgetSeconds $BudgetSeconds -Signer $Signer
    $results = [System.Collections.Generic.List[object]]::new()
    $tagged = 0
    foreach ($e in $list) {
        if ($null -eq $e) { continue }
        $tags = @(Get-AuditEntryTags -Entry $e -Context $ctx)
        if ($tags.Count -gt 0) {
            $tagged++
            [void]$results.Add([pscustomobject]@{
                Source = [string]$e.Source; Name = [string]$e.Name; Command = [string]$e.Command
                Executable = [string]$e.Executable; Tags = $tags
            })
        }
    }
    $sw.Stop()
    return [pscustomobject]@{
        Total = $list.Count
        Tagged = $tagged
        Results = $results.ToArray()
        Elapsed = [math]::Round($sw.Elapsed.TotalSeconds, 2)
        SignatureChecked = [int]$ctx.Checked
        SignatureUnchecked = [int]$ctx.Unchecked
        SignatureReused = [int]$ctx.Reused
    }
}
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
# ════════════════════════ [E5] 诊断包（只读、脱敏、便于 issue 反馈） ════════════════════════
# 不联网、不上传、不删除任何用户文件；只收集环境信息与最近日志，脱敏后打成 zip。

function Hide-WtSensitiveText {
    param(
        [string]$Text,
        [string]$UserName = '',
        [string]$ComputerName = ''
    )
    if ([string]::IsNullOrEmpty($Text)) { return '' }
    if ([string]::IsNullOrWhiteSpace($UserName)) { try { $UserName = [string]$env:USERNAME } catch { $UserName = '' } }
    if ([string]::IsNullOrWhiteSpace($ComputerName)) { try { $ComputerName = [string]$env:COMPUTERNAME } catch { $ComputerName = '' } }
    $out = $Text
    if (-not [string]::IsNullOrWhiteSpace($UserName)) {
        $out = [regex]::Replace($out, [regex]::Escape($UserName), '<user>', 'IgnoreCase')
    }
    if (-not [string]::IsNullOrWhiteSpace($ComputerName)) {
        $out = [regex]::Replace($out, [regex]::Escape($ComputerName), '<computer>', 'IgnoreCase')
    }
    # 兜底：任何 C:\Users\<name> 形式都脱敏（含其他用户 profile 路径）
    $out = [regex]::Replace($out, '([A-Za-z]:[\\/]Users[\\/])([^\\/\r\n"<>|*?]+)', '$1<user>', 'IgnoreCase')
    return $out
}

function Get-WtDiagnoseInfo {
    param(
        [string]$Root,
        [string]$UserName = '',
        [string]$ComputerName = ''
    )
    if ([string]::IsNullOrWhiteSpace($Root)) { $Root = Get-WtDataDir }
    $osVer = ''
    try { $osVer = [string][Environment]::OSVersion.VersionString } catch {}
    $psVer = ''
    try { $psVer = [string]$PSVersionTable.PSVersion.ToString() } catch {}
    $isAdmin = $false
    try { $isAdmin = [bool](Test-IsAdmin) } catch {}
    $lang = ''
    try { $lang = [string]$script:Language } catch {}

    $cfgNames = @('wintrash.gui.json', 'wintrash.ignore.json', 'wintrash.cn-rules.json', 'wintrash.schedule.json')
    $configs = @()
    foreach ($n in $cfgNames) {
        $p = Join-Path $Root $n
        $configs += [pscustomobject]@{ Name = $n; Exists = (Test-Path -LiteralPath $p) }
    }
    $backups = @(Get-ChildItem -LiteralPath (Join-Path $Root 'WinTrashBackups') -Directory -ErrorAction SilentlyContinue)
    $snapshots = @(Get-ChildItem -LiteralPath (Join-Path $Root 'WinTrashSnapshots') -File -ErrorAction SilentlyContinue)
    $history = @(Get-ChildItem -LiteralPath (Join-Path $Root 'ScanHistory') -File -ErrorAction SilentlyContinue)
    $logs = @()
    foreach ($d in ($backups | Sort-Object LastWriteTime -Descending | Select-Object -First 3)) {
        $log = Join-Path $d.FullName 'cleanup.log'
        if (Test-Path -LiteralPath $log) {
            $tail = @(Get-Content -LiteralPath $log -Tail 40 -ErrorAction SilentlyContinue)
            $logs += [pscustomobject]@{
                Batch = [string]$d.Name
                Lines = @($tail | ForEach-Object { Hide-WtSensitiveText -Text ([string]$_) -UserName $UserName -ComputerName $ComputerName })
            }
        }
    }
    $modCount = 0
    try { $modCount = @($scanModules).Count } catch {}

    $info = [pscustomobject]@{
        GeneratedAt = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        Version     = [string]$script:WinTrashVersion
        OS          = $osVer
        PowerShell  = $psVer
        IsAdmin     = $isAdmin
        Language    = $lang
        DataDir     = (Hide-WtSensitiveText -Text $Root -UserName $UserName -ComputerName $ComputerName)
        ScanModules = $modCount
        Configs     = $configs
        BackupBatches = $backups.Count
        Snapshots   = $snapshots.Count
        HistoryCount = $history.Count
        RecentLogs  = $logs
    }
    return $info
}

function Format-WtDiagnoseText {
    param($Info)
    if ($null -eq $Info) { return '' }
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine('WinTrash-CN Diagnostics (redacted, read-only)')
    [void]$sb.AppendLine('GeneratedAt : ' + [string]$Info.GeneratedAt)
    [void]$sb.AppendLine('Version     : ' + [string]$Info.Version)
    [void]$sb.AppendLine('OS          : ' + [string]$Info.OS)
    [void]$sb.AppendLine('PowerShell  : ' + [string]$Info.PowerShell)
    [void]$sb.AppendLine('IsAdmin     : ' + [string]$Info.IsAdmin)
    [void]$sb.AppendLine('Language    : ' + [string]$Info.Language)
    [void]$sb.AppendLine('DataDir     : ' + [string]$Info.DataDir)
    [void]$sb.AppendLine('ScanModules : ' + [string]$Info.ScanModules)
    [void]$sb.AppendLine('Backups     : ' + [string]$Info.BackupBatches + ' batches')
    [void]$sb.AppendLine('Snapshots   : ' + [string]$Info.Snapshots)
    [void]$sb.AppendLine('History     : ' + [string]$Info.HistoryCount)
    [void]$sb.AppendLine('Configs     : ' + (($Info.Configs | ForEach-Object { '{0}={1}' -f $_.Name, $_.Exists }) -join ', '))
    foreach ($b in @($Info.RecentLogs)) {
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine('--- cleanup.log [' + [string]$b.Batch + '] ---')
        foreach ($line in @($b.Lines)) { [void]$sb.AppendLine([string]$line) }
    }
    return $sb.ToString()
}

function New-WtDiagnosePackage {
    param(
        [string]$Root,
        [string]$OutputDir,
        [string]$UserName = '',
        [string]$ComputerName = ''
    )
    if ([string]::IsNullOrWhiteSpace($Root)) { $Root = Get-WtDataDir }
    if ([string]::IsNullOrWhiteSpace($OutputDir)) { $OutputDir = $Root }
    [void](New-Item -ItemType Directory -Path $OutputDir -Force)
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $zipPath = Join-Path $OutputDir ('wintrash-diagnose_' + $stamp + '.zip')
    $staging = Join-Path $env:TEMP ('wt-diag-' + [Guid]::NewGuid().ToString('N'))
    [void](New-Item -ItemType Directory -Path $staging -Force)
    try {
        $info = Get-WtDiagnoseInfo -Root $Root -UserName $UserName -ComputerName $ComputerName
        $txtPath = Join-Path $staging 'diagnose.txt'
        $jsonPath = Join-Path $staging 'system.json'
        [System.IO.File]::WriteAllText($txtPath, (Format-WtDiagnoseText -Info $info), (New-Object System.Text.UTF8Encoding($false)))
        $json = $info | ConvertTo-Json -Depth 6
        [System.IO.File]::WriteAllText($jsonPath, $json, (New-Object System.Text.UTF8Encoding($false)))
        $prevProg = $ProgressPreference
        $ProgressPreference = 'SilentlyContinue'
        try { Compress-Archive -Path @($txtPath, $jsonPath) -DestinationPath $zipPath -Force }
        finally { $ProgressPreference = $prevProg }
        $size = [System.IO.FileInfo]::new($zipPath).Length
        return [pscustomobject]@{
            ZipPath = $zipPath
            SizeKB  = [math]::Round($size / 1KB, 1)
            Info    = $info
        }
    } finally {
        try { [System.IO.Directory]::Delete($staging, $true) } catch {}
    }
}

function Invoke-FlowDiagnose {
    param($L)
    $pkg = New-WtDiagnosePackage
    Write-Host ('诊断包已生成：' + $pkg.ZipPath + '（' + $pkg.SizeKB + ' KB，已脱敏，不含扫描结果）') -ForegroundColor Green
    return $pkg
}
# ════════════════════════ [M5] 字体 / 文件关联只读审计 ════════════════════════
# 独立按需模块：不进入 $scanModules，默认全量扫描耗时不受影响。
# 全程只读：不改写 UserChoice、不删除任何登记项，只给出人工判断用的提示。

function Get-AssocAuditEntries {
    param(
        [array]$FontRegistrations = @(),
        [array]$FontFileNames = @(),
        [array]$FontOrphans = @(),
        [array]$ProgIdBindings = @(),
        [array]$ApplicationEntries = @(),
        [array]$OpenWithBindings = @(),
        [int]$MaxEntries = 200
    )
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $items = [System.Collections.Generic.List[object]]::new()
    $count = 0
    $truncated = $false
    function Add-AssocEntry {
        param([string]$Kind, [string]$Title, [string]$Target, [string]$Detail, [string]$Severity)
        if ($script:_assocCount -ge $MaxEntries) { $script:_assocTrunc = $true; return }
        $script:_assocCount++
        $script:_assocItems.Add([pscustomobject]@{
            Kind = $Kind; Title = $Title; Target = $Target; Detail = $Detail; Severity = $Severity
        })
    }
    $script:_assocItems = $items
    $script:_assocCount = 0
    $script:_assocTrunc = $false

    $existing = @{}
    foreach ($fn in @($FontFileNames)) {
        if (-not $fn) { continue }
        $existing[[string]$fn.ToLowerInvariant()] = $true
    }
    foreach ($fr in @($FontRegistrations)) {
        if ($null -eq $fr) { continue }
        $file = [string]$fr.File
        if ([string]::IsNullOrWhiteSpace($file)) { continue }
        # 字体登记值可能带 ", 0" 之类的风格后缀
        $base = ($file -split ',', 2)[0].Trim()
        if (-not $existing.ContainsKey($base.ToLowerInvariant())) {
            Add-AssocEntry -Kind 'MissingFont' -Title ('字体登记指向缺失文件：' + [string]$fr.Name) -Target ([string]$fr.Hive + '\' + [string]$fr.Key + '\' + [string]$fr.Name) -Detail ('文件不在系统字体目录：' + $base) -Severity 'Medium'
        }
    }
    foreach ($fo in @($FontOrphans)) {
        if ($null -eq $fo) { continue }
        Add-AssocEntry -Kind 'OrphanFont' -Title ('未登记的字体文件：' + [string]$fo.Name) -Target ([string]$fo.Path) -Detail '用户字体目录里的文件没有对应注册表登记，仅供人工判断（可能是尚未安装的字体）。' -Severity 'Info'
    }
    foreach ($pb in @($ProgIdBindings)) {
        if ($null -eq $pb -or [bool]$pb.ProgIdExists) { continue }
        Add-AssocEntry -Kind 'MissingProgId' -Title ('文件关联指向不存在的程序：' + [string]$pb.Ext) -Target ([string]$pb.Ext) -Detail ('默认 ProgID 为 ' + [string]$pb.ProgId + '，但系统中找不到对应登记。') -Severity 'Medium'
    }
    foreach ($pb in @($ProgIdBindings)) {
        if ($null -eq $pb -or -not [bool]$pb.ProgIdExists -or [bool]$pb.CommandExists) { continue }
        Add-AssocEntry -Kind 'MissingCommand' -Title ('打开命令指向丢失的程序：' + [string]$pb.Ext) -Target ([string]$pb.Command) -Detail ('关联 ' + [string]$pb.ProgId + ' 的可执行文件已不存在。') -Severity 'Medium'
    }
    foreach ($ae in @($ApplicationEntries)) {
        if ($null -eq $ae -or [bool]$ae.Exists) { continue }
        Add-AssocEntry -Kind 'MissingApplication' -Title ('应用程序关联指向丢失程序：' + [string]$ae.Name) -Target ([string]$ae.Path) -Detail 'HKCR\Applications 下登记的可执行文件已不存在。' -Severity 'Medium'
    }
    foreach ($ow in @($OpenWithBindings)) {
        if ($null -eq $ow -or [bool]$ow.ProgIdExists) { continue }
        Add-AssocEntry -Kind 'MissingOpenWith' -Title ('「打开方式」残留：' + [string]$ow.Ext + ' → ' + [string]$ow.ProgId) -Target ([string]$ow.Ext + ' / ' + [string]$ow.ProgId) -Detail 'OpenWithProgids 中登记的 ProgID 已不存在；UserChoice 有 Hash 校验，本工具不改写。' -Severity 'Info'
    }
    $clock.Stop()
    return [pscustomobject]@{
        Entries   = $items.ToArray()
        Count     = $items.Count
        Truncated = [bool]$script:_assocTrunc
        Elapsed   = [math]::Round($clock.Elapsed.TotalSeconds, 2)
    }
}

function Test-AssocCommandExists {
    param([string]$Command, [hashtable]$Cache)
    if ([string]::IsNullOrWhiteSpace($Command)) { return $false }
    $m = [regex]::Match($Command, '^\s*"([^"]+\.exe[^"]*)"|^\s*([^\s"]+\.exe)')
    if (-not $m.Success) { return $false }
    $exe = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
    try { $exe = [Environment]::ExpandEnvironmentVariables($exe) } catch {}
    if (-not [System.IO.Path]::IsPathRooted($exe)) { return $true }
    $key = $exe.ToLowerInvariant()
    if (-not $Cache.ContainsKey($key)) { $Cache[$key] = (Test-Path -LiteralPath $exe) }
    return [bool]$Cache[$key]
}

function Get-AssocAudit {
    param([int]$MaxEntries = 200, [double]$BudgetSec = 5.0)
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    $fonts = [System.Collections.Generic.List[object]]::new()
    $fontFileNames = [System.Collections.Generic.List[string]]::new()
    $fontOrphans = [System.Collections.Generic.List[object]]::new()
    $progIds = [System.Collections.Generic.List[object]]::new()
    $applications = [System.Collections.Generic.List[object]]::new()
    $openWith = [System.Collections.Generic.List[object]]::new()
    $registeredFonts = @{}

    $sysFonts = Join-Path $env:WINDIR 'Fonts'
    $userFonts = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    foreach ($dir in @($sysFonts, $userFonts)) {
        foreach ($f in (Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue)) {
            $fontFileNames.Add($f.Name)
        }
    }
    foreach ($rkSpec in @(
        @{ Hive = 'HKLM'; Root = [Microsoft.Win32.Registry]::LocalMachine; Key = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts' },
        @{ Hive = 'HKCU'; Root = [Microsoft.Win32.Registry]::CurrentUser; Key = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts' }
    )) {
        $k = $rkSpec.Root.OpenSubKey($rkSpec.Key)
        if ($null -eq $k) { continue }
        try {
            foreach ($name in $k.GetValueNames()) {
                $val = [string]$k.GetValue($name)
                $base = ($val -split ',', 2)[0].Trim()
                if ($rkSpec.Hive -eq 'HKCU' -and -not [string]::IsNullOrWhiteSpace($base)) {
                    $registeredFonts[$base.ToLowerInvariant()] = $true
                }
                $fonts.Add(@{ Hive = $rkSpec.Hive; Key = $rkSpec.Key; Name = $name; File = $base })
            }
        } finally { $k.Dispose() }
    }
    foreach ($f in (Get-ChildItem -LiteralPath $userFonts -File -ErrorAction SilentlyContinue)) {
        if (-not $registeredFonts.ContainsKey($f.Name.ToLowerInvariant())) {
            $fontOrphans.Add(@{ Name = $f.Name; Path = $f.FullName })
        }
    }

    $cr = [Microsoft.Win32.Registry]::ClassesRoot
    $exeCache = @{}

    $rootKey = $cr.OpenSubKey('')
    if ($null -ne $rootKey) {
        try {
            foreach ($ext in $rootKey.GetSubKeyNames()) {
                if ($clock.Elapsed.TotalSeconds -ge $BudgetSec) { break }
                if (-not $ext.StartsWith('.')) { continue }
                $ek = $rootKey.OpenSubKey($ext)
                if ($null -eq $ek) { continue }
                try {
                    $pidName = [string]$ek.GetValue('')
                } finally { $ek.Dispose() }
                if ([string]::IsNullOrWhiteSpace($pidName)) { continue }
                $pk = $cr.OpenSubKey($pidName)
                $pidExists = ($null -ne $pk)
                $cmd = ''
                $cmdOk = $true
                if ($pidExists) {
                    try {
                        $ck = $pk.OpenSubKey('shell\open\command')
                        if ($null -ne $ck) { try { $cmd = [string]$ck.GetValue('') } finally { $ck.Dispose() } }
                    } finally { $pk.Dispose() }
                    if (-not [string]::IsNullOrWhiteSpace($cmd)) { $cmdOk = Test-AssocCommandExists -Command $cmd -Cache $exeCache }
                }
                $progIds.Add(@{ Ext = $ext; ProgId = $pidName; ProgIdExists = $pidExists; Command = $cmd; CommandExists = $cmdOk })
            }
        } finally { $rootKey.Dispose() }
    }

    $applicationsKey = $cr.OpenSubKey('Applications')
    if ($null -ne $applicationsKey) {
        try {
            foreach ($appName in $applicationsKey.GetSubKeyNames()) {
                if ($clock.Elapsed.TotalSeconds -ge $BudgetSec) { break }
                $ak = $applicationsKey.OpenSubKey($appName)
                if ($null -eq $ak) { continue }
                try {
                    $path = [string]$ak.GetValue('')
                    $cmd = ''
                    $ck = $ak.OpenSubKey('shell\open\command')
                    if ($null -ne $ck) { try { $cmd = [string]$ck.GetValue('') } finally { $ck.Dispose() } }
                } finally { $ak.Dispose() }
                $exists = $false
                if (-not [string]::IsNullOrWhiteSpace($path)) { $exists = (Test-Path -LiteralPath $path) }
                elseif (-not [string]::IsNullOrWhiteSpace($cmd)) { $exists = Test-AssocCommandExists -Command $cmd -Cache $exeCache }
                $applications.Add(@{ Name = $appName; Path = $(if ($path) { $path } else { $cmd }); Exists = $exists })
            }
        } finally { $applicationsKey.Dispose() }
    }

    $extKeyRoot = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts')
    if ($null -ne $extKeyRoot) {
        try {
            foreach ($ext in $extKeyRoot.GetSubKeyNames()) {
                if ($clock.Elapsed.TotalSeconds -ge $BudgetSec) { break }
                $owk = $extKeyRoot.OpenSubKey(($ext + '\OpenWithProgids'))
                if ($null -eq $owk) { continue }
                try {
                    foreach ($pidName in $owk.GetValueNames()) {
                        if ([string]::IsNullOrWhiteSpace($pidName)) { continue }
                        $pk = $cr.OpenSubKey($pidName)
                        $exists = ($null -ne $pk)
                        if ($exists) { $pk.Dispose() }
                        $openWith.Add(@{ Ext = $ext; ProgId = $pidName; ProgIdExists = $exists })
                    }
                } finally { $owk.Dispose() }
            }
        } finally { $extKeyRoot.Dispose() }
    }

    $res = Get-AssocAuditEntries -FontRegistrations $fonts.ToArray() -FontFileNames $fontFileNames.ToArray() -FontOrphans $fontOrphans.ToArray() -ProgIdBindings $progIds.ToArray() -ApplicationEntries $applications.ToArray() -OpenWithBindings $openWith.ToArray() -MaxEntries $MaxEntries
    $clock.Stop()
    return [pscustomobject]@{
        Entries   = $res.Entries
        Count     = $res.Count
        Truncated = $res.Truncated -or ($clock.Elapsed.TotalSeconds -ge $BudgetSec)
        Elapsed   = [math]::Round($clock.Elapsed.TotalSeconds, 2)
        Scanned   = [pscustomobject]@{
            FontRegistrations = $fonts.Count
            FontFiles         = $fontFileNames.Count
            ProgIds           = $progIds.Count
            Applications      = $applications.Count
            OpenWith          = $openWith.Count
        }
    }
}

function Show-AssocReport {
    param($Result)
    Write-Host ('字体与文件关联只读审计：发现 {0} 条提示，扫描 {1} 项字体登记 / {2} 项扩展名关联（{3:N1}s）。' -f [int]$Result.Count, [int]$Result.Scanned.FontRegistrations, [int]$Result.Scanned.ProgIds, [double]$Result.Elapsed) -ForegroundColor Cyan
    if ([bool]$Result.Truncated) { Write-Host ('下面是已找到的部分结果（上限 {0} 条或超时）。' -f [int]$Result.Count) -ForegroundColor Yellow }
    foreach ($e in @($Result.Entries) | Select-Object -First 40) {
        Write-Host ('  [{0}] {1} → {2}' -f [string]$e.Kind, [string]$e.Title, [string]$e.Target) -ForegroundColor Gray
    }
    Write-Host '仅供人工判断，本工具不改写注册表、不删除任何项目。' -ForegroundColor DarkGray
}

function Invoke-FlowAssoc {
    param($L)
    $res = Get-AssocAudit
    Show-AssocReport -Result $res
    return $res
}
# ════════════════════════ [M11] 受限并行扫描 ════════════════════════
# 22 模块按 Serial 标记分两组：纯文件/注册表类 2-4 路并发 runspace，
# WMI / 服务类串行；-NoParallel 可整体回退串行。
# 每个 runspace dot-source 合并脚本后拥有自己的 $script:findings，主线程合并。

$script:WtParallelWorkerScript = @'
param($ScriptPath, $Queue, $OtherUserProfiles, $QuietMode)
$oldTest = $env:WINTRASH_TEST
$env:WINTRASH_TEST = '1'
try {
    . $ScriptPath
    $script:otherUserProfiles = if ($OtherUserProfiles) { $OtherUserProfiles } else { @() }
    if ($QuietMode) {
        $stub = { param([Parameter(Position = 0, ValueFromRemainingArguments = $true)][object[]]$Object) }
        Set-Item -Path 'Function:script:Write-Host' -Value $stub -ErrorAction SilentlyContinue
    }
    $mods = @{}
    foreach ($m in @($scanModules)) { $mods[[string]$m.Name] = $m }
    $done = [System.Collections.Generic.List[object]]::new()
    $name = $null
    while ($Queue.TryDequeue([ref]$name)) {
        if (-not $mods.ContainsKey($name)) { continue }
        $m = $mods[$name]
        $before = $script:findings.Count
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $err = ''
        try { & $m.Fn } catch { $err = [string]$_.Exception.Message }
        $sw.Stop()
        [void]$done.Add(@{ Name = $name; Found = ($script:findings.Count - $before); Seconds = [double]$sw.Elapsed.TotalSeconds; Error = $err })
    }
    return @{ Findings = @($script:findings | ForEach-Object { $_ }); Done = @($done.ToArray()) }
} finally {
    if ($null -eq $oldTest) { [Environment]::SetEnvironmentVariable('WINTRASH_TEST', $null) } else { $env:WINTRASH_TEST = $oldTest }
}
'@

function Get-WtScanModuleGroups {
    param([object[]]$Modules = $null)
    if ($null -eq $Modules) { $Modules = @($scanModules) }
    $par = [System.Collections.Generic.List[object]]::new()
    $ser = [System.Collections.Generic.List[object]]::new()
    foreach ($m in @($Modules)) {
        if ($null -eq $m) { continue }
        if ([bool]$m.Serial) { [void]$ser.Add($m) } else { [void]$par.Add($m) }
    }
    return @{ Parallel = $par.ToArray(); Serial = $ser.ToArray() }
}

function Get-WtParallelWorkerCount {
    param([int]$ParallelModules = 0, [int]$MaxWorkers = 0, [bool]$NoParallel = $false)
    if ($NoParallel -or $MaxWorkers -eq 1 -or $ParallelModules -lt 2) { return 1 }
    $cpu = 2
    try { $cpu = [int][Environment]::ProcessorCount } catch {}
    $n = [Math]::Min(4, [Math]::Max(2, $cpu))
    if ($MaxWorkers -gt 1) { $n = [Math]::Min($n, $MaxWorkers) }
    if ($n -gt $ParallelModules) { $n = $ParallelModules }
    return $n
}

function Write-WtScanModuleLine {
    param([string]$IndexText, [string]$Name, [int]$Found, [double]$Seconds, [hashtable]$L)
    $countColor = if ($Found -gt 0) { [ConsoleColor]::Yellow } else { [ConsoleColor]::DarkGray }
    $redirected = $false
    try { $redirected = [Console]::IsOutputRedirected } catch {}
    if ($redirected) {
        Write-Host ("√ {0} {1,-12} {2,3} {3}  ({4:N1}s)" -f $IndexText, $Name, $Found, $L.Found, $Seconds)
    } else {
        $w = 120
        try { $w = [Console]::WindowWidth - 1 } catch {}
        Write-Host ("`r" + (' ' * $w) + "`r") -NoNewline
        Write-C '√ ' -Color Green -NoNewline
        Write-C ("{0} {1,-12} " -f $IndexText, $Name) -Color Gray -NoNewline
        Write-C ("{0,3} {1}" -f $Found, $L.Found) -Color $countColor -NoNewline
        Write-C ("  ({0:N1}s)" -f $Seconds) -Color DarkGray
    }
}

function Invoke-SerialScanModule {
    param([object]$Mod, [int]$Index, [int]$Total, [hashtable]$L)
    $before = $script:findings.Count
    $spinnerHandle = Start-ScanSpinner -Text ("[{0,2}/{1}] {2}..." -f $Index, $Total, $Mod.Name)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try { & $Mod.Fn } catch { $script:ScanErrors.Add(([string]$Mod.Name + ': ' + $_.Exception.Message)) }
    finally { $sw.Stop(); Stop-ScanSpinner -Handle $spinnerHandle }
    Write-WtScanModuleLine -IndexText ("[{0,2}/{1}]" -f $Index, $Total) -Name ([string]$Mod.Name) `
        -Found ($script:findings.Count - $before) -Seconds $sw.Elapsed.TotalSeconds -L $L
}

function Invoke-ParallelScanBatch {
    param([object[]]$Modules, [hashtable]$L, [int]$Workers, [string]$ScriptPath)
    $queue = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()
    foreach ($m in $Modules) { $queue.Enqueue([string]$m.Name) }
    $pool = $null
    $jobs = [System.Collections.Generic.List[object]]::new()
    $spinner = Start-ScanSpinner -Text ("[并行 {0} 路] {1} 个模块..." -f $Workers, $Modules.Count)
    try {
        $iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault2()
        $pool = [runspacefactory]::CreateRunspacePool(1, $Workers, $iss, $Host)
        $pool.Open()
        for ($i = 0; $i -lt $Workers; $i++) {
            $ps = [powershell]::Create()
            $ps.RunspacePool = $pool
            [void]$ps.AddScript($script:WtParallelWorkerScript)
            [void]$ps.AddArgument($ScriptPath)
            [void]$ps.AddArgument($queue)
            [void]$ps.AddArgument(@($script:otherUserProfiles))
            [void]$ps.AddArgument([bool]$script:QuietMode)
            $jobs.Add(@{ Ps = $ps; Handle = $ps.BeginInvoke() })
        }
        $mi = 0
        foreach ($j in $jobs) {
            try {
                $res = $j.Ps.EndInvoke($j.Handle)
                if ($null -ne $res) {
                    foreach ($f in @($res.Findings | Where-Object { $null -ne $_ })) { $script:findings.Add($f) }
                    foreach ($d in @($res.Done | Where-Object { $null -ne $_ })) {
                        $mi++
                        if (-not [string]::IsNullOrWhiteSpace([string]$d.Error)) {
                            $script:ScanErrors.Add(([string]$d.Name + ': ' + [string]$d.Error))
                        }
                        Write-WtScanModuleLine -IndexText ("[并行 {0,2}/{1}]" -f $mi, $Modules.Count) `
                            -Name ([string]$d.Name) -Found ([int]$d.Found) -Seconds ([double]$d.Seconds) -L $L
                    }
                }
            } catch {
                $script:ScanErrors.Add('parallel worker: ' + $_.Exception.Message)
            } finally {
                try { $j.Ps.Dispose() } catch {}
            }
        }
    } catch {
        $script:ScanErrors.Add('parallel pool: ' + $_.Exception.Message)
    } finally {
        Stop-ScanSpinner -Handle $spinner
        if ($null -ne $pool) { try { $pool.Close() } catch {}; try { $pool.Dispose() } catch {} }
    }
    # 队列仍有剩余（并行池异常降级）-> 串行补跑，保证 22 模块一个不漏
    $left = $null
    while ($queue.TryDequeue([ref]$left)) {
        foreach ($m in $Modules) {
            if ([string]$m.Name -ne [string]$left) { continue }
            Invoke-SerialScanModule -Mod $m -Index ($Modules.Count + 1) -Total $Modules.Count -L $L
            break
        }
    }
}

function Invoke-AllScans {
    param([hashtable]$L, [int]$MaxWorkers = 0)
    $script:findings.Clear()
    $script:appFingerprint = $null
    $script:ScanErrors.Clear()
    Write-Host ''
    $totalSw = [System.Diagnostics.Stopwatch]::StartNew()
    $groups = Get-WtScanModuleGroups
    $workers = Get-WtParallelWorkerCount -ParallelModules $groups.Parallel.Count `
        -MaxWorkers $MaxWorkers -NoParallel $script:NoParallel
    $scriptPath = $PSCommandPath
    if ([string]::IsNullOrWhiteSpace($scriptPath)) { $scriptPath = Join-Path $PSScriptRoot 'WinTrash.ps1' }
    $parallelOk = $false
    if ($workers -gt 1 -and (Test-Path -LiteralPath $scriptPath)) {
        try {
            Invoke-ParallelScanBatch -Modules $groups.Parallel -L $L -Workers $workers -ScriptPath $scriptPath
            $parallelOk = $true
        } catch {
            $script:ScanErrors.Add('parallel init: ' + $_.Exception.Message)
            $script:findings.Clear()
        }
    }
    if (-not $parallelOk) {
        foreach ($mod in $groups.Parallel) {
            Invoke-SerialScanModule -Mod $mod -Index 1 -Total $scanModules.Count -L $L
        }
    }
    $mi = $groups.Parallel.Count
    foreach ($mod in $groups.Serial) {
        $mi++
        Invoke-SerialScanModule -Mod $mod -Index $mi -Total $scanModules.Count -L $L
    }
    $totalSw.Stop()
}

function Show-ScanSummary {
    param([hashtable]$L)
    Write-Host ''
    Write-Host ('═' * 60) -ForegroundColor Cyan
    Write-Host ("  {0}: {1}" -f $L.Scanning, $script:findings.Count) -ForegroundColor Cyan
    Write-Host ('═' * 60) -ForegroundColor Cyan
    foreach ($g in ($script:findings | Group-Object Category | Sort-Object Count -Descending)) {
        $high = @($g.Group | Where-Object Severity -eq 'High').Count
        $med  = @($g.Group | Where-Object Severity -eq 'Medium').Count
        $info = @($g.Group | Where-Object Severity -eq 'Info').Count
        $size = ($g.Group | Measure-Object SizeMB -Sum).Sum
        $sizeText = if ($size -gt 0) { " | {0:N0} MB" -f $size } else { '' }
        Write-Host ("  {0,-12} {1,3}  (High: {2}, Medium: {3}, Info: {4}){5}" -f $g.Name, $g.Count, $high, $med, $info, $sizeText)
    }
}

function Export-HtmlReport {
    param([string]$Path)
    $enc = { param($s) [System.Net.WebUtility]::HtmlEncode([string]$s) }
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine('<!DOCTYPE html><html lang="zh-CN"><head><meta charset="utf-8"><meta name="color-scheme" content="light dark"><title>WinTrash 报告 Report</title><style>')
    [void]$sb.AppendLine('body{font-family:Segoe UI,Arial,sans-serif;margin:24px;background:#f6f8fa;color:#1f2328}h1{font-size:22px}h2{font-size:17px;margin-top:26px}.sub{color:#57606a;margin-bottom:16px}')
    [void]$sb.AppendLine('table{border-collapse:collapse;width:100%;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,.08);margin-bottom:14px}')
    [void]$sb.AppendLine('th,td{border:1px solid #d0d7de;padding:6px 10px;text-align:left;font-size:13px;vertical-align:top}th{background:#eaeef2}td.mono{font-family:Consolas,monospace;word-break:break-all}')
    [void]$sb.AppendLine('.sev-High{background:#ffebe9}.sev-Medium{background:#fff8c5}.sev-Info{background:#f6f8fa}')
    [void]$sb.AppendLine('.badge{display:inline-block;padding:1px 8px;border-radius:10px;font-size:12px;font-weight:600}.b-High{background:#cf222e;color:#fff}.b-Medium{background:#bf8700;color:#fff}.b-Info{background:#6e7781;color:#fff}')
    [void]$sb.AppendLine('.chart{display:flex;gap:28px;align-items:center;flex-wrap:wrap;background:#fff;border:1px solid #d0d7de;border-radius:8px;padding:16px;margin-bottom:16px}')
    [void]$sb.AppendLine('.pie{width:180px;height:180px;border-radius:50%;box-shadow:0 1px 3px rgba(0,0,0,.12);flex:none}')
    [void]$sb.AppendLine('.legend{list-style:none;margin:0;padding:0;font-size:13px;line-height:1.9;flex:1;min-width:240px}')
    [void]$sb.AppendLine('.dot{display:inline-block;width:11px;height:11px;border-radius:3px;margin-right:8px}')
    [void]$sb.AppendLine('.meta{color:#57606a;font-size:12px}')
    [void]$sb.AppendLine('details{border:1px solid #d0d7de;border-radius:8px;margin-bottom:14px;background:#fff;padding:6px 14px}')
    [void]$sb.AppendLine('summary{cursor:pointer;font-weight:600;padding:6px 0;font-size:14px}details table{margin-top:10px}')
    [void]$sb.AppendLine('@media (prefers-color-scheme: dark){body{background:#0d1117;color:#e6edf3}.sub,.meta{color:#8b949e}')
    [void]$sb.AppendLine('table,details,.chart{background:#161b22}th{background:#21262d}th,td,details,.chart{border-color:#30363d}')
    [void]$sb.AppendLine('.sev-High{background:#3d1518}.sev-Medium{background:#3a2d00}.sev-Info{background:#161b22}}')
    [void]$sb.AppendLine('</style></head><body><h1>🧹 WinTrash 扫描报告 Scan Report</h1>')
    $mode = if (Test-IsAdmin) { '管理员 Admin' } else { '普通用户 User' }
    [void]$sb.AppendLine(('<div class="sub">主机 Host {0} | 时间 Time {1} | 发现 Findings: {2} | 权限 {3}</div>' -f (& $enc $env:COMPUTERNAME), (Get-Date -Format 'yyyy-MM-dd HH:mm'), $script:findings.Count, $mode))
    # ---- 分类统计与配色 ----
    $groups = @($script:findings | Group-Object Category | Sort-Object Count -Descending)
    $total = $script:findings.Count
    $sevOrder = @{ High = 0; Medium = 1; Info = 2 }
    $palette = @('#1f77b4', '#ff7f0e', '#2ca02c', '#d62728', '#9467bd', '#8c564b', '#e377c2', '#7f7f7f', '#bcbd22', '#17becf', '#aec7e8', '#ffbb78')
    # ---- 分类占比饼图（纯 CSS conic-gradient，离线可用，无外部资源）----
    $acc = 0.0
    $stops = @()
    for ($ci = 0; $ci -lt $groups.Count; $ci++) {
        $pct = if ($total -gt 0) { ($groups[$ci].Count / $total) * 100 } else { 0 }
        $stops += ('{0} {1:N2}% {2:N2}%' -f $palette[$ci % $palette.Count], $acc, ($acc + $pct))
        $acc += $pct
    }
    $grad = if ($stops.Count -gt 0) { 'conic-gradient(' + ($stops -join ', ') + ')' } else { '#d0d7de' }
    [void]$sb.AppendLine('<div class="chart"><div class="pie" style="background:' + $grad + '"></div><ul class="legend">')
    for ($ci = 0; $ci -lt $groups.Count; $ci++) {
        $pct = if ($total -gt 0) { [math]::Round(($groups[$ci].Count / $total) * 100, 1) } else { 0 }
        $sizeMB = (($groups[$ci].Group | Measure-Object SizeMB -Sum).Sum)
        [void]$sb.AppendLine(('<li><span class="dot" style="background:{0}"></span>{1} — {2} 项 ({3}%) | {4:N0} MB</li>' -f $palette[$ci % $palette.Count], (& $enc $groups[$ci].Name), $groups[$ci].Count, $pct, $sizeMB))
    }
    if ($groups.Count -eq 0) { [void]$sb.AppendLine('<li>没有发现任何残留 / no findings</li>') }
    [void]$sb.AppendLine('</ul><div class="meta">按类别统计 / by category</div></div>')
    # ---- 汇总表 ----
    [void]$sb.AppendLine('<table><tr><th>类别 Category</th><th>数量 Count</th><th>高危 High</th><th>中危 Medium</th><th>提示 Info</th><th>MB</th></tr>')
    foreach ($g in $groups) {
        [void]$sb.AppendLine(('<tr><td>{0}</td><td>{1}</td><td>{2}</td><td>{3}</td><td>{4}</td><td>{5:N0}</td></tr>' -f (& $enc $g.Name), $g.Count,
            @($g.Group | Where-Object Severity -eq 'High').Count, @($g.Group | Where-Object Severity -eq 'Medium').Count,
            @($g.Group | Where-Object Severity -eq 'Info').Count, (($g.Group | Measure-Object SizeMB -Sum).Sum)))
    }
    [void]$sb.AppendLine('</table>')
    # ---- 明细：按类别折叠，首个分类默认展开 ----
    [void]$sb.AppendLine('<h2>分类明细 Details</h2>')
    $firstGroup = $true
    foreach ($g in $groups) {
        $openAttr = if ($firstGroup) { ' open' } else { '' }
        $firstGroup = $false
        $hi = @($g.Group | Where-Object Severity -eq 'High').Count
        $me = @($g.Group | Where-Object Severity -eq 'Medium').Count
        $inf = @($g.Group | Where-Object Severity -eq 'Info').Count
        $mb = (($g.Group | Measure-Object SizeMB -Sum).Sum)
        [void]$sb.AppendLine(('<details{0}><summary>{1} — {2} 项 (High {3} / Medium {4} / Info {5}) | {6:N0} MB</summary>' -f $openAttr, (& $enc $g.Name), $g.Count, $hi, $me, $inf, $mb))
        [void]$sb.AppendLine('<table><tr><th>级别 Sev</th><th>名称 Name</th><th>目标 Target</th><th>详情 Detail</th><th>溯源 Trace [B2]</th></tr>')
        foreach ($f in ($g.Group | Sort-Object @{E={$sevOrder[$_.Severity]}}, Name)) {
            $sev = $f.Severity
            $sevLabel = @{ High = '高危 High'; Medium = '中危 Medium'; Info = '提示 Info' }[$sev]
            [void]$sb.AppendLine(('<tr class="sev-{0}"><td><span class="badge b-{0}">{1}</span></td><td>{2}</td><td class="mono">{3}</td><td>{4}</td><td class="sub">{5}</td></tr>' -f $sev, $sevLabel, (& $enc $f.Name), (& $enc $f.Target), (& $enc $f.Detail), (& $enc ([string]$f.Source))))
        }
        [void]$sb.AppendLine('</table></details>')
    }
    [void]$sb.AppendLine('<div class="sub">WinTrash Toolkit - MIT License | WinTrash-CN</div></body></html>')
    [System.IO.File]::WriteAllText($Path, $sb.ToString(), [System.Text.UTF8Encoding]::new($true))
}

function Invoke-FlowScan {
    param([hashtable]$L)
    # [WinTrash-CN] 非管理员时先说明：部分位置会跳过/无法访问，报错属正常
    if (-not (Test-IsAdmin) -and $L.ScanNonAdminHint) {
        Write-Host ''
        Write-C ('  ' + $L.ScanNonAdminHint) -Color Yellow
    }
    if ($script:ScanOtherUsers) { Request-MultiUserScan -L $L -Auto } else { Request-MultiUserScan -L $L }
    Invoke-AllScans -L $L
    Show-ScanSummary -L $L
    Save-ScanHistoryAndDiff -L $L
    $html = Join-Path (Get-WtDataDir) ("wintrash-report_{0}.html" -f (Get-Date -Format 'yyyyMMdd_HHmm'))
    Export-HtmlReport -Path $html
    Write-Host ''
    Write-Host ($L.ReportSaved -f $html) -ForegroundColor Green
    if ($script:Language -ne 'vi') { Write-Host $L.NoteVi -ForegroundColor DarkGray }
    # [WinTrash-CN] 扫描结束再提醒一次（此时用户已看到实际有多少项被跳过）
    if (-not (Test-IsAdmin)) {
        Write-Host ''
        Write-C ('  ' + $L.ScanNonAdminHint) -Color Yellow
    }
    # [E6] 非 -Quiet 的 -Action scan 同样支持 -FailOn / -Threshold 退出码
    $script:ScanExitCode = Get-QuietFailCode -Findings @($script:findings) -FailOn $script:FailOn `
        -Threshold $script:Threshold -ScanErrorCount $script:ScanErrors.Count
}

function Invoke-FlowClean {
    param([hashtable]$L, [switch]$DevOnly)
    if ($DevOnly) {
        $script:findings.Clear()
        $spinnerHandle = Start-ScanSpinner -Text 'DevTrash...'
        try { Invoke-ScanDevTrash } finally { Stop-ScanSpinner -Handle $spinnerHandle }
    } else {
        if (-not (Test-IsAdmin) -and $L.ScanNonAdminHint) {
            Write-Host ''
            Write-C ('  ' + $L.ScanNonAdminHint) -Color Yellow
        }
        Request-MultiUserScan -L $L
        Invoke-AllScans -L $L
        Show-ScanSummary -L $L
    }
    # Áp danh sách bỏ qua (wintrash.ignore.json)
    $ignoreIds = @(Get-IgnoreList)
    $allRemovable = @($script:findings | Where-Object { $_.RemoveKind -ne 'None' })
    $removable = @($allRemovable | Where-Object { $ignoreIds -notcontains (Get-FindingId $_) })
    $hiddenCount = $allRemovable.Count - $removable.Count
    if ($hiddenCount -gt 0) {
        Write-Host ''
        Write-C ($L.IgnoredHidden -f $hiddenCount) -Color DarkGray
        Write-Host ''
    }
    if ($removable.Count -eq 0) {
        Write-Host ''
        Write-Host $L.NothingFound -ForegroundColor Green
        return
    }
    $labels = foreach ($f in $removable) {
        $sizeText = if ($f.SizeMB -gt 0) { " ({0:N0} MB)" -f $f.SizeMB } else { '' }
        "[{0}] {1}{2} → {3}" -f $f.Category, $f.Name, $sizeText, $f.Target
    }
    $sevs = foreach ($f in $removable) { $f.Severity }
    $selectedIdx = Show-CheckboxMenu -Labels @($labels) -Severities @($sevs) -Title $L.PickerTitle -Help $L.PickerHelp -AllowIgnore
    # Ghi các mục user bấm I vào ignore list (kể cả khi Esc)
    if ($script:pickerIgnored.Count -gt 0) {
        $newIgnoreIds = @($script:pickerIgnored | ForEach-Object { Get-FindingId $removable[$_] })
        Add-ToIgnoreList -Ids $newIgnoreIds
        Write-C ($L.IgnoredHidden -f $newIgnoreIds.Count) -Color DarkGray
        Write-Host ''
    }
    if ($null -eq $selectedIdx) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
    if ($selectedIdx.Count -eq 0) { Write-Host $L.NothingSel -ForegroundColor Yellow; return }

    $selected = @($selectedIdx | ForEach-Object { $removable[$_] })
    Show-ImpactPreview -Selected $selected -L $L   # [B4] 清理前影响面预览
    $answer = Read-Host ($L.ConfirmDel -f $selected.Count)
    if ($answer -notmatch '^[yY]') { Write-Host $L.NothingSel -ForegroundColor Yellow; return }

    # Chưa phải admin mà có mục cần admin -> đề nghị mở cửa sổ Administrator
    # (tránh cảnh cả trăm dòng lỗi "Access is denied" như trước)
    if (-not (Test-IsAdmin)) {
        $adminNeeded = @($selected | Where-Object { Test-FindingNeedsAdmin -Finding $_ })
        if ($adminNeeded.Count -gt 0 -and (Test-Interactive)) {
            $elevAnswer = Read-Host ($L.ElevateAsk -f $adminNeeded.Count, $selected.Count)
            if ($elevAnswer -match '^[yY]') {
                # Lưu danh sách ID đã chọn -> cửa sổ admin quét lại và dọn đúng các mục này
                $pendingDir = Join-Path (Get-WtDataDir) 'WinTrashBackups'
                if (-not (Test-Path -LiteralPath $pendingDir)) { New-Item -ItemType Directory -Path $pendingDir -Force | Out-Null }
                $ids = @($selected | ForEach-Object { Get-FindingId $_ })
                ConvertTo-Json $ids | Set-Content -LiteralPath (Join-Path $pendingDir 'pending-clean.json') -Encoding UTF8
                $argStr = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Language {1} -Action clean-resume -DataDir "{2}"' -f $PSCommandPath, $script:Language, (Get-WtDataDir)
                Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argStr
                Write-Host $L.ElevateLaunched -ForegroundColor Green
                return
            }
            # Chọn n: chỉ dọn phần làm được ở quyền thường
            $selected = @($selected | Where-Object { -not (Test-FindingNeedsAdmin -Finding $_) })
            Write-Host ($L.SkippedAdmin -f $adminNeeded.Count) -ForegroundColor Yellow
            if ($selected.Count -eq 0) { return }
        }
    }
    Remove-SelectedFindings -Selected $selected -L $L -RestorePoint:$script:RestorePoint
}

function Invoke-FlowCleanResume {
    # Chạy trong cửa sổ Administrator: đọc danh sách ID đã chọn, quét lại, dọn đúng các mục đó
    param([hashtable]$L)
    $pendingFile = Join-Path (Get-WtDataDir) 'WinTrashBackups\pending-clean.json'
    if (-not (Test-Path -LiteralPath $pendingFile)) { Write-Host $L.ResumeNothing -ForegroundColor Yellow; return }
    $ids = @(Get-Content -LiteralPath $pendingFile -Raw | ConvertFrom-Json)
    Remove-Item -LiteralPath $pendingFile -Force -ErrorAction SilentlyContinue
    Request-MultiUserScan -L $L -Auto   # bao phủ cả mục của user khác trong danh sách đã chọn
    Invoke-AllScans -L $L
    if (@($ids | Where-Object { $_ -like 'DevTrash|*' }).Count -gt 0) {
        $spinnerHandle = Start-ScanSpinner -Text 'DevTrash...'
        try { Invoke-ScanDevTrash } finally { Stop-ScanSpinner -Handle $spinnerHandle }
    }
    $selected = @($script:findings | Where-Object { $_.RemoveKind -ne 'None' -and $ids -contains (Get-FindingId $_) })
    if ($selected.Count -eq 0) { Write-Host $L.ResumeNothing -ForegroundColor Yellow; return }
    Remove-SelectedFindings -Selected $selected -L $L -RestorePoint:$script:RestorePoint
}

function Invoke-FlowHealth {
    param([hashtable]$L)
    # [C2] 一键体检：基础清理 -> 深度清理 -> 安全审计（CLI 等价入口，GUI 为主）
    # [M9] 末尾追加 0-100 评分卡 / 扣分明细 / 最近 12 次趋势 / 清理战报
    $finishReport = {
        Show-StartupAuditReport -L $L
        Show-HealthScoreReport -L $L
    }
    if ($script:ScanOtherUsers) { Request-MultiUserScan -L $L -Auto } else { Request-MultiUserScan -L $L }
    Invoke-AllScans -L $L
    $report = @(Get-HealthReport -Items @($script:findings))
    Write-Host ''
    Write-Host $L.HealthTitle -ForegroundColor Cyan
    $total = 0
    foreach ($rep in $report) {
        $total = $total + [int]$rep.Count
        $risk = Get-HealthRiskLabel -Risk ([string]$rep.Risk) -L $L
        Write-Host ('  ' + (Get-HealthStepTitle -Step $rep -L $L) + '  [' + $risk + ']') -ForegroundColor Cyan
        $desc = Get-HealthStepDesc -Step $rep -L $L
        if ($desc) { Write-Host ('    ' + $desc) -ForegroundColor DarkGray }
        Write-Host (('    ' + [string]$L.HealthStepSummary) -f ([int]$rep.Count), ([double]$rep.SizeMB), ([int]$rep.Removable))
        foreach ($it in @($rep.Items)) {
            Write-Host ('      - [' + [string]$it.Category + '] ' + [string]$it.Name + ' -> ' + [string]$it.Target)
        }
    }
    Write-Host ''
    if ($total -eq 0) { Write-Host $L.HealthNothing -ForegroundColor Green; Write-Host ''; & $finishReport; return }
    if (-not (Test-Interactive)) { Write-Host ($L.HealthDone -f $total) -ForegroundColor Green; Write-Host ''; & $finishReport; return }
    foreach ($rep in $report) {
        if (-not [bool]$rep.Cleanable) { continue }
        $targets = @(@($rep.Items) | Where-Object { [string]$_.RemoveKind -ne 'None' })
        if ($targets.Count -eq 0) { continue }
        $ans = Read-Host (([string]$L.HealthCleanStep) -f $targets.Count)
        if ($ans -notmatch '^[yY]') { continue }
        Remove-SelectedFindings -Selected $targets -L $L -RestorePoint:$script:RestorePoint
    }
    Write-Host ($L.HealthDone -f $total) -ForegroundColor Green
    Write-Host ''
    & $finishReport
}

# ──────────────────────────── [M10] 定向厂商清理（只读报告） ────────────────────────────
function Invoke-FlowVendor {
    param([hashtable]$L, [string]$Name)
    # 只跑 CnVendor 中匹配厂商的规则：只读报告，不清理、不写 HTML / 扫描历史
    $cfg = Get-CnVendorRulesConfig
    $all = @($cfg.Vendors | Where-Object { $null -ne $_ -and $_.disabled -ne $true })
    $labels = @($all | ForEach-Object {
        $d = if ($_.display) { [string]$_.display } else { [string]$_.vendor }
        ('{0} ({1})' -f $d, [string]$_.vendor)
    })
    $kw = ''
    if ($Name) { $kw = ([string]$Name).Trim() }
    if (-not $kw) {
        Write-Host ''
        Write-Host ([string]$L.VendorCliUsage) -ForegroundColor Yellow
        Write-Host (([string]$L.VendorCliAvailable) -f $all.Count, ($labels -join ', ')) -ForegroundColor DarkGray
        return
    }
    $kwLower = $kw.ToLowerInvariant()
    $matched = [System.Collections.Generic.List[object]]::new()
    foreach ($v in $all) {
        $hay = [System.Collections.Generic.List[string]]::new()
        [void]$hay.Add([string]$v.vendor)
        [void]$hay.Add([string]$v.display)
        foreach ($p in @($v.presence.namePatterns)) { if ($p) { [void]$hay.Add([string]$p) } }
        foreach ($p in @($v.presence.folders)) { if ($p) { [void]$hay.Add([string]$p) } }
        foreach ($r in @($v.rules)) {
            if ($null -eq $r) { continue }
            if ($r.path) { [void]$hay.Add([string]$r.path) }
            if ($r.name) { [void]$hay.Add([string]$r.name) }
        }
        $hit = $false
        foreach ($h in $hay) {
            if (([string]$h).ToLowerInvariant().Contains($kwLower)) { $hit = $true; break }
        }
        if (-not $hit) {
            foreach ($p in @($v.presence.namePatterns)) {
                if (-not $p) { continue }
                try { if ($kw -match [string]$p) { $hit = $true; break } } catch { }
            }
        }
        if ($hit) { [void]$matched.Add($v) }
    }
    if ($matched.Count -eq 0) {
        Write-Host ''
        Write-Host (([string]$L.VendorCliNoMatch) -f $kw, $all.Count, ($labels -join ', ')) -ForegroundColor Yellow
        return
    }
    Write-Host ''
    Write-Host (([string]$L.VendorCliTitle) -f $kw) -ForegroundColor Cyan
    $totalHits = 0
    foreach ($v in $matched) {
        $label = if ($v.display) { [string]$v.display } else { [string]$v.vendor }
        Write-Host ('  [' + [string]$v.vendor + '] ' + $label) -ForegroundColor White
        $present = Test-CnVendorPresent -Vendor $v
        if ($present) {
            Write-Host ([string]$L.VendorCliPresent) -ForegroundColor Yellow
            continue
        }
        Write-Host ([string]$L.VendorCliAbsent) -ForegroundColor DarkGray
        $res = Invoke-CnVendorRuleTest -Vendor $v -Label $label
        $hits = @($res.Hits)
        $totalHits += $hits.Count
        if ($hits.Count -eq 0) { Write-Host ([string]$L.VendorCliNoHits) -ForegroundColor DarkGray; continue }
        Write-Host (([string]$L.VendorCliHitCount) -f $hits.Count) -ForegroundColor Green
        foreach ($h in $hits) {
            $size = if ([double]$h.SizeMB -gt 0) { ('  {0:N0} MB' -f [double]$h.SizeMB) } else { '' }
            Write-Host (([string]$L.VendorCliHitLine) -f [string]$h.Type, [string]$h.Name, [string]$h.Target, [string]$h.Severity, $size) -ForegroundColor Gray
        }
    }
    Write-Host ''
    Write-Host (([string]$L.VendorCliDone) -f $matched.Count, $totalHits) -ForegroundColor Cyan
}

# ──────────────────────────── [M2] 启动项安全审计（只读） ────────────────────────────
function Show-StartupAuditReport {
    param([hashtable]$L, $Result = $null)
    if ($null -eq $Result) { $Result = Invoke-StartupAudit -BudgetSeconds 4.0 }
    Write-Host ([string]$L.AuditCliTitle) -ForegroundColor Cyan
    Write-Host (([string]$L.AuditCliSummary) -f [int]$Result.Total, [int]$Result.Tagged, [double]$Result.Elapsed) -ForegroundColor Cyan
    if ([int]$Result.Total -eq 0) { Write-Host ([string]$L.AuditCliEmpty) -ForegroundColor Yellow; return }
    if ([int]$Result.Tagged -eq 0) {
        Write-Host ([string]$L.AuditCliNone) -ForegroundColor Green
    } else {
        foreach ($e in @($Result.Results)) {
            $lbl = @()
            foreach ($tg in @($e.Tags)) { $lbl += (Get-AuditTagLabel -Id ([string]$tg.Id) -L $L) }
            Write-Host ('  [' + ($lbl -join ' / ') + '] ' + [string]$e.Source + ' · ' + [string]$e.Name) -ForegroundColor Yellow
            if ([string]$e.Command) { Write-Host ('      ' + [string]$e.Command) -ForegroundColor DarkGray }
            foreach ($tg in @($e.Tags)) {
                if ([string]$tg.Detail) { Write-Host ('      - ' + (Get-AuditTagLabel -Id ([string]$tg.Id) -L $L) + ': ' + [string]$tg.Detail) -ForegroundColor DarkGray }
            }
        }
    }
    Write-Host ''
    Write-Host ([string]$L.AuditCliDisclaimer) -ForegroundColor DarkGray
    Write-Host ([string]$L.AuditCliHint) -ForegroundColor DarkGray
}

function Invoke-FlowAudit {
    param([hashtable]$L)
    # [M2] 启动项安全审计（只读；不写 findings、不提供清理交互）
    Write-Host ''
    Show-StartupAuditReport -L $L
}

function Invoke-FlowSnapshot {
    param([hashtable]$L)
    # [C4] 快照对比与回滚中心（CLI 等价入口，GUI 为主）
    $snapRoot = Join-Path (Get-WtDataDir) 'WinTrashSnapshots'
    $snaps = @(Get-SnapshotList -Root $snapRoot)
    Write-Host ''
    Write-Host $L.SnapshotTitle -ForegroundColor Cyan
    Write-Host ('  ' + [string]$L.SnapshotIntro) -ForegroundColor DarkGray
    if ($snaps.Count -eq 0) {
        Write-Host $L.SnapshotEmpty -ForegroundColor Yellow
    } else {
        Write-Host ('  ' + [string]$L.SnapshotDiffTitle) -ForegroundColor Cyan
        if ($snaps.Count -lt 2) {
            Write-Host ('    ' + [string]$L.SnapshotNoDiff) -ForegroundColor DarkGray
        } else {
            $oldSnap = Get-SnapshotDetail -Path $snaps[1].Path
            $newSnap = Get-SnapshotDetail -Path $snaps[0].Path
            if ($null -ne $oldSnap -and $null -ne $newSnap) {
                $cmp = Compare-SnapshotState -Old $oldSnap -New $newSnap
                Write-Host ('    ' + (([string]$L.SnapshotAdded) -f @($cmp.Added).Count)) -ForegroundColor Green
                Write-Host ('    ' + (([string]$L.SnapshotRemoved) -f @($cmp.Removed).Count)) -ForegroundColor Yellow
                Write-Host ('    ' + (([string]$L.SnapshotKept) -f [int]$cmp.Kept)) -ForegroundColor DarkGray
                Write-Host ('    ' + (([string]$L.SnapshotSysChanged) -f @($cmp.SystemChanges).Count)) -ForegroundColor DarkGray
                foreach ($sc in @($cmp.SystemChanges)) {
                    Write-Host ('      - ' + [string]$sc.Name + ': ' + [string]$sc.Old + ' -> ' + [string]$sc.New) -ForegroundColor DarkGray
                }
            }
        }
        foreach ($s in $snaps) {
            Write-Host ('    ' + [string]$s.Name + '  ' + [string]$s.Date + '  ' + [string]$s.Label + '  ' + [string]$s.Total + ' items') -ForegroundColor Gray
        }
    }

    Write-Host ''
    Write-Host ('  ' + [string]$L.SnapshotBatchTitle) -ForegroundColor Cyan
    $batches = @(Get-BackupBatchInfo -Root (Join-Path (Get-WtDataDir) 'WinTrashBackups'))
    if ($batches.Count -eq 0) {
        Write-Host ('    ' + [string]$L.SnapshotBatchEmpty) -ForegroundColor Yellow
        return
    }
    for ($bi = 0; $bi -lt [Math]::Min($batches.Count, 15); $bi++) {
        $b = $batches[$bi]
        Write-Host ('    {0}. {1}  ({2} items, {3} reg, {4} task)' -f ($bi + 1), [string]$b.Name, [int]$b.Items, [int]$b.Reg, [int]$b.Tasks) -ForegroundColor Gray
    }
    if (-not (Test-Interactive)) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
    Write-Host ('  ' + (([string]$L.SnapshotRollbackAsk) -f [string]$batches[0].Name)) -ForegroundColor Yellow
    $choice = Read-Host '>'
    $sel = 0
    if (-not [int]::TryParse($choice, [ref]$sel) -or $sel -lt 1 -or $sel -gt $batches.Count) { return }
    $dir = [string]$batches[$sel - 1].Dir
    $r = Invoke-BatchRollback -Dir $dir
    Write-Host ''
    Write-Host (([string]$L.SnapshotRollbackDone) -f [int]$r.Ok, [int]$r.Fail) -ForegroundColor $(if ([int]$r.Fail) { 'Yellow' } else { 'Green' })
}

function Invoke-FlowRestore {
    param([hashtable]$L)
    $backupRoot = Join-Path (Get-WtDataDir) 'WinTrashBackups'
    $backups = @(Get-ChildItem -LiteralPath $backupRoot -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
    if ($backups.Count -eq 0) { Write-Host $L.RestoreNothing -ForegroundColor Yellow; return }

    Write-Host ''
    Write-Host $L.RestoreTitle -ForegroundColor Cyan
    for ($bi = 0; $bi -lt [Math]::Min($backups.Count, 15); $bi++) {
        $regCount = @(Get-ChildItem -LiteralPath $backups[$bi].FullName -Filter '*.reg' -ErrorAction SilentlyContinue).Count
        $xmlCount = @(Get-ChildItem -LiteralPath $backups[$bi].FullName -Filter '*.xml' -ErrorAction SilentlyContinue).Count
        Write-Host ("  {0}. {1}  ({2} .reg, {3} task)" -f ($bi + 1), $backups[$bi].Name, $regCount, $xmlCount)
    }
    if (-not (Test-Interactive)) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
    $choice = Read-Host '>'
    $sel = 0
    if (-not [int]::TryParse($choice, [ref]$sel) -or $sel -lt 1 -or $sel -gt $backups.Count) { return }
    $dir = $backups[$sel - 1].FullName

    # [M6] 统一回滚核心：注册表 / 计划任务 / PATH / 环境变量 / 服务配置 / 防火墙规则
    $progressCb = {
        param($ev)
        $line = [string]$ev.Text
        if ($line.StartsWith('OK   ')) {
            Write-StatusLine ("  √ " + $line.Substring(5)) -Color Green -Persist
        } elseif ($line.StartsWith('FAIL ')) {
            Write-StatusLine ("  × " + $line.Substring(5)) -Color Red -Persist
        } else {
            Write-StatusLine ("  " + $line) -Color Gray -Persist
        }
    }
    $r = Invoke-WtBackupRollbackCore -Dir $dir -Progress $progressCb
    $ok = [int]$r.Ok; $fail = [int]$r.Fail
    Write-Host ''
    Write-Host ($L.RestoreDone -f $ok, $fail) -ForegroundColor $(if ($fail) { 'Yellow' } else { 'Green' })
    Write-Host '提示：已进入回收站的目录/文件，请从 Windows 回收站恢复。' -ForegroundColor DarkGray
}

function Invoke-FlowTemp {
    param([hashtable]$L)
    $targets = @(
        @{ Label = 'User Temp';    Path = $env:TEMP },
        @{ Label = 'Windows Temp'; Path = (Join-Path (Get-SafeFolderPath -Name 'SystemRoot') 'Temp') },
        @{ Label = 'CrashDumps';   Path = (Join-Path (Get-SafeFolderPath -Name 'LocalAppData') 'CrashDumps') }
    )
    $cutoff = (Get-Date).AddHours(-24)
    Write-Host ''
    Write-Host $L.TempTitle -ForegroundColor Cyan
    $allFiles = [System.Collections.Generic.List[object]]::new()
    foreach ($t in $targets) {
        if (-not (Test-Path -LiteralPath $t.Path)) { continue }
        Write-StatusLine ("  {0} {1}..." -f (Get-SpinFrame), $t.Label)
        $files = @(Get-ChildItem -LiteralPath $t.Path -Recurse -File -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -lt $cutoff })
        $sizeMB = [math]::Round((($files | Measure-Object Length -Sum).Sum) / 1MB, 0)
        foreach ($f in $files) { $allFiles.Add($f) }
        Write-StatusLine ("  √ {0,-14} {1,6} file, {2,8:N0} MB   ({3})" -f $t.Label, $files.Count, $sizeMB, $t.Path) -Color Gray -Persist
    }
    $totalMB = [math]::Round((($allFiles | Measure-Object Length -Sum).Sum) / 1MB, 0)
    if ($allFiles.Count -eq 0 -or $totalMB -lt 1) { Write-Host $L.TempNothing -ForegroundColor Green; return }
    if (-not (Test-Interactive)) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }

    $answer = Read-Host ($L.TempConfirm -f $totalMB)
    if ($answer -notmatch '^[yY]') { Write-Host $L.NothingSel -ForegroundColor Yellow; return }
    $deleted = 0; $freedBytes = 0
    foreach ($f in $allFiles) {
        try {
            $len = $f.Length
            Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop
            $deleted++; $freedBytes += $len
        } catch {}   # file đang bị khóa - bỏ qua, không sao
    }
    # Dọn thư mục rỗng còn sót trong Temp user
    Get-ChildItem -LiteralPath $env:TEMP -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        if (-not (Get-ChildItem -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue)) {
            Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
        }
    }
    Write-Host ($L.TempDone -f [math]::Round($freedBytes / 1MB, 0), $deleted) -ForegroundColor Green
}

# [B3] Invoke-FlowSchedule chuyển sang src/70-extras/schedule.ps1 (cấu hình được)

function Invoke-FlowDownloads {
    param([hashtable]$L)
    $dl = (Get-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders' -ErrorAction SilentlyContinue).'{374DE290-123F-4565-9164-39C4925E467B}'
    if (-not $dl) { $dl = Join-Path (Get-SafeFolderPath -Name 'UserProfile') 'Downloads' }
    $dl = Expand-SafePath -Path $dl
    if (-not $dl) { $dl = Join-Path (Get-SafeFolderPath -Name 'UserProfile') 'Downloads' }

    $categories = [ordered]@{
        'Documents'  = @('.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.txt', '.md', '.csv', '.odt', '.ods', '.rtf', '.epub', '.mobi', '.xps', '.one')
        'Images'     = @('.jpg', '.jpeg', '.png', '.gif', '.webp', '.svg', '.bmp', '.ico', '.heic', '.tif', '.tiff', '.raw', '.psd', '.ai', '.avif')
        'Videos'     = @('.mp4', '.mkv', '.avi', '.mov', '.wmv', '.webm', '.flv', '.m4v', '.ts', '.mpg', '.mpeg')
        'Audio'      = @('.mp3', '.wav', '.flac', '.m4a', '.ogg', '.aac', '.wma', '.opus', '.mid')
        'Archives'   = @('.zip', '.rar', '.7z', '.tar', '.gz', '.bz2', '.xz', '.tgz', '.cab')
        'Installers' = @('.exe', '.msi', '.msix', '.msixbundle', '.appx', '.appxbundle', '.msu', '.apk', '.ipa')
        'DiskImages' = @('.iso', '.img', '.vhd', '.vhdx', '.dmg', '.wim')
        'Code'       = @('.js', '.ts', '.py', '.ps1', '.sh', '.bat', '.cmd', '.json', '.xml', '.yml', '.yaml', '.sql', '.ipynb', '.c', '.cpp', '.cs', '.java', '.go', '.rs', '.html', '.css')
        'Fonts'      = @('.ttf', '.otf', '.woff', '.woff2')
        'Torrents'   = @('.torrent')
        'Subtitles'  = @('.srt', '.ass', '.vtt')
    }
    $skipExt = @('.crdownload', '.part', '.partial', '.tmp', '.download', '.opdownload', '.!ut')
    $ageCutoff = (Get-Date).AddHours(-1)

    $plan = [System.Collections.Generic.List[object]]::new()
    foreach ($file in (Get-ChildItem -LiteralPath $dl -File -ErrorAction SilentlyContinue)) {
        $ext = $file.Extension.ToLowerInvariant()
        if ($file.Name -eq 'desktop.ini' -or $skipExt -contains $ext) { continue }
        if ($file.LastWriteTime -gt $ageCutoff) { continue }
        foreach ($cat in $categories.Keys) {
            if ($categories[$cat] -contains $ext) {
                $plan.Add([PSCustomObject]@{ File = $file; Category = $cat })
                break
            }
        }
    }
    if ($plan.Count -eq 0) { Write-Host $L.DlNothing -ForegroundColor Green; return }

    $groups = @($plan | Group-Object Category | Sort-Object Count -Descending)
    $labels = foreach ($g in $groups) {
        $size = [math]::Round((($g.Group.File | Measure-Object Length -Sum).Sum) / 1MB, 0)
        "{0}  -  {1} file, {2:N0} MB" -f $g.Name, $g.Count, $size
    }
    $selectedIdx = Show-CheckboxMenu -Labels @($labels) -Title $L.DlTitle -Help $L.PickerHelp
    if ($null -eq $selectedIdx) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
    if ($selectedIdx.Count -eq 0) { Write-Host $L.NothingSel -ForegroundColor Yellow; return }

    $undoLog = [System.Collections.Generic.List[object]]::new()
    $moved = 0
    foreach ($gi in $selectedIdx) {
        $group = $groups[$gi]
        $targetDir = Join-Path $dl $group.Name
        if (-not (Test-Path -LiteralPath $targetDir)) { New-Item -ItemType Directory -Path $targetDir -Force | Out-Null }
        foreach ($item in $group.Group) {
            try {
                $destPath = Join-Path $targetDir $item.File.Name
                $counter = 1
                while (Test-Path -LiteralPath $destPath) {
                    $destPath = Join-Path $targetDir ("{0} ({1}){2}" -f $item.File.BaseName, $counter, $item.File.Extension)
                    $counter++
                }
                Move-Item -LiteralPath $item.File.FullName -Destination $destPath
                $undoLog.Add([PSCustomObject]@{ From = $item.File.FullName; To = $destPath })
                $moved++
            } catch {
                Write-Host ("  × {0}: {1}" -f $item.File.Name, $_.Exception.Message) -ForegroundColor Red
            }
        }
        Write-Host ("  √ {0}: {1} file" -f $group.Name, $group.Count) -ForegroundColor Green
    }
    if ($undoLog.Count -gt 0) {
        $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
        $logDir = Join-Path (Get-WtDataDir) 'DownloadsLogs'
        if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
        $undoPath = Join-Path $logDir "Undo-Downloads_$timestamp.ps1"
        $undoLines = [System.Collections.Generic.List[string]]::new()
        $undoLines.Add('$ErrorActionPreference = "Continue"')
        foreach ($entry in $undoLog) {
            $from = $entry.To -replace "'", "''"
            $to = $entry.From -replace "'", "''"
            $undoLines.Add("Move-Item -LiteralPath '$from' -Destination '$to' -ErrorAction Continue")
        }
        Set-Content -LiteralPath $undoPath -Value $undoLines -Encoding UTF8
        $undoLog | Export-Csv -LiteralPath (Join-Path $logDir "moves_$timestamp.csv") -NoTypeInformation -Encoding UTF8
        Write-Host ''
        Write-Host ($L.DlDone -f $moved, $undoPath) -ForegroundColor Green
    }
}

function Invoke-FlowInstall {
    param([hashtable]$L, [string]$Package)
    $npm = Get-Command npm -ErrorAction SilentlyContinue
    if (-not $npm) { Write-Host $L.NeedNode -ForegroundColor Red; return }
    try {
        $ver = (& node --version) -replace '^v', ''
        if ([version]$ver -lt [version]'18.0') { Write-Host $L.NeedNode -ForegroundColor Red; return }
    } catch {}
    # Chạy TRỰC TIẾP trong console (không spinner, không cửa sổ ẩn):
    # - người dùng thấy tiến trình thật của npm/npx
    # - installer TƯƠNG TÁC như Claudefy (có menu chọn) hoạt động bình thường
    #   (trước đây chạy ẩn -> installer chờ phím trong cửa sổ vô hình = tưởng bị treo)
    Write-Host ''
    Write-C ("═══ {0} {1} ═══" -f $L.Installing, $Package) -Color Cyan
    Write-Host ''
    if ($Package -eq 'devradar') {
        & npm install -g '@hasoftware/devradar'
    } else {
        & npx --yes '@hasoftware/claudefy'
    }
    if ($LASTEXITCODE -eq 0) {
        Write-Host ''
        Write-C ("√ {0}" -f $L.InstallOk) -Color Green
        Write-Host ''
    } else {
        Write-Host ''
        Write-C ("× " + ($L.InstallFail -f "exit code $LASTEXITCODE")) -Color Red
        Write-Host ''
    }
}

# ════════════════════════ RAM CLEANER ════════════════════════

function Initialize-RamNative {
    # Nạp P/Invoke một lần cho phiên. C# viết theo chuẩn C# 5 (compiler của PS 5.1
    # không hiểu out-var / string interpolation). TOKEN_PRIVILEGES phải Pack=4 -
    # long Luid mặc định align 8 sẽ lệch layout native (PrivilegeCount 4 byte + LUID).
    if ('WinTrash.RamNative' -as [type]) { return $true }
    $src = @'
using System;
using System.Runtime.InteropServices;

namespace WinTrash {
    public static class RamNative {
        [StructLayout(LayoutKind.Sequential, Pack = 4)]
        public struct TOKEN_PRIVILEGES {
            public uint PrivilegeCount;
            public long Luid;
            public uint Attributes;
        }

        [DllImport("psapi.dll", SetLastError = true)]
        public static extern bool EmptyWorkingSet(IntPtr hProcess);

        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern IntPtr OpenProcess(uint dwDesiredAccess, bool bInheritHandle, int dwProcessId);

        [DllImport("kernel32.dll")]
        public static extern bool CloseHandle(IntPtr hObject);

        [DllImport("kernel32.dll")]
        public static extern IntPtr GetCurrentProcess();

        [DllImport("advapi32.dll", SetLastError = true)]
        public static extern bool OpenProcessToken(IntPtr ProcessHandle, uint DesiredAccess, out IntPtr TokenHandle);

        [DllImport("advapi32.dll", SetLastError = true)]
        public static extern bool LookupPrivilegeValue(string lpSystemName, string lpName, out long lpLuid);

        [DllImport("advapi32.dll", SetLastError = true)]
        public static extern bool AdjustTokenPrivileges(IntPtr TokenHandle, bool DisableAllPrivileges,
            ref TOKEN_PRIVILEGES NewState, int BufferLength, IntPtr PreviousState, IntPtr ReturnLength);

        [DllImport("ntdll.dll")]
        public static extern uint NtSetSystemInformation(int SystemInformationClass, ref int SystemInformation, int SystemInformationLength);

        // Nén working set MỘT tiến trình với quyền tối thiểu (SET_QUOTA | QUERY_INFORMATION)
        // - Process.Handle của .NET xin full access nên fail nhiều tiến trình hơn cần thiết
        public static bool TrimProcess(int pid) {
            IntPtr h = OpenProcess(0x0100u | 0x0400u, false, pid);
            if (h == IntPtr.Zero) { return false; }
            bool ok = EmptyWorkingSet(h);
            CloseHandle(h);
            return ok;
        }

        // Bật privilege trên token của chính mình (SeProfileSingleProcessPrivilege...).
        // AdjustTokenPrivileges trả true cả khi KHÔNG gán được -> phải soi GetLastWin32Error.
        public static bool EnablePrivilege(string name) {
            IntPtr tok;
            if (!OpenProcessToken(GetCurrentProcess(), 0x20u | 0x8u, out tok)) { return false; }
            long luid;
            if (!LookupPrivilegeValue(null, name, out luid)) { CloseHandle(tok); return false; }
            TOKEN_PRIVILEGES tp;
            tp.PrivilegeCount = 1;
            tp.Luid = luid;
            tp.Attributes = 2u;   // SE_PRIVILEGE_ENABLED
            bool ok = AdjustTokenPrivileges(tok, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero);
            int err = Marshal.GetLastWin32Error();
            CloseHandle(tok);
            return ok && err == 0;
        }

        // SystemMemoryListInformation = 80; command: 2 = empty working sets toàn hệ thống,
        // 3 = flush modified list, 4 = purge standby, 5 = purge standby ưu tiên thấp.
        // Trả NTSTATUS (0 = thành công).
        public static uint PurgeMemoryList(int command) {
            int cmd = command;
            return NtSetSystemInformation(80, ref cmd, 4);
        }
    }
}
'@
    try { Add-Type -TypeDefinition $src -ErrorAction Stop; return $true } catch { return $false }
}

function Get-RamStatus {
    # MB trống / tổng - lấy từ CIM (không phụ thuộc tên counter bị bản địa hóa)
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    if (-not $os) { return @{ FreeMB = 0; TotalMB = 0 } }
    return @{
        FreeMB  = [math]::Round($os.FreePhysicalMemory / 1KB, 0)
        TotalMB = [math]::Round($os.TotalVisibleMemorySize / 1KB, 0)
    }
}

function Select-RamAppCandidates {
    # Lọc ứng dụng CÓ CỬA SỔ được phép đề nghị đóng ở chế độ bất chấp. Thuần túy để test.
    # Loại: chính mình, shell/hạ tầng Windows, host console (đóng nó là chết luôn script).
    param([object[]]$Processes, [int]$SelfId = $PID)
    $excluded = @(
        'explorer', 'dwm', 'csrss', 'winlogon', 'services', 'lsass', 'smss', 'svchost',
        'ShellExperienceHost', 'StartMenuExperienceHost', 'SearchHost', 'SearchApp',
        'TextInputHost', 'ApplicationFrameHost', 'SystemSettings', 'RuntimeBroker',
        'sihost', 'taskhostw', 'ctfmon', 'conhost', 'OpenConsole', 'WindowsTerminal',
        'cmd', 'wt', 'powershell', 'powershell_ise', 'pwsh', 'LogonUI', 'fontdrvhost', 'audiodg',
        'SecurityHealthSystray', 'MemCompression', 'Registry', 'Idle', 'System'
    )
    return @($Processes | Where-Object {
        $_.Id -ne $SelfId -and
        $_.MainWindowHandle -ne [IntPtr]::Zero -and
        $excluded -notcontains $_.ProcessName
    })
}

function Invoke-FlowRamClean {
    param([hashtable]$L, [string]$Mode = '')
    $before = Get-RamStatus
    Write-Host ''
    Write-Host $L.RamTitle -ForegroundColor Cyan
    Write-C ($L.RamStatus -f $before.FreeMB, $before.TotalMB) -Color Gray
    Write-Host ''
    if (-not $Mode) {
        if (-not (Test-Interactive)) { $Mode = 'soft' }   # non-interactive: chỉ chế độ an toàn
        else {
            Write-Host ("  1. {0}" -f $L.RamModeDeep) -ForegroundColor Yellow
            Write-Host ("  2. {0}" -f $L.RamModeSoft)
            Write-Host ("  0. {0}" -f $L.Back) -ForegroundColor DarkGray
            $choice = Read-Host '>'
            if ($choice -eq '0') { return }
            $Mode = switch ($choice) { '1' { 'deep' } '2' { 'soft' } default { '' } }
            if (-not $Mode) { Write-Host $L.Invalid -ForegroundColor Red; return }
        }
    }

    # ---- Chế độ bất chấp: chọn app để đóng (checkbox + y/N, đóng lịch sự trước) ----
    if ($Mode -eq 'deep') {
        Write-Host ''
        Write-Host $L.RamKillWarn -ForegroundColor Red
        Write-Host ''
        $apps = Select-RamAppCandidates -Processes (Get-Process -ErrorAction SilentlyContinue)
        if ($apps.Count -eq 0) {
            Write-Host $L.RamNoApps -ForegroundColor Yellow
        } else {
            $apps = @($apps | Sort-Object WorkingSet64 -Descending)
            $labels = foreach ($p in $apps) {
                $title = [string]$p.MainWindowTitle
                if ($title.Length -gt 45) { $title = $title.Substring(0, 44) + '…' }
                "{0,-22} {1,8:N0} MB  {2}" -f $p.ProcessName, ($p.WorkingSet64 / 1MB), $title
            }
            $selectedIdx = Show-CheckboxMenu -Labels @($labels) -Title $L.RamPickTitle -Help $L.PickerHelp
            if ($null -eq $selectedIdx) { Write-Host $L.NoInteract -ForegroundColor Yellow }
            elseif ($selectedIdx.Count -gt 0) {
                $chosen = @($selectedIdx | ForEach-Object { $apps[$_] })
                $answer = Read-Host ($L.RamKillConfirm -f $chosen.Count)
                if ($answer -match '^[yY]') {
                    # Vòng 1: đóng lịch sự (app kịp bật hộp thoại lưu), chờ tối đa 5 giây
                    foreach ($p in $chosen) { try { [void]$p.CloseMainWindow() } catch {} }
                    $deadline = (Get-Date).AddSeconds(5)
                    do { Start-Sleep -Milliseconds 300 } while ((Get-Date) -lt $deadline -and
                        @($chosen | Where-Object { try { -not $_.HasExited } catch { $false } }).Count -gt 0)
                    $survivors = @($chosen | Where-Object { try { -not $_.HasExited } catch { $false } })
                    Write-Host ($L.RamClosed -f ($chosen.Count - $survivors.Count)) -ForegroundColor Green
                    # Vòng 2: còn sống -> hỏi RIÊNG lần nữa mới buộc dừng
                    if ($survivors.Count -gt 0) {
                        $names = ($survivors | Select-Object -First 5 | ForEach-Object { $_.ProcessName }) -join ', '
                        $force = Read-Host ($L.RamForceAsk -f $survivors.Count, $names)
                        if ($force -match '^[yY]') {
                            $killed = 0
                            foreach ($p in $survivors) { try { $p.Kill(); $killed++ } catch {} }
                            Write-Host ($L.RamForceDone -f $killed) -ForegroundColor Yellow
                        }
                    }
                }
            } else { Write-Host $L.NothingSel -ForegroundColor Yellow }
        }
    }

    # ---- Cả hai chế độ: dọn rác RAM (không đóng gì) ----
    Write-Host ''
    if (-not (Initialize-RamNative)) { Write-Host ($L.UpdateFail -f 'P/Invoke') -ForegroundColor Yellow; return }
    $spinnerHandle = Start-ScanSpinner -Text $L.RamCleaning
    $sweptOk = 0; $sweptFail = 0; $purged = $false
    try {
        $isAdmin = Test-IsAdmin
        if ($isAdmin) {
            # Đường kernel (như RAMMap/EmptyStandbyList): cần SeProfileSingleProcessPrivilege
            [void][WinTrash.RamNative]::EnablePrivilege('SeProfileSingleProcessPrivilege')
            [void][WinTrash.RamNative]::EnablePrivilege('SeIncreaseQuotaPrivilege')
            [void][WinTrash.RamNative]::EnablePrivilege('SeDebugPrivilege')
            $stEmpty   = [WinTrash.RamNative]::PurgeMemoryList(2)   # empty working sets toàn hệ thống
            $stFlush   = [WinTrash.RamNative]::PurgeMemoryList(3)   # flush modified pages
            $stStandby = [WinTrash.RamNative]::PurgeMemoryList(4)   # purge standby cache
            [void][WinTrash.RamNative]::PurgeMemoryList(5)          # standby ưu tiên thấp
            $purged = ($stFlush -eq 0 -and $stStandby -eq 0)
            if ($stEmpty -ne 0) { $isAdmin = $false }   # lệnh kernel fail -> rơi về quét từng tiến trình
        }
        if (-not $isAdmin) {
            foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
                if ([WinTrash.RamNative]::TrimProcess($p.Id)) { $sweptOk++ } else { $sweptFail++ }
            }
        }
    } finally { Stop-ScanSpinner -Handle $spinnerHandle }
    Start-Sleep -Milliseconds 800   # cho hệ thống kịp cập nhật số liệu

    if ($purged) { Write-Host $L.RamPurged -ForegroundColor Green }
    elseif ($sweptOk -gt 0) {
        Write-Host ($L.RamSwept -f $sweptOk, $sweptFail) -ForegroundColor Green
        if (-not (Test-IsAdmin)) { Write-Host $L.RamNeedAdmin -ForegroundColor DarkGray }
    }
    $after = Get-RamStatus
    Write-Host ''
    Write-C ($L.RamDone -f $before.FreeMB, $after.FreeMB, ($after.FreeMB - $before.FreeMB)) -Color Cyan
    Write-Host ''
}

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

# ════════════════════════ OPTIONAL UPDATE CHECK (E4 / v1.9.4.1) ════════════════════════
# [WinTrash-CN] 底线：永不自动联网、永不后台检查、永不自动覆盖本地文件。
# 只有用户在 GUI 主动点击「检查更新」并在弹窗确认「同意联网检查」后，才发起 1 次只读 HTTPS 请求。
# 每个 HttpWebRequest 都设置 KeepAlive = $false（Connection: close）并在 finally 中立即 Close，
# 查询/下载结束即物理断开 TCP 连接，恢复完全离线。

$script:WtRepoUrl = 'https://github.com/YukoZ1227/WinTrash-CN'
$script:WtReleaseLatestUrl = 'https://github.com/YukoZ1227/WinTrash-CN/releases/latest'
$script:WtRepoApiLatest = 'https://api.github.com/repos/YukoZ1227/WinTrash-CN/releases/latest'

function ConvertTo-PaddedVersion {
    # Chuẩn hóa [version] đủ 4 thành phần (1.4 == 1.4.0 == 1.4.0.0) - so sánh System.Version
    # thô coi 1.4.0 > 1.4 (build 0 > build -1), làm rơi entry changelog khi VERSION và
    # header lệch số thành phần
    param([version]$V)
    return [version]::new($V.Major, [Math]::Max(0, $V.Minor), [Math]::Max(0, $V.Build), [Math]::Max(0, $V.Revision))
}

function Get-ChangelogForUpdate {
    # Trích từ CHANGELOG.md các mục có phiên bản NẰM TRONG (Current, Remote] - ngưới dùng
    # thấy đúng những gì mình sắp nhận, kể cả khi nhảy cóc nhiều bản. Hàm thuần túy để
    # test không cần mạng; markdown rỗng/hỏng -> danh sách rỗng.
    param([string]$Markdown, [version]$Current, [version]$Remote)
    $out = [System.Collections.Generic.List[string]]::new()
    if ([string]::IsNullOrWhiteSpace($Markdown)) { return $out }
    $curN = ConvertTo-PaddedVersion $Current
    $remN = ConvertTo-PaddedVersion $Remote
    $include = $false
    foreach ($line in ($Markdown -split "`r?`n")) {
        $m = [regex]::Match($line, '^##\s*\[(\d+(?:\.\d+){1,3})\]\s*(.*)$')
        if ($m.Success) {
            $v = $null
            $include = [version]::TryParse($m.Groups[1].Value, [ref]$v)
            if ($include) {
                $vN = ConvertTo-PaddedVersion $v
                $include = ($vN -gt $curN) -and ($vN -le $remN)
            }
            if ($include) { $out.Add(('[{0}] {1}' -f $m.Groups[1].Value, $m.Groups[2].Value).TrimEnd()) }
            continue
        }
        # Header h2 KHÁC ([Unreleased], ghi chú tự do...) là ranh giới section mới ->
        # ngắt gom, nếu không nội dung của nó lọt nhầm vào bản phía trên
        if ($line -match '^##($|[^#])') { $include = $false; continue }
        if (-not $include) { continue }
        $clean = ($line -replace '\*\*', '').TrimEnd()
        if ($clean -match '^#{3,}\s*(.*)$') { if ($Matches[1]) { $out.Add($Matches[1].Trim() + ':') }; continue }
        if ($clean -match '^\[[^\]]+\]:') { continue }   # dòng link-reference kiểu keep-a-changelog
        if ($clean.Trim()) { $out.Add($clean) }
    }
    return $out
}

function Test-UpdatePrompt {
    # [v1.9.4.1] fork 永不启动时自动检查更新：保留函数签名兼容 main.ps1 调用点，静默返回 $false。
    # 联网检查只由用户在 GUI 手动点击并弹窗确认后触发。
    return $false
}

# ---- 纯函数（全部可离线单元测试，不发任何网络请求） ----

function ConvertFrom-WtReleaseTag {
    # 'v1.9.4.1' / 'V1.9.4.1' / '1.9.4.1' -> [version]'1.9.4.1'；非法或带预发布后缀 -> $null
    param([string]$Tag)
    if ([string]::IsNullOrWhiteSpace($Tag)) { return $null }
    $s = $Tag.Trim()
    if ($s.StartsWith('v', [System.StringComparison]::OrdinalIgnoreCase)) { $s = $s.Substring(1) }
    if (-not ($s -match '^\d+(\.\d+){1,3}$')) { return $null }
    $v = $null
    if ([version]::TryParse($s, [ref]$v)) { return $v }
    return $null
}

function Test-WtAllowedRepoUrl {
    # 只允许跳转到本仓库自身的 https 页面，防止 Release 数据被篡改后诱导打开钓鱼地址
    param([string]$Url)
    if ([string]::IsNullOrWhiteSpace($Url)) { return $false }
    return [bool]($Url -match '^https://github\.com/YukoZ1227/WinTrash-CN(/(releases(/(latest|tag/[A-Za-z0-9._-]+))?))?(/|#.*)?$')
}

function Test-WtAllowedAssetUrl {
    # Release 附件下载地址只允许 GitHub 官方域名 https 链接
    param([string]$Url)
    if ([string]::IsNullOrWhiteSpace($Url)) { return $false }
    return [bool]($Url -match '^https://github\.com/YukoZ1227/WinTrash-CN/releases/download/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$')
}

function ConvertFrom-WtGithubRelease {
    # 把 GitHub Releases API 返回（JSON 字符串或已解析对象）归一化为纯本地结构；不合法返回 $null
    param($Payload)
    if ($null -eq $Payload) { return $null }
    $obj = $Payload
    if ($Payload -is [string]) {
        if ([string]::IsNullOrWhiteSpace($Payload)) { return $null }
        try { $obj = $Payload | ConvertFrom-Json -ErrorAction Stop } catch { return $null }
    }
    $tag = [string]($obj.tag_name)
    $ver = ConvertFrom-WtReleaseTag -Tag $tag
    if ($null -eq $ver) { return $null }
    $html = [string]($obj.html_url)
    if (-not (Test-WtAllowedRepoUrl -Url $html)) { $html = $script:WtReleaseLatestUrl }
    $assets = @()
    foreach ($a in @($obj.assets)) {
        if ($null -eq $a) { continue }
        $name = [string]$a.name
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        $url = [string]$a.browser_download_url
        $dig = ''
        if ($null -ne $a.digest) { $dig = [string]$a.digest }
        $sz = [int64]0
        try { $sz = [int64]$a.size } catch { $sz = 0 }
        $assets += [pscustomobject]@{ Name = $name; Url = $url; Size = $sz; Digest = $dig }
    }
    $body = ''
    if ($null -ne $obj.body) { $body = [string]$obj.body }
    return [pscustomobject]@{
        Tag     = $tag
        Version = $ver
        HtmlUrl = $html
        Notes   = $body
        Assets  = $assets
    }
}

function Get-WtUpdateComparison {
    # 返回 'UpdateAvailable' / 'UpToDate' / 'NoRelease'；四段补齐后比较，1.9.4.1 与 1.9.4 不会比错
    param([version]$Current, $Release)
    if ($null -eq $Release) { return 'NoRelease' }
    $rv = $null
    if ($Release -is [version]) { $rv = $Release }
    elseif ($null -ne $Release.Version -and $Release.Version -is [version]) { $rv = $Release.Version }
    else { $rv = ConvertFrom-WtReleaseTag -Tag ([string]$Release.Tag) }
    if ($null -eq $rv) { return 'NoRelease' }
    if ((ConvertTo-PaddedVersion $rv) -gt (ConvertTo-PaddedVersion $Current)) { return 'UpdateAvailable' }
    return 'UpToDate'
}

function Select-WtUpdateZipAsset {
    # 只认与本版本精确对应的整包 WinTrash-CN-<版本号>.zip；找不到返回 $null（不硬塞错包）
    param($Release)
    if ($null -eq $Release) { return $null }
    $verStr = ''
    if ($null -ne $Release.Version) { $verStr = ([version]$Release.Version).ToString() }
    else {
        $v = ConvertFrom-WtReleaseTag -Tag ([string]$Release.Tag)
        if ($null -eq $v) { return $null }
        $verStr = $v.ToString()
    }
    $want = ('WinTrash-CN-{0}.zip' -f $verStr)
    foreach ($a in @($Release.Assets)) {
        if ($null -eq $a) { continue }
        if ([string]$a.Name -eq $want -and (Test-WtAllowedAssetUrl -Url ([string]$a.Url))) { return $a }
    }
    return $null
}

function Get-WtAssetSha256 {
    # 优先取 GitHub API 自带 digest ('sha256:<64hex>')；无 digest 时兜底解析 SHA256SUMS.txt 文本；都没有返回 $null
    param($Asset, [string]$SumsText = '')
    if ($null -eq $Asset) { return $null }
    if ($null -ne $Asset.Digest -and ([string]$Asset.Digest -match '(?i)^sha256:([0-9a-f]{64})$')) {
        return $Matches[1].ToUpperInvariant()
    }
    if (-not [string]::IsNullOrWhiteSpace($SumsText)) {
        $wantName = [string]$Asset.Name
        foreach ($rawLine in ($SumsText -split "`r?`n")) {
            $line = $rawLine.Trim()
            if ($line -eq '') { continue }
            $m = [regex]::Match($line, '^([0-9A-Fa-f]{64})\s+\*?(.+)$')
            if (-not $m.Success) { continue }
            $fn = ($m.Groups[2].Value.Trim() -replace '^.*[\\/]', '')
            if ($fn -eq $wantName) { return $m.Groups[1].Value.ToUpperInvariant() }
        }
    }
    return $null
}

function Format-WtReleaseNotes {
    # 把 Release body（markdown）整理成弹窗里易读的几行纯文本，去徽章图片/链接定义/HTML 注释
    param([string]$Body, [int]$MaxLines = 8, [int]$MaxChars = 420)
    if ([string]::IsNullOrWhiteSpace($Body)) { return '' }
    $text = [regex]::Replace($Body, '<!--[\s\S]*?-->', '')
    $lines = New-Object 'System.Collections.Generic.List[string]'
    foreach ($raw in ($text -split "`r?`n")) {
        $s = $raw.Trim()
        if ($s -eq '') { continue }
        if ($s -match '^\[[^\]]+\]:\s*\S+') { continue }
        if ($s -match '^\[!\[.*$') { continue }
        $s = ($s -replace '^#{1,6}\s*', '')
        $s = ($s -replace '\*\*', '' -replace '`', '')
        if ($s -match '^\[([^\]]+)\]\([^)]+\)$') { $s = $Matches[1] }
        if ($s.Length -gt 110) { $s = $s.Substring(0, 109) + '…' }
        if ($lines.Count -lt $MaxLines) { [void]$lines.Add($s) }
        if ($lines.Count -ge $MaxLines) { break }
    }
    $out = ($lines.ToArray() -join ([Environment]::NewLine))
    if ($out.Length -gt $MaxChars) { $out = $out.Substring(0, $MaxChars - 1) + '…' }
    return $out
}

function Get-WtUpdateStagingDir {
    # 更新暂存目录：<BaseDir>\WinTrashUpdates\<版本号>（版本号已解析为 System.Version，天然无路径穿越）
    param([version]$Version, [string]$BaseDir)
    $base = $BaseDir
    if ([string]::IsNullOrWhiteSpace($base)) { $base = Get-WtDataDir }
    return (Join-Path (Join-Path $base 'WinTrashUpdates') $Version.ToString())
}

# ---- 联网层（只由用户确认后的后台 runspace 调用，单次瞬时、用完即断） ----

function Invoke-WtHttpGetOnce {
    # 发起恰好 1 次 HTTP GET。KeepAlive=$false（Connection: close）+ finally 强制关闭响应与流，不留驻留连接。
    # 不传 OutFile 时返回文本；传 OutFile 时流式写入磁盘（带大小上限保护），成功后文件句柄已关闭。
    param([string]$Uri, [string]$OutFile = '', [int]$TimeoutSec = 8)
    $prevTls = [System.Net.ServicePointManager]::SecurityProtocol
    try {
        [System.Net.ServicePointManager]::SecurityProtocol = $prevTls -bor [System.Net.SecurityProtocolType]::Tls12
    } catch { }
    $req = $null
    $resp = $null
    $in = $null
    $out = $null
    try {
        $req = [System.Net.HttpWebRequest]::Create($Uri)
        $req.Method = 'GET'
        $req.KeepAlive = $false
        $req.Timeout = [int]($TimeoutSec * 1000)
        $req.ReadWriteTimeout = [int]($TimeoutSec * 1000)
        $req.UserAgent = ('WinTrash-CN/{0}' -f $script:WinTrashVersion)
        $req.Accept = 'application/vnd.github+json, application/json, */*'
        $resp = $req.GetResponse()
        $in = $resp.GetResponseStream()
        if ($OutFile -ne '') {
            $len = 0L
            if ($resp.ContentLength -gt 0) { $len = [int64]$resp.ContentLength }
            if ($len -gt 209715200) { throw 'FileTooLarge' }
            $out = [System.IO.File]::Open($OutFile, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
            $buf = New-Object byte[] 65536
            $total = 0L
            while ($true) {
                $n = $in.Read($buf, 0, $buf.Length)
                if ($n -le 0) { break }
                $out.Write($buf, 0, $n)
                $total += [int64]$n
                if ($total -gt 209715200) { throw 'FileTooLarge' }
            }
            $out.Flush()
            return $OutFile
        } else {
            $sr = New-Object System.IO.StreamReader($in, [System.Text.Encoding]::UTF8)
            try { return $sr.ReadToEnd() } finally { $sr.Dispose() }
        }
    } catch [System.Net.WebException] {
        $we = $_.Exception
        $code = 0
        if ($null -ne $we.Response) {
            try { $code = [int]$we.Response.StatusCode } catch { $code = 0 }
            try { $we.Response.Close() } catch { }
        }
        if ($code -gt 0) { throw ('HTTP {0}' -f $code) }
        throw $we.Message
    } finally {
        try { if ($null -ne $out) { $out.Close(); $out.Dispose() } } catch { }
        try { if ($null -ne $in) { $in.Close(); $in.Dispose() } } catch { }
        try { if ($null -ne $resp) { $resp.Close() } } catch { }
        try { if ($null -ne $req -and $req.PSObject.Methods['Dispose']) { $req.Dispose() } } catch { }
        try { [System.Net.ServicePointManager]::SecurityProtocol = $prevTls } catch { }
    }
}

function Get-WtLatestReleaseInfo {
    # 恰好 1 次请求查询 Releases/latest。永不抛异常给调用方，统一返回 @{ Ok; Release; Error; Elapsed }
    param([string]$ApiUrl = '', [int]$TimeoutSec = 8)
    if ([string]::IsNullOrWhiteSpace($ApiUrl)) { $ApiUrl = $script:WtRepoApiLatest }
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $raw = Invoke-WtHttpGetOnce -Uri $ApiUrl -TimeoutSec $TimeoutSec
        $rel = ConvertFrom-WtGithubRelease -Payload $raw
        if ($null -eq $rel) { throw 'InvalidReleasePayload' }
        $sw.Stop()
        return [pscustomobject]@{ Ok = $true; Release = $rel; Error = ''; Elapsed = $sw.Elapsed.TotalSeconds }
    } catch {
        $sw.Stop()
        return [pscustomobject]@{ Ok = $false; Release = $null; Error = [string]$_.Exception.Message; Elapsed = $sw.Elapsed.TotalSeconds }
    }
}

function Expand-WtSafeZip {
    # 解压 zip 到指定目录，逐条校验目标路径必须在目标目录内（防 Zip Slip 覆盖系统文件）
    param([string]$ZipPath, [string]$DestDir)
    try { Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop } catch { }
    $rootFull = [System.IO.Path]::GetFullPath($DestDir).TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
    if (-not [System.IO.Directory]::Exists($rootFull)) { [void][System.IO.Directory]::CreateDirectory($rootFull) }
    $zip = $null
    try {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
        $fileCount = 0
        foreach ($entry in @($zip.Entries)) {
            $name = ([string]$entry.FullName -replace '\\', '/')
            if ($name -eq '' -or $name.EndsWith('/')) { continue }
            if ($name -match '^[A-Za-z]:' -or $name.StartsWith('/')) { throw ('UnsafeZipEntry') }
            $destPath = [System.IO.Path]::GetFullPath((Join-Path $DestDir $name))
            if (-not $destPath.StartsWith($rootFull, [System.StringComparison]::OrdinalIgnoreCase)) { throw ('UnsafeZipEntry') }
            $parent = Split-Path -Parent $destPath
            if ($parent -and -not [System.IO.Directory]::Exists($parent)) { [void][System.IO.Directory]::CreateDirectory($parent) }
            $es = $null
            $fs = $null
            try {
                $es = $entry.Open()
                $fs = [System.IO.File]::Open($destPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write)
                $es.CopyTo($fs)
            } finally {
                try { if ($null -ne $fs) { $fs.Close(); $fs.Dispose() } } catch { }
                try { if ($null -ne $es) { $es.Close(); $es.Dispose() } } catch { }
            }
            $fileCount++
        }
        return $fileCount
    } finally {
        if ($null -ne $zip) { try { $zip.Dispose() } catch { } }
    }
}

function Save-WtReleaseZipUpdate {
    # 把整包 zip 下载到独立暂存目录并校验 SHA256 后解压；绝不覆盖当前运行的 exe/ps1。
    # 返回 @{ Ok; Code; Dir; ZipName; Error }；Code: Ok / NoZip / NoSha256 / HashMismatch / Error
    param($Release, [string]$DestBase = '', [int]$TimeoutSec = 90)
    if ($null -eq $Release) { return [pscustomobject]@{ Ok = $false; Code = 'Error'; Dir = ''; ZipName = ''; Error = 'NoRelease' } }
    $asset = Select-WtUpdateZipAsset -Release $Release
    if ($null -eq $asset) { return [pscustomobject]@{ Ok = $false; Code = 'NoZip'; Dir = ''; ZipName = ''; Error = 'NoMatchingZipAsset' } }
    if (-not (Test-WtAllowedAssetUrl -Url ([string]$asset.Url))) {
        return [pscustomobject]@{ Ok = $false; Code = 'Error'; Dir = ''; ZipName = ''; Error = 'UntrustedAssetUrl' }
    }
    $expected = Get-WtAssetSha256 -Asset $asset
    if (-not $expected) {
        # 兜底：API 没给 digest 时读 Release 附带的 SHA256SUMS.txt（同样单次瞬时连接）
        foreach ($sa in @($Release.Assets)) {
            if ($null -eq $sa -or [string]$sa.Name -ne 'SHA256SUMS.txt') { continue }
            if (-not (Test-WtAllowedAssetUrl -Url ([string]$sa.Url))) { continue }
            try {
                $sums = Invoke-WtHttpGetOnce -Uri ([string]$sa.Url) -TimeoutSec 8
                $expected = Get-WtAssetSha256 -Asset $asset -SumsText $sums
            } catch { }
            break
        }
    }
    if (-not $expected) {
        return [pscustomobject]@{ Ok = $false; Code = 'NoSha256'; Dir = ''; ZipName = [string]$asset.Name; Error = 'NoSha256Available' }
    }

    $staging = Get-WtUpdateStagingDir -Version ([version]$Release.Version) -BaseDir $DestBase
    $tmpZip = Join-Path $staging 'pkg.zip.part'
    $finalZip = Join-Path $staging ([string]$asset.Name)
    try {
        if (-not [System.IO.Directory]::Exists($staging)) { [void][System.IO.Directory]::CreateDirectory($staging) }
        if (Test-Path -LiteralPath $tmpZip) { [System.IO.File]::Delete($tmpZip) }
        [void](Invoke-WtHttpGetOnce -Uri ([string]$asset.Url) -OutFile $tmpZip -TimeoutSec $TimeoutSec)
        if (-not (Test-Path -LiteralPath $tmpZip)) { throw 'DownloadEmpty' }
        $actual = (Get-FileHash -LiteralPath $tmpZip -Algorithm SHA256).Hash.ToUpperInvariant()
        if ($actual -ne $expected) {
            try { [System.IO.File]::Delete($tmpZip) } catch { }
            return [pscustomobject]@{ Ok = $false; Code = 'HashMismatch'; Dir = ''; ZipName = [string]$asset.Name; Error = 'Sha256Mismatch' }
        }
        # 哈希校验通过后才解压（先清空旧的 .part，覆盖暂存目录内同名旧文件）
        [void](Expand-WtSafeZip -ZipPath $tmpZip -DestDir $staging)
        if (Test-Path -LiteralPath $finalZip) { [System.IO.File]::Delete($finalZip) }
        [System.IO.File]::Move($tmpZip, $finalZip)
        if (-not (Test-Path -LiteralPath (Join-Path $staging 'WinTrash.ps1'))) {
            return [pscustomobject]@{ Ok = $false; Code = 'Error'; Dir = ''; ZipName = [string]$asset.Name; Error = 'ZipMissingPs1' }
        }
        return [pscustomobject]@{ Ok = $true; Code = 'Ok'; Dir = $staging; ZipName = [string]$asset.Name; Error = '' }
    } catch {
        try { if (Test-Path -LiteralPath $tmpZip) { [System.IO.File]::Delete($tmpZip) } } catch { }
        return [pscustomobject]@{ Ok = $false; Code = 'Error'; Dir = ''; ZipName = [string]$asset.Name; Error = [string]$_.Exception.Message }
    }
}

function Open-WtRepoInBrowser {
    # 只做白名单校验后交给系统默认浏览器打开；PowerShell 自身不发网络请求
    param([string]$Url = '')
    if ([string]::IsNullOrWhiteSpace($Url)) { $Url = $script:WtRepoUrl }
    if (-not (Test-WtAllowedRepoUrl -Url $Url)) { return $false }
    try { Start-Process -FilePath $Url | Out-Null; return $true } catch { return $false }
}
# ════════════════════════ A 档增强：导出 / 忽略列表管理 / 管理员自检 ════════════════════════
# 对应设计文档 §6.2 A2 / A3 / A4：全部为只读或本地文件操作，不触碰删除引擎。

function Show-AdminStatusHint {
    # [A3] 启动时明确告知当前权限级别与提权方式，避免用户以为"扫不到就是没残留"
    param([hashtable]$L)
    if ($null -eq $L) { return }
    if (Test-IsAdmin) {
        Write-C ("  " + $L.AdminYes) -Color Green
    } else {
        Write-C ("  " + $L.AdminNo) -Color Yellow
        if ($L.AdminTip) { Write-Host ("      " + $L.AdminTip) -ForegroundColor DarkGray }
    }
}

function Export-FindingsCsv {
    # [A2] 导出当前发现为 CSV（UTF-8 BOM，Excel 直接打开不乱码）
    param([string]$Path, $Findings = $null)
    if ($null -eq $Findings) { $Findings = $script:findings }
    $list = @($Findings)
    if ($list.Count -eq 0) {
        $rows = @([PSCustomObject]@{
            "类别 Category" = ""; "级别 Severity" = ""; "名称 Name" = ""; "目标 Target" = ""
            "详情 Detail" = ""; "溯源 Trace" = ""; "大小MB" = 0; "删除方式 RemoveKind" = ""; "ID" = ""
        })
        $rows | Select-Object -First 0 | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding UTF8
        return 0
    }
    $rows = foreach ($f in $list) {
        [PSCustomObject]@{
            "类别 Category"      = [string]$f.Category
            "级别 Severity"      = [string]$f.Severity
            "名称 Name"          = [string]$f.Name
            "目标 Target"        = [string]$f.Target
            "详情 Detail"        = [string]$f.Detail
            "溯源 Trace"         = [string]$f.Source
            "大小MB"             = [math]::Round([double]$f.SizeMB, 2)
            "删除方式 RemoveKind" = [string]$f.RemoveKind
            "ID"                 = (Get-FindingId $f)
        }
    }
    $rows | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding UTF8
    return $list.Count
}

function Get-FindingsJsonDocument {
    # [B6] 构造 JSON 文档（Export-FindingsJson 与静默模式共用同一 schema）
    param($Findings = $null)
    if ($null -eq $Findings) { $Findings = $script:findings }
    $list = @($Findings)
    $items = @(foreach ($f in $list) {
        [ordered]@{
            id         = (Get-FindingId $f)
            category   = [string]$f.Category
            severity   = [string]$f.Severity
            name       = [string]$f.Name
            target     = [string]$f.Target
            detail     = [string]$f.Detail
            sizeMB     = [math]::Round([double]$f.SizeMB, 2)
            removeKind = [string]$f.RemoveKind
            source     = [string]$f.Source
        }
    })
    $cats = @(foreach ($g in ($list | Group-Object Category | Sort-Object Count -Descending)) {
        [ordered]@{
            name   = [string]$g.Name
            count  = $g.Count
            high   = @($g.Group | Where-Object Severity -eq "High").Count
            medium = @($g.Group | Where-Object Severity -eq "Medium").Count
            info   = @($g.Group | Where-Object Severity -eq "Info").Count
            sizeMB = [math]::Round((($g.Group | Measure-Object SizeMB -Sum).Sum), 2)
        }
    })
    return [ordered]@{
        tool        = "WinTrash-CN"
        version     = [string]$script:WinTrashVersion
        generatedAt = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
        host        = $env:COMPUTERNAME
        isAdmin     = (Test-IsAdmin)
        total       = $items.Count
        categories  = $cats
        findings    = $items
    }
}

function Export-FindingsJson {
    # [A2] 导出为结构化 JSON（供脚本消费：CI / 自建看板 / 二次统计）
    param([string]$Path, $Findings = $null)
    $doc = Get-FindingsJsonDocument -Findings $Findings
    [System.IO.File]::WriteAllText($Path, ($doc | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($true)))
    return @($doc.findings).Count
}

function Invoke-FlowExport {
    # [A2] -Action export：只读扫描后同时导出 CSV + JSON（并保留 HTML 报告）
    param([hashtable]$L)
    if (-not (Test-IsAdmin) -and $L.ScanNonAdminHint) {
        Write-Host ""
        Write-C ("  " + $L.ScanNonAdminHint) -Color Yellow
    }
    Request-MultiUserScan -L $L
    Invoke-AllScans -L $L
    Show-ScanSummary -L $L
    $stamp = Get-Date -Format "yyyyMMdd_HHmm"
    $csv = Join-Path (Get-WtDataDir) ("wintrash-findings_{0}.csv" -f $stamp)
    $json = Join-Path (Get-WtDataDir) ("wintrash-findings_{0}.json" -f $stamp)
    $html = Join-Path (Get-WtDataDir) ("wintrash-report_{0}.html" -f $stamp)
    [void](Export-FindingsCsv -Path $csv)
    [void](Export-FindingsJson -Path $json)
    Export-HtmlReport -Path $html
    Write-Host ""
    Write-Host ($L.ExportDone -f $script:findings.Count) -ForegroundColor Green
    Write-Host ("  CSV : " + $csv) -ForegroundColor Gray
    Write-Host ("  JSON: " + $json) -ForegroundColor Gray
    Write-Host ("  HTML: " + $html) -ForegroundColor Gray
}

function Save-IgnoreList {
    # [A4] 整体写回忽略列表（空数组 = 清空）
    param([string[]]$Ids)
    $clean = @()
    foreach ($id in @($Ids)) {
        if (-not $id) { continue }
        $sid = [string]$id
        if ($clean -notcontains $sid) { $clean += $sid }
    }
    if ($clean.Count -eq 0) {
        ConvertTo-Json -InputObject @() | Set-Content -LiteralPath $script:ignoreFile -Encoding UTF8
    } else {
        ConvertTo-Json -InputObject @($clean) | Set-Content -LiteralPath $script:ignoreFile -Encoding UTF8
    }
}

function Invoke-FlowIgnoreManage {
    # [A4] -Action ignore-manage：查看 / 按编号移除 / C 清空（原本只能手改 JSON）
    param([hashtable]$L)
    while ($true) {
        $ids = @(Get-IgnoreList)
        Write-Host ""
        Write-Host ("=" * 60) -ForegroundColor Cyan
        Write-Host ("  " + ($L.IgnoreTitle -f $ids.Count)) -ForegroundColor Cyan
        Write-Host ("=" * 60) -ForegroundColor Cyan
        if ($ids.Count -eq 0) {
            Write-Host ("  " + $L.IgnoreEmpty) -ForegroundColor DarkGray
            Write-Host ""
            return
        }
        for ($i = 0; $i -lt $ids.Count; $i++) {
            $parts = @([string]$ids[$i] -split "|")
            $cat = if ($parts.Count -ge 1) { $parts[0] } else { "?" }
            $nm = if ($parts.Count -ge 2) { $parts[1] } else { "" }
            $tgt = if ($parts.Count -ge 3) { ($parts[2..($parts.Count - 1)] -join "|") } else { "" }
            Write-Host ("  {0,3}. [{1}] {2}" -f ($i + 1), $cat, $nm)
            Write-Host ("       " + $tgt) -ForegroundColor DarkGray
        }
        if (-not (Test-Interactive)) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
        Write-Host ""
        Write-Host ("  " + $L.IgnoreHelp) -ForegroundColor DarkGray
        $ans = Read-Host $L.Prompt
        if (-not $ans) { return }
        if ($ans -eq "0") { return }
        if ($ans -match "^[cC]$") {
            Save-IgnoreList -Ids @()
            Write-Host ("  " + $L.IgnoreCleared) -ForegroundColor Green
            continue
        }
        $del = @()
        foreach ($tok in @($ans -split "[,s]+")) {
            $n = 0
            if ([int]::TryParse($tok, [ref]$n) -and $n -ge 1 -and $n -le $ids.Count) { $del += ($n - 1) }
        }
        if ($del.Count -eq 0) { Write-Host $L.Invalid -ForegroundColor Red; continue }
        $remain = @()
        for ($i = 0; $i -lt $ids.Count; $i++) { if ($del -notcontains $i) { $remain += [string]$ids[$i] } }
        Save-IgnoreList -Ids $remain
        Write-Host ("  " + ($L.IgnoreRemoved -f $del.Count)) -ForegroundColor Green
    }
}
# ════════════════════════ B 档增强：B4 清理前影响面预览（含 B2 溯源展示） ════════════════════════
# 对应设计文档 §6.2 B4：在用户确认删除之前，先展示影响面——
#   将清理多少项 / 多大体量、涉及哪些类别、用哪些删除方式、是否需要管理员权限、有没有大项。
# B2 溯源依据（Add-Finding -Source，见 findings.ps1 与各扫描器）在此抽样展示前 5 条，
# 完整溯源在 HTML / CSV / JSON 报告中（见 flows.ps1 Export-HtmlReport 与 a-tier.ps1 导出）。
# 本文件全部为只读展示逻辑，不改变任何扫描或删除行为。

function Show-ImpactPreview {
    # [B4] 确认删除前的影响面预览。$Selected = 已勾选的发现列表；$L = 当前语言表。
    param($Selected, [hashtable]$L)
    if ($null -eq $L) { return }
    $sel = @($Selected)
    if ($sel.Count -eq 0) { return }

    $sumMB = ($sel | Measure-Object SizeMB -Sum).Sum
    if ($null -eq $sumMB) { $sumMB = 0 }
    $totalMB = [math]::Round([double]$sumMB, 1)

    $catParts = @($sel | Group-Object Category | Sort-Object Count -Descending |
        ForEach-Object { '{0}×{1}' -f $_.Name, $_.Count })
    $kindParts = @($sel | Group-Object RemoveKind | Sort-Object Count -Descending |
        ForEach-Object {
            $label = $_.Name
            if ($L.RemoveKinds -and $L.RemoveKinds[$_.Name]) { $label = [string]$L.RemoveKinds[$_.Name] }
            '{0}×{1}' -f $label, $_.Count
        })

    Write-Host ''
    Write-C $L.ImpactTitle -Color Cyan
    Write-Host ('  ' + ($L.ImpactSummary -f $sel.Count, $totalMB))
    Write-Host ('  ' + ($L.ImpactCats -f ($catParts -join ', ')))
    Write-Host ('  ' + ($L.ImpactKinds -f ($kindParts -join ', ')))

    $adminNeeded = @($sel | Where-Object { Test-FindingNeedsAdmin -Finding $_ })
    if ($adminNeeded.Count -gt 0) {
        Write-Host ('  ' + ($L.ImpactAdminWarn -f $adminNeeded.Count)) -ForegroundColor Yellow
    }

    # [B4] 大项提示：单项 >= 1 GB 清理耗时长，避免用户误以为程序卡死
    $big = @($sel | Where-Object { [double]($_.SizeMB) -ge 1024 })
    if ($big.Count -gt 0) {
        $names = ($big | Select-Object -First 3 | ForEach-Object { [string]$_.Name }) -join ', '
        if ($big.Count -gt 3) { $names += '…' }
        Write-Host ('  ' + ($L.ImpactBigWarn -f $names)) -ForegroundColor Yellow
    }

    # [B2] 溯源依据抽样（最多 5 条），完整溯源见报告
    $traced = @($sel | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_.Source) })
    if ($traced.Count -gt 0) {
        Write-Host ('  ' + $L.ImpactTrace)
        $shown = 0
        foreach ($t in $traced) {
            if ($shown -ge 5) { break }
            Write-Host ('    • ' + [string]$t.Name + ' ← ' + [string]$t.Source) -ForegroundColor DarkGray
            $shown++
        }
        if ($traced.Count -gt $shown) {
            Write-Host ($L.ImpactTraceMore -f ($traced.Count - $shown)) -ForegroundColor DarkGray
        }
    }

    Write-Host ('  ' + $L.ImpactBackup) -ForegroundColor DarkGray
}
# ════════════════════════ WPF GUI (C1) ════════════════════════
# [WinTrash-CN] C1 - 图形界面（WPF，零依赖，复用扫描/清理/导出/忽略/备份引擎）
# 入口：WinTrash.ps1 -Action gui  |  主菜单「打开图形界面」
# 设计稿：docs/gui-preview.html

$script:GuiSelfPath = $PSCommandPath
$script:GuiRoot = Get-WtDataDir
# [fix] 提权续扫缓存路径：UAC 提权（Start-Process -Verb RunAs）不会继承自定义环境变量，
# 因此优先用命令行参数 -GuiCachePath 传入；环境变量 WINTRASH_GUI_CACHE 仅作兜底。
$script:GuiCacheArg = ''
try {
    $gcv = Get-Variable -Name 'GuiCachePath' -ErrorAction Stop
    if ($gcv -and $gcv.Value) { $script:GuiCacheArg = [string]$gcv.Value }
} catch { }

# [S6] GUI 偏好持久化（窗口尺寸 / 上次筛选 / 还原点勾选）—— 仅 UI 偏好，不存扫描结果
$script:GuiPrefsFile = Join-Path $script:GuiRoot 'wintrash.gui.json'
function Get-GuiPrefs {
    $def = @{ Width = 0; Height = 0; Maximized = $false; Search = ''; Severity = 0; Category = ''; RestorePoint = $false }
    if (-not (Test-Path -LiteralPath $script:GuiPrefsFile)) { return $def }
    try {
        $raw = Get-Content -LiteralPath $script:GuiPrefsFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -eq $raw) { return $def }
        if ($null -ne $raw.Width) { $def.Width = [double]$raw.Width }
        if ($null -ne $raw.Height) { $def.Height = [double]$raw.Height }
        if ($null -ne $raw.Maximized) { $def.Maximized = [bool]$raw.Maximized }
        if ($null -ne $raw.Search) { $def.Search = [string]$raw.Search }
        if ($null -ne $raw.Severity) { $def.Severity = [int]$raw.Severity }
        if ($null -ne $raw.Category) { $def.Category = [string]$raw.Category }
        if ($null -ne $raw.RestorePoint) { $def.RestorePoint = [bool]$raw.RestorePoint }
    } catch { }
    return $def
}
function Save-GuiPrefs {
    param([hashtable]$Prefs)
    try {
        $keep = @{}
        if (Test-Path -LiteralPath $script:GuiPrefsFile) {
            try {
                $old = Get-Content -LiteralPath $script:GuiPrefsFile -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($null -ne $old) {
                    # 保留手工写入的治理参数（BackupKeep / BackupDays 等）
                    if ($null -ne $old.BackupKeep) { $keep['BackupKeep'] = $old.BackupKeep }
                    if ($null -ne $old.BackupDays) { $keep['BackupDays'] = $old.BackupDays }
                }
            } catch { }
        }
        $obj = [ordered]@{
            Width        = [int]$Prefs.Width
            Height       = [int]$Prefs.Height
            Maximized    = [bool]$Prefs.Maximized
            Search       = [string]$Prefs.Search
            Severity     = [int]$Prefs.Severity
            Category     = [string]$Prefs.Category
            RestorePoint = [bool]$Prefs.RestorePoint
        }
        foreach ($k in $keep.Keys) { $obj[$k] = $keep[$k] }
        ($obj | ConvertTo-Json) | Set-Content -LiteralPath $script:GuiPrefsFile -Encoding UTF8
    } catch { }
}

$script:GuiText = @{
    zh = @{
        Title = 'WinTrash-CN — Windows 残留清理工具箱'
        Subtitle = 'Windows 残留清理工具箱'
        NavScan = '扫描结果'
        NavBackup = '备份与恢复'
        NavIgnore = '忽略列表'
        NavExport = '报告与导出'
        NavSettings = '设置'
        SideFoot = "扫描阶段只读
删除前强制备份
单文件 · 无安装 · 默认不联网"
        ElevateBtn = '以管理员身份重启 →'
        ScanTitle = '扫描结果'
        ScanStats = '共 {0} 项 · 约 {1} MB · 扫描耗时 {2:N1} s'
        ScanStatsNone = '尚未扫描'
        Rescan = '↻ 重新扫描'
        ExportHtml = '导出 HTML 报告'
        SearchHint = '搜索名称、路径或溯源依据…'
        SevAll = '全部级别'
        SevHigh = '高危'
        SevMed = '中危'
        SevInfo = '提示'
        SelectAll = '全选'
        SelectNone = '清空'
        ColSev = '级别'
        ColName = '名称'
        ColCat = '类别'
        ColTarget = '目标'
        ColSource = '溯源'
        ColSize = '大小 MB'
        ColKind = '删除方式'
        SelStatus = '已选 {0} 项 · 约 {1} MB'
        ReadOnlyHint = '扫描阶段只读，不会修改任何内容'
        CleanBtn = '清理选中项…'
        ImpactTitle = '清理前影响面预览'
        ImpactEmpty = "还没有勾选任何条目。
在列表左侧勾选复选框，
这里会实时汇总将清理的影响面。"
        ImpactSummary = '将清理 {0} 项 | 约 {1} MB'
        ImpactCats = '涉及类别'
        ImpactKinds = '删除方式'
        ImpactAdminWarn = '⚠ {0} 项需要管理员权限（服务 / 计划任务 / 防火墙等）'
        ImpactNoAdmin = '无需管理员权限'
        ImpactBig = '大项警示'
        ImpactBigWarn = '⚠ 大项（>1 GB，清理耗时较长）：{0}'
        ImpactTrace = '溯源依据（帮助判断该不该删）'
        ImpactTraceMore = '… 还有 {0} 项，见列表「溯源」列'
        ImpactBackup = '删除前全部先备份：注册表导出 .reg，目录/文件进回收站或备份目录，计划任务导出 XML。'
        ClearSel = '清空选择'
        BackupClean = '备份并清理…'
        ConfirmTitle = '确认清理这 {0} 项？'
        ConfirmSummary = '将清理 {0} 项 | 约 {1} MB。请确认列表无误后再继续。'
        ConfirmMore = '… 还有 {0} 项'
        ConfirmBackup = '备份位置：'
        ConfirmNote = '清理前会自动备份；目录与文件进入回收站，超过 4 GB 的目录进入备份目录而非回收站。可随时用「备份与恢复」撤销。'
        ScanBusyModuleElapsed = '[{0}/{1}] {2} · 已用 {3:N0}s'
        ScanAdminSupplement = '正在补充管理员权限扫描（Defender / IFEO）…'
        ConfirmRestorePoint = '清理前创建系统还原点（需管理员，约 10–30 秒）'
        RpFailToast = '还原点未创建：{0}（清理继续，备份仍可恢复）'
        RpCreatedToast = '已创建系统还原点'
        CtxIgnore = '忽略此项'
        CtxOpenFolder = '打开所在目录'
        CtxCopySource = '复制溯源'
        Cancel = '取消'
        ConfirmClean = '确认清理'
        BackupTitle = '备份与恢复'
        BackupSub = '每次清理都会生成备份目录，支持从备份恢复 .reg / 计划任务 / PATH'
        BackupEmpty = '还没有备份目录（WinTrashBackups 为空）。'
        Restore = '恢复'
        OpenDir = '打开目录'
        BackupSubRow = '{0} 个文件 · {1} MB'
        RestoreAsk = "确认从这个备份恢复（.reg / 计划任务 / PATH）？
{0}"
        RestoreTitle = '恢复备份'
        RestoreDoneMsg = '恢复完成：成功 {0} 项，失败 {1} 项。已进入回收站的目录/文件请从 Windows 回收站恢复。'
        IgnoreTitle = '忽略列表'
        IgnoreSub = '永久忽略的条目不会出现在扫描结果中'
        IgnoreEmpty = '忽略列表为空。'
        IgnoreClear = '清空忽略列表'
        IgnoreRemove = '移除'
        IgnoreCleared = '忽略列表已清空'
        IgnoreRemoved = '已移除该忽略项'
        ExportTitle = '报告与导出'
        ExportSub = '导出当前扫描结果，便于复核、归档与上报'
        ExportHtmlCard = 'HTML 扫描报告'
        ExportHtmlDesc = '分类统计 + 明细折叠 + 溯源列 [B2] + 深色模式，离线可用。'
        ExportCsvCard = 'CSV 表格'
        ExportCsvDesc = '9 列（含「溯源 Trace」列），Excel 可直接打开，UTF-8 BOM。'
        ExportJsonCard = 'JSON 数据'
        ExportJsonDesc = '含 tool / version / host / isAdmin / categories 汇总与 findings（含 source 字段）。'
        ExportHtmlBtn = '导出 HTML'
        ExportCsvBtn = '导出 CSV'
        ExportJsonBtn = '导出 JSON'
        ExportDiagCard = '诊断包（反馈问题用）'
        ExportDiagDesc = '打包版本、系统信息与最近日志，用户名已自动隐藏；不联网上传，附在 Issue 里方便排查。'
        ExportDiagBtn = '生成诊断包'
        ExportDone = '已导出：{0}'
        ExportNoData = '还没有扫描结果，请先扫描。'
        NavSchedule = '自动扫描'
        NavTasks = '清理任务'
        SideFoot2 = "自动扫描只跑只读扫描
删除前强制备份"
        G_Schedule = '[B3]'
        SchedTitle = '自动扫描计划'
        SchedIntro = '定时执行「只读扫描」并在脚本目录生成 HTML 报告。任务动作固定为 -Action scan，绝不会自动删除任何东西。'
        TaskState = '任务状态'
        TaskKind = '任务类型'
        TaskReadOnly = '仅扫描'
        SchedFreq = '频率'
        SchedDay = '每月第几日'
        SchedWeek = '星期几'
        SchedTime = '时间（HH:MM）'
        SchedTaskName = '任务名称'
        SchedOtherUsers = '同时扫描其他用户'
        SaveCfg = '保存配置'
        ApplyTask = '创建 / 更新任务'
        DeleteTask = '删除任务'
        SchedSaved = '配置已保存：{0}'
        SchedDeleted = '计划任务已删除'
        SchedFail = '操作失败：{0}'
        SchedFolder = '打开配置目录'
        G_Tasks = '[C4]'
        TaskSub = '清理与恢复会在后台执行，完成后自动回到扫描结果'
        TaskEmpty = '当前没有正在执行的任务。'
        Snapshots = '备份快照'
        TaskDoneToast = '任务完成：{0}'
        QuietOnlyScan = '静默输出（-Quiet）只支持扫描，界面里的扫描同样是只读的'
        TasksTitle = '清理任务'
        SchedCfgTitle = '计划配置'
        SettingsSchedLabel = '自动扫描计划'
        SettingsSchedDesc = '设置每月 / 每周 / 每天自动只读扫描，报告生成在脚本目录；任务动作固定为 -Action scan。'
        SettingsSchedBtn = '打开计划设置'
        NavHealth = '一键体检'
        HealthIntro = '分三步体检：基础清理 → 深度清理 → 安全审计。先扫描，再按步处理。'
        HealthEmpty = '尚未扫描，先点「开始体检」。'
        HealthRunBtn = '开始体检'
        HealthRescanBtn = '重新扫描并体检'
        HealthCleanBtn = '清理本步'
        HealthStepSummary = '{0} 项 · 约 {1} MB · {2}'
        HealthRiskLow = '低风险'
        HealthRiskMedium = '中风险'
        HealthRiskHigh = '高风险'
        HealthCleanable = '可清理 {0} 项'
        HealthAuditOnly = '仅审计，不自动清理'
        HealthTitle = '一键体检报告'
        HealthBasic = '第 1 步 · 基础清理'
        HealthDeep = '第 2 步 · 深度清理'
        HealthAudit = '第 3 步 · 安全审计'
        HealthBasicDesc = '低风险：空目录、失效的防火墙规则 / 启动项 / 快捷方式、App Paths 残留。'
        HealthDeepDesc = '中风险：卸载残留、厂商注册表、浏览器扩展残留、无效 PATH / 环境变量、Docker / WSL 残留。'
        HealthAuditDesc = '高风险：映像劫持、Defender 排除项、原生消息、URL 协议、计划任务、服务、根证书。只审计，不自动清理。'
        HealthCleanSelected = '已选中 {0} 项待清理，请在确认面板里确认后再执行'
        HealthNothing = '这一步没有可清理的项目。'
        NavSnapshots = '快照回滚'
        G_Snapshots = '[C4]'
        SnapTitle = '快照对比与回滚'
        SnapIntro = '对比清理前后的系统状态快照，或把一次清理整批回滚。'
        SnapEmpty = '还没有快照。清理一次后会自动生成。'
        SnapDiffTitle = '最近两次快照对比'
        SnapAdded = '新增 {0} 项'
        SnapRemoved = '消失 {0} 项'
        SnapKept = '保留 {0} 项'
        SnapSysChanged = '系统状态变化 {0} 处'
        SnapListTitle = '全部快照'
        SnapBatchTitle = '可回滚的清理批次'
        SnapBatchEmpty = '没有可回滚的批次。'
        SnapRollback = '整批回滚'
        SnapDelete = '删除'
        SnapRollbackAsk = '确定整批回滚 {0}？注册表 / 计划任务 / PATH 会被还原。'
        SnapRollbackDone = '回滚完成：成功 {0} 项，失败 {1} 项。'
        SettingsTitle = '设置'
        SettingsSub = 'WinTrash-CN v{0} · 上游 hasoftware/WinTrash（MIT）'
        LangLabel = '界面语言'
        LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文（应用后重新打开界面）'
        ApplyLang = '应用并重新打开'
        AboutLabel = '版本与更新'
        AboutDesc = '当前版本 v{0} · 默认不联网，仅在你确认后临时查询一次，用完立即断开连接'
        Disabled = '已禁用'
        NavStar = '⭐ 给作者点 Star'
        BtnOpenRepo = '打开本仓库'
        BtnCheckUpdate = '检查更新'
        UpdateChecking = '当前版本 v{0} · 正在联网查询新版本（仅本次查询，完成立即断开连接）…'
        UpdateDownloading = '当前版本 v{0} · 正在下载更新包并校验 SHA256（完成立即断开连接）…'
        UpdateCheckingToast = '正在联网查询最新版本，查询结束立即断开网络…'
        UpdateDownloadingToast = '正在下载更新包到暂存目录，完成后立即断开网络…'
        UpdCheckTitle = '检查更新'
        UpdCheckBody = '本次查询仅在您同意后联网一次：向 api.github.com 发送 1 次只读请求获取最新版本（不携带任何个人信息），查询结束立即断开连接并恢复离线。您也可以选择不联网查询、直接用浏览器打开 Releases 页面。'
        UpdBtnConsent = '同意联网检查'
        UpdBtnOpenRel = '打开 Releases 页'
        UpdBtnCancel = '取消'
        UpdUpToDateTitle = '已是最新版本'
        UpdUpToDateBody = '当前版本 v{0}，GitHub 最新正式版为 v{1}，无需更新。本次查询的连接已经关闭。'
        UpdNoRelTitle = '暂未查到可比较的正式版'
        UpdNoRelBody = '仓库返回的版本信息无法识别。本次查询的连接已经关闭，可点击按钮到 Releases 页面查看。'
        UpdBtnOk = '知道了'
        UpdFoundTitle = '发现新版本 v{0}'
        UpdFoundBody = '您当前的版本是 v{1}。下面是更新说明。下载只会把整包解压到独立暂存文件夹并校验 SHA256，绝不覆盖正在运行的文件；下载结束后立即断开网络。'
        UpdNoPkgHint = '提示：该 Release 中未找到匹配的整包 WinTrash-CN-<版本>.zip（可能是早期散装 Release），可点击下方「打开 Releases 页」下载。'
        UpdBtnDownload = '联网下载更新包'
        UpdBtnLater = '暂不更新'
        UpdFailTitle = '未能完成更新检查'
        UpdFailBody = '本次网络请求已结束，连接已关闭。可能是当前网络无法访问 GitHub、GitHub 接口限流或尚未发布正式版。错误详情：{0}'
        UpdDlFailTitle = '更新包未能就绪'
        UpdDlFailBody = '未改动任何本地程序文件，网络连接已经关闭。原因：{0}'
        UpdDlDoneTitle = '更新包已就绪（SHA256 校验通过）'
        UpdDlDoneBody = 'SHA256 校验通过，已解压到暂存目录。软件未覆盖任何现有文件。请关闭本软件后，把暂存目录里解压出的 3 个文件（WinTrash.exe、WinTrash.Cli.exe、WinTrash.ps1）复制到「当前程序目录」替换，再重新打开即可。暂存位置：'
        UpdBtnOpenStage = '打开暂存文件夹'
        UpdBtnOpenCurDir = '打开当前程序目录'
        UpdBtnClose = '关闭'
        StarTitle = '去 GitHub 给作者点 Star'
        StarBody = '下一步将用默认浏览器打开 https://github.com/YukoZ1227/WinTrash-CN 。这一步 PowerShell 自身不发送任何网络请求，联网由你的浏览器完成。登录 GitHub 后，在页面右上角点击 Star 即可支持作者。'
        StarBtnOpen = '打开浏览器'
        RepoOpenedToast = '已交给默认浏览器打开 GitHub 页面'
        UpdErrNoZip = '该 Release 没有匹配的整包 zip'
        UpdErrNoSha = '缺少可用的 SHA256 校验值（API digest 与 SHA256SUMS.txt 均无）'
        UpdErrHash = 'SHA256 校验不一致，已丢弃下载文件'
        AboutStatusFound = '当前版本 v{0} · 发现新版本 v{1}（可再次点击检查更新查看）'
        UpdCurDirMissing = '找不到当前程序所在目录'
        ScanBusyTitle = '正在扫描…'
        ScanBusyPrep = '准备扫描模块…'
        ScanBusyModule = '[{0}/{1}] {2} …'
        CleanBusyTitle = '正在清理…'
        CleanBusyPrep = '准备清理…'
        CleanBusyItem = '[{0}/{1}] {2}: {3}'
        CleanDoneToast = '清理完成：成功 {0} 项，失败 {1} 项 · 备份：{2}'
        CleanDoneMsg = '清理完成：成功 {0} 项，失败 {1} 项。备份目录：{2}（详见 cleanup.log）'
        ErrorToast = '操作出错：{0}'
        ElevateAsk = '其中 {0} 项需要管理员权限，将以管理员身份重新打开并继续。'
        ElevateFail = '无法以管理员身份启动：{0}'
        ScanDoneToast = '扫描完成：{0} 项 · {1:N1} s'
        NotRemovableTip = '仅报告，不可清理'
        IgnoredHiddenTip = '已按忽略列表隐藏 {0} 项'
        AllCats = '全部'
        RestoreProgress = '正在从备份恢复…'
        NavRules = '规则编辑器'
        VendorAll = '全部厂商'
        RulesTitle = '规则编辑器'
        RulesSub = '在这里修改「国产软件残留」的清理规则：左边选软件，右边改判定条件和清理路径，改完点「保存规则」。'
        RuleNotice = '改完记得点「保存规则」才会生效。保存只写规则文件，不会删除任何文件；「试跑当前厂商」只看不删。'
        RuleSave = '保存规则'
        RuleTest = '试跑（只看不删）'
        RuleConvert = '转为 v2（合并）'
        RuleReload = '重新载入'
        RuleFieldId = '厂商 ID（英文/数字，唯一）'
        RuleFieldDisplay = '显示名称'
        RuleFieldPatterns = '如何判断软件还装着（关键词，分号分隔）'
        RuleFieldFolders = '已安装的文件夹（分号分隔）'
        RuleFieldRegKeys = '注册表位置（分号分隔）'
        RuleColType = '类型'
        RuleColHive = '注册表根'
        RuleColPath = '路径 / 任务路径'
        RuleColName = '名称'
        RuleColSeverity = '严重度'
        RuleColNote = '备注'
        RuleNewVendor = '新建厂商'
        RuleCloneVendor = '复制为自定义'
        RuleDeleteVendor = '删除厂商'
        RuleToggleVendor = '启用 / 禁用'
        RuleAddRow = '新增一条规则'
        RuleDelRow = '删除选中的规则'
        RuleOriginBuiltin = '内置'
        RuleOriginOverride = '覆盖内置'
        RuleOriginCustom = '自定义'
        RuleOriginLegacy = '旧版只读'
        RuleStateDisabled = '已禁用'
        RuleSaved = '规则已保存：{0}（{1} 字节）'
        RuleSaveFail = '保存失败：{0}'
        RuleConverted = '已转为 v2 合并模式（尚未保存，请点击保存）'
        RuleLegacyReadonly = '当前是旧版规则文件（只读），请先点「转为 v2（合并）」，之后就能正常编辑了。'
        RuleVendorNeedId = '请先填写厂商 ID'
        RuleDeleteAsk = '确定删除厂商「{0}」？仅在保存后生效。'
        RuleDeleteBuiltinAsk = '「{0}」是内置厂商，不能删除，只能禁用：确定把它标记为禁用并保存吗？'
        RuleCopySuffix = '副本'
        RuleTestPresent = '试跑：{0} 在场判定命中（视为仍安装，正常扫描会跳过；下面是各条规则当前的命中情况）'
        RuleTestAbsent = '试跑：{0} 不在场，命中 {1} / {2} 条规则（只读，不会删除任何文件）：'
        RuleTestNoHit = '试跑：{0} 不在场，无命中项'
        RuleTestNoVendor = '请先在左侧选择一个厂商'
        RuleTestHint = '点「试跑（只看不删）」可以预览这个厂商会命中哪些残留（不会删除任何东西）。'
        RuleTestHitMark = '命中'
        RuleTestMissMark = '未命中'
        RuleTestNoRules = '这个厂商还没有配置任何规则，点「新增一条规则」加一条再试跑。'
        RuleRestoreVendor = '恢复此厂商'
        RuleRestored = '已把「{0}」恢复为原有规则（还没保存，记得点「保存规则」）'
        RuleRestoreRemoveAsk = '「{0}」是新建的厂商，没有可恢复的原有规则。要直接删除这个厂商吗？'
        RuleRestoreRemoved = '已删除新建厂商「{0}」'
        RuleReloadAsk = '还有未保存的修改，重新载入会全部丢弃（包括新建的厂商）。确定重新载入吗？'
        RuleRowNeedSelect = '请先在下面的表格里点选一条规则，再点删除'
        RuleCloned = '已复制为可编辑的自定义规则（还没保存，改完请点「保存规则」）'
        RuleBuiltinLocked = '这是内置规则，只能看不能改。想改请点「复制为自定义」；改乱了可以点「恢复此厂商」。'
        HealthAuditBtn = '运行安全审计'
        AuditIdle = '点击「运行安全审计」检查自启项（Run/RunOnce、启动文件夹、服务、计划任务）；只读、不联网，不写入扫描结果。'
        AuditRunning = '正在执行安全审计（只读，最长约 4 秒签名预算）…'
        BackupGovSummary = '共 {0} 批备份 + {1} 个归档包 · 合计 {2} MB（其中归档 {3} MB）'
        BackupPolicy = '保留策略：最近 {0} 份且 {1} 天内（任一满足即保留；可在 wintrash.gui.json 用 BackupKeep / BackupDays 调整）'
        BackupSuggested = '建议清理'
        BackupRetained = '保留'
        BackupBtnArchiveOld = '压缩旧备份'
        BackupBtnDeleteOld = '删除旧备份'
        BackupBtnMigrate = '导出迁移包'
        BackupBtnArchiveOne = '归档为 zip'
        BackupBtnDeleteOne = '删除'
        BackupIncludeBackups = '同时包含备份'
        BackupNoSuggested = '没有建议清理的备份批次'
        BackupArchiveOldAsk = '将把 {0} 个建议清理的批次压缩为 zip：{1}。校验条目数一致后删除原目录，继续？'
        BackupDeleteOldAsk = '将删除 {0} 个建议清理的批次（{1} MB），移入回收站。继续？'
        BackupArchiveAsk = '将批次 {0} 压缩为 {1}？校验 zip 条目数一致后会删除原目录。'
        BackupArchiveBigAsk = '该批次有 {0} 个文件 / {1} MB（超过 2GB 或 5000 文件），压缩可能耗时较久，继续？'
        BackupArchiveDone = '归档完成：{0}（{1} 个文件，{2} 条 zip 条目）'
        BackupArchiveFail = '归档失败（原批次已保留）：{0}'
        BackupDeleteAsk = '删除备份批次 {0}（{1} MB）？将移入回收站。'
        BackupDeleteZipAsk = '删除归档包 {0}（{1} MB）？将移入回收站。'
        BackupDeleteDone = '已删除：{0}'
        BackupDeleteFail = '删除失败：{0}'
        BackupMigrateAsk = '导出迁移包到 {0}？（只导出，不导入）'
        BackupMigrateDone = '迁移包已导出：{0}（{1} 个文件）'
        BackupMigrateFail = '导出迁移包失败：{0}'
        BackupBusyTitle = '正在处理备份…'
        BackupCleanTitle = '备份治理'
        BackupZipSection = '归档包（zip）：回滚前请先手动解压'
        NavSpace = '空间分析'
        SpaceTitle = 'C 盘空间分析'
        SpaceIntro = '看看 C 盘哪些地方占空间最大。点「开始分析」才会统计，不会自动删除任何文件。'
        SpaceRunBtn = '↻ 开始分析'
        SpaceRunBtnAgain = '↻ 重新分析'
        SpaceCleanBtn = '清理选中的旧文件'
        SpaceChkHint = '点上面的卡片就能选择要清理的位置；只清理超过 24 小时没动过的旧文件。'
        SpaceIdle = '还没有统计。点「开始分析」看看哪些文件占空间；这一步不会删除任何文件。'
        SpaceBusy = '正在查看 C 盘里占空间的地方，请稍等…'
        SpaceSummary = '共查看 {0} 处常见位置，约 {1:N1} MB；其中 {2:N1} MB（{3} 个超过 {4} 小时没动过的文件）可以勾选清理。用时 {5:N1} 秒。'
        SpaceCatTitle = '哪些地方占空间'
        SpaceTopTitle = '最大的 20 个文件'
        SpaceTopEmpty = '没有找到比较大的文件。'
        SpaceTruncated = '为了不让你等太久，统计提前结束，下面是已找到的部分结果。'
        SpaceCleanableTag = '可以勾选清理'
        SpaceReadOnlyTag = '只看大小'
        SpaceHintTag = '只提醒'
        SpaceCleanAsk = '确定要清理这些 24 小时前留下的旧文件吗？清理前会再让你确认一次，文件先进回收站，可以找回。'
        SpaceCleanSelectOne = '请先点选至少一个要清理的位置。'
        SpaceSelectAllBtn = '全选可清理'
        SpaceSelectNoneBtn = '清空选择'
        SpaceNoOldFiles = '没有可清理的旧文件'
        SpaceImpactEmpty = '先点「开始分析」，再点上面的卡片选择要清理的位置；这里会显示清理前的影响面。'
        SpaceImpactNone = '还没有选中任何位置。点上面的卡片选择要清理的地方，这里会实时显示将清理多少旧文件。'
        SpaceImpactRecycle = '移到回收站'
        SpaceImpactHint = '只清理超过 24 小时没动过的旧文件；正在使用的文件会跳过，清理前还会再确认一次。'
        SpaceCleanNothing = '勾选的地方没有超过 24 小时的旧文件可以清理。'
        SpaceCleanToast = '已找到 {0} 个文件（约 {1:N1} MB），请在下一步确认。'
        SpaceDisclaimer = '这里只统计「我的软件临时文件」「Windows 系统临时文件」「程序崩溃记录」中超过 24 小时的旧文件；清理前会再次确认，文件进回收站，不会自动删除全部文件。'
        AppxBtn = 'Appx 孤儿目录审计'
        AppxTitle = 'UWP / Appx 孤儿目录（只读）'
        AppxRunning = '正在枚举 Appx 包与孤儿目录…'
        AppxOpenDir = '打开目录'
        AppxNone = '未发现第三方包或孤儿目录。'
        AppxOrphanTitle = '孤儿包目录（仅核对，不删除）'
        AppxDisclaimer = '全程只读：不删除任何包或目录；.vhdx 仅提示（可能是 WSL 数据）。'
        HealthAssocBtn = '字体与文件关联'
        AssocTitle = '字体与文件关联（只读）'
        AssocSummary = '发现 {0} 条提示，检查 {1:N1} 秒；仅供人工判断。'
        AssocDisclaimer = '全程只读：不改写 UserChoice、不删除任何登记；找不到程序的关联仅作提醒。'
        AssocRunning = '正在检查字体与文件关联…'
        AssocNone = '没有发现失效的字体登记或文件关联。'
        AssocTruncated = '下面是已找到的部分结果（达到上限或超时）。'
    }
    en = @{
        Title = 'WinTrash-CN — Windows leftover cleaner'
        Subtitle = 'Windows leftover cleaner'
        NavScan = 'Scan results'
        NavBackup = 'Backup & restore'
        NavIgnore = 'Ignore list'
        NavExport = 'Reports & export'
        NavSettings = 'Settings'
        SideFoot = "Read-only scanning
Forced backup before deletion
Single file · no install · offline by default"
        ElevateBtn = 'Restart as administrator →'
        ScanTitle = 'Scan results'
        ScanStats = '{0} items · ~{1} MB · scan took {2:N1} s'
        ScanStatsNone = 'Not scanned yet'
        Rescan = '↻ Rescan'
        ExportHtml = 'Export HTML report'
        SearchHint = 'Search name, path or trace source…'
        SevAll = 'All levels'
        SevHigh = 'High'
        SevMed = 'Medium'
        SevInfo = 'Info'
        SelectAll = 'Select all'
        SelectNone = 'Clear'
        ColSev = 'Severity'
        ColName = 'Name'
        ColCat = 'Category'
        ColTarget = 'Target'
        ColSource = 'Source'
        ColSize = 'Size MB'
        ColKind = 'Remove as'
        SelStatus = '{0} selected · ~{1} MB'
        ReadOnlyHint = 'Scanning is read-only; nothing is changed'
        CleanBtn = 'Clean selected…'
        ImpactTitle = 'Impact preview before cleaning'
        ImpactEmpty = "Nothing is selected yet.
Tick checkboxes in the list;
the impact will be summarized here."
        ImpactSummary = 'Will clean {0} items | ~{1} MB'
        ImpactCats = 'Categories'
        ImpactKinds = 'Removal kinds'
        ImpactAdminWarn = '⚠ {0} items need administrator rights (services / tasks / firewall etc.)'
        ImpactNoAdmin = 'No administrator rights needed'
        ImpactBig = 'Large items'
        ImpactBigWarn = '⚠ Large items (>1 GB, cleaning may take a while): {0}'
        ImpactTrace = 'Trace source (helps decide what to keep)'
        ImpactTraceMore = '… {0} more, see the Source column'
        ImpactBackup = 'Everything is backed up first: registry exported to .reg, folders/files go to the Recycle Bin or backup dir, tasks exported to XML.'
        ClearSel = 'Clear selection'
        BackupClean = 'Backup & clean…'
        ConfirmTitle = 'Clean these {0} items?'
        ConfirmSummary = 'Will clean {0} items | ~{1} MB. Review the list before continuing.'
        ConfirmMore = '… {0} more'
        ConfirmBackup = 'Backup location:'
        ConfirmNote = 'Backup is automatic before cleaning; folders/files go to the Recycle Bin, folders over 4 GB go to the backup dir instead. Undo anytime from Backup & restore.'
        ScanBusyModuleElapsed = '[{0}/{1}] {2} · {3:N0}s elapsed'
        ScanAdminSupplement = 'Supplementing admin-only scan (Defender / IFEO)…'
        ConfirmRestorePoint = 'Create a System Restore point before cleaning (admin, ~10–30 s)'
        RpFailToast = 'Restore point not created: {0} (cleaning continues, backup still available)'
        RpCreatedToast = 'System Restore point created'
        CtxIgnore = 'Ignore this item'
        CtxOpenFolder = 'Open containing folder'
        CtxCopySource = 'Copy trace'
        Cancel = 'Cancel'
        ConfirmClean = 'Confirm clean'
        BackupTitle = 'Backup & restore'
        BackupSub = 'Every clean creates a backup folder; restore .reg / scheduled tasks / PATH from it'
        BackupEmpty = 'No backup folders yet (WinTrashBackups is empty).'
        Restore = 'Restore'
        OpenDir = 'Open folder'
        BackupSubRow = '{0} files · {1} MB'
        RestoreAsk = "Restore from this backup (.reg / scheduled tasks / PATH)?
{0}"
        RestoreTitle = 'Restore backup'
        RestoreDoneMsg = 'Restore finished: {0} ok, {1} failed. Items sent to the Recycle Bin must be restored from the Windows Recycle Bin.'
        IgnoreTitle = 'Ignore list'
        IgnoreSub = 'Ignored items never appear in scan results'
        IgnoreEmpty = 'The ignore list is empty.'
        IgnoreClear = 'Clear ignore list'
        IgnoreRemove = 'Remove'
        IgnoreCleared = 'Ignore list cleared'
        IgnoreRemoved = 'Ignored item removed'
        ExportTitle = 'Reports & export'
        ExportSub = 'Export the current scan results for review, archiving and reporting'
        ExportHtmlCard = 'HTML scan report'
        ExportHtmlDesc = 'Category summary + collapsible details + trace column [B2] + dark mode, works offline.'
        ExportCsvCard = 'CSV table'
        ExportCsvDesc = '9 columns (with Trace), opens directly in Excel, UTF-8 BOM.'
        ExportJsonCard = 'JSON data'
        ExportJsonDesc = 'tool / version / host / isAdmin / categories summary and findings (with source field).'
        ExportHtmlBtn = 'Export HTML'
        ExportCsvBtn = 'Export CSV'
        ExportJsonBtn = 'Export JSON'
        ExportDiagCard = 'Diagnostics bundle (for bug reports)'
        ExportDiagDesc = 'Packs version, system info and recent logs with usernames redacted. Never uploaded; attach it to an issue.'
        ExportDiagBtn = 'Create bundle'
        ExportDone = 'Exported: {0}'
        ExportNoData = 'No scan results yet. Scan first.'
        NavSchedule = 'Schedule'
        NavTasks = 'Tasks'
        SideFoot2 = "Scheduled = read-only scan only
Forced backup before deletion"
        G_Schedule = '[B3]'
        SchedTitle = 'Scheduled scan'
        SchedIntro = 'Runs a read-only scan on a timer and writes an HTML report next to the script. The task action is always -Action scan; it never removes anything.'
        TaskState = 'Task state'
        TaskKind = 'Action'
        TaskReadOnly = 'scan only'
        SchedFreq = 'Frequency'
        SchedDay = 'Day of month'
        SchedWeek = 'Day of week'
        SchedTime = 'Time (HH:MM)'
        SchedTaskName = 'Task name'
        SchedOtherUsers = 'Also scan other users'
        SaveCfg = 'Save settings'
        ApplyTask = 'Create / update task'
        DeleteTask = 'Delete task'
        SchedSaved = 'Settings saved: {0}'
        SchedDeleted = 'Scheduled task deleted'
        SchedFail = 'Operation failed: {0}'
        SchedFolder = 'Open settings folder'
        G_Tasks = '[C4]'
        TaskSub = 'Cleaning and restoring run in the background; the view returns when they finish'
        TaskEmpty = 'Nothing is running right now.'
        Snapshots = 'Backup snapshots'
        TaskDoneToast = 'Task finished: {0}'
        QuietOnlyScan = '-Quiet output only applies to scans; scanning in this window is read-only too'
        TasksTitle = 'Tasks'
        SchedCfgTitle = 'Schedule settings'
        SettingsSchedLabel = 'Automatic scan schedule'
        SettingsSchedDesc = 'Run a read-only scan monthly / weekly / daily; the report is written next to the script. The task action is always -Action scan.'
        SettingsSchedBtn = 'Open schedule settings'
        NavHealth = 'Health check'
        HealthIntro = 'Three steps: basic cleanup → deep cleanup → security audit. Scan first, then handle step by step.'
        HealthEmpty = 'Not scanned yet — click “Start health check”.'
        HealthRunBtn = 'Start health check'
        HealthRescanBtn = 'Re-scan and check'
        HealthCleanBtn = 'Clean this step'
        HealthStepSummary = '{0} items · about {1} MB · {2}'
        HealthRiskLow = 'Low risk'
        HealthRiskMedium = 'Medium risk'
        HealthRiskHigh = 'High risk'
        HealthCleanable = '{0} cleanable'
        HealthAuditOnly = 'Audit only — never auto-cleaned'
        HealthTitle = 'One-click health check'
        HealthBasic = 'Step 1 · Basic cleanup'
        HealthDeep = 'Step 2 · Deep cleanup'
        HealthAudit = 'Step 3 · Security audit'
        HealthBasicDesc = 'Low risk: empty folders, broken firewall rules / startup items / shortcuts, App Paths leftovers.'
        HealthDeepDesc = 'Medium risk: uninstall leftovers, vendor registry, browser extension leftovers, invalid PATH / env vars, Docker / WSL leftovers.'
        HealthAuditDesc = 'High risk: IFEO, Defender exclusions, native messages, URL protocols, scheduled tasks, services, root certificates. Audit only — never auto-cleaned.'
        HealthCleanSelected = '{0} items selected — confirm in the dialog before running'
        HealthNothing = 'Nothing to clean in this step.'
        NavSnapshots = 'Snapshots'
        G_Snapshots = '[C4]'
        SnapTitle = 'Snapshot compare & rollback'
        SnapIntro = 'Compare system state snapshots before and after a clean, or roll back an entire clean batch.'
        SnapEmpty = 'No snapshot yet. A clean writes one automatically.'
        SnapDiffTitle = 'Compare the two latest snapshots'
        SnapAdded = '{0} items added'
        SnapRemoved = '{0} items gone'
        SnapKept = '{0} items kept'
        SnapSysChanged = '{0} system state changes'
        SnapListTitle = 'All snapshots'
        SnapBatchTitle = 'Clean batches that can be rolled back'
        SnapBatchEmpty = 'No batch to roll back.'
        SnapRollback = 'Roll back'
        SnapDelete = 'Delete'
        SnapRollbackAsk = 'Roll back the whole batch {0}? Registry / scheduled tasks / PATH will be restored.'
        SnapRollbackDone = 'Rollback done: {0} OK, {1} failed.'
        SettingsTitle = 'Settings'
        SettingsSub = 'WinTrash-CN v{0} · upstream hasoftware/WinTrash (MIT)'
        LangLabel = 'Interface language'
        LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (the window reopens after applying)'
        ApplyLang = 'Apply & reopen'
        AboutLabel = 'Version & updates'
        AboutDesc = 'Current version v{0} · Offline by default; checks once only when you confirm, then disconnects immediately'
        Disabled = 'Disabled'
        NavStar = '⭐ Star us on GitHub'
        BtnOpenRepo = 'Open repository'
        BtnCheckUpdate = 'Check for updates'
        UpdateChecking = 'Current v{0} · Checking GitHub Releases once (disconnects immediately after)…'
        UpdateDownloading = 'Current v{0} · Downloading package and verifying SHA256 (disconnects when done)…'
        UpdateCheckingToast = 'Checking latest release once; network closes right after…'
        UpdateDownloadingToast = 'Downloading to staging folder; network closes right after…'
        UpdCheckTitle = 'Check for updates'
        UpdCheckBody = 'Only with your consent, WinTrash sends exactly 1 read-only HTTPS request to api.github.com to look up the latest version (no personal data is sent). The connection closes immediately afterwards and the app returns to being offline. You can also skip querying and open the Releases page in your browser instead.'
        UpdBtnConsent = 'Allow online check'
        UpdBtnOpenRel = 'Open Releases page'
        UpdBtnCancel = 'Cancel'
        UpdUpToDateTitle = 'You are up to date'
        UpdUpToDateBody = 'Current version v{0}; latest GitHub release is v{1}. No update needed. The connection has been closed.'
        UpdNoRelTitle = 'No comparable release found'
        UpdNoRelBody = 'The repository returned an unrecognized version tag. The connection is closed; you can view Releases in your browser.'
        UpdBtnOk = 'Got it'
        UpdFoundTitle = 'New version v{0} available'
        UpdFoundBody = 'Your current version is v{1}. Notes are below. Downloading only unpacks to a separate staging folder after SHA256 verification and never overwrites running files; the connection closes as soon as downloading finishes.'
        UpdNoPkgHint = 'Note: no matching full package WinTrash-CN-<version>.zip was found on this Release (older releases shipped loose files). Use Open Releases page to download manually.'
        UpdBtnDownload = 'Download package'
        UpdBtnLater = 'Not now'
        UpdFailTitle = 'Update check did not finish'
        UpdFailBody = 'The request ended and the connection is closed. GitHub may be unreachable from your network, rate-limited, or no formal release exists yet. Details: {0}'
        UpdDlFailTitle = 'Update package not ready'
        UpdDlFailBody = 'No local program files were changed and the connection is closed. Reason: {0}'
        UpdDlDoneTitle = 'Update package ready (SHA256 verified)'
        UpdDlDoneBody = 'SHA256 verified and unpacked into a staging folder. No existing files were overwritten. Close this app, copy the 3 unpacked files (WinTrash.exe, WinTrash.Cli.exe, WinTrash.ps1) into the current program folder, then reopen. Staging folder:'
        UpdBtnOpenStage = 'Open staging folder'
        UpdBtnOpenCurDir = 'Open current program folder'
        UpdBtnClose = 'Close'
        StarTitle = 'Star WinTrash-CN on GitHub'
        StarBody = 'This opens https://github.com/YukoZ1227/WinTrash-CN in your default browser. PowerShell itself sends no network traffic; only your browser connects. After signing in to GitHub, click Star at the top right of the page to support the author.'
        StarBtnOpen = 'Open in browser'
        RepoOpenedToast = 'Opened GitHub page in your default browser'
        UpdErrNoZip = 'This Release has no matching full zip package'
        UpdErrNoSha = 'No SHA256 value available (neither API digest nor SHA256SUMS.txt)'
        UpdErrHash = 'SHA256 mismatch; downloaded file was discarded'
        AboutStatusFound = 'Current v{0} · New version v{1} found (click Check to view again)'
        UpdCurDirMissing = 'Cannot find the current program folder'
        ScanBusyTitle = 'Scanning…'
        ScanBusyPrep = 'Preparing scan modules…'
        ScanBusyModule = '[{0}/{1}] {2} …'
        CleanBusyTitle = 'Cleaning…'
        CleanBusyPrep = 'Preparing clean…'
        CleanBusyItem = '[{0}/{1}] {2}: {3}'
        CleanDoneToast = 'Clean finished: {0} ok, {1} failed · backup: {2}'
        CleanDoneMsg = 'Clean finished: {0} ok, {1} failed. Backup folder: {2} (see cleanup.log)'
        ErrorToast = 'Operation failed: {0}'
        ElevateAsk = '{0} items need administrator rights; reopening as administrator to continue.'
        ElevateFail = 'Cannot start as administrator: {0}'
        ScanDoneToast = 'Scan finished: {0} items · {1:N1} s'
        NotRemovableTip = 'Report only, cannot be cleaned'
        IgnoredHiddenTip = '{0} items hidden by the ignore list'
        AllCats = 'All'
        RestoreProgress = 'Restoring from backup…'
        NavRules = 'Rule editor'
        VendorAll = 'All vendors'
        RulesTitle = 'Rule editor'
        RulesSub = 'Edit the "Chinese software leftovers" cleaning rules here: pick a vendor on the left, change its detection and cleanup paths on the right, then click "Save rules".'
        RuleNotice = 'Click "Save rules" to apply your changes. Saving only writes the rules file and never deletes any files; "Test current vendor" only checks, never deletes.'
        RuleSave = 'Save rules'
        RuleTest = 'Test (check only, no delete)'
        RuleConvert = 'Convert to v2 (merge)'
        RuleReload = 'Reload'
        RuleFieldId = 'Vendor ID (letters/digits, unique)'
        RuleFieldDisplay = 'Display name'
        RuleFieldPatterns = 'How to tell the app is still installed (keywords, ; separated)'
        RuleFieldFolders = 'Installed folders (; separated)'
        RuleFieldRegKeys = 'Registry locations (; separated)'
        RuleColType = 'Type'
        RuleColHive = 'Registry root'
        RuleColPath = 'Path / task path'
        RuleColName = 'Name'
        RuleColSeverity = 'Severity'
        RuleColNote = 'Note'
        RuleNewVendor = 'New vendor'
        RuleCloneVendor = 'Copy as custom'
        RuleDeleteVendor = 'Delete vendor'
        RuleToggleVendor = 'Enable / disable'
        RuleAddRow = 'Add a rule'
        RuleDelRow = 'Delete selected rule'
        RuleOriginBuiltin = 'Built-in'
        RuleOriginOverride = 'Override'
        RuleOriginCustom = 'Custom'
        RuleOriginLegacy = 'Legacy read-only'
        RuleStateDisabled = 'Disabled'
        RuleSaved = 'Rules saved: {0} ({1} bytes)'
        RuleSaveFail = 'Save failed: {0}'
        RuleConverted = 'Converted to v2 merge mode (not saved yet; click Save)'
        RuleLegacyReadonly = 'This is an old-format rules file (read-only). Click "Convert to v2 (merge)" first, then you can edit normally.'
        RuleVendorNeedId = 'Enter a vendor ID first'
        RuleDeleteAsk = 'Delete vendor "{0}"? Takes effect after saving.'
        RuleDeleteBuiltinAsk = '"{0}" is a built-in vendor. It cannot be deleted, only disabled. Mark it disabled and save?'
        RuleCopySuffix = 'copy'
        RuleTestPresent = 'Test: {0} presence hit (treated as installed; a normal scan would skip it; below is the current result of each rule)'
        RuleTestAbsent = 'Test: {0} absent, {1} / {2} rules hit (read-only, nothing is deleted):'
        RuleTestNoHit = 'Test: {0} absent, no hits'
        RuleTestNoVendor = 'Select a vendor on the left first'
        RuleTestHint = 'Click "Test (check only, no delete)" to preview which leftovers this vendor would hit (nothing is deleted).'
        RuleTestHitMark = 'HIT'
        RuleTestMissMark = 'MISS'
        RuleTestNoRules = 'This vendor has no rules yet. Click "Add a rule" to add one, then test again.'
        RuleRestoreVendor = 'Restore vendor'
        RuleRestored = 'Restored "{0}" to its original rules (not saved yet; click Save rules)'
        RuleRestoreRemoveAsk = '"{0}" is a newly created vendor with no original rules to restore. Delete this vendor?'
        RuleRestoreRemoved = 'Removed new vendor "{0}"'
        RuleReloadAsk = 'There are unsaved changes. Reloading will discard all of them (including new vendors). Reload anyway?'
        RuleRowNeedSelect = 'Click a rule row in the table below first, then delete'
        RuleCloned = 'Copied as an editable custom rule (not saved yet; click Save rules when done)'
        RuleBuiltinLocked = 'This is a built-in rule: view only. Click "Copy as custom" to edit it; if you mess it up, click "Restore vendor".'
        HealthAuditBtn = 'Run security audit'
        AuditIdle = 'Click "Run security audit" to inspect startup items (Run/RunOnce, startup folders, services, scheduled tasks). Read-only, offline, not written to scan results.'
        AuditRunning = 'Running security audit (read-only, signature budget up to 4 s)...'
        BackupGovSummary = '{0} backup batch(es) + {1} archive zip(s) · {2} MB total ({3} MB archived)'
        BackupPolicy = 'Keep policy: latest {0} batches and within {1} days (either keeps a batch; edit BackupKeep / BackupDays in wintrash.gui.json)'
        BackupSuggested = 'Cleanup suggested'
        BackupRetained = 'Kept'
        BackupBtnArchiveOld = 'Archive old backups'
        BackupBtnDeleteOld = 'Delete old backups'
        BackupBtnMigrate = 'Export migration package'
        BackupBtnArchiveOne = 'Archive to zip'
        BackupBtnDeleteOne = 'Delete'
        BackupIncludeBackups = 'Include backups'
        BackupNoSuggested = 'No backup batch is suggested for cleanup'
        BackupArchiveOldAsk = 'Archive {0} suggested batch(es) to zip: {1}. Original folders are deleted only after entry counts match. Continue?'
        BackupDeleteOldAsk = 'Delete {0} suggested batch(es) ({1} MB) to the recycle bin. Continue?'
        BackupArchiveAsk = 'Archive batch {0} to {1}? The original folder is deleted after the zip entry count matches.'
        BackupArchiveBigAsk = 'This batch has {0} files / {1} MB (over 2 GB or 5000 files); archiving may take a while. Continue?'
        BackupArchiveDone = 'Archived: {0} ({1} files, {2} zip entries)'
        BackupArchiveFail = 'Archive failed (original kept): {0}'
        BackupDeleteAsk = 'Delete backup batch {0} ({1} MB)? It will be moved to the recycle bin.'
        BackupDeleteZipAsk = 'Delete archive zip {0} ({1} MB)? It will be moved to the recycle bin.'
        BackupDeleteDone = 'Deleted: {0}'
        BackupDeleteFail = 'Delete failed: {0}'
        BackupMigrateAsk = 'Export migration package to {0}? (export only, no import)'
        BackupMigrateDone = 'Migration package exported: {0} ({1} files)'
        BackupMigrateFail = 'Export failed: {0}'
        BackupBusyTitle = 'Working on backups...'
        BackupCleanTitle = 'Backup governance'
        BackupZipSection = 'Archive zips (extract manually before rollback)'
        NavSpace = 'Space analysis'
        SpaceTitle = 'C: Drive Space Analysis'
        SpaceIntro = 'See what is taking up space on drive C:. Analysis only runs when you click Start; nothing is deleted automatically.'
        SpaceRunBtn = '↻ Start analysis'
        SpaceRunBtnAgain = '↻ Analyze again'
        SpaceCleanBtn = 'Clean selected old files'
        SpaceChkHint = 'Click a card above to choose what to clean; only files untouched for over 24 hours are cleaned.'
        SpaceIdle = 'Not analyzed yet. Click Start analysis to see what takes up space; this step deletes nothing.'
        SpaceBusy = 'Checking what takes up space on drive C:...'
        SpaceSummary = 'Checked {0} common locations, about {1:N1} MB in total; {2:N1} MB ({3} files untouched for over {4} hours) can be selected for cleanup. Took {5:N1} s.'
        SpaceCatTitle = 'Where the space is used'
        SpaceTopTitle = 'The 20 largest files'
        SpaceTopEmpty = 'No large files found.'
        SpaceTruncated = 'Stopped early so you do not have to wait; below are the results found so far.'
        SpaceCleanableTag = 'Can be cleaned'
        SpaceReadOnlyTag = 'Size only'
        SpaceHintTag = 'Note only'
        SpaceCleanAsk = 'Clean these old files left over for more than 24 hours? You will confirm once more, and files go to the Recycle Bin so they can be restored.'
        SpaceCleanSelectOne = 'Click at least one location to clean.'
        SpaceSelectAllBtn = 'Select cleanable'
        SpaceSelectNoneBtn = 'Clear selection'
        SpaceNoOldFiles = 'No old files to clean'
        SpaceImpactEmpty = 'Click "Start analysis" above, then click a card to choose what to clean; the impact preview will show here.'
        SpaceImpactNone = 'Nothing selected yet. Click a card above to choose what to clean; this panel shows how many old files will be cleaned.'
        SpaceImpactRecycle = 'Move to Recycle Bin'
        SpaceImpactHint = 'Only files untouched for over 24 hours are cleaned; files in use are skipped, and you confirm once more before cleaning.'
        SpaceCleanNothing = 'No files older than 24 hours found in the selected items.'
        SpaceCleanToast = 'Found {0} files (about {1:N1} MB); please review in the next step.'
        SpaceDisclaimer = 'Only old files (over 24 hours) in Temporary files from my apps / Windows system temporary files / App crash reports can be selected. No one-click wipe; you always confirm first and files go to the Recycle Bin.'
        AppxBtn = 'Appx orphan audit'
        AppxTitle = 'UWP / Appx Orphan Directories (read-only)'
        AppxRunning = 'Enumerating Appx packages and orphan directories...'
        AppxOpenDir = 'Open folder'
        AppxNone = 'No third-party packages or orphan directories found.'
        AppxOrphanTitle = 'Orphan package directories (inspect only, never deleted)'
        AppxDisclaimer = 'Strictly read-only: no packages or directories are deleted; .vhdx is hint only (may be WSL data).'
        HealthAssocBtn = 'Fonts & File Associations'
        AssocTitle = 'Fonts & File Associations (read-only)'
        AssocSummary = '{0} hints found in {1:N1}s; for manual review only.'
        AssocDisclaimer = 'Strictly read-only: UserChoice is never modified and nothing is deleted; broken associations are hints only.'
        AssocRunning = 'Checking fonts and file associations...'
        AssocNone = 'No broken font registrations or file associations found.'
        AssocTruncated = 'Partial results shown (limit or time budget reached).'
    }
}

# [WinTrash-CN][B5] 日本語 / 한국어 / 繁體中文 的界面文案
$script:GuiText['ja'] = @{
    Title = 'WinTrash-CN — Windows 残存物クリーンアップツール箱'
    Subtitle = 'Windows 残存物クリーンアップツール箱'
    NavScan = 'スキャン結果'
    NavBackup = 'バックアップと復元'
    NavIgnore = '無視リスト'
    NavExport = 'レポートとエクスポート'
    NavSettings = '設定'
    SideFoot = "読み取り専用スキャン
削除前に必ずバックアップ
単一ファイル · インストール不要 · 既定オフライン"
    ElevateBtn = '管理者として再起動 →'
    ScanTitle = 'スキャン結果'
    ScanStats = '項目 {0} 件 · 約 {1} MB · スキャンに {2:N1} 秒'
    ScanStatsNone = '未スキャン'
    Rescan = '↻ 再スキャン'
    ExportHtml = 'HTML レポートをエクスポート'
    SearchHint = '名前・パス・追跡根拠を検索…'
    SevAll = 'すべてのレベル'
    SevHigh = '高'
    SevMed = '中'
    SevInfo = '情報'
    SelectAll = 'すべて選択'
    SelectNone = '選択解除'
    ColSev = '重要度'
    ColName = '名前'
    ColCat = 'カテゴリ'
    ColTarget = '対象'
    ColSource = '追跡元'
    ColSize = 'サイズ MB'
    ColKind = '削除方法'
    SelStatus = '{0} 件を選択 · 約 {1} MB'
    ReadOnlyHint = 'スキャンは読み取り専用です。変更は行いません'
    CleanBtn = '選択項目をクリーン…'
    ImpactTitle = 'クリーン前の影響プレビュー'
    ImpactEmpty = "まだ何も選択されていません。
リストでチェックボックスをオンにすると、
ここにクリーン影響の要約が表示されます。"
    ImpactSummary = '{0} 件をクリーン | 約 {1} MB'
    ImpactCats = 'カテゴリ'
    ImpactKinds = '削除方法'
    ImpactAdminWarn = '⚠ {0} 件は管理者権限が必要です（サービス / タスク スケジューラ / ファイアウォールなど）'
    ImpactNoAdmin = '管理者権限は不要です'
    ImpactBig = '大きな項目'
    ImpactBigWarn = '⚠ 大きな項目（>1 GB、クリーンに時間がかかる場合があります）: {0}'
    ImpactTrace = '追跡根拠（残すかどうかの判断に役立ちます）'
    ImpactTraceMore = '… 他 {0} 件は「追跡元」列を参照'
    ImpactBackup = '削除前にすべてバックアップします: レジストリは .reg に書き出し、フォルダ/ファイルはゴミ箱かバックアップ先へ、タスクは XML に書き出し。'
    ClearSel = '選択を解除'
    BackupClean = 'バックアップしてクリーン…'
    ConfirmTitle = 'この {0} 件をクリーンしますか？'
    ConfirmSummary = '{0} 件をクリーン | 約 {1} MB。続行前にリストをご確認ください。'
    ConfirmMore = '… 他 {0} 件'
    ConfirmBackup = 'バックアップ先:'
    ConfirmNote = 'クリーン前に自動でバックアップします。フォルダ/ファイルはゴミ箱へ、4 GB を超えるフォルダは代わりにバックアップ先へ移動します。「バックアップと復元」からいつでも元に戻せます。'
    ScanBusyModuleElapsed = '[{0}/{1}] {2} · 経過 {3:N0}s'
    ScanAdminSupplement = '管理者権限が必要な項目を追加スキャン中 (Defender / IFEO)…'
    ConfirmRestorePoint = 'クリーン前にシステムの復元ポイントを作成（管理者権限、約 10〜30 秒）'
    RpFailToast = '復元ポイントを作成できませんでした：{0}（クリーンは続行、バックアップは利用可能）'
    RpCreatedToast = 'システムの復元ポイントを作成しました'
    CtxIgnore = 'この項目を無視'
    CtxOpenFolder = 'フォルダーを開く'
    CtxCopySource = 'トレースをコピー'
    Cancel = 'キャンセル'
    ConfirmClean = 'クリーンを実行'
    BackupTitle = 'バックアップと復元'
    BackupSub = 'クリーンごとにバックアップフォルダーが作られます。.reg / スケジュールタスク / PATH をここから復元できます'
    BackupEmpty = 'バックアップフォルダーがまだありません（WinTrashBackups が空です）。'
    Restore = '復元'
    OpenDir = 'フォルダーを開く'
    BackupSubRow = '{0} ファイル · {1} MB'
    RestoreAsk = "このバックアップから復元しますか（.reg / スケジュールタスク / PATH）？
{0}"
    RestoreTitle = 'バックアップの復元'
    RestoreDoneMsg = '復元完了: 成功 {0} 件、失敗 {1} 件。ゴミ箱に移した項目は Windows のゴミ箱から復元してください。'
    IgnoreTitle = '無視リスト'
    IgnoreSub = '無視した項目はスキャン結果に一切表示されません'
    IgnoreEmpty = '無視リストは空です。'
    IgnoreClear = '無視リストを空にする'
    IgnoreRemove = '削除'
    IgnoreCleared = '無視リストを空にしました'
    IgnoreRemoved = '無視項目を削除しました'
    ExportTitle = 'レポートとエクスポート'
    ExportSub = '現在のスキャン結果をエクスポートして、確認・保存・報告に使えます'
    ExportHtmlCard = 'HTML スキャンレポート'
    ExportHtmlDesc = 'カテゴリ集計 + 折りたた可能な明細 + 追跡列 [B2] + ダークモード、オフラインで動作します。'
    ExportCsvCard = 'CSV テーブル'
    ExportCsvDesc = '9 列（追跡列を含む）、Excel で直接開けます、UTF-8 BOM。'
    ExportJsonCard = 'JSON データ'
    ExportJsonDesc = 'tool / version / host / isAdmin / カテゴリ集計と検出結果（source フィールド付き）。'
    ExportHtmlBtn = 'HTML をエクスポート'
    ExportCsvBtn = 'CSV をエクスポート'
    ExportJsonBtn = 'JSON をエクスポート'
    ExportDiagCard = '診断パック（不具合報告用）'
    ExportDiagDesc = 'バージョン・システム情報・直近のログをユーザー名を伏せてまとめます。送信はされません。'
    ExportDiagBtn = '診断パック作成'
    ExportDone = 'エクスポートしました: {0}'
    ExportNoData = 'スキャン結果がありません。先にスキャンしてください。'
        NavSchedule = '自動スキャン'
        NavTasks = 'タスク'
        SideFoot2 = "自動スキャンは読み取り専用のみ
削除前に必ずバックアップ"
        G_Schedule = '[B3]'
        SchedTitle = '自動スキャンのスケジュール'
        SchedIntro = '読み取り専用スキャンを定期的に実行し、スクリプトと同じフォルダーに HTML レポートを書き出します。タスクの動作は常に -Action scan で、何も削除しません。'
        TaskState = 'タスクの状態'
        TaskKind = '動作'
        TaskReadOnly = 'スキャンのみ'
        SchedFreq = '頻度'
        SchedDay = '毎月の日'
        SchedWeek = '曜日'
        SchedTime = '時刻（HH:MM）'
        SchedTaskName = 'タスク名'
        SchedOtherUsers = '他のユーザーもスキャン'
        SaveCfg = '設定を保存'
        ApplyTask = 'タスクを作成 / 更新'
        DeleteTask = 'タスクを削除'
        SchedSaved = '設定を保存しました：{0}'
        SchedDeleted = 'タスクを削除しました'
        SchedFail = '操作に失敗しました：{0}'
        SchedFolder = '設定フォルダーを開く'
        G_Tasks = '[C4]'
        TaskSub = 'クリーニングと復元はバックグラウンドで実行され、完了するとスキャン結果に戻ります'
        TaskEmpty = '実行中のタスクはありません。'
        Snapshots = 'バックアップのスナップショット'
        TaskDoneToast = 'タスク完了：{0}'
        QuietOnlyScan = '-Quiet はスキャンのみです。この画面のスキャンも読み取り専用です'
        TasksTitle = 'タスク'
        SchedCfgTitle = 'スケジュール設定'
        SettingsSchedLabel = '自動スキャンスケジュール'
        SettingsSchedDesc = '月 / 週 / 日の読み取り専用スキャンを設定します。レポートはスクリプトの隣に生成されます。タスクの動作は常に -Action scan です。'
        SettingsSchedBtn = 'スケジュール設定を開く'
        NavHealth = '健全性チェック'
        HealthIntro = '3 ステップ: 基本クリーン → 詳細クリーン → セキュリティ監査。まずスキャンし、段階ごとに対応します。'
        HealthEmpty = '未スキャンです。「健全性チェックを開始」を押してください。'
        HealthRunBtn = '健全性チェックを開始'
        HealthRescanBtn = '再スキャンしてチェック'
        HealthCleanBtn = 'このステップを削除'
        HealthStepSummary = '{0} 件 · 約 {1} MB · {2}'
        HealthRiskLow = '低リスク'
        HealthRiskMedium = '中リスク'
        HealthRiskHigh = '高リスク'
        HealthCleanable = '削除可能 {0} 件'
        HealthAuditOnly = '監査のみ（自動削除なし）'
        HealthTitle = 'ワンクリック健全性チェック'
        HealthBasic = 'ステップ 1 · 基本クリーン'
        HealthDeep = 'ステップ 2 · 詳細クリーン'
        HealthAudit = 'ステップ 3 · セキュリティ監査'
        HealthBasicDesc = '低リスク: 空のフォルダ、無効なファイアウォール規則 / スタートアップ / ショートカット、App Paths の残留。'
        HealthDeepDesc = '中リスク: アンインストール残留、ベンダーのレジストリ、ブラウザ拡張の残留、不正な PATH / 環境変数、Docker / WSL の残留。'
        HealthAuditDesc = '高リスク: IFEO、Defender の除外項目、ネイティブメッセージ、URL プロトコル、タスクスケジューラ、サービス、ルート証明書。監査のみ（自動削除なし）。'
        HealthCleanSelected = '{0} 件を選択しました。実行前にダイアログで確認してください'
        HealthNothing = 'このステップに削除できる項目はありません。'
        NavSnapshots = 'スナップショット'
        G_Snapshots = '[C4]'
        SnapTitle = 'スナップショット比較とロールバック'
        SnapIntro = 'クリーン前後のシステム状態を比較、またはクリーン全体をロールバックします。'
        SnapEmpty = 'スナップショットはまだありません。クリーン時に自動生成されます。'
        SnapDiffTitle = '直近 2 件のスナップショット比較'
        SnapAdded = '{0} 件追加'
        SnapRemoved = '{0} 件消失'
        SnapKept = '{0} 件保持'
        SnapSysChanged = 'システム状態の変化 {0} 件'
        SnapListTitle = 'すべてのスナップショット'
        SnapBatchTitle = 'ロールバックできるクリーン履歴'
        SnapBatchEmpty = 'ロールバックできる履歴はありません。'
        SnapRollback = 'まとめてロールバック'
        SnapDelete = '削除'
        SnapRollbackAsk = '{0} をまとめてロールバックしますか？レジストリ / タスク / PATH を復元します。'
        SnapRollbackDone = 'ロールバック完了: 成功 {0}、失敗 {1}。'
    SettingsTitle = '設定'
    SettingsSub = 'WinTrash-CN v{0} · 上流 hasoftware/WinTrash (MIT)'
    LangLabel = '表示言語'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文（適用後にウィンドウが再起動します）'
    ApplyLang = '適用して開き直す'
    AboutLabel = 'バージョンと更新'
    AboutDesc = '現在のバージョン v{0} · 既定はオフライン。確認時のみ 1 回照会し即切断'
    Disabled = '無効'
    NavStar = '⭐ GitHub でスターを付ける'
    BtnOpenRepo = 'リポジトリを開く'
    BtnCheckUpdate = '更新を確認'
    UpdateChecking = '現在 v{0} · GitHub Releases を 1 回照会中（完了後すぐ切断）…'
    UpdateDownloading = '現在 v{0} · 更新パッケージをダウンロードして SHA256 を検証中…'
    UpdateCheckingToast = '最新版を 1 回照会中。完了後すぐネットワークを切断します…'
    UpdateDownloadingToast = 'ステージング先へダウンロード中。完了後すぐ切断します…'
    UpdCheckTitle = '更新を確認'
    UpdCheckBody = '同意いただいた場合のみ、api.github.com へ読み取り専用の HTTPS リクエストを 1 回だけ送信し最新バージョンを調べます（個人情報は送信しません）。完了後すぐ接続を切断してオフラインに戻ります。ネット照会せずブラウザで Releases ページを開くこともできます。'
    UpdBtnConsent = 'オンライン確認を許可'
    UpdBtnOpenRel = 'Releases ページを開く'
    UpdBtnCancel = 'キャンセル'
    UpdUpToDateTitle = '最新バージョンです'
    UpdUpToDateBody = '現在のバージョン v{0}、GitHub の最新正式版 v{1}。更新は不要です。接続はすでに切断されています。'
    UpdNoRelTitle = '比較可能な正式版が見つかりません'
    UpdNoRelBody = 'リポジトリのバージョン情報を認識できませんでした。接続は切断済みです。ブラウザで Releases をご確認ください。'
    UpdBtnOk = 'OK'
    UpdFoundTitle = '新しいバージョン v{0} があります'
    UpdFoundBody = '現在のバージョンは v{1} です。更新内容は以下の通りです。ダウンロードは SHA256 検証後に独立した一時フォルダへ展開するだけで、実行中のファイルを上書きしません。完了後すぐ接続を切断します。'
    UpdNoPkgHint = '注意：この Release に一致する整包 WinTrash-CN-<バージョン>.zip が見つかりません（旧形式の可能性）。「Releases ページを開く」から入手してください。'
    UpdBtnDownload = '更新パッケージをダウンロード'
    UpdBtnLater = '後で'
    UpdFailTitle = '更新確認を完了できませんでした'
    UpdFailBody = 'リクエストは終了し接続は切断されました。GitHub への接続不可、API 制限、正式版未公開などの可能性があります。詳細：{0}'
    UpdDlFailTitle = '更新パッケージを用意できませんでした'
    UpdDlFailBody = 'ローカルのプログラムファイルは変更されておらず、接続も切断されています。理由：{0}'
    UpdDlDoneTitle = '更新パッケージの準備完了（SHA256 検証済み）'
    UpdDlDoneBody = 'SHA256 検証に合格し、一時フォルダへ展開しました。既存ファイルは一切上書きしていません。本ソフトを閉じ、展開された 3 つのファイル（WinTrash.exe、WinTrash.Cli.exe、WinTrash.ps1）を現在のプログラムフォルダへコピーしてから再起動してください。展開先：'
    UpdBtnOpenStage = '展開フォルダを開く'
    UpdBtnOpenCurDir = '現在のプログラムフォルダを開く'
    UpdBtnClose = '閉じる'
    StarTitle = 'GitHub でスターを付けて応援'
    StarBody = '既定のブラウザで https://github.com/YukoZ1227/WinTrash-CN を開きます。この操作では PowerShell 自身はネット通信を行わず、通信はブラウザだけが行います。GitHub にログインし、ページ右上の Star をクリックすると作者を応援できます。'
    StarBtnOpen = 'ブラウザで開く'
    RepoOpenedToast = 'ブラウザで GitHub ページを開きました'
    UpdErrNoZip = '一致する整包 zip がありません'
    UpdErrNoSha = '利用可能な SHA256 値がありません'
    UpdErrHash = 'SHA256 が一致しないためダウンロードを破棄しました'
    AboutStatusFound = '現在 v{0} · 新バージョン v{1} を検出（「更新を確認」で再表示）'
    UpdCurDirMissing = '現在のプログラムフォルダが見つかりません'
    ScanBusyTitle = 'スキャン中…'
    ScanBusyPrep = 'スキャンモジュールを準備中…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = 'クリーン中…'
    CleanBusyPrep = 'クリーンを準備中…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = 'クリーン完了: 成功 {0} 件、失敗 {1} 件 · バックアップ: {2}'
    CleanDoneMsg = 'クリーン完了: 成功 {0} 件、失敗 {1} 件。バックアップフォルダー: {2}（cleanup.log 参照）'
    ErrorToast = '操作に失敗しました: {0}'
    ElevateAsk = '{0} 件は管理者権限が必要です。管理者として開き直して続行します。'
    ElevateFail = '管理者として起動できません: {0}'
    ScanDoneToast = 'スキャン完了: {0} 件 · {1:N1} 秒'
    NotRemovableTip = '報告のみ（クリーンできません）'
    IgnoredHiddenTip = '無視リストにより {0} 件を非表示'
    AllCats = 'すべて'
    RestoreProgress = 'バックアップから復元中…'
    NavRules = 'ルール エディター'
    VendorAll = 'すべてのベンダー'
    RulesTitle = 'ルール エディター'
    RulesSub = 'ここで「中国系ソフトの残留」クリーンアップ ルールを編集します：左でソフトを選び、右で判定条件とクリーンアップ パスを変更し、「ルールを保存」をクリックしてください。'
    RuleNotice = '変更後は「ルールを保存」をクリックすると反映されます。保存はルール ファイルのみに書き込み、ファイルは削除しません。「現在のベンダーをテスト」は確認のみで削除しません。'
    RuleSave = 'ルールを保存'
    RuleTest = 'テスト（確認のみ・削除なし）'
    RuleConvert = 'v2（統合）に変換'
    RuleReload = '再読み込み'
    RuleFieldId = 'ベンダー ID（英数字・一意）'
    RuleFieldDisplay = '表示名'
    RuleFieldPatterns = 'インストール済みかの判定（キーワード、セミコロン区切り）'
    RuleFieldFolders = 'インストール先フォルダー（セミコロン区切り）'
    RuleFieldRegKeys = 'レジストリの場所（セミコロン区切り）'
    RuleColType = '種類'
    RuleColHive = 'レジストリ ルート'
    RuleColPath = 'パス / タスク パス'
    RuleColName = '名前'
    RuleColSeverity = '重大度'
    RuleColNote = 'メモ'
    RuleNewVendor = 'ベンダーを新規作成'
    RuleCloneVendor = 'カスタムとしてコピー'
    RuleDeleteVendor = 'ベンダーを削除'
    RuleToggleVendor = '有効 / 無効'
    RuleAddRow = 'ルールを 1 件追加'
    RuleDelRow = '選択したルールを削除'
    RuleOriginBuiltin = '組み込み'
    RuleOriginOverride = '組み込みを上書き'
    RuleOriginCustom = 'カスタム'
    RuleOriginLegacy = '旧版読み取り専用'
    RuleStateDisabled = '無効'
    RuleSaved = 'ルールを保存しました：{0}（{1} バイト）'
    RuleSaveFail = '保存に失敗しました：{0}'
    RuleConverted = 'v2 統合モードに変換しました（未保存。保存をクリックしてください）'
    RuleLegacyReadonly = '旧形式のルール ファイル（読み取り専用）です。先に「v2（統合）に変換」をクリックすると編集できます。'
    RuleVendorNeedId = '先にベンダー ID を入力してください'
    RuleDeleteAsk = 'ベンダー「{0}」を削除しますか？保存後に反映されます。'
    RuleDeleteBuiltinAsk = '「{0}」は組み込みベンダーのため削除できず、無効化のみ可能です。無効として保存しますか？'
    RuleCopySuffix = 'コピー'
    RuleTestPresent = 'テスト：{0} は存在判定に一致（インストール済み扱い。通常スキャンではスキップされます。以下は各ルールの現在の結果）'
    RuleTestAbsent = 'テスト：{0} は不在、{1} / {2} 件のルールがヒット（読み取り専用、何も削除しません）：'
    RuleTestNoHit = 'テスト：{0} は不在、ヒットなし'
    RuleTestNoVendor = '先に左側でベンダーを選択してください'
    RuleTestHint = '「テスト（確認のみ・削除なし）」をクリックすると、このベンダーでヒットする残留項目を確認できます（何も削除しません）。'
    RuleTestHitMark = 'ヒット'
    RuleTestMissMark = '未ヒット'
    RuleTestNoRules = 'このベンダーにはまだルールがありません。「ルールを 1 件追加」で追加してからテストしてください。'
    RuleRestoreVendor = 'このベンダーを元に戻す'
    RuleRestored = '「{0}」を元のルールに戻しました（未保存。「ルールを保存」をクリックしてください）'
    RuleRestoreRemoveAsk = '「{0}」は新規作成したベンダーで、戻せる元のルールがありません。このベンダーを削除しますか？'
    RuleRestoreRemoved = '新規ベンダー「{0}」を削除しました'
    RuleReloadAsk = '未保存の変更があります。再読み込みするとすべて破棄されます（新規ベンダーも含む）。再読み込みしますか？'
    RuleRowNeedSelect = '先に下の表でルール行をクリックして選択してから削除してください'
    RuleCloned = '編集可能なカスタム ルールとしてコピーしました（未保存。編集後に「ルールを保存」をクリック）'
    RuleBuiltinLocked = 'これは組み込みルールで閲覧のみです。編集するには「カスタムとしてコピー」をクリック。崩れたら「このベンダーを元に戻す」で戻せます。'
    HealthAuditBtn = 'セキュリティ監査を実行'
    AuditIdle = '「セキュリティ監査を実行」をクリックすると自起動項目（Run/RunOnce、スタートアップ フォルダー、サービス、タスク）を検査します。読み取り専用・オフラインで、スキャン結果には書き込みません。'
    AuditRunning = 'セキュリティ監査を実行中（読み取り専用、署名予算は最大約 4 秒）...'
    BackupGovSummary = 'バックアップ {0} 件 + アーカイブ {1} 件 · 合計 {2} MB（うちアーカイブ {3} MB）'
    BackupPolicy = '保持ポリシー：最新 {0} 件かつ {1} 日以内（いずれかを満たせば保持。wintrash.gui.json の BackupKeep / BackupDays で調整）'
    BackupSuggested = '削除を推奨'
    BackupRetained = '保持'
    BackupBtnArchiveOld = '古いバックアップを圧縮'
    BackupBtnDeleteOld = '古いバックアップを削除'
    BackupBtnMigrate = '移行パッケージを書き出す'
    BackupBtnArchiveOne = 'zip にアーカイブ'
    BackupBtnDeleteOne = '削除'
    BackupIncludeBackups = 'バックアップも含める'
    BackupNoSuggested = '削除を推奨するバックアップはありません'
    BackupArchiveOldAsk = '推奨 {0} 件を zip にアーカイブします：{1}。エントリー数一致後に元フォルダーを削除します。続行しますか？'
    BackupDeleteOldAsk = '推奨 {0} 件（{1} MB）をごみ箱へ削除します。続行しますか？'
    BackupArchiveAsk = 'バッチ {0} を {1} にアーカイブしますか？エントリー数一致後に元フォルダーを削除します。'
    BackupArchiveBigAsk = 'このバッチは {0} ファイル / {1} MB（2GB または 5000 ファイル超）です。アーカイブに時間がかかる場合があります。続行しますか？'
    BackupArchiveDone = 'アーカイブ完了：{0}（{1} ファイル、zip エントリー {2}）'
    BackupArchiveFail = 'アーカイブ失敗（元バッチは保持）：{0}'
    BackupDeleteAsk = 'バックアップ バッチ {0}（{1} MB）を削除しますか？ごみ箱へ移動します。'
    BackupDeleteZipAsk = 'アーカイブ zip {0}（{1} MB）を削除しますか？ごみ箱へ移動します。'
    BackupDeleteDone = '削除しました：{0}'
    BackupDeleteFail = '削除失敗：{0}'
    BackupMigrateAsk = '移行パッケージを {0} に書き出しますか？（書き出しのみ、インポートなし）'
    BackupMigrateDone = '移行パッケージを書き出しました：{0}（{1} ファイル）'
    BackupMigrateFail = '書き出し失敗：{0}'
    BackupBusyTitle = 'バックアップを処理中...'
    BackupCleanTitle = 'バックアップ管理'
    BackupZipSection = 'アーカイブ zip（ロールバック前に手動で展開してください）'
    NavSpace = '領域分析'
    SpaceTitle = 'C ドライブの領域分析'
    SpaceIntro = 'C ドライブでどこが容量を使っているかを確認します。「分析を開始」を押した時だけ調べ、自動では削除しません。'
    SpaceRunBtn = '↻ 分析を開始'
    SpaceRunBtnAgain = '↻ 再分析'
    SpaceCleanBtn = '選んだ古いファイルを削除'
    SpaceChkHint = '上のカードをクリックして削除する場所を選べます。24 時間以上触られていない古いファイルだけが対象です。'
    SpaceIdle = 'まだ調べていません。「分析を開始」を押すと容量の内訳を表示します。この操作中に削除はしません。'
    SpaceBusy = 'C ドライブの容量を使用している場所を確認中…'
    SpaceSummary = '{0} か所を確認しました（合計約 {1:N1} MB）。このうち {2:N1} MB（{4} 時間以上触られていない {3} 個のファイル）を選んで削除できます。所要 {5:N1} 秒。'
    SpaceCatTitle = '容量を使っている場所'
    SpaceTopTitle = 'いちばん大きい 20 個のファイル'
    SpaceTopEmpty = '大きなファイルは見つかりませんでした。'
    SpaceTruncated = '待たせないよう途中で終了したため、ここまでの結果を表示しています。'
    SpaceCleanableTag = '選んで削除可'
    SpaceReadOnlyTag = 'サイズのみ'
    SpaceHintTag = 'お知らせのみ'
    SpaceCleanAsk = '24 時間以上前の古いファイルを削除しますか？削除前に再度確認し、ファイルはごみ箱へ入るので復元できます。'
    SpaceCleanSelectOne = '削除する場所を 1 つ以上クリックしてください。'
    SpaceSelectAllBtn = '削除可能をすべて選択'
    SpaceSelectNoneBtn = '選択をクリア'
    SpaceNoOldFiles = '削除できる古いファイルはありません'
    SpaceImpactEmpty = '上の「分析を開始」を押し、カードをクリックして削除する場所を選んでください。ここに削除前の影響が表示されます。'
    SpaceImpactNone = 'まだ何も選ばれていません。上のカードをクリックして削除する場所を選ぶと、削除する古いファイルの数がここに表示されます。'
    SpaceImpactRecycle = 'ごみ箱へ移動'
    SpaceImpactHint = '24 時間を超えた古いファイルだけを削除します。使用中のファイルはスキップし、削除前にもう一度確認します。'
    SpaceCleanNothing = '選んだ項目に 24 時間超の古いファイルはありません。'
    SpaceCleanToast = '{0} 個のファイル（約 {1:N1} MB）を見つけました。次の画面で確認してください。'
    SpaceDisclaimer = '「自分のアプリの一時ファイル」「Windows の一時ファイル」「アプリのクラッシュ記録」の 24 時間超ファイルだけを選べます。一括全削除はなく、削除前に確認し、ごみ箱へ入ります。'
    AppxBtn = 'Appx 孤児監査'
    AppxTitle = 'UWP / Appx 孤児ディレクトリ（読み取り専用）'
    AppxRunning = 'Appx パッケージと孤児ディレクトリを列挙中…'
    AppxOpenDir = 'フォルダーを開く'
    AppxNone = 'サードパーティや孤児ディレクトリはありません。'
    AppxOrphanTitle = '孤児パッケージ ディレクトリ（確認のみ・削除なし）'
    AppxDisclaimer = '完全読み取り専用：削除しません。.vhdx は案内のみ（WSL データの可能性）。'
    HealthAssocBtn = 'フォントとファイル関連付け'
    AssocTitle = 'フォントとファイル関連付け（読み取り専用）'
    AssocSummary = '{0} 件のヒント、所要 {1:N1} 秒。手動確認用です。'
    AssocDisclaimer = '完全読み取り専用：UserChoice は書き換えず、削除もしません。'
    AssocRunning = 'フォントと関連付けを確認中…'
    AssocNone = '失効したフォント登録や関連付けは見つかりませんでした。'
    AssocTruncated = '上限または時間制限に達したため、一部の結果のみ表示しています。'
}

$script:GuiText['ko'] = @{
    Title = 'WinTrash-CN — Windows 잔여물 정리 도구 상자'
    Subtitle = 'Windows 잔여물 정리 도구 상자'
    NavScan = '검사 결과'
    NavBackup = '백업 및 복원'
    NavIgnore = '무시 목록'
    NavExport = '보고서 및 내보내기'
    NavSettings = '설정'
    SideFoot = "검사 단계는 읽기 전용
삭제 전에 강제 백업
단일 파일 · 설치 불필요 · 기본 오프라인"
    ElevateBtn = '관리자로 다시 시작 →'
    ScanTitle = '검사 결과'
    ScanStats = '{0} 개 항목 · 약 {1} MB · 검사 {2:N1} 초'
    ScanStatsNone = '아직 검사하지 않음'
    Rescan = '↻ 다시 검사'
    ExportHtml = 'HTML 보고서 내보내기'
    SearchHint = '이름, 경로 또는 추적 근거 검색…'
    SevAll = '모든 수준'
    SevHigh = '심각'
    SevMed = '보통'
    SevInfo = '정보'
    SelectAll = '모두 선택'
    SelectNone = '선택 해제'
    ColSev = '심각도'
    ColName = '이름'
    ColCat = '분류'
    ColTarget = '대상'
    ColSource = '출처'
    ColSize = '크기 MB'
    ColKind = '삭제 방식'
    SelStatus = '{0} 개 선택 · 약 {1} MB'
    ReadOnlyHint = '검사는 읽기 전용이며 아무것도 변경되지 않습니다'
    CleanBtn = '선택 항목 정리…'
    ImpactTitle = '정리 전 영향 미리보기'
    ImpactEmpty = "아직 아무 항목도 선택하지 않았습니다.
목록에서 체크박스를 켜면
여기에 정리 영향이 요약되어 표시됩니다."
    ImpactSummary = '{0} 개 항목 정리 | 약 {1} MB'
    ImpactCats = '분류'
    ImpactKinds = '삭제 방식'
    ImpactAdminWarn = '⚠ {0} 개 항목에 관리자 권한이 필요합니다 (서비스 / 작업 스케줄러 / 방화벽 등)'
    ImpactNoAdmin = '관리자 권한이 필요하지 않음'
    ImpactBig = '큰 항목'
    ImpactBigWarn = '⚠ 큰 항목 (1 GB 초과, 정리에 시간이 걸림): {0}'
    ImpactTrace = '추적 근거 (삭제 여부를 판단하는 데 도움이 됩니다)'
    ImpactTraceMore = '… 나머지 {0} 개는 "출처" 열 참조'
    ImpactBackup = '삭제 전 모두 백업합니다: 레지스트리는 .reg 로 내보내고, 폴더/파일은 휴지통 또는 백업 폴더로, 예약 작업은 XML 로 내보냅니다.'
    ClearSel = '선택 해제'
    BackupClean = '백업 후 정리…'
    ConfirmTitle = '이 {0} 개 항목을 정리할까요?'
    ConfirmSummary = '{0} 개 항목 정리 | 약 {1} MB. 계속하기 전에 목록을 확인하세요.'
    ConfirmMore = '… 나머지 {0} 개'
    ConfirmBackup = '백업 위치:'
    ConfirmNote = '정리 전에 자동으로 백업합니다. 폴더/파일은 휴지통으로, 4 GB 를 넘는 폴더는 대신 백업 폴더로 이동합니다. "백업 및 복원"에서 언제든지 되돌릴 수 있습니다.'
    ScanBusyModuleElapsed = '[{0}/{1}] {2} · 경과 {3:N0}초'
    ScanAdminSupplement = '관리자 권한 항목 추가 스캔 중 (Defender / IFEO)…'
    ConfirmRestorePoint = '정리 전에 시스템 복원 지점 만들기 (관리자 권한, 약 10–30초)'
    RpFailToast = '복원 지점을 만들지 못했습니다: {0} (정리는 계속되며 백업으로 복구할 수 있습니다)'
    RpCreatedToast = '시스템 복원 지점을 만들었습니다'
    CtxIgnore = '이 항목 무시'
    CtxOpenFolder = '포함된 폴더 열기'
    CtxCopySource = '추적 정보 복사'
    Cancel = '취소'
    ConfirmClean = '정리 실행'
    BackupTitle = '백업 및 복원'
    BackupSub = '정리할 때마다 백업 폴더가 만들어집니다. 여기서 .reg / 예약 작업 / PATH 를 복원할 수 있습니다'
    BackupEmpty = '아직 백업 폴더가 없습니다 (WinTrashBackups 가 비어 있습니다).'
    Restore = '복원'
    OpenDir = '폴더 열기'
    BackupSubRow = '{0} 개 파일 · {1} MB'
    RestoreAsk = "이 백업에서 복원할까요? (.reg / 예약 작업 / PATH)?
{0}"
    RestoreTitle = '백업 복원'
    RestoreDoneMsg = '복원 완료: 성공 {0} 개, 실패 {1} 개. 휴지통으로 옮긴 항목은 Windows 휴지통에서 복원해야 합니다.'
    IgnoreTitle = '무시 목록'
    IgnoreSub = '무시한 항목은 검사 결과에 표시되지 않습니다'
    IgnoreEmpty = '무시 목록이 비어 있습니다.'
    IgnoreClear = '무시 목록 지우기'
    IgnoreRemove = '제거'
    IgnoreCleared = '무시 목록을 지웠습니다'
    IgnoreRemoved = '무시 항목을 제거했습니다'
    ExportTitle = '보고서 및 내보내기'
    ExportSub = '현재 검사 결과를 내보내어 검토, 보관, 보고에 사용합니다'
    ExportHtmlCard = 'HTML 검사 보고서'
    ExportHtmlDesc = '분류 통계 + 접이식 상세 + 추적 열 [B2] + 다크 모드, 오프라인에서 동작합니다.'
    ExportCsvCard = 'CSV 표'
    ExportCsvDesc = '9 개 열 (추적 열 포함), Excel 로 바로 열 수 있음, UTF-8 BOM.'
    ExportJsonCard = 'JSON 데이터'
    ExportJsonDesc = 'tool / version / host / isAdmin / 분류 요약과 발견 항목 (source 필드 포함).'
    ExportHtmlBtn = 'HTML 내보내기'
    ExportCsvBtn = 'CSV 내보내기'
    ExportJsonBtn = 'JSON 내보내기'
    ExportDiagCard = '진단 패키지(문제 신고용)'
    ExportDiagDesc = '버전, 시스템 정보, 최근 로그를 사용자 이름을 숨겨 묶습니다. 업로드되지 않습니다.'
    ExportDiagBtn = '진단 패키지 생성'
    ExportDone = '내보냈습니다: {0}'
    ExportNoData = '아직 검사 결과가 없습니다. 먼저 검사하세요.'
        NavSchedule = '자동 검사'
        NavTasks = '작업'
        SideFoot2 = "자동 검사는 읽기 전용만
삭제 전 강제 백업"
        G_Schedule = '[B3]'
        SchedTitle = '자동 검사 일정'
        SchedIntro = '읽기 전용 검사를 정기적으로 실행하고 스크립트 폴더에 HTML 보고서를 만듭니다. 작업 동작은 항상 -Action scan 이며 아무것도 삭제하지 않습니다.'
        TaskState = '작업 상태'
        TaskKind = '동작'
        TaskReadOnly = '검사만'
        SchedFreq = '주기'
        SchedDay = '매월 일자'
        SchedWeek = '요일'
        SchedTime = '시간 (HH:MM)'
        SchedTaskName = '작업 이름'
        SchedOtherUsers = '다른 사용자도 검사'
        SaveCfg = '설정 저장'
        ApplyTask = '작업 만들기 / 갱신'
        DeleteTask = '작업 삭제'
        SchedSaved = '설정을 저장했습니다: {0}'
        SchedDeleted = '작업을 삭제했습니다'
        SchedFail = '작업 실패: {0}'
        SchedFolder = '설정 폴더 열기'
        G_Tasks = '[C4]'
        TaskSub = '정리와 복원은 백그라운드에서 실행되며 완료되면 검사 결과로 돌아옵니다'
        TaskEmpty = '실행 중인 작업이 없습니다.'
        Snapshots = '백업 스냅샷'
        TaskDoneToast = '작업 완료: {0}'
        QuietOnlyScan = '-Quiet 출력은 검사에만 적용됩니다. 이 창의 검사도 읽기 전용입니다'
        TasksTitle = '작업'
        SchedCfgTitle = '예약 설정'
        SettingsSchedLabel = '자동 검사 일정'
        SettingsSchedDesc = '월 / 주 / 일 단위로 읽기 전용 검사를 예약합니다. 보고서는 스크립트 옆에 생성됩니다. 작업 동작은 항상 -Action scan 입니다.'
        SettingsSchedBtn = '일정 설정 열기'
        NavHealth = '상태 점검'
        HealthIntro = '3단계: 기본 정리 → 심화 정리 → 보안 감사. 먼저 스캔한 뒤 단계별로 처리합니다.'
        HealthEmpty = '아직 스캔하지 않았습니다 — “상태 점검 시작”을 누르세요.'
        HealthRunBtn = '상태 점검 시작'
        HealthRescanBtn = '다시 스캔하고 점검'
        HealthCleanBtn = '이 단계 정리'
        HealthStepSummary = '{0}개 · 약 {1} MB · {2}'
        HealthRiskLow = '낮은 위험'
        HealthRiskMedium = '중간 위험'
        HealthRiskHigh = '높은 위험'
        HealthCleanable = '정리 가능 {0}개'
        HealthAuditOnly = '감사만 수행(자동 정리 안 함)'
        HealthTitle = '원클릭 상태 점검'
        HealthBasic = '1단계 · 기본 정리'
        HealthDeep = '2단계 · 심화 정리'
        HealthAudit = '3단계 · 보안 감사'
        HealthBasicDesc = '낮은 위험: 빈 폴더, 끊어진 방화벽 규칙 / 시작 항목 / 바로 가기, App Paths 잔여물.'
        HealthDeepDesc = '중간 위험: 삭제 후 잔여물, 벤더 레지스트리, 브라우저 확장 잔여물, 잘못된 PATH / 환경 변수, Docker / WSL 잔여물.'
        HealthAuditDesc = '높은 위험: IFEO, Defender 제외 항목, 네이티브 메시지, URL 프로토콜, 예약 작업, 서비스, 루트 인증서. 감사만 수행(자동 정리 안 함).'
        HealthCleanSelected = '{0}개를 선택했습니다. 실행 전에 대화상자에서 확인하세요'
        HealthNothing = '이 단계에 정리할 항목이 없습니다.'
        NavSnapshots = '스냅샷'
        G_Snapshots = '[C4]'
        SnapTitle = '스냅샷 비교 및 롤백'
        SnapIntro = '정리 전후의 시스템 상태를 비교하거나 정리 전체를 롤백합니다.'
        SnapEmpty = '아직 스냅샷이 없습니다. 정리를 하면 자동 생성됩니다.'
        SnapDiffTitle = '최근 스냅샷 2개 비교'
        SnapAdded = '{0}개 추가'
        SnapRemoved = '{0}개 사라짐'
        SnapKept = '{0}개 유지'
        SnapSysChanged = '시스템 상태 변경 {0}건'
        SnapListTitle = '전체 스냅샷'
        SnapBatchTitle = '롤백 가능한 정리 기록'
        SnapBatchEmpty = '롤백할 정리 기록이 없습니다.'
        SnapRollback = '전체 롤백'
        SnapDelete = '삭제'
        SnapRollbackAsk = '{0} 기록을 전체 롤백할까요? 레지스트리 / 작업 / PATH가 복원됩니다.'
        SnapRollbackDone = '롤백 완료: 성공 {0}, 실패 {1}.'
    SettingsTitle = '설정'
    SettingsSub = 'WinTrash-CN v{0} · 상류 hasoftware/WinTrash (MIT)'
    LangLabel = '인터페이스 언어'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (적용 후 창이 다시 열립니다)'
    ApplyLang = '적용 후 다시 열기'
    AboutLabel = '버전 및 업데이트'
    AboutDesc = '현재 버전 v{0} · 기본 오프라인, 확인 시에만 1회 조회 후 즉시 연결 해제'
    Disabled = '비활성화'
    NavStar = '⭐ GitHub에 스타 남기기'
    BtnOpenRepo = '저장소 열기'
    BtnCheckUpdate = '업데이트 확인'
    UpdateChecking = '현재 v{0} · GitHub Releases 1회 조회 중(완료 즉시 연결 해제)…'
    UpdateDownloading = '현재 v{0} · 업데이트 패키지 다운로드 및 SHA256 검증 중…'
    UpdateCheckingToast = '최신 버전을 1회 조회 중입니다. 끝나면 즉시 연결을 끊습니다…'
    UpdateDownloadingToast = '임시 폴더로 다운로드 중입니다. 끝나면 즉시 연결을 끊습니다…'
    UpdCheckTitle = '업데이트 확인'
    UpdCheckBody = '동의하신 경우에만 api.github.com으로 읽기 전용 HTTPS 요청을 정확히 1회 HTTPS 요청으로 최신 버전을 조회합니다(개인정보 전송 없음). 조회가 끝나면 즉시 연결을 끊고 오프라인 상태로 돌아갑니다. 네트워크 조회 없이 브라우저에서 Releases 페이지를 열 수도 있습니다.'
    UpdBtnConsent = '온라인 확인 허용'
    UpdBtnOpenRel = 'Releases 페이지 열기'
    UpdBtnCancel = '취소'
    UpdUpToDateTitle = '최신 버전입니다'
    UpdUpToDateBody = '현재 버전 v{0}, GitHub 최신 정식 버전 v{1}. 업데이트가 필요하지 않습니다. 연결은 이미 해제되었습니다.'
    UpdNoRelTitle = '비교할 정식 버전을 찾지 못했습니다'
    UpdNoRelBody = '저장소의 버전 정보를 인식할 수 없습니다. 연결은 해제되었으며 브라우저에서 Releases를 확인할 수 있습니다.'
    UpdBtnOk = '확인'
    UpdFoundTitle = '새 버전 v{0} 사용 가능'
    UpdFoundBody = '현재 버전은 v{1}입니다. 업데이트 내용은 아래와 같습니다. 다운로드는 SHA256 검증 후 별도 임시 폴더에만 풀리며 실행 중인 파일을 덮어쓰지 않습니다. 완료 즉시 연결을 끊습니다.'
    UpdNoPkgHint = '참고: 이 Release에서 일치하는 통합 패키지 WinTrash-CN-<버전>.zip을 찾지 못했습니다(이전 개별 파일 형식일 수 있음). 아래 Releases 페이지 열기를 이용하세요.'
    UpdBtnDownload = '업데이트 패키지 다운로드'
    UpdBtnLater = '나중에'
    UpdFailTitle = '업데이트 확인을 완료하지 못했습니다'
    UpdFailBody = '요청이 종료되고 연결이 해제되었습니다. 네트워크에서 GitHub 접속 불가, API 제한 또는 정식 릴리스 미존재일 수 있습니다. 상세: {0}'
    UpdDlFailTitle = '업데이트 패키지를 준비하지 못했습니다'
    UpdDlFailBody = '로컬 프로그램 파일은 변경되지 않았고 연결도 해제되었습니다. 원인: {0}'
    UpdDlDoneTitle = '업데이트 패키지 준비 완료(SHA256 통과)'
    UpdDlDoneBody = 'SHA256 검증을 통과해 임시 폴더에 풀었습니다. 기존 파일을 덮어쓰지 않았습니다. 프로그램을 종료한 후 압축 해제된 3개 파일(WinTrash.exe, WinTrash.Cli.exe, WinTrash.ps1)을 현재 프로그램 폴더에 복사해 바꾼 뒤 다시 실행하세요. 위치:'
    UpdBtnOpenStage = '임시 폴더 열기'
    UpdBtnOpenCurDir = '현재 프로그램 폴더 열기'
    UpdBtnClose = '닫기'
    StarTitle = 'GitHub에 스타 남기기'
    StarBody = '기본 브라우저에서 https://github.com/YukoZ1227/WinTrash-CN 을 엽니다. 이 단계에서 PowerShell은 네트워크 요청을 보내지 않으며 브라우저만 연결합니다. GitHub에 로그인한 후 페이지 오른쪽 위의 Star를 눌러 주시면 큰 힘이 됩니다.'
    StarBtnOpen = '브라우저로 열기'
    RepoOpenedToast = '기본 브라우저에서 GitHub 페이지를 열었습니다'
    UpdErrNoZip = '일치하는 통합 zip 패키지가 없습니다'
    UpdErrNoSha = '사용 가능한 SHA256 값이 없습니다'
    UpdErrHash = 'SHA256 불일치로 다운로드한 파일을 삭제했습니다'
    AboutStatusFound = '현재 v{0} · 새 버전 v{1} 발견(업데이트 확인 클릭 시 다시 표시)'
    UpdCurDirMissing = '현재 프로그램 폴더를 찾을 수 없습니다'
    ScanBusyTitle = '검사 중…'
    ScanBusyPrep = '검사 모듈 준비 중…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = '정리 중…'
    CleanBusyPrep = '정리 준비 중…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = '정리 완료: 성공 {0} 개, 실패 {1} 개 · 백업: {2}'
    CleanDoneMsg = '정리 완료: 성공 {0} 개, 실패 {1} 개. 백업 폴더: {2} (cleanup.log 참고)'
    ErrorToast = '작업 실패: {0}'
    ElevateAsk = '{0} 개 항목에 관리자 권한이 필요합니다. 관리자로 다시 열어 계속합니다.'
    ElevateFail = '관리자로 시작할 수 없습니다: {0}'
    ScanDoneToast = '검사 완료: {0} 개 항목 · {1:N1} 초'
    NotRemovableTip = '보고만 가능 (정리할 수 없음)'
    IgnoredHiddenTip = '무시 목록으로 {0} 개 항목 숨김'
    AllCats = '전체'
    RestoreProgress = '백업에서 복원 중…'
    NavRules = '규칙 편집기'
    VendorAll = '모든 공급업체'
    RulesTitle = '규칙 편집기'
    RulesSub = '여기서 "중국 소프트웨어 잔재" 정리 규칙을 편집합니다: 왼쪽에서 소프트웨어를 고르고, 오른쪽에서 판정 조건과 정리 경로를 고친 뒤 "규칙 저장"을 클릭하세요.'
    RuleNotice = '수정 후 "규칙 저장"을 눌러야 적용됩니다. 저장은 규칙 파일만 기록하며 파일을 삭제하지 않습니다. "현재 공급업체 테스트"는 확인만 하고 삭제하지 않습니다.'
    RuleSave = '규칙 저장'
    RuleTest = '테스트(확인만, 삭제 없음)'
    RuleConvert = 'v2(병합)로 변환'
    RuleReload = '다시 불러오기'
    RuleFieldId = '공급업체 ID(영문/숫자, 고유)'
    RuleFieldDisplay = '표시 이름'
    RuleFieldPatterns = '설치 여부 판정(키워드, 세미콜론 구분)'
    RuleFieldFolders = '설치된 폴더(세미콜론 구분)'
    RuleFieldRegKeys = '레지스트리 위치(세미콜론 구분)'
    RuleColType = '유형'
    RuleColHive = '레지스트리 루트'
    RuleColPath = '경로 / 작업 경로'
    RuleColName = '이름'
    RuleColSeverity = '심각도'
    RuleColNote = '메모'
    RuleNewVendor = '공급업체 새로 만들기'
    RuleCloneVendor = '사용자 지정으로 복사'
    RuleDeleteVendor = '공급업체 삭제'
    RuleToggleVendor = '사용 / 사용 안 함'
    RuleAddRow = '규칙 한 줄 추가'
    RuleDelRow = '선택한 규칙 삭제'
    RuleOriginBuiltin = '내장'
    RuleOriginOverride = '내장 덮어쓰기'
    RuleOriginCustom = '사용자 지정'
    RuleOriginLegacy = '구버전 읽기 전용'
    RuleStateDisabled = '사용 안 함'
    RuleSaved = '규칙을 저장했습니다: {0} ({1} 바이트)'
    RuleSaveFail = '저장 실패: {0}'
    RuleConverted = 'v2 병합 모드로 변환했습니다(아직 저장 안 됨, 저장을 클릭하세요)'
    RuleLegacyReadonly = '구버전 규칙 파일(읽기 전용)입니다. 먼저 "v2(병합)로 변환"을 클릭하면 정상적으로 편집할 수 있습니다.'
    RuleVendorNeedId = '먼저 공급업체 ID 를 입력하세요'
    RuleDeleteAsk = '공급업체 "{0}" 을(를) 삭제할까요? 저장 후 적용됩니다.'
    RuleDeleteBuiltinAsk = '"{0}"은(는) 내장 공급업체라 삭제할 수 없고 비활성화만 가능합니다. 비활성으로 저장할까요?'
    RuleCopySuffix = '복사본'
    RuleTestPresent = '테스트: {0} 존재 판정 적중(설치된 것으로 간주, 일반 검사에서는 건너뜀. 아래는 각 규칙의 현재 결과)'
    RuleTestAbsent = '테스트: {0} 부재, 규칙 {2}개 중 {1}개 적중(읽기 전용, 아무것도 삭제하지 않음):'
    RuleTestNoHit = '테스트: {0} 부재, 적중 없음'
    RuleTestNoVendor = '먼저 왼쪽에서 공급업체를 선택하세요'
    RuleTestHint = '"테스트(확인만, 삭제 없음)"를 클릭하면 이 공급업체에서 걸리는 잔재 항목을 미리 볼 수 있습니다(아무것도 삭제하지 않음).'
    RuleTestHitMark = '적중'
    RuleTestMissMark = '미적중'
    RuleTestNoRules = '이 공급업체에는 아직 규칙이 없습니다. "규칙 한 줄 추가"로 추가한 뒤 테스트하세요.'
    RuleRestoreVendor = '이 공급업체 복원'
    RuleRestored = '"{0}"을(를) 원래 규칙으로 되돌렸습니다(아직 저장 안 됨, "규칙 저장"을 클릭하세요)'
    RuleRestoreRemoveAsk = '"{0}"은(는) 새로 만든 공급업체라 되돌릴 원래 규칙이 없습니다. 이 공급업체를 삭제할까요?'
    RuleRestoreRemoved = '새 공급업체 "{0}"을(를) 삭제했습니다'
    RuleReloadAsk = '저장하지 않은 변경 사항이 있습니다. 다시 불러오면 모두 사라집니다(새 공급업체 포함). 다시 불러올까요?'
    RuleRowNeedSelect = '먼저 아래 표에서 규칙 행을 클릭해 선택한 뒤 삭제하세요'
    RuleCloned = '편집 가능한 사용자 지정 규칙으로 복사했습니다(아직 저장 안 됨, 편집 후 "규칙 저장"을 클릭)'
    RuleBuiltinLocked = '내장 규칙이라 보기만 가능합니다. 수정하려면 "사용자 지정으로 복사"를 클릭하세요. 잘못 고쳤다면 "이 공급업체 복원"을 누르세요.'
    HealthAuditBtn = '보안 감사 실행'
    AuditIdle = '"보안 감사 실행"을 클릭하면 시작 항목(Run/RunOnce, 시작 폴더, 서비스, 예약 작업)을 검사합니다. 읽기 전용·오프라인이며 스캔 결과에 쓰지 않습니다.'
    AuditRunning = '보안 감사 실행 중(읽기 전용, 서명 예산 최대 약 4초)...'
    BackupGovSummary = '백업 {0} 건 + 보관 zip {1} 개 · 합계 {2} MB(보관 {3} MB)'
    BackupPolicy = '보존 정책: 최근 {0} 건 및 {1} 일 이내(하나라도 충족하면 보존; wintrash.gui.json 의 BackupKeep / BackupDays 로 조정)'
    BackupSuggested = '정리 권장'
    BackupRetained = '보존'
    BackupBtnArchiveOld = '오래된 백업 압축'
    BackupBtnDeleteOld = '오래된 백업 삭제'
    BackupBtnMigrate = '마이그레이션 패키지 내보내기'
    BackupBtnArchiveOne = 'zip 으로 보관'
    BackupBtnDeleteOne = '삭제'
    BackupIncludeBackups = '백업도 포함'
    BackupNoSuggested = '정리 권장 백업이 없습니다'
    BackupArchiveOldAsk = '권장 {0} 건을 zip 으로 보관합니다: {1}. 항목 수 일치 후 원본 폴더를 삭제합니다. 계속할까요?'
    BackupDeleteOldAsk = '권장 {0} 건({1} MB)을 휴지통으로 삭제합니다. 계속할까요?'
    BackupArchiveAsk = '배치 {0} 을(를) {1} 로 보관할까요? 항목 수 일치 후 원본 폴더를 삭제합니다.'
    BackupArchiveBigAsk = '이 배치는 {0} 파일 / {1} MB(2GB 또는 5000 파일 초과)입니다. 보관에 시간이 걸릴 수 있습니다. 계속할까요?'
    BackupArchiveDone = '보관 완료: {0} ({1} 파일, zip 항목 {2})'
    BackupArchiveFail = '보관 실패(원본 배치 보존): {0}'
    BackupDeleteAsk = '백업 배치 {0}({1} MB)을(를) 삭제할까요? 휴지통으로 이동합니다.'
    BackupDeleteZipAsk = '보관 zip {0}({1} MB)을(를) 삭제할까요? 휴지통으로 이동합니다.'
    BackupDeleteDone = '삭제됨: {0}'
    BackupDeleteFail = '삭제 실패: {0}'
    BackupMigrateAsk = '마이그레이션 패키지를 {0} 에 내보낼까요?(내보내기만, 가져오기 없음)'
    BackupMigrateDone = '마이그레이션 패키지 내보냄: {0} ({1} 파일)'
    BackupMigrateFail = '내보내기 실패: {0}'
    BackupBusyTitle = '백업 처리 중...'
    BackupCleanTitle = '백업 관리'
    BackupZipSection = '보관 zip(롤백 전에 수동으로 압축을 풀어야 합니다)'
    NavSpace = '공간 분석'
    SpaceTitle = 'C 드라이브 공간 분석'
    SpaceIntro = 'C 드라이브에서 공간을 많이 차지하는 곳을 확인합니다. 「분석 시작」을 누를 때만 확인하며 자동으로 삭제하지 않습니다.'
    SpaceRunBtn = '↻ 분석 시작'
    SpaceRunBtnAgain = '↻ 다시 분석'
    SpaceCleanBtn = '선택한 오래된 파일 정리'
    SpaceChkHint = '위의 카드를 클릭해 정리할 위치를 고르세요. 24시간 이상 건드리지 않은 오래된 파일만 정리합니다.'
    SpaceIdle = '아직 분석하지 않았습니다. 「분석 시작」을 누르면 공간을 차지하는 항목을 보여줍니다. 이 단계에서는 아무것도 삭제하지 않습니다.'
    SpaceBusy = 'C 드라이브에서 공간을 차지하는 곳을 확인 중…'
    SpaceSummary = '{0}곳을 확인했습니다(합계 약 {1:N1} MB). 그중 {2:N1} MB({4}시간 이상 변경되지 않은 {3}개 파일)를 선택해 정리할 수 있습니다. {5:N1}초 소요.'
    SpaceCatTitle = '공간을 차지하는 곳'
    SpaceTopTitle = '가장 큰 파일 20개'
    SpaceTopEmpty = '큰 파일을 찾지 못했습니다.'
    SpaceTruncated = '오래 기다리지 않도록 중간에 멈췄습니다. 지금까지 찾은 결과입니다.'
    SpaceCleanableTag = '선택해 정리 가능'
    SpaceReadOnlyTag = '크기만 확인'
    SpaceHintTag = '안내만'
    SpaceCleanAsk = '24시간 이상 지난 오래된 파일을 정리할까요? 삭제 전에 한 번 더 확인하며, 파일은 휴지통으로 들어가 되돌릴 수 있습니다.'
    SpaceCleanSelectOne = '정리할 위치를 하나 이상 클릭하세요.'
    SpaceSelectAllBtn = '정리 가능 항목 모두 선택'
    SpaceSelectNoneBtn = '선택 해제'
    SpaceNoOldFiles = '정리할 오래된 파일 없음'
    SpaceImpactEmpty = '위의 "분석 시작"을 누른 뒤 카드를 클릭해 정리할 위치를 선택하세요. 정리 전 영향이 여기에 표시됩니다.'
    SpaceImpactNone = '아직 선택한 위치가 없습니다. 위 카드를 클릭해 정리할 곳을 선택하면 정리할 오래된 파일 수가 여기에 표시됩니다.'
    SpaceImpactRecycle = '휴지통으로 이동'
    SpaceImpactHint = '24시간이 지난 오래된 파일만 정리합니다. 사용 중인 파일은 건너뛰며 정리 전에 한 번 더 확인합니다.'
    SpaceCleanNothing = '선택한 항목에 24시간 초과 파일이 없습니다.'
    SpaceCleanToast = '{0}개 파일(약 {1:N1} MB)을 찾았습니다. 다음 화면에서 확인해 주세요.'
    SpaceDisclaimer = '「내 앱의 임시 파일」「Windows 시스템 임시 파일」「앱 충돌 기록」의 24시간 초과 파일만 선택할 수 있습니다. 한 번에 전부 삭제하지 않으며, 삭제 전 확인하고 휴지통으로 보냅니다.'
    AppxBtn = 'Appx 고아 감사'
    AppxTitle = 'UWP / Appx 고아 디렉터리(읽기 전용)'
    AppxRunning = 'Appx 패키지와 고아 디렉터리를 열거하는 중…'
    AppxOpenDir = '폴더 열기'
    AppxNone = '서드파티 패키지나 고아 디렉터리가 없습니다.'
    AppxOrphanTitle = '고아 패키지 디렉터리(확인만, 삭제 안 함)'
    AppxDisclaimer = '완전 읽기 전용: 삭제하지 않으며 .vhdx 는 안내만 합니다(WSL 데이터일 수 있음).'
    HealthAssocBtn = '글꼴 및 파일 연결'
    AssocTitle = '글꼴 및 파일 연결(읽기 전용)'
    AssocSummary = '{0}건의 힌트, {1:N1}초 소요. 수동 확인용입니다.'
    AssocDisclaimer = '완전 읽기 전용: UserChoice 를 수정하지 않으며 아무것도 삭제하지 않습니다.'
    AssocRunning = '글꼴 및 파일 연결 확인 중…'
    AssocNone = '깨진 글꼴 등록이나 파일 연결을 찾지 못했습니다.'
    AssocTruncated = '상한 또는 시간 제한에 도달해 일부 결과만 표시합니다.'
}

$script:GuiText['zh-TW'] = @{
    Title = 'WinTrash-CN — Windows 殘留物清理工具箱'
    Subtitle = 'Windows 殘留物清理工具箱'
    NavScan = '掃描結果'
    NavBackup = '備份與還原'
    NavIgnore = '忽略清單'
    NavExport = '報告與匯出'
    NavSettings = '設定'
    SideFoot = "掃描階段唯讀
刪除前強制備份
單一檔案 · 免安裝 · 預設不連網"
    ElevateBtn = '以系統管理員身分重新啟動 →'
    ScanTitle = '掃描結果'
    ScanStats = '共 {0} 項 · 約 {1} MB · 掃描耗時 {2:N1} 秒'
    ScanStatsNone = '尚未掃描'
    Rescan = '↻ 重新掃描'
    ExportHtml = '匯出 HTML 報告'
    SearchHint = '搜尋名稱、路徑或溯源依據…'
    SevAll = '所有等級'
    SevHigh = '高等'
    SevMed = '中等'
    SevInfo = '資訊'
    SelectAll = '全選'
    SelectNone = '清除選取'
    ColSev = '等級'
    ColName = '名稱'
    ColCat = '類別'
    ColTarget = '目標'
    ColSource = '溯源'
    ColSize = '大小 MB'
    ColKind = '刪除方式'
    SelStatus = '已選 {0} 項 · 約 {1} MB'
    ReadOnlyHint = '掃描為唯讀，不會修改任何內容'
    CleanBtn = '清理所選項目…'
    ImpactTitle = '清理前影響面預覽'
    ImpactEmpty = "尚未勾選任何項目。
在清單左側勾選核取方塊，
這裡會即時彙總將清理的影響面。"
    ImpactSummary = '將清理 {0} 項 | 約 {1} MB'
    ImpactCats = '類別'
    ImpactKinds = '刪除方式'
    ImpactAdminWarn = '⚠ 有 {0} 項需要系統管理員權限（服務 / 排程工作 / 防火牆等）'
    ImpactNoAdmin = '不需要系統管理員權限'
    ImpactBig = '大型項目警示'
    ImpactBigWarn = '⚠ 大型項目（>1 GB，清理耗時較長）: {0}'
    ImpactTrace = '溯源依據（協助判斷是否該刪）'
    ImpactTraceMore = '… 還有 {0} 項，見清單「溯源」欄'
    ImpactBackup = '刪除前全部先備份：登錄匯出 .reg，目錄/檔案進資源回收筒或備份目錄，排程工作匯出 XML。'
    ClearSel = '清除選取'
    BackupClean = '備份並清理…'
    ConfirmTitle = '確認清理這 {0} 項？'
    ConfirmSummary = '將清理 {0} 項 | 約 {1} MB。請確認清單無誤後再繼續。'
    ConfirmMore = '… 還有 {0} 項'
    ConfirmBackup = '備份位置：'
    ConfirmNote = '清理前會自動備份；目錄與檔案進入資源回收筒，超過 4 GB 的目錄改進入備份目錄。可隨時從「備份與還原」復原。'
    ScanBusyModuleElapsed = '[{0}/{1}] {2} · 已用 {3:N0}s'
    ScanAdminSupplement = '正在補充系統管理員權限掃描（Defender / IFEO）…'
    ConfirmRestorePoint = '清理前建立系統還原點（需管理員，約 10–30 秒）'
    RpFailToast = '還原點未建立：{0}（清理繼續，備份仍可復原）'
    RpCreatedToast = '已建立系統還原點'
    CtxIgnore = '忽略此項'
    CtxOpenFolder = '開啟所在資料夾'
    CtxCopySource = '複製溯源'
    Cancel = '取消'
    ConfirmClean = '確認清理'
    BackupTitle = '備份與還原'
    BackupSub = '每次清理都會產生備份目錄，可從中還原 .reg / 排程工作 / PATH'
    BackupEmpty = '還沒有備份目錄（WinTrashBackups 為空）。'
    Restore = '還原'
    OpenDir = '開啟目錄'
    BackupSubRow = '{0} 個檔案 · {1} MB'
    RestoreAsk = "要從這個備份還原嗎（.reg / 排程工作 / PATH）？
{0}"
    RestoreTitle = '還原備份'
    RestoreDoneMsg = '還原完成：成功 {0} 項，失敗 {1} 項。已進入資源回收筒的目錄/檔案請從 Windows 資源回收筒還原。'
    IgnoreTitle = '忽略清單'
    IgnoreSub = '永久忽略的項目不會出現在掃描結果中'
    IgnoreEmpty = '忽略清單為空。'
    IgnoreClear = '清空忽略清單'
    IgnoreRemove = '移除'
    IgnoreCleared = '已清空忽略清單'
    IgnoreRemoved = '已移除該忽略項目'
    ExportTitle = '報告與匯出'
    ExportSub = '匯出目前的掃描結果，便於複核、存檔與回報'
    ExportHtmlCard = 'HTML 掃描報告'
    ExportHtmlDesc = '分類統計 + 明細摺疊 + 溯源欄 [B2] + 深色模式，可離線使用。'
    ExportCsvCard = 'CSV 表格'
    ExportCsvDesc = '9 欄（含「溯源 Trace」欄），Excel 可直接開啟，UTF-8 BOM。'
    ExportJsonCard = 'JSON 資料'
    ExportJsonDesc = '含 tool / version / host / isAdmin / 分類彙總與 findings（含 source 欄位）。'
    ExportHtmlBtn = '匯出 HTML'
    ExportCsvBtn = '匯出 CSV'
    ExportJsonBtn = '匯出 JSON'
    ExportDiagCard = '診斷包（回報問題用）'
    ExportDiagDesc = '打包版本、系統資訊與最近日誌，使用者名稱已自動隱藏；不會上傳，附在 Issue 裡方便排查。'
    ExportDiagBtn = '產生診斷包'
    ExportDone = '已匯出：{0}'
    ExportNoData = '還沒有掃描結果，請先掃描。'
        NavSchedule = '自動掃描'
        NavTasks = '清理任務'
        SideFoot2 = "自動掃描只跑唯讀掃描
刪除前強制備份"
        G_Schedule = '[B3]'
        SchedTitle = '自動掃描排程'
        SchedIntro = '定時執行「唯讀掃描」並在腳本目錄產生 HTML 報告。任務動作固定為 -Action scan，絕不會自動刪除任何東西。'
        TaskState = '任務狀態'
        TaskKind = '任務類型'
        TaskReadOnly = '僅掃描'
        SchedFreq = '頻率'
        SchedDay = '每月第幾日'
        SchedWeek = '星期幾'
        SchedTime = '時間（HH:MM）'
        SchedTaskName = '任務名稱'
        SchedOtherUsers = '同時掃描其他使用者'
        SaveCfg = '儲存設定'
        ApplyTask = '建立 / 更新任務'
        DeleteTask = '刪除任務'
        SchedSaved = '設定已儲存：{0}'
        SchedDeleted = '排程任務已刪除'
        SchedFail = '操作失敗：{0}'
        SchedFolder = '開啟設定目錄'
        G_Tasks = '[C4]'
        TaskSub = '清理與還原會在背景執行，完成後自動回到掃描結果'
        TaskEmpty = '目前沒有正在執行的任務。'
        Snapshots = '備份快照'
        TaskDoneToast = '任務完成：{0}'
        QuietOnlyScan = '靜默輸出（-Quiet）只支援掃描，介面裡的掃描同樣是唯讀的'
        TasksTitle = '清理任務'
        SchedCfgTitle = '排程設定'
        SettingsSchedLabel = '自動掃描排程'
        SettingsSchedDesc = '設定每月 / 每週 / 每天自動唯讀掃描，報告產生在腳本目錄；任務動作固定為 -Action scan。'
        SettingsSchedBtn = '開啟排程設定'
        NavHealth = '一鍵體檢'
        HealthIntro = '分三步：基礎清理 → 深度清理 → 安全稽核。先掃描，再逐步處理。'
        HealthEmpty = '尚未掃描，請先按「開始體檢」。'
        HealthRunBtn = '開始體檢'
        HealthRescanBtn = '重新掃描並體檢'
        HealthCleanBtn = '清理本步'
        HealthStepSummary = '{0} 項 · 約 {1} MB · {2}'
        HealthRiskLow = '低風險'
        HealthRiskMedium = '中風險'
        HealthRiskHigh = '高風險'
        HealthCleanable = '可清理 {0} 項'
        HealthAuditOnly = '僅稽核，不自動清理'
        HealthTitle = '一鍵體檢報告'
        HealthBasic = '步驟 1 · 基礎清理'
        HealthDeep = '步驟 2 · 深度清理'
        HealthAudit = '步驟 3 · 安全稽核'
        HealthBasicDesc = '低風險：空目錄、無效的防火牆規則 / 開機啟動項 / 捷徑、App Paths 殘留。'
        HealthDeepDesc = '中風險：解除安裝殘留、廠商登錄、瀏覽器擴充功能殘留、無效 PATH / 環境變數、Docker / WSL 殘留。'
        HealthAuditDesc = '高風險：映像劫持、Defender 排除項、原生訊息、URL 通訊協定、排程工作、服務、根憑證。僅稽核，不自動清理。'
        HealthCleanSelected = '已選取 {0} 項待清理，請在確認面板確認後再執行'
        HealthNothing = '這一步沒有可清理的項目。'
        NavSnapshots = '快照回滾'
        G_Snapshots = '[C4]'
        SnapTitle = '快照對比與回滾'
        SnapIntro = '對比清理前後的系統狀態快照，或把一次清理整批回滾。'
        SnapEmpty = '還沒有快照。清理一次後會自動生成。'
        SnapDiffTitle = '最近兩次快照對比'
        SnapAdded = '新增 {0} 項'
        SnapRemoved = '消失 {0} 項'
        SnapKept = '保留 {0} 項'
        SnapSysChanged = '系統狀態變化 {0} 處'
        SnapListTitle = '全部快照'
        SnapBatchTitle = '可回滾的清理批次'
        SnapBatchEmpty = '沒有可回滾的批次。'
        SnapRollback = '整批回滾'
        SnapDelete = '刪除'
        SnapRollbackAsk = '確定整批回滾 {0}？註冊表 / 工作排程 / PATH 會被還原。'
        SnapRollbackDone = '回滾完成：成功 {0} 項，失敗 {1} 項。'
    SettingsTitle = '設定'
    SettingsSub = 'WinTrash-CN v{0} · 上游 hasoftware/WinTrash（MIT）'
    LangLabel = '介面語言'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文（套用後會重新開啟視窗）'
    ApplyLang = '套用並重新開啟'
    AboutLabel = '版本與更新'
    AboutDesc = '目前版本 v{0} · 預設不連網，僅在您確認後查詢一次，用完立即中斷連線'
    Disabled = '已停用'
    NavStar = '⭐ 到 GitHub 點 Star'
    BtnOpenRepo = '開啟本倉庫'
    BtnCheckUpdate = '檢查更新'
    UpdateChecking = '目前版本 v{0} · 正在連網查詢新版本（僅本次查詢，完成立即中斷連線）…'
    UpdateDownloading = '目前版本 v{0} · 正在下載更新包並校驗 SHA256（完成立即中斷連線）…'
    UpdateCheckingToast = '正在連網查詢最新版本，查詢結束立即中斷網路…'
    UpdateDownloadingToast = '正在下載更新包到暫存目錄，完成後立即中斷網路…'
    UpdCheckTitle = '檢查更新'
    UpdCheckBody = '本次查詢僅在您同意後連網一次：向 api.github.com 發送 1 次唯讀請求取得最新版本（不攜帶任何個人資訊），查詢結束立即中斷連線並恢復離線。您也可以選擇不連網查詢、直接用瀏覽器開啟 Releases 頁面。'
    UpdBtnConsent = '同意連網檢查'
    UpdBtnOpenRel = '開啟 Releases 頁'
    UpdBtnCancel = '取消'
    UpdUpToDateTitle = '已是最新版本'
    UpdUpToDateBody = '目前版本 v{0}，GitHub 最新正式版為 v{1}，無需更新。本次查詢的連線已經關閉。'
    UpdNoRelTitle = '暫未查到可比較的正式版'
    UpdNoRelBody = '倉庫回傳的版本資訊無法辨識。本次查詢的連線已經關閉，可點擊按鈕到 Releases 頁面查看。'
    UpdBtnOk = '知道了'
    UpdFoundTitle = '發現新版本 v{0}'
    UpdFoundBody = '您目前的版本是 v{1}。下面是更新說明。下載只會把整包解壓到獨立暫存資料夾並校驗 SHA256，絕不覆寫正在執行的檔案；下載結束後立即中斷網路。'
    UpdNoPkgHint = '提示：該 Release 中未找到符合的整包 WinTrash-CN-<版本>.zip（可能是早期散裝 Release），可點下方「開啟 Releases 頁」下載。'
    UpdBtnDownload = '連網下載更新包'
    UpdBtnLater = '暫不更新'
    UpdFailTitle = '未能完成更新檢查'
    UpdFailBody = '本次網路請求已結束，連線已關閉。可能是目前網路無法存取 GitHub、GitHub 介面限流或尚未發布正式版。錯誤詳情：{0}'
    UpdDlFailTitle = '更新包未能就緒'
    UpdDlFailBody = '未改動任何本機程式檔案，網路連線已經關閉。原因：{0}'
    UpdDlDoneTitle = '更新包已就緒（SHA256 校驗通過）'
    UpdDlDoneBody = 'SHA256 校驗通過，已解壓到暫存目錄。軟體未覆寫任何現有檔案。請關閉本軟體後，把暫存目錄裡解壓出的 3 個檔案（WinTrash.exe、WinTrash.Cli.exe、WinTrash.ps1）複製到「目前程式目錄」取代，再重新開啟即可。暫存位置：'
    UpdBtnOpenStage = '開啟暫存資料夾'
    UpdBtnOpenCurDir = '開啟目前程式目錄'
    UpdBtnClose = '關閉'
    StarTitle = '到 GitHub 給作者點 Star'
    StarBody = '下一步將用預設瀏覽器開啟 https://github.com/YukoZ1227/WinTrash-CN 。這一步 PowerShell 自身不傳送任何網路請求，連網由您的瀏覽器完成。登入 GitHub 後，在頁面右上角點擊 Star 即可支持作者。'
    StarBtnOpen = '開啟瀏覽器'
    RepoOpenedToast = '已交給預設瀏覽器開啟 GitHub 頁面'
    UpdErrNoZip = '該 Release 沒有符合的整包 zip'
    UpdErrNoSha = '缺少可用的 SHA256 校驗值（API digest 與 SHA256SUMS.txt 均無）'
    UpdErrHash = 'SHA256 校驗不一致，已捨棄下載檔案'
    AboutStatusFound = '目前版本 v{0} · 發現新版本 v{1}（可再次點擊檢查更新檢視）'
    UpdCurDirMissing = '找不到目前程式所在目錄'
    ScanBusyTitle = '正在掃描…'
    ScanBusyPrep = '準備掃描模組…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = '正在清理…'
    CleanBusyPrep = '準備清理…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = '清理完成：成功 {0} 項，失敗 {1} 項 · 備份：{2}'
    CleanDoneMsg = '清理完成：成功 {0} 項，失敗 {1} 項。備份目錄：{2}（詳見 cleanup.log）'
    ErrorToast = '操作失敗：{0}'
    ElevateAsk = '其中 {0} 項需要系統管理員權限，將以系統管理員身分重新開啟並繼續。'
    ElevateFail = '無法以系統管理員身分啟動：{0}'
    ScanDoneToast = '掃描完成：{0} 項 · {1:N1} 秒'
    NotRemovableTip = '僅報告，不可清理'
    IgnoredHiddenTip = '已依忽略清單隱藏 {0} 項'
    AllCats = '全部'
    RestoreProgress = '正在從備份還原…'
    NavRules = '規則編輯器'
    VendorAll = '全部廠商'
    RulesTitle = '規則編輯器'
    RulesSub = '在這裡修改「中國軟體殘留」的清理規則：左邊選軟體，右邊改判定條件和清理路徑，改完按「儲存規則」。'
    RuleNotice = '改完記得按「儲存規則」才會生效。儲存只寫規則檔案，不會刪除任何檔案；「試跑目前廠商」只看不刪。'
    RuleSave = '儲存規則'
    RuleTest = '試跑（只看不刪）'
    RuleConvert = '轉為 v2（合併）'
    RuleReload = '重新載入'
    RuleFieldId = '廠商 ID（英文/數字，唯一）'
    RuleFieldDisplay = '顯示名稱'
    RuleFieldPatterns = '如何判斷軟體還裝著（關鍵字，分號分隔）'
    RuleFieldFolders = '已安裝的資料夾（分號分隔）'
    RuleFieldRegKeys = '登錄檔位置（分號分隔）'
    RuleColType = '類型'
    RuleColHive = '登錄檔根'
    RuleColPath = '路徑 / 工作路徑'
    RuleColName = '名稱'
    RuleColSeverity = '嚴重度'
    RuleColNote = '備註'
    RuleNewVendor = '新增廠商'
    RuleCloneVendor = '複製為自訂'
    RuleDeleteVendor = '刪除廠商'
    RuleToggleVendor = '啟用 / 停用'
    RuleAddRow = '新增一條規則'
    RuleDelRow = '刪除選取的規則'
    RuleOriginBuiltin = '內建'
    RuleOriginOverride = '覆蓋內建'
    RuleOriginCustom = '自訂'
    RuleOriginLegacy = '舊版唯讀'
    RuleStateDisabled = '已停用'
    RuleSaved = '規則已儲存：{0}（{1} 位元組）'
    RuleSaveFail = '儲存失敗：{0}'
    RuleConverted = '已轉為 v2 合併模式（尚未儲存，請按儲存）'
    RuleLegacyReadonly = '目前是舊版規則檔案（唯讀），請先按「轉為 v2（合併）」，之後就能正常編輯了。'
    RuleVendorNeedId = '請先填寫廠商 ID'
    RuleDeleteAsk = '確定刪除廠商「{0}」？僅在儲存後生效。'
    RuleDeleteBuiltinAsk = '「{0}」是內建廠商，不能刪除，只能停用：確定把它標記為停用並儲存嗎？'
    RuleCopySuffix = '副本'
    RuleTestPresent = '試跑：{0} 在場判定命中（視為仍安裝，正常掃描會略過；以下是各條規則目前的命中情況）'
    RuleTestAbsent = '試跑：{0} 不在場，命中 {1} / {2} 條規則（唯讀，不會刪除任何檔案）：'
    RuleTestNoHit = '試跑：{0} 不在場，無命中項'
    RuleTestNoVendor = '請先在左側選擇一個廠商'
    RuleTestHint = '按「試跑（只看不刪）」可以預覽這個廠商會命中哪些殘留（不會刪除任何東西）。'
    RuleTestHitMark = '命中'
    RuleTestMissMark = '未命中'
    RuleTestNoRules = '這個廠商還沒有設定任何規則，按「新增一條規則」加一條再試跑。'
    RuleRestoreVendor = '還原此廠商'
    RuleRestored = '已將「{0}」還原為原有規則（尚未儲存，請記得按「儲存規則」）'
    RuleRestoreRemoveAsk = '「{0}」是新建的廠商，沒有可還原的原有規則。要直接刪除這個廠商嗎？'
    RuleRestoreRemoved = '已刪除新建廠商「{0}」'
    RuleReloadAsk = '還有未儲存的修改，重新載入會全部捨棄（包含新建的廠商）。確定要重新載入嗎？'
    RuleRowNeedSelect = '請先在下方表格點選一條規則，再按刪除'
    RuleCloned = '已複製為可編輯的自訂規則（尚未儲存，改完請按「儲存規則」）'
    RuleBuiltinLocked = '這是內建規則，只能看不能改。想改請按「複製為自訂」；改亂了可以按「還原此廠商」。'
    HealthAuditBtn = '執行安全稽核'
    AuditIdle = '點擊「執行安全稽核」檢查自啟項（Run/RunOnce、啟動資料夾、服務、排程工作）；唯讀、不連網，不寫入掃描結果。'
    AuditRunning = '正在執行安全稽核（唯讀，簽章預算最長約 4 秒）…'
    BackupGovSummary = '共 {0} 批備份 + {1} 個封存包 · 合計 {2} MB（其中封存 {3} MB）'
    BackupPolicy = '保留原則：最近 {0} 份且 {1} 天內（任一滿足即保留；可在 wintrash.gui.json 以 BackupKeep / BackupDays 調整）'
    BackupSuggested = '建議清理'
    BackupRetained = '保留'
    BackupBtnArchiveOld = '壓縮舊備份'
    BackupBtnDeleteOld = '刪除舊備份'
    BackupBtnMigrate = '匯出移轉包'
    BackupBtnArchiveOne = '封存為 zip'
    BackupBtnDeleteOne = '刪除'
    BackupIncludeBackups = '同時包含備份'
    BackupNoSuggested = '沒有建議清理的備份批次'
    BackupArchiveOldAsk = '將把 {0} 個建議清理的批次壓縮為 zip：{1}。核對項目數一致後刪除原目錄，繼續？'
    BackupDeleteOldAsk = '將刪除 {0} 個建議清理的批次（{1} MB），移入資源回收筒。繼續？'
    BackupArchiveAsk = '將批次 {0} 壓縮為 {1}？核對 zip 項目數一致後會刪除原目錄。'
    BackupArchiveBigAsk = '該批次有 {0} 個檔案 / {1} MB（超過 2GB 或 5000 檔案），壓縮可能較久，繼續？'
    BackupArchiveDone = '封存完成：{0}（{1} 個檔案，{2} 條 zip 項目）'
    BackupArchiveFail = '封存失敗（原批次已保留）：{0}'
    BackupDeleteAsk = '刪除備份批次 {0}（{1} MB）？將移入資源回收筒。'
    BackupDeleteZipAsk = '刪除封存包 {0}（{1} MB）？將移入資源回收筒。'
    BackupDeleteDone = '已刪除：{0}'
    BackupDeleteFail = '刪除失敗：{0}'
    BackupMigrateAsk = '匯出移轉包到 {0}？（只匯出，不匯入）'
    BackupMigrateDone = '移轉包已匯出：{0}（{1} 個檔案）'
    BackupMigrateFail = '匯出移轉包失敗：{0}'
    BackupBusyTitle = '正在處理備份…'
    BackupCleanTitle = '備份治理'
    BackupZipSection = '封存包（zip）：回滾前請先手動解壓縮'
    NavSpace = '空間分析'
    SpaceTitle = 'C 碟空間分析'
    SpaceIntro = '看看 C 碟哪些地方最占空間。點「開始分析」才會統計，不會自動刪除任何檔案。'
    SpaceRunBtn = '↻ 開始分析'
    SpaceRunBtnAgain = '↻ 重新分析'
    SpaceCleanBtn = '清理選中的舊檔案'
    SpaceChkHint = '點上面的卡片就能選擇要清理的位置；只清理超過 24 小時沒動過的舊檔案。'
    SpaceIdle = '還沒統計。點「開始分析」看看哪些檔案占空間；這一步不會刪除任何檔案。'
    SpaceBusy = '正在查看 C 碟裡占空間的地方，請稍等…'
    SpaceSummary = '共查看 {0} 處常見位置，約 {1:N1} MB；其中 {2:N1} MB（{3} 個超過 {4} 小時沒動過的檔案）可以勾選清理。耗時 {5:N1} 秒。'
    SpaceCatTitle = '哪些地方占空間'
    SpaceTopTitle = '最大的 20 個檔案'
    SpaceTopEmpty = '沒有找到比較大的檔案。'
    SpaceTruncated = '為了不讓你等太久，統計提前結束，下面是已找到的部分結果。'
    SpaceCleanableTag = '可以勾選清理'
    SpaceReadOnlyTag = '只看大小'
    SpaceHintTag = '只提醒'
    SpaceCleanAsk = '確定要清理這些 24 小時前留下的舊檔嗎？清理前會再讓你確認一次，檔案先進回收桶，可以救回。'
    SpaceCleanSelectOne = '請先點選至少一個要清理的位置。'
    SpaceSelectAllBtn = '全選可清理'
    SpaceSelectNoneBtn = '清空選擇'
    SpaceNoOldFiles = '沒有可清理的舊檔案'
    SpaceImpactEmpty = '先點「開始分析」，再點上面的卡片選擇要清理的位置；這裡會顯示清理前的影響面。'
    SpaceImpactNone = '還沒有選中任何位置。點上面的卡片選擇要清理的地方，這裡會即時顯示將清理多少舊檔案。'
    SpaceImpactRecycle = '移到資源回收桶'
    SpaceImpactHint = '只清理超過 24 小時沒動過的舊檔案；正在使用的檔案會跳過，清理前還會再確認一次。'
    SpaceCleanNothing = '勾選的地方沒有超過 24 小時的舊檔可以清理。'
    SpaceCleanToast = '已找到 {0} 個檔案（約 {1:N1} MB），請在下一步確認。'
    SpaceDisclaimer = '這裡只統計「我的軟體暫存檔」「Windows 系統暫存檔」「程式當機紀錄」中超過 24 小時的舊檔；不會一鍵全清，清理前會再次確認，檔案進回收桶。'
    AppxBtn = 'Appx 孤兒目錄稽核'
    AppxTitle = 'UWP / Appx 孤兒目錄（唯讀）'
    AppxRunning = '正在列舉 Appx 套件與孤兒目錄…'
    AppxOpenDir = '開啟目錄'
    AppxNone = '未發現第三方套件或孤兒目錄。'
    AppxOrphanTitle = '孤兒套件目錄（僅核對，不刪除）'
    AppxDisclaimer = '全程唯讀：不刪除任何套件或目錄；.vhdx 僅提示（可能是 WSL 資料）。'
    HealthAssocBtn = '字型與檔案關聯'
    AssocTitle = '字型與檔案關聯（唯讀）'
    AssocSummary = '發現 {0} 條提示，檢查 {1:N1} 秒；僅供人工判斷。'
    AssocDisclaimer = '全程唯讀：不改寫 UserChoice、不刪除任何登錄；找不到程式的關聯僅作提醒。'
    AssocRunning = '正在檢查字型與檔案關聯…'
    AssocNone = '沒有發現失效的字型登錄或檔案關聯。'
    AssocTruncated = '以下為已找到的部分結果（達到上限或逾時）。'
}

# [WinTrash-CN][B5] Tên danh mục quét hiển thị cho từng chuyên mục (mỗi ngôn ngữ một bảng)
$script:GuiCats = @{
    zh = @{
    'Path' = 'PATH 条目'
    'EnvVars' = '环境变量'
    'Folders' = '残留目录'
    'Services' = '系统服务'
    'Startup' = '开机启动项'
    'Tasks' = '计划任务'
    'Uninstall' = '卸载残留'
    'AppPaths' = 'App Paths'
    'Shortcuts' = '快捷方式'
    'Firewall' = '防火墙规则'
    'Defender' = 'Defender 排除项'
    'Certs' = '证书'
    'IFEO' = '映像劫持'
    'NativeMsg' = '原生消息'
    'Protocols' = 'URL 协议'
    'VendorReg' = '厂商注册表'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = '浏览器扩展'
    'ShellExt' = '右键菜单残留'
    'NetConfig' = '网络代理残留'
    'CnVendor' = '国产软件'
    'DevTrash' = '开发工具缓存'
    }
    en = @{
        'Path' = 'PATH entries'
        'EnvVars' = 'Environment variables'
        'Folders' = 'Leftover folders'
        'Services' = 'System services'
        'Startup' = 'Startup entries'
        'Tasks' = 'Scheduled tasks'
        'Uninstall' = 'Uninstall leftovers'
        'AppPaths' = 'App Paths'
        'Shortcuts' = 'Shortcuts'
        'Firewall' = 'Firewall rules'
        'Defender' = 'Defender exclusions'
        'Certs' = 'Certificates'
        'IFEO' = 'Image File Execution Options'
        'NativeMsg' = 'Native messages'
        'Protocols' = 'URL protocols'
        'VendorReg' = 'Vendor registry'
        'Docker' = 'Docker'
        'WSL' = 'WSL'
        'BrowserExt' = 'Browser extensions'
        'ShellExt' = 'Shell extensions'
        'NetConfig' = 'Proxy leftovers'
        'CnVendor' = 'Chinese vendor apps'
        'DevTrash' = 'Dev tool caches'
    }
}

$script:GuiCats['ja'] = @{
    'Path' = 'PATH の項目'
    'EnvVars' = '環境変数'
    'Folders' = '残存ディレクトリ'
    'Services' = 'システムサービス'
    'Startup' = 'スタートアップ項目'
    'Tasks' = 'タスク スケジューラ'
    'Uninstall' = 'アンインストール残留物'
    'AppPaths' = 'App Paths'
    'Shortcuts' = 'ショートカット'
    'Firewall' = 'ファイアウォール規則'
    'Defender' = 'Defender 除外項目'
    'Certs' = '証明書'
    'IFEO' = 'イメージハイジャック'
    'NativeMsg' = 'ネイティブメッセージ'
    'Protocols' = 'URL プロトコル'
    'VendorReg' = 'ベンダーレジストリ'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = 'ブラウザ拡張機能'
    'ShellExt' = 'シェル拡張'
    'NetConfig' = 'プロキシ残留'
    'CnVendor' = '中国系ソフトウェア'
    'DevTrash' = '開発ツールのキャッシュ'
}

$script:GuiCats['ko'] = @{
    'Path' = 'PATH 항목'
    'EnvVars' = '환경 변수'
    'Folders' = '잔여 디렉터리'
    'Services' = '시스템 서비스'
    'Startup' = '시작 프로그램 항목'
    'Tasks' = '작업 스케줄러'
    'Uninstall' = '제거 잔재'
    'AppPaths' = 'App Paths'
    'Shortcuts' = '바로 가기'
    'Firewall' = '방화벽 규칙'
    'Defender' = 'Defender 제외 항목'
    'Certs' = '인증서'
    'IFEO' = '이미지 하이재킹'
    'NativeMsg' = '네이티브 메시지'
    'Protocols' = 'URL 프로토콜'
    'VendorReg' = '벤더 레지스트리'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = '브라우저 확장 프로그램'
    'ShellExt' = '셸 확장'
    'NetConfig' = '프록시 잔재'
    'CnVendor' = '중국어 소프트웨어'
    'DevTrash' = '개발 도구 캐시'
}

$script:GuiCats['zh-TW'] = @{
    'Path' = 'PATH 項目'
    'EnvVars' = '環境變數'
    'Folders' = '殘留目錄'
    'Services' = '系統服務'
    'Startup' = '開機啟動項'
    'Tasks' = '排程工作'
    'Uninstall' = '卸載殘留'
    'AppPaths' = 'App Paths'
    'Shortcuts' = '捷徑'
    'Firewall' = '防火牆規則'
    'Defender' = 'Defender 排除項'
    'Certs' = '憑證'
    'IFEO' = '映像劫持'
    'NativeMsg' = '原生訊息'
    'Protocols' = 'URL 通訊協定'
    'VendorReg' = '廠商登錄'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = '瀏覽器擴充功能'
    'ShellExt' = '右鍵選單殘留'
    'NetConfig' = '網路代理殘留'
    'CnVendor' = '中國軟體'
    'DevTrash' = '開發工具快取'
}

$script:GuiText['vi'] = @{
    Title = 'WinTrash-CN — Bộ công cụ dọn tàn dư Windows'
    Subtitle = 'Bộ công cụ dọn tàn dư Windows'
    NavScan = 'Kết quả quét'
    NavBackup = 'Backup và khôi phục'
    NavIgnore = 'Danh sách bỏ qua'
    NavExport = 'Báo cáo và xuất'
    NavSettings = 'Cài đặt'
    SideFoot = "Quét chỉ đọc
        Sao lưu bắt buộc trước khi xóa
        Tệp đơn · không cài đặt · mặc định không mạng"
    ElevateBtn = 'Khởi động lại với quyền Administrator →'
    ScanTitle = 'Kết quả quét'
    ScanStats = '{0} mục · khoảng {1} MB · quét mất {2:N1} giây'
    ScanStatsNone = 'Chưa quét'
    Rescan = '↻ Quét lại'
    ExportHtml = 'Xuất báo cáo HTML'
    SearchHint = 'Tìm theo tên, đường dẫn hoặc căn cứ xác định…'
    SevAll = 'Tất cả mức độ'
    SevHigh = 'Cao'
    SevMed = 'Trung bình'
    SevInfo = 'Thông tin'
    SelectAll = 'Chọn tất cả'
    SelectNone = 'Bỏ chọn'
    ColSev = 'Mức độ'
    ColName = 'Tên'
    ColCat = 'Nhóm'
    ColTarget = 'Đối tượng'
    ColSource = 'Nguồn'
    ColSize = 'Kích thước MB'
    ColKind = 'Cách xóa'
    SelStatus = 'Đã chọn {0} mục · khoảng {1} MB'
    ReadOnlyHint = 'Quét ở chế độ chỉ đọc; không có gì bị thay đổi'
    CleanBtn = 'Dọn các mục đã chọn…'
    ImpactTitle = 'Xem trước tác động trước khi dọn'
    ImpactEmpty = "Chưa chọn mục nào.
        Tích các ô trong danh sách;
        tác động sẽ được tóm tắt tại đây."
    ImpactSummary = 'Sẽ dọn {0} mục | khoảng {1} MB'
    ImpactCats = 'Nhóm'
    ImpactKinds = 'Cách xóa'
    ImpactAdminWarn = '⚠ {0} mục cần quyền Administrator (dịch vụ / tác vụ / firewall v.v.)'
    ImpactNoAdmin = 'Không cần quyền Administrator'
    ImpactBig = 'Mục lớn'
    ImpactBigWarn = '⚠ Mục lớn (>1 GB, dọn có thể mất thời gian): {0}'
    ImpactTrace = 'Căn cứ xác định (giúp bạn quyết định có xóa hay không)'
    ImpactTraceMore = '… còn {0} mục nữa, xem cột Nguồn'
    ImpactBackup = 'Mọi thứ được backup trước khi xóa: registry xuất .reg, thư mục/tệp vào Recycle Bin hoặc thư mục backup, tác vụ xuất XML.'
    ClearSel = 'Bỏ chọn'
    BackupClean = 'Backup và dọn…'
    ConfirmTitle = 'Dọn {0} mục này?'
    ConfirmSummary = 'Sẽ dọn {0} mục | khoảng {1} MB. Hãy xem lại danh sách trước khi tiếp tục.'
    ConfirmMore = '… còn {0} mục nữa'
    ConfirmBackup = 'Vị trí backup:'
    ConfirmNote = 'Backup tự động trước khi dọn; thư mục/tệp vào Recycle Bin, thư mục trên 4 GB chuyển vào thư mục backup thay thế. Hoàn tác bất cứ lúc nào trong mục Backup và khôi phục.'
    ScanBusyModuleElapsed = '[{0}/{1}] {2} · đã chạy {3:N0}s'
    ScanAdminSupplement = 'Đang quét bổ sung các mục cần quyền Administrator (Defender / IFEO)…'
    ConfirmRestorePoint = 'Tạo điểm khôi phục hệ thống trước khi dọn (cần quyền admin, ~10–30 giây)'
    RpFailToast = 'Không tạo được điểm khôi phục: {0} (vẫn tiếp tục dọn, backup vẫn khôi phục được)'
    RpCreatedToast = 'Đã tạo điểm khôi phục hệ thống'
    CtxIgnore = 'Bỏ qua mục này'
    CtxOpenFolder = 'Mở thư mục chứa'
    CtxCopySource = 'Sao chép nguồn'
    Cancel = 'Hủy'
    ConfirmClean = 'Xác nhận dọn'
    BackupTitle = 'Backup và khôi phục'
    BackupSub = 'Mỗi lần dọn đều tạo thư mục backup; khôi phục .reg / tác vụ / PATH từ đó'
    BackupEmpty = 'Chưa có thư mục backup nào (WinTrashBackups trống).'
    Restore = 'Khôi phục'
    OpenDir = 'Mở thư mục'
    BackupSubRow = '{0} tệp · {1} MB'
    RestoreAsk = "Khôi phục từ bản backup này (.reg / tác vụ / PATH)?
        {0}"
    RestoreTitle = 'Khôi phục bản backup'
    RestoreDoneMsg = 'Khôi phục xong: {0} thành công, {1} lỗi. Các mục đã vào Recycle Bin phải khôi phục từ Recycle Bin của Windows.'
    IgnoreTitle = 'Danh sách bỏ qua'
    IgnoreSub = 'Các mục bị bỏ qua không bao giờ xuất hiện trong kết quả quét'
    IgnoreEmpty = 'Danh sách bỏ qua trống.'
    IgnoreClear = 'Xóa danh sách bỏ qua'
    IgnoreRemove = 'Xóa'
    IgnoreCleared = 'Đã xóa danh sách bỏ qua'
    IgnoreRemoved = 'Đã bỏ mục khỏi danh sách bỏ qua'
    ExportTitle = 'Báo cáo và xuất'
    ExportSub = 'Xuất kết quả quét hiện tại để xem lại, lưu trữ và báo cáo'
    ExportHtmlCard = 'Báo cáo quét HTML'
    ExportHtmlDesc = 'Tóm tắt theo nhóm + chi tiết có thể thu gọn + cột căn cứ xác định [B2] + chế độ tối, chạy offline.'
    ExportCsvCard = 'Bảng CSV'
    ExportCsvDesc = '9 cột (có cột Căn cứ), mở trực tiếp bằng Excel, UTF-8 BOM.'
    ExportJsonCard = 'Dữ liệu JSON'
    ExportJsonDesc = 'tool / version / host / isAdmin / tóm tắt nhóm và các phát hiện (có trường source).'
    ExportHtmlBtn = 'Xuất HTML'
    ExportCsvBtn = 'Xuất CSV'
    ExportJsonBtn = 'Xuất JSON'
    ExportDiagCard = 'Gói chẩn đoán (để báo lỗi)'
    ExportDiagDesc = 'Gom phiên bản, thông tin hệ thống và nhật ký gần đây, đã ẩn tên người dùng. Không tải lên mạng.'
    ExportDiagBtn = 'Tạo gói chẩn đoán'
    ExportDone = 'Đã xuất: {0}'
    ExportNoData = 'Chưa có kết quả quét. Hãy quét trước.'
        NavSchedule = 'Quét tự động'
        NavTasks = 'Tác vụ'
        SideFoot2 = "Quét tự động chỉ đọc
Sao lưu trước khi xóa"
        G_Schedule = '[B3]'
        SchedTitle = 'Lịch quét tự động'
        SchedIntro = 'Chạy quét chỉ-đọc theo lịch và ghi báo cáo HTML cạnh script. Thao tác của tác vụ luôn là -Action scan, không bao giờ tự xóa gì.'
        TaskState = 'Trạng thái tác vụ'
        TaskKind = 'Thao tác'
        TaskReadOnly = 'chỉ quét'
        SchedFreq = 'Tần suất'
        SchedDay = 'Ngày trong tháng'
        SchedWeek = 'Thứ trong tuần'
        SchedTime = 'Giờ (HH:MM)'
        SchedTaskName = 'Tên tác vụ'
        SchedOtherUsers = 'Quét cả người dùng khác'
        SaveCfg = 'Lưu cấu hình'
        ApplyTask = 'Tạo / cập nhật tác vụ'
        DeleteTask = 'Xóa tác vụ'
        SchedSaved = 'Đã lưu cấu hình: {0}'
        SchedDeleted = 'Đã xóa tác vụ'
        SchedFail = 'Thao tác thất bại: {0}'
        SchedFolder = 'Mở thư mục cấu hình'
        G_Tasks = '[C4]'
        TaskSub = 'Dọn và khôi phục chạy nền; xong sẽ tự quay lại kết quả quét'
        TaskEmpty = 'Hiện không có tác vụ nào đang chạy.'
        Snapshots = 'Bản sao lưu'
        TaskDoneToast = 'Tác vụ xong: {0}'
        QuietOnlyScan = 'Đầu ra -Quiet chỉ dành cho quét; quét trong cửa sổ này cũng chỉ đọc'
        TasksTitle = 'Tác vụ'
        SchedCfgTitle = 'Cấu hình lịch quét'
        SettingsSchedLabel = 'Lịch quét tự động'
        SettingsSchedDesc = 'Đặt quét chỉ đọc theo tháng / tuần / ngày; báo cáo nằm cạnh script. Hành động tác vụ luôn là -Action scan.'
        SettingsSchedBtn = 'Mở cấu hình lịch'
        NavHealth = 'Kiểm tra sức khoẻ'
        HealthIntro = 'Ba bước: dọn cơ bản → dọn sâu → kiểm tra bảo mật. Quét trước, rồi xử lý từng bước.'
        HealthEmpty = 'Chưa quét — bấm “Bắt đầu kiểm tra”.'
        HealthRunBtn = 'Bắt đầu kiểm tra'
        HealthRescanBtn = 'Quét lại và kiểm tra'
        HealthCleanBtn = 'Dọn bước này'
        HealthStepSummary = '{0} mục · khoảng {1} MB · {2}'
        HealthRiskLow = 'Rủi ro thấp'
        HealthRiskMedium = 'Rủi ro trung bình'
        HealthRiskHigh = 'Rủi ro cao'
        HealthCleanable = 'dọn được {0} mục'
        HealthAuditOnly = 'chỉ kiểm tra, không tự dọn'
        HealthTitle = 'Báo cáo kiểm tra sức khoẻ'
        HealthBasic = 'Bước 1 · Dọn cơ bản'
        HealthDeep = 'Bước 2 · Dọn sâu'
        HealthAudit = 'Bước 3 · Kiểm tra bảo mật'
        HealthBasicDesc = 'Rủi ro thấp: thư mục rỗng, quy tắc tường lửa / mục tự khởi động / lối tắt hỏng, App Paths còn sót.'
        HealthDeepDesc = 'Rủi ro trung bình: sót lại sau gỡ cài đặt, registry của hãng, tiện ích trình duyệt, PATH / biến môi trường hỏng, sót lại Docker / WSL.'
        HealthAuditDesc = 'Rủi ro cao: IFEO, ngoại lệ Defender, native message, giao thức URL, scheduled task, dịch vụ, chứng thư root. Chỉ kiểm tra, không tự dọn.'
        HealthCleanSelected = 'Đã chọn {0} mục — xác nhận trong hộp thoại trước khi chạy'
        HealthNothing = 'Không có mục nào để dọn ở bước này.'
        NavSnapshots = 'Ảnh chụp'
        G_Snapshots = '[C4]'
        SnapTitle = 'So sánh ảnh chụp & hoàn tác'
        SnapIntro = 'So sánh trạng thái hệ thống trước/sau khi dọn, hoặc hoàn tác toàn bộ một lần dọn.'
        SnapEmpty = 'Chưa có ảnh chụp. Mỗi lần dọn sẽ tự tạo.'
        SnapDiffTitle = 'So sánh hai ảnh chụp gần nhất'
        SnapAdded = 'thêm {0} mục'
        SnapRemoved = 'mất {0} mục'
        SnapKept = 'giữ {0} mục'
        SnapSysChanged = 'trạng thái hệ thống đổi {0} mục'
        SnapListTitle = 'Tất cả ảnh chụp'
        SnapBatchTitle = 'Các lần dọn có thể hoàn tác'
        SnapBatchEmpty = 'Không có lần dọn nào để hoàn tác.'
        SnapRollback = 'Hoàn tác toàn bộ'
        SnapDelete = 'Xóa'
        SnapRollbackAsk = 'Hoàn tác toàn bộ {0}? Registry / scheduled task / PATH sẽ được khôi phục.'
        SnapRollbackDone = 'Hoàn tác xong: {0} thành công, {1} thất bại.'
    SettingsTitle = 'Cài đặt'
    SettingsSub = 'WinTrash-CN v{0} · nguồn gốc hasoftware/WinTrash (MIT)'
    LangLabel = 'Ngôn ngữ giao diện'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (cửa sổ sẽ mở lại sau khi áp dụng)'
    ApplyLang = 'Áp dụng và mở lại'
    AboutLabel = 'Phiên bản & cập nhật'
    AboutDesc = 'Bản hiện tại v{0} · Mặc định không mạng; chỉ truy vấn 1 lần khi bạn đồng ý rồi ngắt ngay'
    Disabled = 'Đã tắt'
    NavStar = '⭐ Tặng sao trên GitHub'
    BtnOpenRepo = 'Mở kho GitHub'
    BtnCheckUpdate = 'Kiểm tra cập nhật'
    UpdateChecking = 'Bản v{0} · Đang truy vấn GitHub Releases 1 lần (ngắt ngay sau khi xong)…'
    UpdateDownloading = 'Bản v{0} · Đang tải gói và kiểm tra SHA256 (ngắt mạng khi xong)…'
    UpdateCheckingToast = 'Đang truy vấn bản mới nhất một lần; sẽ ngắt mạng ngay khi xong…'
    UpdateDownloadingToast = 'Đang tải vào thư mục tạm; sẽ ngắt mạng ngay sau khi hoàn tất…'
    UpdCheckTitle = 'Kiểm tra cập nhật'
    UpdCheckBody = 'Chỉ khi bạn đồng ý, WinTrash mới gửi đúng 1 yêu cầu HTTPS chỉ-đọc tới api.github.com để tra phiên bản mới nhất (không gửi thông tin cá nhân). Kết nối được ngắt ngay sau khi tra và ứng dụng trở lại trạng thái ngoại tuyến. Bạn cũng có thể không truy vấn mà mở trang Releases bằng trình duyệt.'
    UpdBtnConsent = 'Cho phép kiểm tra online'
    UpdBtnOpenRel = 'Mở trang Releases'
    UpdBtnCancel = 'Hủy'
    UpdUpToDateTitle = 'Bạn đang dùng bản mới nhất'
    UpdUpToDateBody = 'Bản hiện tại v{0}; bản chính thức mới nhất trên GitHub là v{1}. Không cần cập nhật. Kết nối đã được ngắt.'
    UpdNoRelTitle = 'Không tìm thấy bản chính thức để so sánh'
    UpdNoRelBody = 'Thẻ phiên bản trả về không nhận dạng được. Kết nối đã đóng; bạn có thể xem trang Releases qua trình duyệt.'
    UpdBtnOk = 'Đã hiểu'
    UpdFoundTitle = 'Có phiên bản mới v{0}'
    UpdFoundBody = 'Bản bạn đang dùng là v{1}. Nội dung cập nhật bên dưới. Tải xuống chỉ giải nén vào thư mục tạm riêng sau khi kiểm tra SHA256, tuyệt đối không ghi đè tệp đang chạy; mạng được ngắt ngay khi tải xong.'
    UpdNoPkgHint = 'Lưu ý: Không tìm thấy gói zip đầy đủ WinTrash-CN-<phiên bản>.zip trong Release này (có thể là bản cũ tải lẻ). Hãy dùng nút Mở trang Releases.'
    UpdBtnDownload = 'Tải gói cập nhật'
    UpdBtnLater = 'Để sau'
    UpdFailTitle = 'Không thể hoàn tất kiểm tra cập nhật'
    UpdFailBody = 'Yêu cầu đã kết thúc và kết nối đã đóng. Có thể mạng không truy cập được GitHub, bị giới hạn API hoặc chưa có bản chính thức. Chi tiết: {0}'
    UpdDlFailTitle = 'Gói cập nhật chưa sẵn sàng'
    UpdDlFailBody = 'Không tệp chương trình nào bị thay đổi và kết nối đã đóng. Nguyên nhân: {0}'
    UpdDlDoneTitle = 'Gói cập nhật đã sẵn sàng (đạt SHA256)'
    UpdDlDoneBody = 'Đã qua kiểm tra SHA256 và giải nén vào thư mục tạm. Không tệp hiện có nào bị ghi đè. Hãy đóng phần mềm, chép 3 tệp giải nén (WinTrash.exe, WinTrash.Cli.exe, WinTrash.ps1) vào thư mục chương trình hiện tại để thay thế rồi mở lại. Vị trí:'
    UpdBtnOpenStage = 'Mở thư mục tạm'
    UpdBtnOpenCurDir = 'Mở thư mục chương trình hiện tại'
    UpdBtnClose = 'Đóng'
    StarTitle = 'Tặng sao cho WinTrash-CN trên GitHub'
    StarBody = 'Bước tiếp theo sẽ mở https://github.com/YukoZ1227/WinTrash-CN bằng trình duyệt mặc định. PowerShell không tự gửi yêu cầu mạng nào; chỉ có trình duyệt kết nối. Sau khi đăng nhập GitHub, nhấn Star ở góc trên bên phải trang để ủng hộ tác giả.'
    StarBtnOpen = 'Mở bằng trình duyệt'
    RepoOpenedToast = 'Đã mở trang GitHub bằng trình duyệt mặc định'
    UpdErrNoZip = 'Release này không có gói zip đầy đủ tương ứng'
    UpdErrNoSha = 'Thiếu giá trị SHA256 hợp lệ'
    UpdErrHash = 'SHA256 không khớp; tệp tải về đã bị hủy'
    AboutStatusFound = 'Bản v{0} · Có bản mới v{1} (nhấn Kiểm tra để xem lại)'
    UpdCurDirMissing = 'Không tìm thấy thư mục chương trình hiện tại'
    ScanBusyTitle = 'Đang quét…'
    ScanBusyPrep = 'Đang chuẩn bị các mô-đun quét…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = 'Đang dọn…'
    CleanBusyPrep = 'Đang chuẩn bị dọn…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = 'Dọn xong: {0} thành công, {1} lỗi · backup: {2}'
    CleanDoneMsg = 'Dọn xong: {0} thành công, {1} lỗi. Thư mục backup: {2} (xem cleanup.log)'
    ErrorToast = 'Thao tác thất bại: {0}'
    ElevateAsk = '{0} mục cần quyền Administrator; sẽ mở lại với quyền Administrator để tiếp tục.'
    ElevateFail = 'Không thể khởi động với quyền Administrator: {0}'
    ScanDoneToast = 'Quét xong: {0} mục · {1:N1} giây'
    NotRemovableTip = 'Chỉ báo cáo, không thể dọn'
    IgnoredHiddenTip = '{0} mục bị ẩn theo danh sách bỏ qua'
    AllCats = 'Tất cả'
    RestoreProgress = 'Đang khôi phục từ backup…'
    NavRules = 'Trình sửa quy tắc'
    VendorAll = 'Tất cả nhà cung cấp'
    RulesTitle = 'Trình sửa quy tắc'
    RulesSub = 'Tại đây bạn sửa quy tắc dọn "phần mềm Trung Quốc còn sót": chọn phần mềm bên trái, sửa điều kiện nhận biết và đường dẫn dọn bên phải, xong bấm "Lưu quy tắc".'
    RuleNotice = 'Sửa xong nhớ bấm "Lưu quy tắc" để có hiệu lực. Lưu chỉ ghi tệp quy tắc, không xóa tệp nào; "Chạy thử nhà cung cấp hiện tại" chỉ xem, không xóa.'
    RuleSave = 'Lưu quy tắc'
    RuleTest = 'Chạy thử (chỉ xem, không xóa)'
    RuleConvert = 'Chuyển sang v2 (hợp nhất)'
    RuleReload = 'Tải lại'
    RuleFieldId = 'ID nhà cung cấp (chữ/số, duy nhất)'
    RuleFieldDisplay = 'Tên hiển thị'
    RuleFieldPatterns = 'Cách nhận biết phần mềm còn cài (từ khóa, cách nhau bằng ;)'
    RuleFieldFolders = 'Thư mục đã cài (cách nhau bằng ;)'
    RuleFieldRegKeys = 'Vị trí registry (cách nhau bằng ;)'
    RuleColType = 'Loại'
    RuleColHive = 'Gốc registry'
    RuleColPath = 'Đường dẫn / đường dẫn tác vụ'
    RuleColName = 'Tên'
    RuleColSeverity = 'Mức độ'
    RuleColNote = 'Ghi chú'
    RuleNewVendor = 'Nhà cung cấp mới'
    RuleCloneVendor = 'Sao chép thành tùy chỉnh'
    RuleDeleteVendor = 'Xóa nhà cung cấp'
    RuleToggleVendor = 'Bật / tắt'
    RuleAddRow = 'Thêm một quy tắc'
    RuleDelRow = 'Xóa quy tắc đã chọn'
    RuleOriginBuiltin = 'Có sẵn'
    RuleOriginOverride = 'Ghi đè có sẵn'
    RuleOriginCustom = 'Tùy chỉnh'
    RuleOriginLegacy = 'Bản cũ chỉ đọc'
    RuleStateDisabled = 'Đã tắt'
    RuleSaved = 'Đã lưu quy tắc: {0} ({1} byte)'
    RuleSaveFail = 'Lưu thất bại: {0}'
    RuleConverted = 'Đã chuyển sang chế độ hợp nhất v2 (chưa lưu, hãy bấm Lưu)'
    RuleLegacyReadonly = 'Đây là tệp quy tắc phiên bản cũ (chỉ đọc). Hãy bấm "Chuyển sang v2 (hợp nhất)" trước, sau đó có thể sửa bình thường.'
    RuleVendorNeedId = 'Hãy nhập ID nhà cung cấp trước'
    RuleDeleteAsk = 'Xóa nhà cung cấp "{0}"? Chỉ có hiệu lực sau khi lưu.'
    RuleDeleteBuiltinAsk = '"{0}" là nhà cung cấp có sẵn, không thể xóa mà chỉ có thể tắt. Đánh dấu tắt và lưu?'
    RuleCopySuffix = 'bản sao'
    RuleTestPresent = 'Chạy thử: {0} khớp kiểm tra hiện diện (coi như đã cài, quét thường sẽ bỏ qua; dưới đây là kết quả hiện tại của từng quy tắc)'
    RuleTestAbsent = 'Chạy thử: {0} vắng mặt, khớp {1} / {2} quy tắc (chỉ đọc, không xóa gì):'
    RuleTestNoHit = 'Chạy thử: {0} vắng mặt, không có mục khớp'
    RuleTestNoVendor = 'Hãy chọn một nhà cung cấp ở bên trái trước'
    RuleTestHint = 'Bấm "Chạy thử (chỉ xem, không xóa)" để xem trước nhà cung cấp này sẽ trúng những mục nào (không xóa gì cả).'
    RuleTestHitMark = 'Khớp'
    RuleTestMissMark = 'Không khớp'
    RuleTestNoRules = 'Nhà cung cấp này chưa có quy tắc nào. Bấm "Thêm một quy tắc" rồi chạy thử lại.'
    RuleRestoreVendor = 'Khôi phục nhà cung cấp này'
    RuleRestored = 'Đã khôi phục "{0}" về quy tắc gốc (chưa lưu, hãy bấm "Lưu quy tắc")'
    RuleRestoreRemoveAsk = '"{0}" là nhà cung cấp mới tạo, không có quy tắc gốc để khôi phục. Xóa nhà cung cấp này?'
    RuleRestoreRemoved = 'Đã xóa nhà cung cấp mới "{0}"'
    RuleReloadAsk = 'Có thay đổi chưa lưu. Tải lại sẽ bỏ toàn bộ (kể cả nhà cung cấp mới). Vẫn tải lại?'
    RuleRowNeedSelect = 'Hãy bấm chọn một dòng quy tắc trong bảng bên dưới rồi mới xóa'
    RuleCloned = 'Đã sao chép thành quy tắc tùy chỉnh có thể sửa (chưa lưu, sửa xong bấm "Lưu quy tắc")'
    RuleBuiltinLocked = 'Đây là quy tắc có sẵn, chỉ xem không sửa được. Muốn sửa hãy bấm "Sao chép thành tùy chỉnh"; lỡ sửa sai thì bấm "Khôi phục nhà cung cấp này".'
    HealthAuditBtn = 'Chạy kiểm tra bảo mật'
    AuditIdle = 'Bấm "Chạy kiểm tra bảo mật" để xem mục tự khởi động (Run/RunOnce, thư mục khởi động, dịch vụ, tác vụ lên lịch); chỉ đọc, không mạng, không ghi vào kết quả quét.'
    AuditRunning = 'Đang kiểm tra bảo mật (chỉ đọc, ngân sách chữ ký tối đa 4 giây)...'
    BackupGovSummary = '{0} đợt sao lưu + {1} gói lưu trữ · tổng {2} MB (lưu trữ {3} MB)'
    BackupPolicy = 'Chính sách giữ: {0} đợt mới nhất và trong {1} ngày (thỏa một điều kiện là giữ; sửa BackupKeep / BackupDays trong wintrash.gui.json)'
    BackupSuggested = 'Đề nghị dọn'
    BackupRetained = 'Giữ lại'
    BackupBtnArchiveOld = 'Nén sao lưu cũ'
    BackupBtnDeleteOld = 'Xóa sao lưu cũ'
    BackupBtnMigrate = 'Xuất gói chuyển máy'
    BackupBtnArchiveOne = 'Lưu trữ thành zip'
    BackupBtnDeleteOne = 'Xóa'
    BackupIncludeBackups = 'Kèm cả sao lưu'
    BackupNoSuggested = 'Không có đợt sao lưu nào được đề nghị dọn'
    BackupArchiveOldAsk = 'Sẽ nén {0} đợt được đề nghị thành zip: {1}. Chỉ xóa thư mục gốc sau khi số mục khớp. Tiếp tục?'
    BackupDeleteOldAsk = 'Sẽ xóa {0} đợt được đề nghị ({1} MB) vào thùng rác. Tiếp tục?'
    BackupArchiveAsk = 'Nén đợt {0} thành {1}? Thư mục gốc sẽ bị xóa sau khi số mục zip khớp.'
    BackupArchiveBigAsk = 'Đợt này có {0} tệp / {1} MB (vượt 2GB hoặc 5000 tệp), nén có thể mất lâu. Tiếp tục?'
    BackupArchiveDone = 'Lưu trữ xong: {0} ({1} tệp, {2} mục zip)'
    BackupArchiveFail = 'Lưu trữ thất bại (giữ nguyên đợt gốc): {0}'
    BackupDeleteAsk = 'Xóa đợt sao lưu {0} ({1} MB)? Sẽ chuyển vào thùng rác.'
    BackupDeleteZipAsk = 'Xóa gói lưu trữ {0} ({1} MB)? Sẽ chuyển vào thùng rác.'
    BackupDeleteDone = 'Đã xóa: {0}'
    BackupDeleteFail = 'Xóa thất bại: {0}'
    BackupMigrateAsk = 'Xuất gói chuyển máy tới {0}? (chỉ xuất, không nhập)'
    BackupMigrateDone = 'Đã xuất gói chuyển máy: {0} ({1} tệp)'
    BackupMigrateFail = 'Xuất thất bại: {0}'
    BackupBusyTitle = 'Đang xử lý sao lưu...'
    BackupCleanTitle = 'Quản lý sao lưu'
    BackupZipSection = 'Gói lưu trữ (zip): hãy giải nén thủ công trước khi khôi phục'
    NavSpace = 'Phân tích dung lượng'
    SpaceTitle = 'Phân tích dung lượng ổ C:'
    SpaceIntro = 'Xem chỗ nào đang chiếm nhiều dung lượng trên ổ C:. Chỉ kiểm tra khi bạn bấm Bắt đầu phân tích, không tự xóa gì.'
    SpaceRunBtn = '↻ Bắt đầu phân tích'
    SpaceRunBtnAgain = '↻ Phân tích lại'
    SpaceCleanBtn = 'Dọn tệp cũ đã chọn'
    SpaceChkHint = 'Bấm vào thẻ ở trên để chọn nơi cần dọn; chỉ dọn tệp cũ trên 24 giờ không đụng đến.'
    SpaceIdle = 'Chưa kiểm tra. Bấm Bắt đầu phân tích để xem tệp nào chiếm dung lượng; bước này không xóa gì.'
    SpaceBusy = 'Đang kiểm tra các vị trí chiếm dung lượng trên ổ C:...'
    SpaceSummary = 'Đã kiểm tra {0} vị trí, tổng khoảng {1:N1} MB; trong đó {2:N1} MB ({3} tệp không đụng đến quá {4} giờ) có thể chọn dọn. Mất {5:N1} giây.'
    SpaceCatTitle = 'Những nơi đang chiếm dung lượng'
    SpaceTopTitle = '20 tệp lớn nhất'
    SpaceTopEmpty = 'Không tìm thấy tệp lớn.'
    SpaceTruncated = 'Đã dừng sớm để bạn không phải chờ lâu; dưới đây là kết quả tìm được.'
    SpaceCleanableTag = 'Có thể chọn dọn'
    SpaceReadOnlyTag = 'Chỉ xem dung lượng'
    SpaceHintTag = 'Chỉ nhắc nhở'
    SpaceCleanAsk = 'Dọn các tệp cũ trên 24 giờ này không? Bạn sẽ xác nhận thêm một lần, tệp đi vào Thùng rác nên vẫn có thể khôi phục.'
    SpaceCleanSelectOne = 'Hãy bấm chọn ít nhất một vị trí để dọn.'
    SpaceSelectAllBtn = 'Chọn tất cả có thể dọn'
    SpaceSelectNoneBtn = 'Bỏ chọn'
    SpaceNoOldFiles = 'Không có tệp cũ để dọn'
    SpaceImpactEmpty = 'Bấm "Bắt đầu phân tích" ở trên, rồi bấm vào thẻ để chọn nơi cần dọn; tác động trước khi dọn sẽ hiện ở đây.'
    SpaceImpactNone = 'Chưa chọn vị trí nào. Bấm vào thẻ ở trên để chọn nơi cần dọn; khung này sẽ hiện số tệp cũ sẽ dọn.'
    SpaceImpactRecycle = 'Chuyển vào Thùng rác'
    SpaceImpactHint = 'Chỉ dọn tệp cũ trên 24 giờ không đụng đến; tệp đang dùng sẽ bỏ qua và bạn sẽ xác nhận thêm một lần trước khi dọn.'
    SpaceCleanNothing = 'Không có tệp cũ trên 24 giờ trong mục đã chọn.'
    SpaceCleanToast = 'Đã tìm thấy {0} tệp (khoảng {1:N1} MB); hãy kiểm tra ở bước tiếp theo.'
    SpaceDisclaimer = 'Chỉ được chọn tệp cũ trên 24 giờ trong Tệp tạm của ứng dụng của tôi / Tệp tạm của Windows / Bản ghi ứng dụng bị lỗi. Không có nút xóa tất cả; luôn xác nhận trước và tệp đi vào Thùng rác.'
    AppxBtn = 'Kiểm tra Appx mồ côi'
    AppxTitle = 'Thư mục mồ côi UWP / Appx (chỉ đọc)'
    AppxRunning = 'Đang liệt kê gói Appx và thư mục mồ côi...'
    AppxOpenDir = 'Mở thư mục'
    AppxNone = 'Không có gói bên thứ ba hay thư mục mồ côi.'
    AppxOrphanTitle = 'Thư mục gói mồ côi (chỉ kiểm tra, không xóa)'
    AppxDisclaimer = 'Chỉ đọc tuyệt đối: không xóa gói hay thư mục; .vhdx chỉ gợi ý (có thể là dữ liệu WSL).'
    HealthAssocBtn = 'Phông chữ & Liên kết tệp'
    AssocTitle = 'Phông chữ & Liên kết tệp (chỉ đọc)'
    AssocSummary = 'Tìm thấy {0} gợi ý trong {1:N1}s; chỉ để tham khảo.'
    AssocDisclaimer = 'Chỉ đọc tuyệt đối: không sửa UserChoice, không xóa gì; liên kết hỏng chỉ là gợi ý.'
    AssocRunning = 'Đang kiểm tra phông chữ và liên kết tệp...'
    AssocNone = 'Không thấy đăng ký phông chữ hay liên kết tệp bị hỏng.'
    AssocTruncated = 'Chỉ hiển thị một phần kết quả (đạt giới hạn hoặc hết thời gian).'
}
$script:GuiCats['vi'] = @{
    'Path' = 'Mục PATH'
    'EnvVars' = 'Biến môi trường'
    'Folders' = 'Thư mục tàn dư'
    'Services' = 'Dịch vụ hệ thống'
    'Startup' = 'Mục khởi động'
    'Tasks' = 'Tác vụ lên lịch'
    'Uninstall' = 'Dư lượng gỡ cài đặt'
    'AppPaths' = 'App Paths'
    'Shortcuts' = 'Lối tắt'
    'Firewall' = 'Quy tắc firewall'
    'Defender' = 'Loại trừ Defender'
    'Certs' = 'Chứng thư'
    'IFEO' = 'Chiếm đoạt hình ảnh'
    'NativeMsg' = 'Thông báo native'
    'Protocols' = 'Giao thức URL'
    'VendorReg' = 'Registry nhà sản xuất'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = 'Tiện ích trình duyệt'
    'ShellExt' = 'Tiện ích Shell'
    'NetConfig' = 'Proxy mạng'
    'CnVendor' = 'Phần mềm Trung Quốc'
    'DevTrash' = 'Bộ nhớ đệm công cụ phát triển'
}
$script:GuiText['ru'] = @{
    Title = 'WinTrash-CN — набор инструментов очистки остатков Windows'
    Subtitle = 'Набор инструментов очистки остатков Windows'
    NavScan = 'Результаты сканирования'
    NavBackup = 'Бэкап и восстановление'
    NavIgnore = 'Список игнорирования'
    NavExport = 'Отчёты и экспорт'
    NavSettings = 'Настройки'
    SideFoot = "Сканирование только для чтения
        Обязательный бэкап перед удалением
        Один файл · без установки · офлайн по умолчанию"
    ElevateBtn = 'Перезапустить от имени администратора →'
    ScanTitle = 'Результаты сканирования'
    ScanStats = 'пунктов: {0} · ~{1} MB · сканирование заняло {2:N1} с'
    ScanStatsNone = 'Ещё не сканировалось'
    Rescan = '↻ Сканировать снова'
    ExportHtml = 'Экспорт HTML-отчёта'
    SearchHint = 'Поиск по имени, пути или основанию вывода…'
    SevAll = 'Все уровни'
    SevHigh = 'Высокий'
    SevMed = 'Средний'
    SevInfo = 'Инфо'
    SelectAll = 'Выбрать всё'
    SelectNone = 'Снять выделение'
    ColSev = 'Уровень'
    ColName = 'Имя'
    ColCat = 'Категория'
    ColTarget = 'Цель'
    ColSource = 'Источник'
    ColSize = 'Размер MB'
    ColKind = 'Способ удаления'
    SelStatus = 'выбрано {0} · ~{1} MB'
    ReadOnlyHint = 'Сканирование только для чтения; ничего не изменяется'
    CleanBtn = 'Очистить выбранное…'
    ImpactTitle = 'Предпросмотр воздействия перед очисткой'
    ImpactEmpty = "Пока ничего не выбрано.
        Отметьте пункты в списке;
        здесь будет сводка воздействия."
    ImpactSummary = 'Будет очищено {0} пунктов | ~{1} MB'
    ImpactCats = 'Категории'
    ImpactKinds = 'Способы удаления'
    ImpactAdminWarn = '⚠ {0} пунктов требуют прав администратора (службы / задачи / брандмауэр и т. д.)'
    ImpactNoAdmin = 'Права администратора не нужны'
    ImpactBig = 'Крупные пункты'
    ImpactBigWarn = '⚠ Крупные пункты (>1 ГБ, очистка может занять время): {0}'
    ImpactTrace = 'Основание для вывода (помогает решить, удалять ли)'
    ImpactTraceMore = '… ещё {0}, смотрите столбец «Источник»'
    ImpactBackup = 'Всё резервируется перед удалением: реестр экспортируется в .reg, папки/файлы — в корзину или каталог бэкапа, задачи — в XML.'
    ClearSel = 'Снять выделение'
    BackupClean = 'Бэкап и очистка…'
    ConfirmTitle = 'Очистить эти {0} пунктов?'
    ConfirmSummary = 'Будет очищено {0} пунктов | ~{1} MB. Проверьте список перед продолжением.'
    ConfirmMore = '… ещё {0}'
    ConfirmBackup = 'Расположение бэкапа:'
    ConfirmNote = 'Бэкап выполняется автоматически перед очисткой; папки и файлы отправляются в корзину, папки больше 4 ГБ — в каталог бэкапа. Отменить можно в любой момент в разделе «Бэкап и восстановление».'
    ScanBusyModuleElapsed = '[{0}/{1}] {2} · прошло {3:N0}с'
    ScanAdminSupplement = 'Дополнительное сканирование с правами администратора (Defender / IFEO)…'
    ConfirmRestorePoint = 'Создать точку восстановления системы перед очисткой (нужны права администратора, ~10–30 с)'
    RpFailToast = 'Точка восстановления не создана: {0} (очистка продолжается, резервная копия доступна)'
    RpCreatedToast = 'Точка восстановления системы создана'
    CtxIgnore = 'Игнорировать этот элемент'
    CtxOpenFolder = 'Открыть папку'
    CtxCopySource = 'Копировать источник'
    Cancel = 'Отмена'
    ConfirmClean = 'Подтвердить очистку'
    BackupTitle = 'Бэкап и восстановление'
    BackupSub = 'Каждая очистка создаёт каталог бэкапа; из него можно восстановить .reg / задачи / PATH'
    BackupEmpty = 'Каталогов бэкапа пока нет (WinTrashBackups пуст).'
    Restore = 'Восстановить'
    OpenDir = 'Открыть папку'
    BackupSubRow = '{0} файлов · {1} MB'
    RestoreAsk = "Восстановить из этого бэкапа (.reg / задачи / PATH)?
        {0}"
    RestoreTitle = 'Восстановление из бэкапа'
    RestoreDoneMsg = 'Восстановление завершено: успешно {0}, ошибок {1}. Пункты, отправленные в корзину, нужно восстановить из корзины Windows.'
    IgnoreTitle = 'Список игнорирования'
    IgnoreSub = 'Игнорируемые пункты никогда не появляются в результатах сканирования'
    IgnoreEmpty = 'Список игнорирования пуст.'
    IgnoreClear = 'Очистить список игнорирования'
    IgnoreRemove = 'Удалить'
    IgnoreCleared = 'Список игнорирования очищен'
    IgnoreRemoved = 'Пункт удалён из списка игнорирования'
    ExportTitle = 'Отчёты и экспорт'
    ExportSub = 'Экспорт текущих результатов сканирования для проверки, архива и отчётности'
    ExportHtmlCard = 'HTML-отчёт о сканировании'
    ExportHtmlDesc = 'Сводка по категориям + сворачиваемые подробности + столбец основания [B2] + тёмная тема, работает офлайн.'
    ExportCsvCard = 'Таблица CSV'
    ExportCsvDesc = '9 столбцов (с «Основанием»), открывается прямо в Excel, UTF-8 BOM.'
    ExportJsonCard = 'Данные JSON'
    ExportJsonDesc = 'tool / version / host / isAdmin / сводка по категориям и находки (с полем source).'
    ExportHtmlBtn = 'Экспорт HTML'
    ExportCsvBtn = 'Экспорт CSV'
    ExportJsonBtn = 'Экспорт JSON'
    ExportDiagCard = 'Диагностический пакет (для отчёта об ошибке)'
    ExportDiagDesc = 'Версия, сведения о системе и последние журналы со скрытыми именами пользователей. Ничего не отправляется.'
    ExportDiagBtn = 'Создать пакет'
    ExportDone = 'Экспортировано: {0}'
    ExportNoData = 'Результатов сканирования пока нет. Сначала выполните сканирование.'
        NavSchedule = 'Расписание'
        NavTasks = 'Задачи'
        SideFoot2 = "Планировщик — только чтение
Бэкап перед удалением"
        G_Schedule = '[B3]'
        SchedTitle = 'Расписание сканирования'
        SchedIntro = 'Запускает сканирование только-для-чтения по расписанию и пишет HTML-отчёт рядом со скриптом. Действие задачи всегда -Action scan, ничего не удаляется.'
        TaskState = 'Состояние задачи'
        TaskKind = 'Действие'
        TaskReadOnly = 'только сканирование'
        SchedFreq = 'Частота'
        SchedDay = 'День месяца'
        SchedWeek = 'День недели'
        SchedTime = 'Время (HH:MM)'
        SchedTaskName = 'Имя задачи'
        SchedOtherUsers = 'Сканировать других пользователей'
        SaveCfg = 'Сохранить настройки'
        ApplyTask = 'Создать / обновить задачу'
        DeleteTask = 'Удалить задачу'
        SchedSaved = 'Настройки сохранены: {0}'
        SchedDeleted = 'Задача удалена'
        SchedFail = 'Ошибка: {0}'
        SchedFolder = 'Открыть папку настроек'
        G_Tasks = '[C4]'
        TaskSub = 'Очистка и восстановление идут в фоне; по завершении окно вернётся к результатам'
        TaskEmpty = 'Сейчас ничего не выполняется.'
        Snapshots = 'Снимки бэкапа'
        TaskDoneToast = 'Задача завершена: {0}'
        QuietOnlyScan = 'Вывод -Quiet относится только к сканированию; сканирование здесь тоже только чтение'
        TasksTitle = 'Задачи'
        SchedCfgTitle = 'Настройки расписания'
        SettingsSchedLabel = 'Расписание автосканирования'
        SettingsSchedDesc = 'Сканирование только для чтения: ежемесячно / еженедельно / ежедневно; отчёт создаётся рядом со скриптом. Действие задачи всегда -Action scan.'
        SettingsSchedBtn = 'Открыть настройки расписания'
        NavHealth = 'Проверка состояния'
        HealthIntro = 'Три шага: базовая очистка → глубокая очистка → аудит безопасности. Сначала сканирование, затем шаг за шагом.'
        HealthEmpty = 'Ещё не сканировано — нажмите «Начать проверку».'
        HealthRunBtn = 'Начать проверку'
        HealthRescanBtn = 'Сканировать и проверить'
        HealthCleanBtn = 'Очистить этот шаг'
        HealthStepSummary = '{0} элементов · около {1} MB · {2}'
        HealthRiskLow = 'Низкий риск'
        HealthRiskMedium = 'Средний риск'
        HealthRiskHigh = 'Высокий риск'
        HealthCleanable = 'очищается {0}'
        HealthAuditOnly = 'только аудит, автоматически не удаляется'
        HealthTitle = 'Отчёт проверки состояния'
        HealthBasic = 'Шаг 1 · Базовая очистка'
        HealthDeep = 'Шаг 2 · Глубокая очистка'
        HealthAudit = 'Шаг 3 · Аудит безопасности'
        HealthBasicDesc = 'Низкий риск: пустые папки, битые правила брандмауэра / автозагрузки / ярлыки, остатки App Paths.'
        HealthDeepDesc = 'Средний риск: остатки после удаления программ, реестр вендоров, расширения браузеров, неверные PATH / переменные среды, остатки Docker / WSL.'
        HealthAuditDesc = 'Высокий риск: IFEO, исключения Defender, native-сообщения, URL-протоколы, задачи планировщика, службы, корневые сертификаты. Только аудит, автоматически не удаляется.'
        HealthCleanSelected = 'Выбрано {0} элементов — подтвердите в диалоге перед запуском'
        HealthNothing = 'В этом шаге нечего очищать.'
        NavSnapshots = 'Снимки'
        G_Snapshots = '[C4]'
        SnapTitle = 'Сравнение снимков и откат'
        SnapIntro = 'Сравните состояние системы до и после очистки или откатите очистку целиком.'
        SnapEmpty = 'Снимков пока нет. Они создаются при очистке.'
        SnapDiffTitle = 'Сравнение двух последних снимков'
        SnapAdded = 'добавлено {0}'
        SnapRemoved = 'пропало {0}'
        SnapKept = 'сохранено {0}'
        SnapSysChanged = 'изменений состояния системы {0}'
        SnapListTitle = 'Все снимки'
        SnapBatchTitle = 'Очистки, которые можно откатить'
        SnapBatchEmpty = 'Нет очисток для отката.'
        SnapRollback = 'Откатить всё'
        SnapDelete = 'Удалить'
        SnapRollbackAsk = 'Откатить очистку {0} целиком? Реестр / задачи / PATH будут восстановлены.'
        SnapRollbackDone = 'Откат завершён: {0} успешно, {1} с ошибкой.'
    SettingsTitle = 'Настройки'
    SettingsSub = 'WinTrash-CN v{0} · исходный проект hasoftware/WinTrash (MIT)'
    LangLabel = 'Язык интерфейса'
    LangDesc = '中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文 (окно переоткроется после применения)'
    ApplyLang = 'Применить и переоткрыть'
    AboutLabel = 'Версия и обновления'
    AboutDesc = 'Текущая версия v{0} · По умолчанию без сети; 1 запрос только с согласия, затем отключение'
    Disabled = 'Отключено'
    NavStar = '⭐ Поставить Star на GitHub'
    BtnOpenRepo = 'Открыть репозиторий'
    BtnCheckUpdate = 'Проверить обновления'
    UpdateChecking = 'Текущая v{0} · Запрос GitHub Releases (1 раз, затем сразу отключение)…'
    UpdateDownloading = 'Текущая v{0} · Загрузка пакета и проверка SHA256 (сеть отключится после)…'
    UpdateCheckingToast = 'Одноразовый запрос последней версии; сеть закроется сразу после…'
    UpdateDownloadingToast = 'Загрузка во временную папку; сеть закроется сразу после…'
    UpdCheckTitle = 'Проверка обновлений'
    UpdCheckBody = 'Только с вашего согласия WinTrash отправит ровно 1 запрос HTTPS только для чтения на api.github.com для проверки последней версии (без личных данных). Соединение закрывается сразу после запроса, программа снова полностью офлайн. Можно также не запрашивать сеть, а просто открыть страницу Releases в браузере.'
    UpdBtnConsent = 'Разрешить проверку'
    UpdBtnOpenRel = 'Открыть страницу Releases'
    UpdBtnCancel = 'Отмена'
    UpdUpToDateTitle = 'Установлена последняя версия'
    UpdUpToDateBody = 'Текущая версия v{0}; последняя стабильная версия на GitHub — v{1}. Обновление не требуется. Соединение закрыто.'
    UpdNoRelTitle = 'Стабильный релиз не найден'
    UpdNoRelBody = 'Тег версии репозитория не распознан. Соединение закрыто; можно открыть страницу Releases в браузере.'
    UpdBtnOk = 'Понятно'
    UpdFoundTitle = 'Доступна новая версия v{0}'
    UpdFoundBody = 'Ваша текущая версия — v{1}. Описание ниже. Загрузка лишь проверяет SHA256 и распаковывает пакет в отдельную временную папку и не перезаписывает запущенные файлы; сразу после загрузки сеть отключается.'
    UpdNoPkgHint = 'Примечание: в этом Release не найден архив WinTrash-CN-<версия>.zip (возможно, старый релиз с отдельными файлами). Скачайте вручную через страницу Releases.'
    UpdBtnDownload = 'Скачать пакет обновления'
    UpdBtnLater = 'Позже'
    UpdFailTitle = 'Не удалось проверить обновления'
    UpdFailBody = 'Запрос завершён, соединение закрыто. Возможно, GitHub недоступен в вашей сети, превышен лимит API или ещё нет стабильного релиза. Подробности: {0}'
    UpdDlFailTitle = 'Пакет обновления не готов'
    UpdDlFailBody = 'Никакие локальные файлы программы не изменены, сетевое соединение закрыто. Причина: {0}'
    UpdDlDoneTitle = 'Пакет обновления готов (SHA256 совпал)'
    UpdDlDoneBody = 'SHA256 проверен, архив распакован во временную папку. Существующие файлы не перезаписаны. Закройте программу, скопируйте 3 файла (WinTrash.exe, WinTrash.Cli.exe, WinTrash.ps1) в текущую папку программы с заменой и снова откройте её. Папка:'
    UpdBtnOpenStage = 'Открыть временную папку'
    UpdBtnOpenCurDir = 'Открыть текущую папку программы'
    UpdBtnClose = 'Закрыть'
    StarTitle = 'Поставить Star проекту на GitHub'
    StarBody = 'В браузере по умолчанию откроется https://github.com/YukoZ1227/WinTrash-CN . PowerShell сам не отправляет сетевых запросов — соединение делает только браузер. Войдите в GitHub и нажмите Star в правом верхнем углу страницы, чтобы поддержать автора.'
    StarBtnOpen = 'Открыть в браузере'
    RepoOpenedToast = 'Страница GitHub открыта в браузере по умолчанию'
    UpdErrNoZip = 'В Release нет подходящего полного zip-архива'
    UpdErrNoSha = 'Нет доступного значения SHA256'
    UpdErrHash = 'SHA256 не совпал; скачанный файл удалён'
    AboutStatusFound = 'Текущая v{0} · Найдена v{1} (нажмите Проверить, чтобы открыть снова)'
    UpdCurDirMissing = 'Не удалось найти текущую папку программы'
    ScanBusyTitle = 'Сканирование…'
    ScanBusyPrep = 'Подготовка модулей сканирования…'
    ScanBusyModule = '[{0}/{1}] {2} …'
    CleanBusyTitle = 'Очистка…'
    CleanBusyPrep = 'Подготовка очистки…'
    CleanBusyItem = '[{0}/{1}] {2}: {3}'
    CleanDoneToast = 'Очистка завершена: успешно {0}, ошибок {1} · бэкап: {2}'
    CleanDoneMsg = 'Очистка завершена: успешно {0}, ошибок {1}. Каталог бэкапа: {2} (см. cleanup.log)'
    ErrorToast = 'Операция не удалась: {0}'
    ElevateAsk = '{0} пунктов требуют прав администратора; окно будет открыто с правами администратора, чтобы продолжить.'
    ElevateFail = 'Не удалось запустить от имени администратора: {0}'
    ScanDoneToast = 'Сканирование завершено: {0} пунктов · {1:N1} с'
    NotRemovableTip = 'Только отчёт, очистить нельзя'
    IgnoredHiddenTip = 'Скрыто пунктов по списку игнорирования: {0}'
    AllCats = 'Все'
    RestoreProgress = 'Восстановление из бэкапа…'
    NavRules = 'Редактор правил'
    VendorAll = 'Все поставщики'
    RulesTitle = 'Редактор правил'
    RulesSub = 'Здесь настраиваются правила очистки «остатков китайского ПО»: выберите поставщика слева, измените условия обнаружения и пути очистки справа, затем нажмите «Сохранить правила».'
    RuleNotice = 'После правок нажмите «Сохранить правила», чтобы они вступили в силу. Сохранение пишет только файл правил и не удаляет файлы; «Проверить текущего поставщика» только проверяет.'
    RuleSave = 'Сохранить правила'
    RuleTest = 'Проверить (только просмотр)'
    RuleConvert = 'Преобразовать в v2 (объединение)'
    RuleReload = 'Перезагрузить'
    RuleFieldId = 'ID поставщика (латиница/цифры, уникальный)'
    RuleFieldDisplay = 'Отображаемое имя'
    RuleFieldPatterns = 'Как понять, что программа ещё установлена (ключевые слова через ;)'
    RuleFieldFolders = 'Папки установки (через ;)'
    RuleFieldRegKeys = 'Разделы реестра (через ;)'
    RuleColType = 'Тип'
    RuleColHive = 'Корень реестра'
    RuleColPath = 'Путь / путь задачи'
    RuleColName = 'Имя'
    RuleColSeverity = 'Важность'
    RuleColNote = 'Заметка'
    RuleNewVendor = 'Новый поставщик'
    RuleCloneVendor = 'Копировать как пользовательский'
    RuleDeleteVendor = 'Удалить поставщика'
    RuleToggleVendor = 'Включить / отключить'
    RuleAddRow = 'Добавить правило'
    RuleDelRow = 'Удалить выбранное правило'
    RuleOriginBuiltin = 'Встроенный'
    RuleOriginOverride = 'Переопределение'
    RuleOriginCustom = 'Пользовательский'
    RuleOriginLegacy = 'Старый (только чтение)'
    RuleStateDisabled = 'Отключён'
    RuleSaved = 'Правила сохранены: {0} ({1} байт)'
    RuleSaveFail = 'Ошибка сохранения: {0}'
    RuleConverted = 'Преобразовано в режим объединения v2 (не сохранено, нажмите Сохранить)'
    RuleLegacyReadonly = 'Это файл правил старого формата (только чтение). Сначала нажмите «Преобразовать в v2 (объединение)», после этого можно редактировать.'
    RuleVendorNeedId = 'Сначала укажите ID поставщика'
    RuleDeleteAsk = 'Удалить поставщика «{0}»? Изменение вступит в силу после сохранения.'
    RuleDeleteBuiltinAsk = '«{0}» — встроенный поставщик: его нельзя удалить, можно только отключить. Отключить и сохранить?'
    RuleCopySuffix = 'копия'
    RuleTestPresent = 'Тест: {0} обнаружен (считается установленным, обычная проверка его пропустит; ниже текущий результат по каждому правилу)'
    RuleTestAbsent = 'Тест: {0} отсутствует, совпадений {1} / {2} правил (только чтение, ничего не удаляется):'
    RuleTestNoHit = 'Тест: {0} отсутствует, совпадений нет'
    RuleTestNoVendor = 'Сначала выберите поставщика слева'
    RuleTestHint = 'Нажмите «Проверить (только просмотр)», чтобы увидеть, какие остатки найдёт этот поставщик (ничего не удаляется).'
    RuleTestHitMark = 'Совпадение'
    RuleTestMissMark = 'Нет'
    RuleTestNoRules = 'У этого поставщика ещё нет правил. Нажмите «Добавить правило» и повторите проверку.'
    RuleRestoreVendor = 'Восстановить поставщика'
    RuleRestored = '«{0}» восстановлен к исходным правилам (не сохранено, нажмите «Сохранить правила»)'
    RuleRestoreRemoveAsk = '«{0}» — новый поставщик, исходных правил для восстановления нет. Удалить его?'
    RuleRestoreRemoved = 'Новый поставщик «{0}» удалён'
    RuleReloadAsk = 'Есть несохранённые изменения. Перезагрузка отбросит их все (включая новых поставщиков). Перезагрузить?'
    RuleRowNeedSelect = 'Сначала выберите строку правила в таблице ниже, затем удаляйте'
    RuleCloned = 'Скопировано в редактируемое пользовательское правило (не сохранено; после правок нажмите «Сохранить правила»)'
    RuleBuiltinLocked = 'Это встроенное правило — только просмотр. Чтобы изменить, нажмите «Копировать как пользовательское»; если испортили — «Восстановить поставщика».'
    HealthAuditBtn = 'Запустить проверку безопасности'
    AuditIdle = 'Нажмите «Запустить проверку безопасности», чтобы проверить автозапуск (Run/RunOnce, папки автозагрузки, службы, задачи планировщика). Только чтение, без сети, результаты не записываются в сканирование.'
    AuditRunning = 'Выполняется проверка безопасности (только чтение, бюджет подписи до 4 с)...'
    BackupGovSummary = 'Резервных копий: {0}, архивов: {1} · всего {2} MB (архивы {3} MB)'
    BackupPolicy = 'Политика хранения: последние {0} копий и не старше {1} дней (достаточно одного условия; правьте BackupKeep / BackupDays в wintrash.gui.json)'
    BackupSuggested = 'Рекомендуется очистить'
    BackupRetained = 'Хранить'
    BackupBtnArchiveOld = 'Сжать старые копии'
    BackupBtnDeleteOld = 'Удалить старые копии'
    BackupBtnMigrate = 'Экспортировать пакет переноса'
    BackupBtnArchiveOne = 'Архивировать в zip'
    BackupBtnDeleteOne = 'Удалить'
    BackupIncludeBackups = 'Включить резервные копии'
    BackupNoSuggested = 'Нет копий, рекомендованных к очистке'
    BackupArchiveOldAsk = 'Архивировать {0} рекомендованных копий в zip: {1}. Исходные папки удаляются только после совпадения числа записей. Продолжить?'
    BackupDeleteOldAsk = 'Удалить {0} рекомендованных копий ({1} MB) в корзину. Продолжить?'
    BackupArchiveAsk = 'Архивировать копию {0} в {1}? Исходная папка удаляется после совпадения числа записей zip.'
    BackupArchiveBigAsk = 'В этой копии {0} файлов / {1} MB (более 2 ГБ или 5000 файлов), архивация может занять время. Продолжить?'
    BackupArchiveDone = 'Архив создан: {0} ({1} файлов, записей zip: {2})'
    BackupArchiveFail = 'Ошибка архивации (исходная копия сохранена): {0}'
    BackupDeleteAsk = 'Удалить резервную копию {0} ({1} MB)? Она будет перемещена в корзину.'
    BackupDeleteZipAsk = 'Удалить архив {0} ({1} MB)? Он будет перемещён в корзину.'
    BackupDeleteDone = 'Удалено: {0}'
    BackupDeleteFail = 'Ошибка удаления: {0}'
    BackupMigrateAsk = 'Экспортировать пакет переноса в {0}? (только экспорт, без импорта)'
    BackupMigrateDone = 'Пакет переноса экспортирован: {0} ({1} файлов)'
    BackupMigrateFail = 'Ошибка экспорта: {0}'
    BackupBusyTitle = 'Обработка резервных копий...'
    BackupCleanTitle = 'Управление копиями'
    BackupZipSection = 'Архивы zip (перед откатом распакуйте вручную)'
    NavSpace = 'Анализ диска'
    SpaceTitle = 'Анализ диска C:'
    SpaceIntro = 'Посмотрите, что занимает место на диске C:. Проверка запускается только по кнопке «Начать анализ»; ничего не удаляется автоматически.'
    SpaceRunBtn = '↻ Начать анализ'
    SpaceRunBtnAgain = '↻ Пересчитать'
    SpaceCleanBtn = 'Убрать выбранные старые файлы'
    SpaceChkHint = 'Щёлкните карточку выше, чтобы выбрать место уборки; убираются только файлы, не менявшиеся более 24 часов.'
    SpaceIdle = 'Ещё не проверяли. Нажмите «Начать анализ», чтобы увидеть, что занимает место; на этом шаге ничего не удаляется.'
    SpaceBusy = 'Проверяем, что занимает место на диске C:...'
    SpaceSummary = 'Проверено {0} мест, всего около {1:N1} МБ; из них {2:N1} МБ ({3} файлов старше {4} ч) можно выбрать для уборки. Заняло {5:N1} с.'
    SpaceCatTitle = 'Где занято место'
    SpaceTopTitle = '20 самых крупных файлов'
    SpaceTopEmpty = 'Крупных файлов не найдено.'
    SpaceTruncated = 'Чтобы не заставлять вас ждать, подсчёт остановлен раньше; ниже найденная часть результатов.'
    SpaceCleanableTag = 'Можно убрать'
    SpaceReadOnlyTag = 'Только размер'
    SpaceHintTag = 'Только подсказка'
    SpaceCleanAsk = 'Убрать эти старые файлы (старше 24 часов)? Перед удалением будет ещё подтверждение, файлы попадут в корзину и их можно восстановить.'
    SpaceCleanSelectOne = 'Щёлкните хотя бы одно место для уборки.'
    SpaceSelectAllBtn = 'Выбрать всё для уборки'
    SpaceSelectNoneBtn = 'Снять выбор'
    SpaceNoOldFiles = 'Нет старых файлов для уборки'
    SpaceImpactEmpty = 'Нажмите «Начать анализ» выше, затем щёлкните карточку, чтобы выбрать место уборки; здесь появится предпросмотр.'
    SpaceImpactNone = 'Пока ничего не выбрано. Щёлкните карточку выше, чтобы выбрать место уборки; здесь появится число старых файлов к уборке.'
    SpaceImpactRecycle = 'В корзину'
    SpaceImpactHint = 'Убираются только файлы старше 24 часов; используемые файлы пропускаются, перед уборкой будет ещё одно подтверждение.'
    SpaceCleanNothing = 'В выбранных пунктах нет файлов старше 24 часов.'
    SpaceCleanToast = 'Найдено {0} файлов (около {1:N1} МБ); проверьте их на следующем шаге.'
    SpaceDisclaimer = 'Выбирать можно только старые файлы (старше 24 часов) в «Временные файлы моих программ» / «Временные файлы Windows» / «Записи о сбоях программ». Нет удаления всё сразу: сначала подтверждение, затем корзина.'
    AppxBtn = 'Аудит сирот Appx'
    AppxTitle = 'Осиротевшие каталоги UWP / Appx (только чтение)'
    AppxRunning = 'Перечисление пакетов Appx и сирот...'
    AppxOpenDir = 'Открыть папку'
    AppxNone = 'Сторонних пакетов и сирот не найдено.'
    AppxOrphanTitle = 'Осиротевшие каталоги пакетов (только просмотр)'
    AppxDisclaimer = 'Строго только чтение: ничего не удаляется; .vhdx — только подсказка (возможно, данные WSL).'
    HealthAssocBtn = 'Шрифты и ассоциации'
    AssocTitle = 'Шрифты и ассоциации файлов (только чтение)'
    AssocSummary = 'Найдено {0} подсказок за {1:N1} с; только для ручной проверки.'
    AssocDisclaimer = 'Строго только чтение: UserChoice не изменяется, ничего не удаляется.'
    AssocRunning = 'Проверка шрифтов и ассоциаций...'
    AssocNone = 'Не найдено битых регистраций шрифтов или ассоциаций.'
    AssocTruncated = 'Показаны неполные результаты (достигнут предел или время).'
}
$script:GuiCats['ru'] = @{
    'Path' = 'Записи PATH'
    'EnvVars' = 'Переменные среды'
    'Folders' = 'Остаточные папки'
    'Services' = 'Системные службы'
    'Startup' = 'Элементы автозагрузки'
    'Tasks' = 'Задачи планировщика'
    'Uninstall' = 'Остатки после удаления'
    'AppPaths' = 'App Paths'
    'Shortcuts' = 'Ярлыки'
    'Firewall' = 'Правила брандмауэра'
    'Defender' = 'Исключения Defender'
    'Certs' = 'Сертификаты'
    'IFEO' = 'Подмена образов (IFEO)'
    'NativeMsg' = 'Нативные сообщения'
    'Protocols' = 'URL-протоколы'
    'VendorReg' = 'Реестр вендоров'
    'Docker' = 'Docker'
    'WSL' = 'WSL'
    'BrowserExt' = 'Расширения браузеров'
    'ShellExt' = 'Расширения оболочки'
    'NetConfig' = 'Прокси-остатки'
    'CnVendor' = 'Программы китайских поставщиков'
    'DevTrash' = 'Кэши инструментов разработки'
}

$script:GuiScanRunspaceScript = @'
param($ScriptPath, $Queue, $AdminSupplement)
try {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $Queue.Enqueue(@{ Type = 'progress'; Text = 'init' })
    . $ScriptPath
    $mods = @($scanModules)
    if ($AdminSupplement) { $mods = @($mods | Where-Object { $_.AdminExtra }) }
    $i = 0
    foreach ($m in $mods) {
        $i++
        $Queue.Enqueue(@{ Type = 'progress'; Index = $i; Total = $mods.Count; Name = [string]$m.Name; Elapsed = [double]$sw.Elapsed.TotalSeconds })
        try { & $m.Fn } catch { }
    }
    $sw.Stop()
    $list = New-Object 'System.Collections.Generic.List[object]'
    foreach ($f in @($script:findings)) {
        $list.Add(@{
            Category = [string]$f.Category
            Severity = [string]$f.Severity
            Name = [string]$f.Name
            Target = [string]$f.Target
            Detail = [string]$f.Detail
            SizeMB = [double]$f.SizeMB
            RemoveKind = [string]$f.RemoveKind
            RemoveData = $f.RemoveData
            Source = [string]$f.Source
            Vendor = [string]$f.Vendor
        })
    }
    if (-not $AdminSupplement) {
        try { Save-ScanHistoryAndDiff -Silent } catch { }
    }
    $Queue.Enqueue(@{ Type = 'scan-done'; Findings = @($list.ToArray()); Seconds = [double]$sw.Elapsed.TotalSeconds })
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

$script:GuiCleanRunspaceScript = @'
param($ScriptPath, $Lang, $Queue, $FindingsJson, $RestorePoint)
try {
    . $ScriptPath
    $items = @()
    if ($FindingsJson) {
        try { $items = @(ConvertFrom-Json -InputObject $FindingsJson) } catch { $items = @() }
    }
    $tbl = Get-LangTable -Code $Lang
    $Progress = {
        param($ev)
        $Queue.Enqueue($ev)
    }
    Remove-SelectedFindings -Selected $items -L $tbl -Progress $Progress -RestorePoint:([bool]$RestorePoint)
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

$script:GuiRestoreRunspaceScript = @'
param($ScriptPath, $Lang, $Queue, $Dir)
try {
    . $ScriptPath
    $Progress = {
        param($ev)
        $Queue.Enqueue($ev)
    }
    Invoke-GuiRestoreBackup -Dir $Dir -Progress $Progress
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

$script:GuiSnapshotRunspaceScript = @'
param($ScriptPath, $Lang, $Queue, $Dir)
try {
    . $ScriptPath
    $Progress = {
        param($ev)
        $Queue.Enqueue($ev)
    }
    $r = Invoke-BatchRollback -Dir $Dir -Progress $Progress
    $Queue.Enqueue(@{ Type = 'rollback-done'; Ok = [int]$r.Ok; Fail = [int]$r.Fail })
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

# [M2] 启动项安全审计后台 runspace（只读，不联网）
$script:GuiAuditRunspaceScript = @'
param($ScriptPath, $Lang, $Queue)
try {
    . $ScriptPath
    $r = Invoke-StartupAudit -BudgetSeconds 4.0
    $list = New-Object 'System.Collections.Generic.List[object]'
    foreach ($e in @($r.Results)) {
        $tags = New-Object 'System.Collections.Generic.List[object]'
        foreach ($tg in @($e.Tags)) {
            [void]$tags.Add(@{ Id = [string]$tg.Id; Detail = [string]$tg.Detail })
        }
        [void]$list.Add(@{
            Source = [string]$e.Source; Name = [string]$e.Name; Command = [string]$e.Command
            Executable = [string]$e.Executable; Tags = @($tags.ToArray())
        })
    }
    $Queue.Enqueue(@{
        Type = 'audit-done'; Total = [int]$r.Total; Tagged = [int]$r.Tagged; Elapsed = [double]$r.Elapsed
        Checked = [int]$r.SignatureChecked; Unchecked = [int]$r.SignatureUnchecked
        Results = @($list.ToArray())
    })
} catch {
    $Queue.Enqueue(@{ Type = 'audit-error'; Message = [string]$_.Exception.Message })
}
'@

# [M8] 备份治理后台 runspace：归档（先校验 zip 条目再删原目录）/ 删除（回收站）/ 迁移包
$script:GuiBackupRunspaceScript = @'
param($ScriptPath, $Root, $Queue, $Action, $PayloadJson)
try {
    . $ScriptPath
    $Progress = { param($ev) $Queue.Enqueue($ev) }
    $payload = $null
    try { $payload = ConvertFrom-Json -InputObject $PayloadJson } catch { $payload = $null }
    if ($Action -eq 'archive') {
        $dirs = @()
        if ($null -ne $payload -and $null -ne $payload.Dirs) { $dirs = @($payload.Dirs) }
        $ok = 0; $fail = 0; $last = ''; $files = 0; $entries = 0; $err = ''
        $okNames = New-Object 'System.Collections.Generic.List[string]'
        $lastName = ''
        foreach ($d in $dirs) {
            $r = Invoke-BackupArchive -BatchDir ([string]$d) -Progress $Progress
            if ([bool]$r.Ok) {
                $ok++
                $last = [string]$r.ZipPath
                $lastName = [string]$r.Name
                $files = [int]$r.Files
                $entries = [int]$r.Entries
                [void]$okNames.Add($lastName)
            } else {
                $fail++
                $err = [string]$r.Error
                if (-not $lastName) { $lastName = [string]$r.Name }
            }
        }
        if ($okNames.Count -gt 0) { $lastName = ($okNames.ToArray() -join ', ') }
        $Queue.Enqueue(@{
            Type = 'backup-op-done'; Action = 'archive'; Ok = $ok; Fail = $fail; Path = $last
            Name = $lastName; Files = $files; Entries = $entries; Error = $err
        })
    } elseif ($Action -eq 'delete') {
        $kind = 'batch'; $paths = @()
        if ($null -ne $payload) {
            if ($null -ne $payload.Kind) { $kind = [string]$payload.Kind }
            if ($null -ne $payload.Paths) { $paths = @($payload.Paths) }
        }
        $ok = 0; $fail = 0; $bytes = 0.0; $err = ''
        $okNames = New-Object 'System.Collections.Generic.List[string]'
        $lastName = ''
        foreach ($p in $paths) {
            $r = $null
            if ($kind -eq 'zip') { $r = Remove-BackupZip -Path ([string]$p) } else { $r = Remove-BackupBatch -Dir ([string]$p) }
            if ([bool]$r.Ok) {
                $ok++; $bytes += [double]$r.Bytes; $lastName = [string]$r.Name
                [void]$okNames.Add($lastName)
            } else {
                $fail++; $err = [string]$r.Error
                if (-not $lastName) { $lastName = [string]$r.Name }
            }
        }
        if ($okNames.Count -gt 0) { $lastName = ($okNames.ToArray() -join ', ') }
        $Queue.Enqueue(@{
            Type = 'backup-op-done'; Action = 'delete'; Ok = $ok; Fail = $fail; Path = $kind
            Name = $lastName; Bytes = $bytes; Files = 0; Entries = 0; Error = $err
        })
    } elseif ($Action -eq 'migrate') {
        $dest = ''; $include = $false
        if ($null -ne $payload) {
            if ($null -ne $payload.Dest) { $dest = [string]$payload.Dest }
            if ($null -ne $payload.IncludeBackups) { $include = [bool]$payload.IncludeBackups }
        }
        $r = $null
        if ($include) { $r = New-MigrationPackage -Root $Root -Dest $dest -IncludeBackups -Progress $Progress }
        else { $r = New-MigrationPackage -Root $Root -Dest $dest -Progress $Progress }
        $code = 0
        if ([bool]$r.Ok) { $code = 1 }
        $Queue.Enqueue(@{
            Type = 'backup-op-done'; Action = 'migrate'; Ok = $code; Fail = (1 - $code); Path = [string]$r.Path
            Name = (Split-Path -Leaf ([string]$r.Path)); Files = [int]$r.Files; Entries = 0; Error = [string]$r.Error
        })
    }
} catch {
    $Queue.Enqueue(@{ Type = 'error'; Message = [string]$_.Exception.Message })
}
'@

# [M1] 空间分析后台 runspace（只读统计，10 秒预算，独立于默认扫描）
$script:GuiSpaceRunspaceScript = @'
param($ScriptPath, $Lang, $Queue)
try {
    . $ScriptPath
    $L = Get-LangTable -Code $Lang
    $a = Get-SpaceAnalysis -BudgetSeconds 10.0 -TopN 20 -L $L
    $cats = New-Object 'System.Collections.Generic.List[object]'
    foreach ($c in @($a.Categories)) {
        [void]$cats.Add(@{
            Id = [string]$c.Id; Label = [string]$c.Label; Path = [string]$c.Path
            Cleanable = [bool]$c.Cleanable; HintOnly = [bool]$c.HintOnly
            Files = [int]$c.Files; SizeMB = [double]$c.SizeMB
            OldFiles = [int]$c.OldFiles; OldSizeMB = [double]$c.OldSizeMB
            Truncated = [bool]$c.Truncated
        })
    }
    $top = New-Object 'System.Collections.Generic.List[object]'
    foreach ($f in @($a.TopFiles)) {
        [void]$top.Add(@{
            Path = [string]$f.Path; SizeMB = [double]$f.SizeMB
            Category = [string]$f.Category; Cleanable = [bool]$f.Cleanable
        })
    }
    $Queue.Enqueue(@{
        Type = 'space-done'; Categories = @($cats.ToArray()); TopFiles = @($top.ToArray())
        TotalSizeMB = [double]$a.TotalSizeMB; CleanableSizeMB = [double]$a.CleanableSizeMB
        CleanableFiles = [int]$a.CleanableFiles; CleanHours = [int]$a.CleanHours
        Elapsed = [double]$a.Elapsed; Truncated = [bool]$a.Truncated
    })
} catch {
    $Queue.Enqueue(@{ Type = 'space-error'; Message = [string]$_.Exception.Message })
}
'@

# [M3] Appx 孤儿目录审计后台 runspace（只读，不删除）
$script:GuiAppxRunspaceScript = @'
param($ScriptPath, $Queue)
try {
    . $ScriptPath
    $r = Get-AppxPackages -AllUsers
    $pkgs = New-Object 'System.Collections.Generic.List[object]'
    foreach ($p in @($r.Packages)) {
        [void]$pkgs.Add(@{
            Name = [string]$p.Name; PackageFullName = [string]$p.PackageFullName
            PackageFamilyName = [string]$p.PackageFamilyName; Publisher = [string]$p.Publisher
            InstallLocation = [string]$p.InstallLocation; Installed = [bool]$p.Installed
            HasVhdx = [bool]$p.HasVhdx; VhdxPaths = @($p.VhdxPaths)
        })
    }
    $orph = New-Object 'System.Collections.Generic.List[object]'
    foreach ($o in @($r.OrphanDirs)) {
        [void]$orph.Add(@{ Name = [string]$o.Name; Path = [string]$o.Path; HasVhdx = [bool]$o.HasVhdx })
    }
    $Queue.Enqueue(@{
        Type = 'appx-done'; Admin = [bool]$r.Admin; Scope = [string]$r.Scope
        Degraded = [bool]$r.Degraded; DegradeReason = [string]$r.DegradeReason
        Total = [int]$r.Total; ThirdParty = [int]$r.ThirdParty; Whitelisted = [int]$r.Whitelisted
        Orphans = [int]$r.Orphans; Packages = @($pkgs.ToArray()); OrphanDirs = @($orph.ToArray())
        Errors = @($r.Errors); Elapsed = [double]$r.Elapsed
    })
} catch {
    $Queue.Enqueue(@{ Type = 'appx-error'; Message = [string]$_.Exception.Message })
}
'@

# [M5] 字体 / 文件关联只读审计后台 runspace（只读，不改写 UserChoice）
$script:GuiAssocRunspaceScript = @'
param($ScriptPath, $Queue)
try {
    . $ScriptPath
    $r = Get-AssocAudit
    $items = New-Object 'System.Collections.Generic.List[object]'
    $perKind = @{}
    foreach ($e in @($r.Entries)) {
        $k = [string]$e.Kind
        if (-not $perKind.ContainsKey($k)) { $perKind[$k] = 0 }
        if ([int]$perKind[$k] -ge 12) { continue }
        $perKind[$k] = [int]$perKind[$k] + 1
        [void]$items.Add(@{ Kind = [string]$e.Kind; Title = [string]$e.Title; Target = [string]$e.Target; Detail = [string]$e.Detail })
    }
    $Queue.Enqueue(@{
        Type = 'assoc-done'; Count = [int]$r.Count; Truncated = [bool]$r.Truncated
        Elapsed = [double]$r.Elapsed; Entries = @($items.ToArray())
        Scanned = $r.Scanned
    })
} catch {
    $Queue.Enqueue(@{ Type = 'assoc-error'; Message = [string]$_.Exception.Message })
}
'@

$script:GuiUpdateCheckRunspaceScript = @'
param($ScriptPath, $Queue)
try {
    . $ScriptPath
    $r = Get-WtLatestReleaseInfo -TimeoutSec 8
    $Queue.Enqueue(@{ Type = 'update-check-done'; Ok = [bool]$r.Ok; Release = $r.Release; Error = [string]$r.Error })
} catch {
    $Queue.Enqueue(@{ Type = 'update-check-done'; Ok = $false; Release = $null; Error = [string]$_.Exception.Message })
}
'@

$script:GuiUpdateDownloadRunspaceScript = @'
param($ScriptPath, $Queue, $ReleaseInfo, $DestBase)
try {
    . $ScriptPath
    $r = Save-WtReleaseZipUpdate -Release $ReleaseInfo -DestBase $DestBase -TimeoutSec 90
    $Queue.Enqueue(@{ Type = 'update-dl-done'; Ok = [bool]$r.Ok; Code = [string]$r.Code; Dir = [string]$r.Dir; ZipName = [string]$r.ZipName; Error = [string]$r.Error })
} catch {
    $Queue.Enqueue(@{ Type = 'update-dl-done'; Ok = $false; Code = 'Error'; Dir = ''; ZipName = ''; Error = [string]$_.Exception.Message })
}
'@

$script:GuiXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="WinTrash-CN" Width="1340" Height="820" MinWidth="1140" MinHeight="680"
        Background="#F3F5F7" WindowStartupLocation="CenterScreen"
        FontFamily="Segoe UI, Microsoft YaHei UI" FontSize="13"
        UseLayoutRounding="True" SnapsToDevicePixels="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style TargetType="DataGridColumnHeader">
      <Setter Property="Background" Value="#F8FAFB"/>
      <Setter Property="Foreground" Value="#69727D"/>
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="8,0,8,0"/>
      <Setter Property="BorderBrush" Value="#E3E7EC"/>
      <Setter Property="BorderThickness" Value="0,0,0,1"/>
      <Setter Property="HorizontalContentAlignment" Value="Left"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="DataGridColumnHeader">
            <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="{TemplateBinding VerticalContentAlignment}"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="DataGridCell">
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="#2A3138"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="DataGridCell">
            <Border Background="{TemplateBinding Background}" Padding="0">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="DataGridRow">
      <Setter Property="Background" Value="#FFFFFF"/>
      <Setter Property="BorderBrush" Value="#F0F3F5"/>
      <Setter Property="BorderThickness" Value="0,0,0,1"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="#F6F9FA"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="RuleGridRowStyle" TargetType="DataGridRow">
      <Setter Property="Background" Value="#FFFFFF"/>
      <Setter Property="BorderBrush" Value="#F0F3F5"/>
      <Setter Property="BorderThickness" Value="0,0,0,1"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="#EEF7F8"/>
        </Trigger>
        <Trigger Property="IsSelected" Value="True">
          <Setter Property="Background" Value="#BFE6E9"/>
          <Setter Property="Foreground" Value="#08464C"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="BtnStyle" TargetType="Button">
      <Setter Property="Height" Value="30"/>
      <Setter Property="Padding" Value="12,0"/>
      <Setter Property="Background" Value="#FFFFFF"/>
      <Setter Property="Foreground" Value="#2A3138"/>
      <Setter Property="BorderBrush" Value="#D6DDE5"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="7" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="BorderBrush" Value="#9CCDD0"/>
        </Trigger>
        <Trigger Property="IsEnabled" Value="False">
          <Setter Property="Opacity" Value="0.45"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="BtnSmallStyle" TargetType="Button" BasedOn="{StaticResource BtnStyle}">
      <Setter Property="Height" Value="28"/>
      <Setter Property="Padding" Value="10,0"/>
      <Setter Property="FontSize" Value="12"/>
    </Style>
    <Style x:Key="BtnPrimaryStyle" TargetType="Button" BasedOn="{StaticResource BtnStyle}">
      <Setter Property="Background" Value="#0D7A82"/>
      <Setter Property="Foreground" Value="#FFFFFF"/>
      <Setter Property="BorderBrush" Value="#0D7A82"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style x:Key="NavBtnStyle" TargetType="Button" BasedOn="{StaticResource BtnStyle}">
      <Setter Property="Height" Value="38"/>
      <Setter Property="Padding" Value="12,0"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Foreground" Value="#4B5763"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="HorizontalContentAlignment" Value="Left"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border Background="{TemplateBinding Background}" CornerRadius="8" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Left" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="InputBoxStyle" TargetType="TextBox">
      <Setter Property="Height" Value="30"/>
      <Setter Property="Padding" Value="10,0"/>
      <Setter Property="BorderBrush" Value="#D6DDE5"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Background" Value="#FFFFFF"/>
      <Setter Property="Foreground" Value="#2A3138"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="7">
              <ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="PillBtnStyle" TargetType="Button" BasedOn="{StaticResource BtnStyle}">
      <Setter Property="Height" Value="26"/>
      <Setter Property="Padding" Value="10,0"/>
      <Setter Property="FontSize" Value="11.5"/>
    </Style>
    <Style x:Key="GridStyle" TargetType="DataGrid">
      <Setter Property="AutoGenerateColumns" Value="False"/>
      <Setter Property="IsReadOnly" Value="False"/>
      <Setter Property="HeadersVisibility" Value="Column"/>
      <Setter Property="GridLinesVisibility" Value="Horizontal"/>
      <Setter Property="HorizontalGridLinesBrush" Value="#EEF1F4"/>
      <Setter Property="Background" Value="#FFFFFF"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="RowBackground" Value="#FFFFFF"/>
      <Setter Property="AlternatingRowBackground" Value="#FFFFFF"/>
      <Setter Property="SelectionUnit" Value="FullRow"/>
      <Setter Property="SelectionMode" Value="Extended"/>
      <Setter Property="CanUserAddRows" Value="False"/>
      <Setter Property="CanUserDeleteRows" Value="False"/>
      <Setter Property="CanUserReorderColumns" Value="False"/>
      <Setter Property="CanUserResizeRows" Value="False"/>
      <Setter Property="CanUserResizeColumns" Value="False"/>
      <Setter Property="CanUserSortColumns" Value="False"/>
      <Setter Property="RowHeaderWidth" Value="0"/>
      <Setter Property="ColumnHeaderHeight" Value="34"/>
      <Setter Property="RowHeight" Value="38"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="EnableRowVirtualization" Value="True"/>
      <Setter Property="VirtualizingPanel.IsVirtualizing" Value="True"/>
      <Setter Property="ScrollViewer.HorizontalScrollBarVisibility" Value="Auto"/>
      <Setter Property="ScrollViewer.CanContentScroll" Value="True"/>
      <Setter Property="Padding" Value="0"/>
    </Style>
    <Style x:Key="BarStyle" TargetType="ProgressBar">
      <Setter Property="Height" Value="7"/>
      <Setter Property="Background" Value="#E8EDF1"/>
      <Setter Property="Foreground" Value="#0D7A82"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ProgressBar">
            <Grid>
              <Border x:Name="PART_Track" Background="{TemplateBinding Background}" CornerRadius="4"/>
              <Border x:Name="PART_Indicator" Background="{TemplateBinding Foreground}" CornerRadius="4" HorizontalAlignment="Left"/>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Grid x:Name="Root">
    <Grid.RowDefinitions>
      <RowDefinition Height="42"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
    </Grid.RowDefinitions>
    <Border Grid.Row="0" Background="#FBFCFD" BorderBrush="#E3E7EC" BorderThickness="0,0,0,1">
      <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="14,0,0,0">
        <Border Width="22" Height="22" CornerRadius="6" Background="#0D7A82">
          <TextBlock Text="W" Foreground="White" FontWeight="Bold" FontSize="12" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <TextBlock Text="WinTrash-CN" FontWeight="SemiBold" FontSize="13" Margin="8,0,0,0" VerticalAlignment="Center"/>
        <Border Background="#E9EDF1" CornerRadius="9" Padding="7,2" Margin="8,0,0,0" VerticalAlignment="Center">
          <TextBlock x:Name="TxtVersion" Text="v1.7.0" FontSize="11" Foreground="#69727D"/>
        </Border>
        <TextBlock x:Name="TxtSubtitle" Text="" Foreground="#69727D" FontSize="12" Margin="8,0,0,0" VerticalAlignment="Center"/>
      </StackPanel>
    </Border>
    <Border x:Name="AdminBanner" Grid.Row="1" Background="#FDF1DF" BorderBrush="#F1DFC0" BorderThickness="0,0,0,1" Padding="16,7">
      <DockPanel LastChildFill="True">
        <Button x:Name="BtnElevate" DockPanel.Dock="Right" Style="{StaticResource BtnSmallStyle}" BorderBrush="#E2C28C" Foreground="#7A4A08" Background="#FFFFFF" Padding="10,4"/>
        <TextBlock x:Name="TxtAdminBanner" VerticalAlignment="Center" Foreground="#7A4A08" FontSize="12.5" TextTrimming="CharacterEllipsis"/>
      </DockPanel>
    </Border>
    <Grid Grid.Row="2">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="196"/>
        <ColumnDefinition Width="*"/>
        <ColumnDefinition x:Name="ImpactCol" Width="318"/>
      </Grid.ColumnDefinitions>
      <Border Grid.Column="0" Background="#EEF1F4" BorderBrush="#E3E7EC" BorderThickness="0,0,1,0">
        <DockPanel LastChildFill="True">
          <StackPanel DockPanel.Dock="Bottom" Margin="8,4,8,10">
            <Button x:Name="BtnStarRepo" Style="{StaticResource BtnStyle}" Padding="8,6" Margin="0,0,0,8" Cursor="Hand"/>
            <TextBlock x:Name="TxtSideFoot" Foreground="#69727D" FontSize="11" Margin="4,0,2,0" TextWrapping="Wrap"/>
          </StackPanel>
          <StackPanel Margin="8,12,8,8">
            <Button x:Name="NavScan" Tag="scan" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavTasks" Tag="tasks" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavHealth" Tag="health" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavBackup" Tag="backup" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavIgnore" Tag="ignore" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavRules" Tag="rules" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavSpace" Tag="space" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavExport" Tag="export" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavSchedule" Tag="schedule" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavSnapshots" Tag="snapshots" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
            <Button x:Name="NavSettings" Tag="settings" Style="{StaticResource NavBtnStyle}" Margin="0,0,0,3"/>
          </StackPanel>
        </DockPanel>
      </Border>
      <Grid Grid.Column="1">
        <Grid x:Name="ViewScan">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Grid Grid.Row="0" Margin="18,16,18,10">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel>
              <TextBlock x:Name="TxtScanTitle" FontSize="19" FontWeight="SemiBold"/>
              <TextBlock x:Name="TxtScanStats" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0"/>
            </StackPanel>
            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Top">
              <Button x:Name="BtnRescan" Style="{StaticResource BtnStyle}" Margin="0,0,8,0"/>
              <Button x:Name="BtnQuickHtml" Style="{StaticResource BtnStyle}"/>
            </StackPanel>
          </Grid>
          <WrapPanel x:Name="CatChips" Grid.Row="1" Margin="18,0,18,4"/>
          <Grid Grid.Row="2" Margin="18,0,18,10">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <Grid Grid.Column="0">
              <TextBox x:Name="TxtSearch" Style="{StaticResource InputBoxStyle}"/>
              <TextBlock x:Name="SearchHint" Foreground="#9AA4AE" Margin="11,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False" FontSize="12.5"/>
            </Grid>
            <ComboBox x:Name="CmbVendor" Grid.Column="1" Width="132" Height="30" Margin="8,0,0,0" FontSize="12.5" VerticalContentAlignment="Center"/>
            <ComboBox x:Name="CmbSev" Grid.Column="2" Width="112" Height="30" Margin="8,0,0,0" FontSize="12.5" VerticalContentAlignment="Center"/>
            <Button x:Name="BtnSelectAll" Grid.Column="3" Style="{StaticResource BtnSmallStyle}" Margin="8,0,0,0"/>
            <Button x:Name="BtnSelectNone" Grid.Column="4" Style="{StaticResource BtnSmallStyle}" Margin="6,0,0,0"/>
          </Grid>
          <Border Grid.Row="3" Margin="18,0,18,0" Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9">
            <DataGrid x:Name="ResultsGrid" Style="{StaticResource GridStyle}" AutoGenerateColumns="False" CanUserAddRows="False" IsReadOnly="False"/>
          </Border>
          <Grid Grid.Row="4" Margin="18,10,18,12">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
              <TextBlock x:Name="TxtSelStatus" FontWeight="SemiBold" FontSize="13" VerticalAlignment="Center"/>
              <TextBlock x:Name="TxtReadOnlyHint" Foreground="#69727D" FontSize="12" Margin="12,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <Button x:Name="BtnClean" Grid.Column="1" Style="{StaticResource BtnPrimaryStyle}"/>
          </Grid>
        </Grid>
        <Grid x:Name="ViewBackup" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <TextBlock x:Name="TxtBackupTitle" FontSize="19" FontWeight="SemiBold"/>
            <TextBlock x:Name="TxtBackupSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0"/>
          </StackPanel>
          <ScrollViewer Grid.Row="1" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="BackupList"/>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewIgnore" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <Grid Margin="18,16,18,10">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel>
              <TextBlock x:Name="TxtIgnoreTitle" FontSize="19" FontWeight="SemiBold"/>
              <TextBlock x:Name="TxtIgnoreSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0"/>
            </StackPanel>
            <Button x:Name="BtnIgnoreClear" Grid.Column="1" Style="{StaticResource BtnSmallStyle}" VerticalAlignment="Center"/>
          </Grid>
          <ScrollViewer Grid.Row="1" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="IgnoreList"/>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewRules" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <TextBlock x:Name="TxtRulesTitle" FontSize="19" FontWeight="SemiBold"/>
            <TextBlock x:Name="TxtRulesSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="820" HorizontalAlignment="Left"/>
            <TextBlock x:Name="TxtRuleNotice" Foreground="#8A5308" FontSize="12" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="820" HorizontalAlignment="Left"/>
            <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
              <Button x:Name="BtnRuleSave" Style="{StaticResource BtnPrimaryStyle}"/>
              <Button x:Name="BtnRuleTest" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
              <Button x:Name="BtnRuleConvert" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
              <Button x:Name="BtnRuleReload" Style="{StaticResource BtnSmallStyle}" Margin="8,0,0,0"/>
            </StackPanel>
          </StackPanel>
          <Grid Grid.Row="1" Margin="18,0,18,14">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="212"/>
              <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="6" Margin="0,0,12,0">
              <ListBox x:Name="RuleVendorList" BorderThickness="0" Background="Transparent" FontSize="12.5"/>
            </Border>
            <Grid Grid.Column="1">
              <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
              </Grid.RowDefinitions>
              <Border Grid.Row="0" Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="14,12">
                <Grid>
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="220"/>
                    <ColumnDefinition Width="*"/>
                  </Grid.ColumnDefinitions>
                  <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                  </Grid.RowDefinitions>
                  <TextBlock x:Name="TxtRuleFieldId" Grid.Row="0" Margin="0,0,10,6" VerticalAlignment="Center" FontSize="12.5"/>
                  <TextBox x:Name="TxtRuleVendorId" Grid.Row="0" Grid.Column="1" Style="{StaticResource InputBoxStyle}" Margin="0,0,0,6"/>
                  <TextBlock x:Name="TxtRuleFieldDisplay" Grid.Row="1" Margin="0,0,10,6" VerticalAlignment="Center" FontSize="12.5"/>
                  <TextBox x:Name="TxtRuleDisplay" Grid.Row="1" Grid.Column="1" Style="{StaticResource InputBoxStyle}" Margin="0,0,0,6"/>
                  <TextBlock x:Name="TxtRuleFieldPatterns" Grid.Row="2" Margin="0,0,10,6" VerticalAlignment="Center" FontSize="12.5"/>
                  <TextBox x:Name="TxtRulePatterns" Grid.Row="2" Grid.Column="1" Style="{StaticResource InputBoxStyle}" Margin="0,0,0,6"/>
                  <TextBlock x:Name="TxtRuleFieldFolders" Grid.Row="3" Margin="0,0,10,6" VerticalAlignment="Center" FontSize="12.5"/>
                  <TextBox x:Name="TxtRuleFolders" Grid.Row="3" Grid.Column="1" Style="{StaticResource InputBoxStyle}" Margin="0,0,0,6"/>
                  <TextBlock x:Name="TxtRuleFieldRegKeys" Grid.Row="4" Margin="0,0,10,0" VerticalAlignment="Center" FontSize="12.5"/>
                  <TextBox x:Name="TxtRuleRegKeys" Grid.Row="4" Grid.Column="1" Style="{StaticResource InputBoxStyle}"/>
                </Grid>
              </Border>
              <WrapPanel Grid.Row="1" Orientation="Horizontal" Margin="0,10,0,0">
                <Button x:Name="BtnRuleNewVendor" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
                <Button x:Name="BtnRuleCloneVendor" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
                <Button x:Name="BtnRuleDeleteVendor" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
                <Button x:Name="BtnRuleToggleVendor" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
                <Button x:Name="BtnRuleRestore" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
                <Button x:Name="BtnRuleAddRow" Style="{StaticResource BtnSmallStyle}" Margin="12,0,6,6"/>
                <Button x:Name="BtnRuleDelRow" Style="{StaticResource BtnSmallStyle}" Margin="0,0,6,6"/>
              </WrapPanel>
              <Border Grid.Row="2" Background="#F5F9FA" BorderBrush="#DCEEEE" BorderThickness="1" CornerRadius="8" Padding="12,9" Margin="0,0,0,8" MinHeight="36">
                <TextBlock x:Name="TxtRuleTestOut" FontSize="12" Foreground="#3F4A55" TextWrapping="Wrap" FontFamily="Consolas, Microsoft YaHei UI"/>
              </Border>
              <Border Grid.Row="3" Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9">
                <DataGrid x:Name="RuleGrid" Style="{StaticResource GridStyle}" RowStyle="{StaticResource RuleGridRowStyle}" AutoGenerateColumns="False" CanUserAddRows="False" IsReadOnly="False"/>
              </Border>
            </Grid>
          </Grid>
        </Grid>
        <Grid x:Name="ViewSpace" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <TextBlock x:Name="TxtSpaceTitle" FontSize="19" FontWeight="SemiBold"/>
            <TextBlock x:Name="TxtSpaceIntro" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="760" HorizontalAlignment="Left"/>
            <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
              <Button x:Name="BtnSpaceRun" Style="{StaticResource BtnPrimaryStyle}"/>
              <Button x:Name="BtnSpaceClean" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
              <Button x:Name="BtnSpaceSelectAll" Style="{StaticResource BtnSmallStyle}" Margin="16,0,0,0" VerticalAlignment="Center"/>
              <Button x:Name="BtnSpaceSelectNone" Style="{StaticResource BtnSmallStyle}" Margin="6,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <TextBlock x:Name="TxtSpaceChkHint" Foreground="#69727D" FontSize="12" Margin="0,8,0,0" TextWrapping="Wrap" MaxWidth="760" HorizontalAlignment="Left"/>
          </StackPanel>
          <TextBlock x:Name="TxtSpaceSummary" Grid.Row="1" Foreground="#0A5D63" FontSize="12.5" Margin="18,0,18,8" TextWrapping="Wrap"/>
          <ScrollViewer Grid.Row="2" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel>
              <TextBlock x:Name="TxtSpaceCatTitle" FontSize="14" FontWeight="SemiBold" Margin="0,0,0,6"/>
              <StackPanel x:Name="SpaceCatList"/>
              <TextBlock x:Name="TxtSpaceTopTitle" FontSize="14" FontWeight="SemiBold" Margin="0,14,0,6"/>
              <StackPanel x:Name="SpaceTopList"/>
              <TextBlock x:Name="TxtSpaceDisclaimer" Foreground="#8A5308" FontSize="12" Margin="0,12,0,0" TextWrapping="Wrap"/>
            </StackPanel>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewExport" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <TextBlock x:Name="TxtExportTitle" FontSize="19" FontWeight="SemiBold"/>
            <TextBlock x:Name="TxtExportSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0"/>
            <TextBlock x:Name="TxtExportInfo" Foreground="#0A5D63" FontSize="12" Margin="0,6,0,0"/>
          </StackPanel>
          <StackPanel Grid.Row="1" Margin="18,0,18,14">
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,13" Margin="0,0,0,10">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtExportHtmlCard" FontSize="14.5" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtExportHtmlDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="BtnExportHtml2" Grid.Column="1" Style="{StaticResource BtnStyle}" VerticalAlignment="Center" Margin="12,0,0,0"/>
              </Grid>
            </Border>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,13" Margin="0,0,0,10">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtExportCsvCard" FontSize="14.5" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtExportCsvDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="BtnExportCsv" Grid.Column="1" Style="{StaticResource BtnStyle}" VerticalAlignment="Center" Margin="12,0,0,0"/>
              </Grid>
            </Border>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,13" Margin="0,0,0,10">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtExportJsonCard" FontSize="14.5" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtExportJsonDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="BtnExportJson" Grid.Column="1" Style="{StaticResource BtnStyle}" VerticalAlignment="Center" Margin="12,0,0,0"/>
              </Grid>
            </Border>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,13" Margin="0,0,0,10">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtExportDiagCard" FontSize="14.5" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtExportDiagDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="BtnExportDiag" Grid.Column="1" Style="{StaticResource BtnStyle}" VerticalAlignment="Center" Margin="12,0,0,0"/>
              </Grid>
            </Border>
          </StackPanel>
        </Grid>
        <Grid x:Name="ViewTasks" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <StackPanel Orientation="Horizontal">
              <TextBlock x:Name="TxtTasksTitle" FontSize="19" FontWeight="SemiBold"/>
              <Border Background="#E2F2F3" CornerRadius="4" Padding="5,1" Margin="8,0,0,0" VerticalAlignment="Center">
                <TextBlock x:Name="TxtTasksTag" FontSize="10.5" FontWeight="SemiBold" Foreground="#0A5D63"/>
              </Border>
            </StackPanel>
            <TextBlock x:Name="TxtTasksSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap"/>
          </StackPanel>
          <ScrollViewer Grid.Row="1" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="TaskList"/>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewSchedule" Visibility="Collapsed">
          <ScrollViewer VerticalScrollBarVisibility="Auto">
            <StackPanel Margin="18,16,18,16">
              <StackPanel Orientation="Horizontal">
                <TextBlock x:Name="TxtSchedTitle" FontSize="19" FontWeight="SemiBold"/>
                <Border Background="#E2F2F3" CornerRadius="4" Padding="5,1" Margin="8,0,0,0" VerticalAlignment="Center">
                  <TextBlock x:Name="TxtSchedTag" FontSize="10.5" FontWeight="SemiBold" Foreground="#0A5D63"/>
                </Border>
              </StackPanel>
              <TextBlock x:Name="TxtSchedIntro" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="760" HorizontalAlignment="Left"/>

              <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,14" Margin="0,14,0,0">
                <Grid>
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                  </Grid.ColumnDefinitions>
                  <StackPanel>
                    <TextBlock x:Name="TxtSchedStateLabel" FontSize="14" FontWeight="SemiBold"/>
                    <TextBlock x:Name="TxtSchedState" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                  </StackPanel>
                  <Border Grid.Column="1" Background="#EEF1F4" CornerRadius="6" Padding="9,3" VerticalAlignment="Center">
                    <TextBlock x:Name="TxtSchedKind" FontSize="12" Foreground="#69727D"/>
                  </Border>
                </Grid>
              </Border>

              <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,14" Margin="0,10,0,0">
                <StackPanel>
                  <TextBlock x:Name="TxtSchedCfgTitle" FontSize="14" FontWeight="SemiBold"/>
                  <Grid Margin="0,10,0,0">
                    <Grid.ColumnDefinitions>
                      <ColumnDefinition Width="150"/>
                      <ColumnDefinition Width="*"/>
                    </Grid.ColumnDefinitions>
                    <Grid.RowDefinitions>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>
                    <TextBlock x:Name="TxtFreqLabel" Grid.Row="0" Margin="0,0,12,8" VerticalAlignment="Center" FontSize="12.5"/>
                    <ComboBox x:Name="CmbFreq" Grid.Row="0" Grid.Column="1" Width="200" Height="30" FontSize="12.5" HorizontalAlignment="Left" VerticalContentAlignment="Center"/>
                    <TextBlock x:Name="TxtDayLabel" Grid.Row="1" Margin="0,0,12,8" VerticalAlignment="Center" FontSize="12.5"/>
                    <ComboBox x:Name="CmbDay" Grid.Row="1" Grid.Column="1" Width="200" Height="30" FontSize="12.5" HorizontalAlignment="Left" VerticalContentAlignment="Center"/>
                    <TextBlock x:Name="TxtWeekLabel" Grid.Row="2" Margin="0,0,12,8" VerticalAlignment="Center" FontSize="12.5"/>
                    <ComboBox x:Name="CmbWeekday" Grid.Row="2" Grid.Column="1" Width="200" Height="30" FontSize="12.5" HorizontalAlignment="Left" VerticalContentAlignment="Center"/>
                    <TextBlock x:Name="TxtTimeLabel" Grid.Row="3" Margin="0,0,12,8" VerticalAlignment="Center" FontSize="12.5"/>
                    <StackPanel Grid.Row="3" Grid.Column="1" Orientation="Horizontal">
                      <TextBox x:Name="TxtSchedTime" Width="90" Height="30" FontSize="12.5" VerticalContentAlignment="Center"/>
                      <TextBlock x:Name="TxtTaskNameLabel" Margin="18,0,12,0" VerticalAlignment="Center" FontSize="12.5"/>
                      <TextBox x:Name="TxtSchedName" Width="220" Height="30" FontSize="12.5" VerticalContentAlignment="Center"/>
                    </StackPanel>
                    <TextBlock x:Name="TxtOtherLabel" Grid.Row="4" Margin="0,0,12,0" VerticalAlignment="Center" FontSize="12.5"/>
                    <CheckBox x:Name="ChkOtherUsers" Grid.Row="4" Grid.Column="1" VerticalAlignment="Center"/>
                  </Grid>
                  <StackPanel Orientation="Horizontal" Margin="0,14,0,0">
                    <Button x:Name="BtnSchedSave" Style="{StaticResource BtnPrimaryStyle}"/>
                    <Button x:Name="BtnSchedApply" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
                    <Button x:Name="BtnSchedDelete" Style="{StaticResource BtnSmallStyle}" Margin="8,0,0,0"/>
                    <Button x:Name="BtnSchedFolder" Style="{StaticResource BtnSmallStyle}" Margin="8,0,0,0"/>
                  </StackPanel>
                </StackPanel>
              </Border>
            </StackPanel>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewHealth" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <StackPanel Orientation="Horizontal">
              <TextBlock x:Name="TxtHealthTitle" FontSize="19" FontWeight="SemiBold"/>
              <Border Background="#E2F2F3" CornerRadius="4" Padding="5,1" Margin="8,0,0,0" VerticalAlignment="Center">
                <TextBlock x:Name="TxtHealthTag" FontSize="10.5" FontWeight="SemiBold" Foreground="#0A5D63"/>
              </Border>
            </StackPanel>
            <TextBlock x:Name="TxtHealthIntro" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="760" HorizontalAlignment="Left"/>
          </StackPanel>
          <StackPanel Grid.Row="1" Orientation="Horizontal" Margin="18,0,18,8">
            <Button x:Name="BtnHealthRun" Style="{StaticResource BtnPrimaryStyle}"/>
            <Button x:Name="BtnHealthRescan" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
            <Button x:Name="BtnHealthAudit" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
            <Button x:Name="BtnHealthAppx" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
            <Button x:Name="BtnHealthAssoc" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
          </StackPanel>
          <ScrollViewer Grid.Row="2" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel>
              <StackPanel x:Name="HealthScoreCard" Margin="0,0,0,10"/>
              <StackPanel x:Name="HealthList"/>
              <StackPanel Margin="0,14,0,0">
                <TextBlock x:Name="TxtAuditTitle" FontSize="14.5" FontWeight="SemiBold"/>
                <TextBlock x:Name="TxtAuditSummary" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <TextBlock x:Name="TxtAuditDisclaimer" Foreground="#8A5308" FontSize="12" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <StackPanel x:Name="AuditList" Margin="0,8,0,0"/>
              </StackPanel>
              <StackPanel Margin="0,14,0,0">
                <TextBlock x:Name="TxtAppxTitle" FontSize="14.5" FontWeight="SemiBold"/>
                <TextBlock x:Name="TxtAppxSummary" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <TextBlock x:Name="TxtAppxDisclaimer" Foreground="#8A5308" FontSize="12" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <StackPanel x:Name="AppxList" Margin="0,8,0,0"/>
              </StackPanel>
              <StackPanel Margin="0,14,0,0">
                <TextBlock x:Name="TxtAssocTitle" FontSize="14.5" FontWeight="SemiBold"/>
                <TextBlock x:Name="TxtAssocSummary" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <TextBlock x:Name="TxtAssocDisclaimer" Foreground="#8A5308" FontSize="12" Margin="0,5,0,0" TextWrapping="Wrap"/>
                <StackPanel x:Name="AssocList" Margin="0,8,0,0"/>
              </StackPanel>
            </StackPanel>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewSnapshot" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <StackPanel Margin="18,16,18,10">
            <StackPanel Orientation="Horizontal">
              <TextBlock x:Name="TxtSnapTitle" FontSize="19" FontWeight="SemiBold"/>
              <Border Background="#E2F2F3" CornerRadius="4" Padding="5,1" Margin="8,0,0,0" VerticalAlignment="Center">
                <TextBlock x:Name="TxtSnapTag" FontSize="10.5" FontWeight="SemiBold" Foreground="#0A5D63"/>
              </Border>
            </StackPanel>
            <TextBlock x:Name="TxtSnapIntro" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0" TextWrapping="Wrap" MaxWidth="760" HorizontalAlignment="Left"/>
          </StackPanel>
          <ScrollViewer Grid.Row="1" Margin="18,0,18,14" VerticalScrollBarVisibility="Auto">
            <StackPanel>
              <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,13" Margin="0,0,0,10">
                <StackPanel>
                  <TextBlock x:Name="TxtSnapDiffTitle" FontSize="14" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtSnapDiff" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
              </Border>
              <TextBlock x:Name="TxtSnapListTitle" FontSize="13.5" FontWeight="SemiBold" Margin="0,2,0,6"/>
              <StackPanel x:Name="SnapList"/>
              <TextBlock x:Name="TxtSnapBatchTitle" FontSize="13.5" FontWeight="SemiBold" Margin="0,14,0,6"/>
              <StackPanel x:Name="SnapBatchList"/>
            </StackPanel>
          </ScrollViewer>
        </Grid>
        <Grid x:Name="ViewSettings" Visibility="Collapsed">
          <StackPanel Margin="18,16,18,14">
            <TextBlock x:Name="TxtSettingsTitle" FontSize="19" FontWeight="SemiBold"/>
            <TextBlock x:Name="TxtSettingsSub" Foreground="#69727D" FontSize="12.5" Margin="0,5,0,0"/>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,14" Margin="0,14,0,0">
              <StackPanel>
                <TextBlock x:Name="TxtLangLabel" FontSize="14" FontWeight="SemiBold"/>
                <TextBlock x:Name="TxtLangDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
                  <ComboBox x:Name="CmbLang" Width="170" Height="30" FontSize="12.5" VerticalContentAlignment="Center"/>
                  <Button x:Name="BtnApplyLang" Style="{StaticResource BtnStyle}" Margin="8,0,0,0"/>
                </StackPanel>
              </StackPanel>
            </Border>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,14" Margin="0,10,0,0">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtSettingsSchedLabel" FontSize="14" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtSettingsSchedDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="BtnSettingsSched" Grid.Column="1" Style="{StaticResource BtnStyle}" VerticalAlignment="Center"/>
              </Grid>
            </Border>
            <Border Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1" CornerRadius="9" Padding="16,14" Margin="0,10,0,0">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock x:Name="TxtAboutLabel" FontSize="14" FontWeight="SemiBold"/>
                  <TextBlock x:Name="TxtAboutDesc" Foreground="#69727D" FontSize="12.5" Margin="0,4,0,0" TextWrapping="Wrap"/>
                </StackPanel>
                <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center" Margin="12,0,0,0">
                  <Button x:Name="BtnOpenRepo" Style="{StaticResource BtnStyle}" Padding="10,5" Margin="0,0,8,0" Cursor="Hand"/>
                  <Button x:Name="BtnCheckUpdate" Style="{StaticResource BtnPrimaryStyle}" Padding="12,5" Cursor="Hand"/>
                </StackPanel>
              </Grid>
            </Border>
          </StackPanel>
        </Grid>
      </Grid>
      <Border x:Name="ImpactPanel" Grid.Column="2" Background="#FFFFFF" BorderBrush="#E3E7EC" BorderThickness="1,0,0,0">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Border Grid.Row="0" BorderBrush="#EEF1F4" BorderThickness="0,0,0,1" Padding="16,14,16,10">
            <StackPanel Orientation="Horizontal">
              <TextBlock x:Name="TxtImpactTitle" FontSize="14.5" FontWeight="SemiBold"/>
              <Border Background="#E2F2F3" CornerRadius="4" Padding="5,1" Margin="8,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="B4" FontSize="10.5" FontWeight="SemiBold" Foreground="#0A5D63"/>
              </Border>
            </StackPanel>
          </Border>
          <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
            <StackPanel x:Name="ImpactBody" Margin="16,12"/>
          </ScrollViewer>
          <Border Grid.Row="2" BorderBrush="#EEF1F4" BorderThickness="0,1,0,0" Padding="16,12,16,14">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="8"/>
                <ColumnDefinition Width="*"/>
              </Grid.ColumnDefinitions>
              <Button x:Name="BtnImpactClear" Grid.Column="0" Style="{StaticResource BtnStyle}"/>
              <Button x:Name="BtnImpactClean" Grid.Column="2" Style="{StaticResource BtnPrimaryStyle}"/>
            </Grid>
          </Border>
        </Grid>
      </Border>
    </Grid>
    <Grid x:Name="BusyOverlay" Grid.RowSpan="3" Background="#66161E26" Visibility="Collapsed">
      <Border Width="460" Background="#FFFFFF" CornerRadius="11" Padding="22,20" VerticalAlignment="Center" HorizontalAlignment="Center">
        <StackPanel>
          <TextBlock x:Name="TxtBusyTitle" FontSize="15" FontWeight="SemiBold"/>
          <ProgressBar x:Name="BusyProgress" Style="{StaticResource BarStyle}" Margin="0,12,0,8"/>
          <TextBlock x:Name="TxtBusyLog" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" Foreground="#69727D" TextTrimming="CharacterEllipsis"/>
        </StackPanel>
      </Border>
    </Grid>
    <Grid x:Name="ConfirmOverlay" Grid.RowSpan="3" Background="#6B161E26" Visibility="Collapsed">
      <Border Width="480" Background="#FFFFFF" CornerRadius="11" Padding="22,20" VerticalAlignment="Center" HorizontalAlignment="Center">
        <StackPanel>
          <TextBlock x:Name="TxtConfirmTitle" FontSize="16" FontWeight="SemiBold"/>
          <TextBlock x:Name="TxtConfirmSummary" Margin="0,8,0,0" Foreground="#4B5763" FontSize="12.5" TextWrapping="Wrap"/>
          <Border Background="#F5F9FA" BorderBrush="#DCEEEE" BorderThickness="1" CornerRadius="8" Padding="12,10" Margin="0,10,0,0">
            <StackPanel>
              <TextBlock x:Name="TxtConfirmList" TextWrapping="Wrap" FontSize="12.5"/>
              <StackPanel Orientation="Horizontal" Margin="0,8,0,0">
                <TextBlock x:Name="TxtConfirmBackupLabel" Foreground="#69727D" FontSize="12"/>
                <TextBlock x:Name="TxtConfirmBackupPath" FontFamily="Consolas, Microsoft YaHei UI" FontSize="11.5" Foreground="#3F4A55" Margin="4,0,0,0"/>
              </StackPanel>
            </StackPanel>
          </Border>
          <TextBlock x:Name="TxtConfirmNote" Margin="0,8,0,0" Foreground="#4B5763" FontSize="12" TextWrapping="Wrap"/>
          <CheckBox x:Name="ChkRestorePoint" Margin="0,10,0,0" Foreground="#3F4A55" FontSize="12"/>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
            <Button x:Name="BtnCancelClean" Style="{StaticResource BtnStyle}" Margin="0,0,8,0"/>
            <Button x:Name="BtnConfirmClean" Style="{StaticResource BtnPrimaryStyle}"/>
          </StackPanel>
        </StackPanel>
      </Border>
    </Grid>
    <Grid x:Name="UpdateOverlay" Grid.RowSpan="3" Background="#6B161E26" Visibility="Collapsed">
      <Border Width="560" Background="#FFFFFF" CornerRadius="11" Padding="22,20" VerticalAlignment="Center" HorizontalAlignment="Center">
        <StackPanel>
          <TextBlock x:Name="TxtUpdDlgTitle" FontSize="16" FontWeight="SemiBold"/>
          <TextBlock x:Name="TxtUpdDlgBody" Margin="0,8,0,0" Foreground="#4B5763" FontSize="12.5" TextWrapping="Wrap"/>
          <Border x:Name="UpdNotesBox" Background="#F5F9FA" BorderBrush="#DCEEEE" BorderThickness="1" CornerRadius="8" Padding="12,10" Margin="0,10,0,0">
            <ScrollViewer MaxHeight="240" VerticalScrollBarVisibility="Auto">
              <TextBlock x:Name="TxtUpdDlgNotes" TextWrapping="Wrap" FontSize="12.5" Foreground="#2E3A45"/>
            </ScrollViewer>
          </Border>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
            <Button x:Name="BtnUpdDlgCancel" Style="{StaticResource BtnStyle}" Padding="12,6" Margin="0,0,8,0"/>
            <Button x:Name="BtnUpdDlgAlt" Style="{StaticResource BtnStyle}" Padding="12,6" Margin="0,0,8,0"/>
            <Button x:Name="BtnUpdDlgMain" Style="{StaticResource BtnPrimaryStyle}" Padding="12,6"/>
          </StackPanel>
        </StackPanel>
      </Border>
    </Grid>
    <Border x:Name="Toast" Grid.RowSpan="3" Background="#1F2937" CornerRadius="8" Padding="16,9" HorizontalAlignment="Center" VerticalAlignment="Bottom" Margin="0,0,0,30" Visibility="Collapsed">
      <TextBlock x:Name="TxtToast" Foreground="#FFFFFF" FontSize="12.5" TextWrapping="Wrap" MaxWidth="560"/>
    </Border>
  </Grid>
</Window>
'@

function Get-GuiLangText {
    param([string]$Lang)
    # [WinTrash-CN][B5] chưa có bản dịch cho ngôn ngữ này -> 'zh' -> 'en'
    $c = Get-LangCode -Code $Lang
    if ($c -and $script:GuiText.ContainsKey($c)) { return $script:GuiText[$c] }
    foreach ($fb in $script:LangFallbackChain) {
        if ($script:GuiText.ContainsKey($fb)) { return $script:GuiText[$fb] }
    }
    return $script:GuiText['en']
}

function Get-GuiFontStack {
    # [WinTrash-CN][B5] chọn font theo ngôn ngữ: Nhật (Meiryo/MS Gothic), Hàn (Malgun Gothic), Trung (YaHei/JhengHei)
    param([string]$Kind = 'ui')
    $lang = [string]$script:GuiLang
    $ui = 'Segoe UI, Microsoft YaHei UI'
    $mono = 'Consolas, Microsoft YaHei UI'
    switch ($lang) {
        'ja'    { $ui = 'Segoe UI, Meiryo UI, Yu Gothic UI, MS Gothic, Microsoft YaHei UI'; $mono = 'Consolas, MS Gothic, Yu Gothic UI, Microsoft YaHei UI' }
        'ko'    { $ui = 'Segoe UI, Malgun Gothic, Gulim, Microsoft YaHei UI'; $mono = 'Consolas, Malgun Gothic, Gulim, Microsoft YaHei UI' }
        'zh-TW' { $ui = 'Segoe UI, Microsoft JhengHei UI, Microsoft YaHei UI'; $mono = 'Consolas, Microsoft JhengHei UI, Microsoft YaHei UI' }
        'zh'    { $ui = 'Segoe UI, Microsoft YaHei UI'; $mono = 'Consolas, Microsoft YaHei UI' }
    }
    if ($Kind -eq 'mono') { return $mono }
    return $ui
}

function New-GuiBrush {
    param([string]$Hex)
    $c = [System.Windows.Media.ColorConverter]::ConvertFromString($Hex)
    return (New-Object System.Windows.Media.SolidColorBrush -ArgumentList $c)
}

function Set-GuiVisible {
    param($Element, [bool]$Visible)
    if ($null -eq $Element) { return }
    if ($Visible) { $Element.Visibility = [System.Windows.Visibility]::Visible } else { $Element.Visibility = [System.Windows.Visibility]::Collapsed }
}

function New-GuiText {
    param([string]$Text, [double]$Size = 12, [string]$Color = '#2A3138', [string]$Weight = 'Normal', [double]$Top = 0, [double]$Bottom = 0, [bool]$Wrap = $true, [string]$Font = '')
    if (-not $Font) { $Font = Get-GuiFontStack -Kind 'ui' }
    $tb = New-Object System.Windows.Controls.TextBlock
    $tb.Text = $Text
    $tb.FontSize = $Size
    $tb.Foreground = New-GuiBrush $Color
    if ($Weight -eq 'SemiBold') { $tb.FontWeight = [System.Windows.FontWeights]::SemiBold }
    elseif ($Weight -eq 'Bold') { $tb.FontWeight = [System.Windows.FontWeights]::Bold }
    $tb.Margin = [System.Windows.Thickness]::new(0, $Top, 0, $Bottom)
    if ($Wrap) { $tb.TextWrapping = [System.Windows.TextWrapping]::Wrap } else { $tb.TextWrapping = [System.Windows.TextWrapping]::NoWrap }
    $tb.FontFamily = New-Object System.Windows.Media.FontFamily -ArgumentList $Font
    return $tb
}

function New-GuiPill {
    param([string]$Text, [string]$Bg = '#EEF2F6', [string]$Fg = '#3D4854')
    $b = New-Object System.Windows.Controls.Border
    $b.Background = New-GuiBrush $Bg
    $b.CornerRadius = [System.Windows.CornerRadius]::new(10)
    $b.Padding = [System.Windows.Thickness]::new(8, 3, 8, 3)
    $b.Margin = [System.Windows.Thickness]::new(0, 0, 6, 6)
    $t = New-GuiText -Text $Text -Size 11.5 -Color $Fg -Wrap $false
    $b.Child = $t
    return $b
}

function New-GuiInfoBar {
    param([string]$Text, [string]$Bg, [string]$Fg, [string]$Border)
    $b = New-Object System.Windows.Controls.Border
    $b.Background = New-GuiBrush $Bg
    $b.BorderBrush = New-GuiBrush $Border
    $b.BorderThickness = [System.Windows.Thickness]::new(1)
    $b.CornerRadius = [System.Windows.CornerRadius]::new(7)
    $b.Padding = [System.Windows.Thickness]::new(10, 7, 10, 7)
    $b.Margin = [System.Windows.Thickness]::new(0, 6, 0, 0)
    $b.Child = New-GuiText -Text $Text -Size 12 -Color $Fg
    return $b
}

function New-GuiChip {
    param([string]$Text, [bool]$Active, [string]$Tag)
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $script:GuiWindow.FindResource('PillBtnStyle')
    $b.Content = $Text
    $b.Tag = $Tag
    $b.Margin = [System.Windows.Thickness]::new(0, 0, 6, 6)
    if ($Active) {
        $b.Background = New-GuiBrush '#E2F2F3'
        $b.Foreground = New-GuiBrush '#0A5D63'
        $b.BorderBrush = New-GuiBrush '#9CCDD0'
        $b.FontWeight = [System.Windows.FontWeights]::SemiBold
    } else {
        $b.Background = New-GuiBrush '#FFFFFF'
        $b.Foreground = New-GuiBrush '#3D4854'
        $b.BorderBrush = New-GuiBrush '#D6DDE5'
        $b.FontWeight = [System.Windows.FontWeights]::Normal
    }
    $b.Add_Click({
        param($s, $e)
        $tag = [string]$s.Tag
        if ($tag -eq '__all__') { $script:GuiFilterCat = '' } else { $script:GuiFilterCat = $tag }
        Update-GuiChips
        Update-GuiTable
    })
    return $b
}

function Start-GuiBackground {
    param([string]$ScriptText, [object[]]$Arguments)
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = [System.Threading.ApartmentState]::STA
    $rs.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript($ScriptText)
    foreach ($a in $Arguments) { [void]$ps.AddArgument($a) }
    $async = $ps.BeginInvoke()
    return @{ PS = $ps; Async = $async; RS = $rs; Type = '' }
}

function Stop-GuiJob {
    param($Job)
    if ($null -eq $Job) { return }
    try { if ($Job.PS) { $Job.PS.Stop() } } catch { }
    try { if ($Job.PS) { $Job.PS.Dispose() } } catch { }
    try { if ($Job.RS) { $Job.RS.Close(); $Job.RS.Dispose() } } catch { }
}

function Get-GuiLangLabel {
    param([string]$Cat)
    # [WinTrash-CN][B5] tra danh mục theo ngôn ngữ đang dùng, thiếu thì lùi 'en' rồi lùi tên gốc
    $t = $null
    if ($null -ne $script:GuiCats -and $script:GuiCats.ContainsKey($script:GuiLang)) { $t = $script:GuiCats[$script:GuiLang] }
    if ($null -eq $t -and $null -ne $script:GuiCats -and $script:GuiCats.ContainsKey('en')) { $t = $script:GuiCats['en'] }
    if ($null -ne $t -and $t.ContainsKey($Cat)) { return [string]$t[$Cat] }
    return $Cat
}

function Get-GuiKindLabel {
    param([string]$Kind)
    $L = $script:GuiLangTable
    if ($null -ne $L -and $null -ne $L.RemoveKinds) {
        if ($L.RemoveKinds.ContainsKey($Kind)) { return [string]$L.RemoveKinds[$Kind] }
    }
    return $Kind
}

function Get-GuiSelectedItems {
    $list = New-Object System.Collections.ArrayList
    foreach ($it in $script:GuiItems) {
        if ($it.IsSelected -and -not $it.Ignored) { [void]$list.Add($it) }
    }
    return $list
}

# ── 行模型：可绑定属性（WPF 绑定到 [pscustomobject] 是单向的） ──
# 说明：PSCustomObject 的属性没有 setter 也没有 INotifyPropertyChanged，
# Binding 可以读、可以写目标（CheckBox.IsChecked 会变），但 TwoWay 的回写永远不生效；
# 并且模板列里 DataGrid 的自动提交被 IsReadOnly=True 挡住，所以点勾选只动 UI 不动数据。
# 这里用 C# 类承载行数据：IsSelected / IsRemovable / RowTip / Ignored 由绑定回写，
# 其余列在扫描收尾时一次性写入，避免逐行通知的开销。
function Initialize-GuiRowModel {
    if ('WinTrash.GuiRow' -as [type]) { return $true }
    $src = @'
using System.ComponentModel;

namespace WinTrash {
    public class GuiRow : INotifyPropertyChanged {
        public event PropertyChangedEventHandler PropertyChanged;

        private bool _isSelected;
        private bool _isRemovable;
        private bool _ignored;
        private string _rowTip = "";

        public bool IsSelected {
            get { return _isSelected; }
            set { if (_isSelected != value) { _isSelected = value; Notify("IsSelected"); } }
        }
        public bool IsRemovable {
            get { return _isRemovable; }
            set { if (_isRemovable != value) { _isRemovable = value; Notify("IsRemovable"); } }
        }
        public bool Ignored {
            get { return _ignored; }
            set { if (_ignored != value) { _ignored = value; Notify("Ignored"); } }
        }
        public string RowTip {
            get { return _rowTip; }
            set { if (_rowTip != value) { _rowTip = value ?? ""; Notify("RowTip"); } }
        }

        public string Category { get; set; }
        public string Severity { get; set; }
        public string Name { get; set; }
        public string Target { get; set; }
        public string Detail { get; set; }
        public double SizeMB { get; set; }
        public string RemoveKind { get; set; }
        public object RemoveData { get; set; }
        public string Source { get; set; }
        public string Vendor { get; set; }
        public string Id { get; set; }
        public string CatLabel { get; set; }
        public string KindLabel { get; set; }
        public bool NeedsAdmin { get; set; }
        public string SizeText { get; set; }
        public string SevLabel { get; set; }
        public string SevBg { get; set; }
        public string SevFg { get; set; }

        private void Notify(string name) {
            PropertyChangedEventHandler h = PropertyChanged;
            if (h != null) { h(this, new PropertyChangedEventArgs(name)); }
        }
    }

    public class RuleRow {
        public string Type { get; set; }
        public string Hive { get; set; }
        public string Path { get; set; }
        public string Name { get; set; }
        public string Severity { get; set; }
        public string Note { get; set; }
    }
}
'@
    try { Add-Type -TypeDefinition $src -ErrorAction Stop } catch { }
    return [bool]('WinTrash.GuiRow' -as [type])
}

# 新建一行（C# 模型不可用时退回 PSCustomObject，保证扫描流程不因绑定类编译失败而中断）
function New-GuiRow {
    $t = 'WinTrash.GuiRow' -as [type]
    if ($null -ne $t) { return (New-Object $t.FullName) }
    return [pscustomobject]@{}
}

function Sync-GuiFindings {
    $script:findings = [System.Collections.Generic.List[object]]::new()
    foreach ($it in $script:GuiItems) {
        if ($it.Ignored) { continue }
        $f = [pscustomobject]@{
            Category = [string]$it.Category
            Severity = [string]$it.Severity
            Name = [string]$it.Name
            Target = [string]$it.Target
            Detail = [string]$it.Detail
            SizeMB = [double]$it.SizeMB
            RemoveKind = [string]$it.RemoveKind
            RemoveData = $it.RemoveData
            Source = [string]$it.Source
            Vendor = [string]$it.Vendor
        }
        $script:findings.Add($f)
    }
}

# ── [v1.9.0-fix] 提权续扫：缓存上次扫描结果，新实例直接载入，只补扫管理员专属模块 ──
function New-GuiRowFromFinding {
    param($Finding, [hashtable]$IgnoreHash, [hashtable]$T)
    $item = New-GuiRow
    $item.Category = [string]$Finding.Category
    $item.Severity = [string]$Finding.Severity
    $item.Name = [string]$Finding.Name
    $item.Target = [string]$Finding.Target
    $item.Detail = [string]$Finding.Detail
    $item.SizeMB = [double]$Finding.SizeMB
    $item.RemoveKind = [string]$Finding.RemoveKind
    $item.RemoveData = $Finding.RemoveData
    $item.Source = [string]$Finding.Source
    $item.Vendor = [string]$Finding.Vendor
    $item.Id = ([string]$Finding.Category + '|' + [string]$Finding.Name + '|' + [string]$Finding.Target)
    $item.IsSelected = $false
    $item.IsRemovable = ([string]$Finding.RemoveKind -ne 'None')
    $item.CatLabel = (Get-GuiLangLabel ([string]$Finding.Category))
    $item.KindLabel = (Get-GuiKindLabel ([string]$Finding.RemoveKind))
    $item.NeedsAdmin = [bool](Test-FindingNeedsAdmin -Finding $Finding)
    $item.SizeText = ([math]::Round([double]$Finding.SizeMB, 1)).ToString('0.#')
    $item.SevLabel = ''
    $item.SevBg = '#EEF2F6'
    $item.SevFg = '#4A5560'
    $item.RowTip = ''
    $item.Ignored = $false
    $sev = [string]$Finding.Severity
    if ($sev -eq 'High') {
        $item.SevLabel = $T.SevHigh
        $item.SevBg = '#FDE8EC'
        $item.SevFg = '#A3243D'
    } elseif ($sev -eq 'Medium') {
        $item.SevLabel = $T.SevMed
        $item.SevBg = '#FDF1DF'
        $item.SevFg = '#8A5308'
    } else {
        $item.SevLabel = $T.SevInfo
        $item.SevBg = '#EEF2F6'
        $item.SevFg = '#4A5560'
    }
    if (-not $item.IsRemovable) { $item.RowTip = $T.NotRemovableTip }
    if ($IgnoreHash.ContainsKey([string]$item.Id)) { $item.Ignored = $true }
    return $item
}

function Set-GuiItemsFromFindings {
    param([object[]]$Findings)
    $ignoreHash = @{}
    foreach ($id in @(Get-IgnoreList)) { $ignoreHash[[string]$id] = $true }
    $list = New-Object 'System.Collections.Generic.List[object]'
    foreach ($f in @($Findings)) {
        if ($null -eq $f) { continue }
        [void]$list.Add((New-GuiRowFromFinding -Finding $f -IgnoreHash $ignoreHash -T $script:GuiTextCur))
    }
    $script:GuiItems = $list
}

function Merge-GuiFindings {
    param([object[]]$Findings)
    $have = @{}
    foreach ($it in $script:GuiItems) { $have[[string]$it.Id] = $true }
    $ignoreHash = @{}
    foreach ($id in @(Get-IgnoreList)) { $ignoreHash[[string]$id] = $true }
    $added = 0
    foreach ($f in @($Findings)) {
        if ($null -eq $f) { continue }
        $row = New-GuiRowFromFinding -Finding $f -IgnoreHash $ignoreHash -T $script:GuiTextCur
        if (-not $have.ContainsKey([string]$row.Id)) {
            [void]$script:GuiItems.Add($row)
            $have[[string]$row.Id] = $true
            $added++
        }
    }
    return $added
}

function Restore-GuiFilterPrefs {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $gp = Get-GuiPrefs
    $script:GuiFilterCat = ''
    $wantCat = [string]$gp.Category
    if ($wantCat) {
        foreach ($it in $script:GuiItems) { if ([string]$it.Category -eq $wantCat -and -not $it.Ignored) { $script:GuiFilterCat = $wantCat; break } }
    }
    $script:GuiFilterSev = ''
    $script:GuiFilterVendor = ''
    $sevIdx = [int]$gp.Severity
    if ($sevIdx -lt 0 -or $sevIdx -gt 3) { $sevIdx = 0 }
    $refs['CmbSev'].SelectedIndex = $sevIdx
    $refs['TxtSearch'].Text = [string]$gp.Search
    $script:GuiSearch = ([string]$gp.Search).Trim().ToLowerInvariant()
    $script:GuiSortKey = ''
    $script:GuiSortAsc = $true
    try { foreach ($c in $refs['ResultsGrid'].Columns) { $c.SortDirection = $null } } catch { }
}

function Save-GuiScanCacheForElevate {
    # 已完成的扫描结果写入临时缓存并通过环境变量传给提权后的新实例；未扫描完 / 无结果返回 ''
    param([bool]$IncludeSelection = $true)
    if (-not $script:GuiScanned -or $null -eq $script:GuiItems) { return '' }
    if ($null -ne $script:GuiJob) { return '' }
    try {
        $list = New-Object 'System.Collections.Generic.List[object]'
        foreach ($it in $script:GuiItems) {
            $list.Add([pscustomobject]@{
                Category = [string]$it.Category
                Severity = [string]$it.Severity
                Name = [string]$it.Name
                Target = [string]$it.Target
                Detail = [string]$it.Detail
                SizeMB = [double]$it.SizeMB
                RemoveKind = [string]$it.RemoveKind
                RemoveData = $it.RemoveData
                Source = [string]$it.Source
                Vendor = [string]$it.Vendor
            })
        }
        $selIds = @()
        if ($IncludeSelection) {
            foreach ($it in $script:GuiItems) { if ($it.IsSelected) { $selIds += [string]$it.Id } }
        }
        $obj = [pscustomobject]@{
            Version = 1
            SavedAt = (Get-Date).ToString('o')
            Elapsed = [double]$script:GuiScanElapsed
            SelectedIds = @($selIds)
            Findings = @($list.ToArray())
        }
        $file = Join-Path ([IO.Path]::GetTempPath()) ('wintrash-gui-cache-' + [guid]::NewGuid().ToString('N') + '.json')
        ($obj | ConvertTo-Json -Depth 8 -Compress) | Set-Content -LiteralPath $file -Encoding UTF8
        $env:WINTRASH_GUI_CACHE = $file
        return $file
    } catch {
        return ''
    }
}

function Import-GuiScanCache {
    param([string]$Path)
    $raw = $null
    try { $raw = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $raw = $null }
    try { Remove-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue } catch { }
    $script:GuiCacheFile = ''
    if ($null -eq $raw) { return $false }
    try {
        $arr = @($raw.Findings | Where-Object { $null -ne $_ })
        Set-GuiItemsFromFindings -Findings $arr
        $script:GuiScanElapsed = [double]$raw.Elapsed
        $script:GuiCacheSelectedIds = @($raw.SelectedIds | Where-Object { $_ })
        if (@($script:GuiCacheSelectedIds).Count -gt 0) {
            $selHash = @{}
            foreach ($id in $script:GuiCacheSelectedIds) { $selHash[[string]$id] = $true }
            foreach ($it in $script:GuiItems) {
                if ($it.IsRemovable -and $selHash.ContainsKey([string]$it.Id)) { $it.IsSelected = $true }
            }
        }
        $script:GuiScanned = $true
        Restore-GuiFilterPrefs
        Update-GuiVendorFilter
        Update-GuiChips
        Update-GuiTable
        Update-GuiSelection
        Update-GuiScanStats
        return $true
    } catch {
        return $false
    }
}

function Start-GuiAdminSupplementScan {
    # 提权后只补扫 AdminExtra 模块（Defender / IFEO），其余结果直接沿用缓存
    if (-not (Test-IsAdmin)) { Start-GuiScan; return }
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $script:GuiScanProg = $null
    Set-GuiBusy -Visible $true -Title $T.ScanBusyTitle -Log $T.ScanAdminSupplement
    $job = Start-GuiBackground -ScriptText $script:GuiScanRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue, $true)
    $job.Type = 'scan-admin'
    $script:GuiJob = $job
}

function Update-GuiScanProgressLive {
    # 计时器每 120ms 调用一次：模块耗时按真实时间平滑刷新，而不是只在模块切换时跳一下
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    if ($null -eq $script:GuiScanProg) { return }
    if ($null -eq $script:GuiJob) { return }
    $jt = [string]$script:GuiJob.Type
    if ($jt -ne 'scan' -and $jt -ne 'scan-admin') { return }
    $T = $script:GuiTextCur
    $fmt = [string]$T.ScanBusyModuleElapsed
    if ([string]::IsNullOrEmpty($fmt)) { return }
    $p = $script:GuiScanProg
    $elapsed = [double]$p.Base + ([DateTime]::UtcNow - [DateTime]$p.At).TotalSeconds
    $refs['TxtBusyLog'].Text = ($fmt -f [int]$p.Index, [int]$p.Total, [string]$p.Name, $elapsed)
}

function Update-GuiChips {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['CatChips']
    $panel.Children.Clear()
    $T = $script:GuiTextCur
    $counts = @{}
    $labels = @{}
    $total = 0
    foreach ($it in $script:GuiItems) {
        if ($it.Ignored) { continue }
        $c = [string]$it.Category
        if (-not $counts.ContainsKey($c)) { $counts[$c] = 0; $labels[$c] = [string]$it.CatLabel }
        $counts[$c] = $counts[$c] + 1
        $total++
    }
    [void]$panel.Children.Add((New-GuiChip -Text ($T.AllCats + ' ' + $total) -Active ($script:GuiFilterCat -eq '') -Tag '__all__'))
    foreach ($en in ($counts.GetEnumerator() | Sort-Object @{Expression = { $_.Value }; Descending = $true }, @{Expression = { $_.Key }; Descending = $false })) {
        $cat = [string]$en.Key
        $lbl = [string]$labels[$cat]
        [void]$panel.Children.Add((New-GuiChip -Text ($lbl + ' ' + [string]$en.Value) -Active ($script:GuiFilterCat -eq $cat) -Tag $cat))
    }
}

function Update-GuiVendorFilter {
    # [M10] 结果工具栏厂商下拉：全部厂商 + 当前结果中出现的厂商；每次新扫描重置为全部（不写偏好）
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $cmb = $refs['CmbVendor']
    if ($null -eq $cmb) { return }
    $T = $script:GuiTextCur
    $names = [System.Collections.Generic.List[string]]::new()
    foreach ($it in $script:GuiItems) {
        if ($it.Ignored) { continue }
        $v = [string]$it.Vendor
        if ($v -and -not $names.Contains($v)) { [void]$names.Add($v) }
    }
    $sug = @($names.ToArray() | Sort-Object)
    $want = [string]$script:GuiFilterVendor
    if ($want -and -not ($sug -contains $want)) { $want = ''; $script:GuiFilterVendor = '' }
    $script:GuiVendorLoading = $true
    try {
        $cmb.Items.Clear()
        $all = New-Object System.Windows.Controls.ComboBoxItem
        $all.Content = [string]$T.VendorAll
        $all.Tag = ''
        [void]$cmb.Items.Add($all)
        $sel = 0
        $i = 1
        foreach ($v in $sug) {
            $ci = New-Object System.Windows.Controls.ComboBoxItem
            $ci.Content = $v
            $ci.Tag = $v
            [void]$cmb.Items.Add($ci)
            if ($v -eq $want) { $sel = $i }
            $i++
        }
        $cmb.SelectedIndex = $sel
    } finally { $script:GuiVendorLoading = $false }
}

function Update-GuiTable {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $grid = $refs['ResultsGrid']
    $filtered = New-Object 'System.Collections.Generic.List[object]'
    foreach ($it in $script:GuiItems) {
        if ($it.Ignored) { continue }
        if ($script:GuiFilterCat -and [string]$it.Category -ne $script:GuiFilterCat) { continue }
        if ($script:GuiFilterSev -and [string]$it.Severity -ne $script:GuiFilterSev) { continue }
        if ($script:GuiFilterVendor -and [string]$it.Vendor -ne $script:GuiFilterVendor) { continue }
        if ($script:GuiSearch) {
            $hay = ([string]$it.Name + ' ' + [string]$it.Target + ' ' + [string]$it.Source + ' ' + [string]$it.Category + ' ' + [string]$it.CatLabel + ' ' + [string]$it.Vendor).ToLowerInvariant()
            if ($hay.IndexOf([string]$script:GuiSearch) -lt 0) { continue }
        }
        [void]$filtered.Add($it)
    }
    # [S6] 列头排序：点击列头按 严重度 / 名称 / 类别 / 目标 / 溯源 / 体积 / 处理方式 排序
    $sortKey = [string]$script:GuiSortKey
    if ($sortKey) {
        $desc = -not [bool]$script:GuiSortAsc
        $expr = switch ($sortKey) {
            'Severity'   { { switch ([string]$_.Severity) { 'High' { 0 } 'Medium' { 1 } default { 2 } } } }
            'Name'       { { ([string]$_.Name).ToLowerInvariant() } }
            'Category'   { { ([string]$_.CatLabel).ToLowerInvariant() } }
            'Target'     { { ([string]$_.Target).ToLowerInvariant() } }
            'Source'     { { ([string]$_.Source).ToLowerInvariant() } }
            'SizeMB'     { { [double]$_.SizeMB } }
            'RemoveKind' { { ([string]$_.KindLabel).ToLowerInvariant() } }
            default      { $null }
        }
        if ($null -ne $expr) {
            $list = @($filtered.ToArray() | Sort-Object -Property @{ Expression = $expr; Descending = $desc })
            $filtered = New-Object 'System.Collections.Generic.List[object]'
            foreach ($x in $list) { [void]$filtered.Add($x) }
        }
    }
    $script:GuiVisible = $filtered
    $grid.ItemsSource = $filtered
}

function Update-GuiSelection {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $sel = Get-GuiSelectedItems
    $sum = 0.0
    foreach ($it in $sel) { $sum += [double]$it.SizeMB }
    $mb = [math]::Round($sum, 1)
    $refs['TxtSelStatus'].Text = ($T.SelStatus -f $sel.Count, $mb)
    $refs['BtnClean'].IsEnabled = ($sel.Count -gt 0) -and ($null -eq $script:GuiJob)
    Update-GuiImpactBody
}

function Update-GuiScanStats {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if (-not $script:GuiScanned) {
        $refs['TxtScanStats'].Text = $T.ScanStatsNone
        return
    }
    $sum = 0.0
    $ignored = 0
    foreach ($it in $script:GuiItems) {
        $sum += [double]$it.SizeMB
        if ($it.Ignored) { $ignored++ }
    }
    $txt = $T.ScanStats -f $script:GuiItems.Count, [math]::Round($sum, 1), $script:GuiScanElapsed
    if ($ignored -gt 0) { $txt = $txt + ' · ' + ($T.IgnoredHiddenTip -f $ignored) }
    $refs['TxtScanStats'].Text = $txt
}

function Update-GuiImpactBody {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if ([string]$script:GuiView -eq 'space') {
        Update-GuiSpaceImpactBody
        return
    }
    $body = $refs['ImpactBody']
    $body.Children.Clear()
    $sel = Get-GuiSelectedItems
    $busy = ($null -ne $script:GuiJob)
    $refs['TxtImpactTitle'].Text = [string]$T.ImpactTitle
    $refs['BtnImpactClear'].Content = [string]$T.ClearSel
    $refs['BtnImpactClean'].Content = [string]$T.BackupClean
    $refs['BtnImpactClean'].ToolTip = $null
    $refs['BtnImpactClear'].IsEnabled = ($sel.Count -gt 0)
    $refs['BtnImpactClean'].IsEnabled = ($sel.Count -gt 0) -and (-not $busy)
    if ($sel.Count -eq 0) {
        [void]$body.Children.Add((New-GuiText -Text $T.ImpactEmpty -Size 12.5 -Color '#69727D'))
        return
    }
    $sum = 0.0
    foreach ($it in $sel) { $sum += [double]$it.SizeMB }
    $mb = [math]::Round($sum, 1)
    [void]$body.Children.Add((New-GuiText -Text ($T.ImpactSummary -f $sel.Count, $mb) -Size 19 -Weight 'SemiBold' -Bottom 4))
    $catCounts = @{}
    $catLabels = @{}
    $kindCounts = @{}
    $adminCount = 0
    $big = New-Object 'System.Collections.Generic.List[object]'
    $traced = New-Object 'System.Collections.Generic.List[object]'
    foreach ($it in $sel) {
        $c = [string]$it.Category
        if (-not $catCounts.ContainsKey($c)) { $catCounts[$c] = 0; $catLabels[$c] = [string]$it.CatLabel }
        $catCounts[$c] = $catCounts[$c] + 1
        $k = [string]$it.KindLabel
        if (-not $kindCounts.ContainsKey($k)) { $kindCounts[$k] = 0 }
        $kindCounts[$k] = $kindCounts[$k] + 1
        if ($it.NeedsAdmin) { $adminCount++ }
        if ([double]$it.SizeMB -ge 1024) { [void]$big.Add($it) }
        if (-not [string]::IsNullOrWhiteSpace([string]$it.Source)) { [void]$traced.Add($it) }
    }
    [void]$body.Children.Add((New-GuiText -Text $T.ImpactCats -Size 11.5 -Color '#69727D' -Top 10 -Bottom 2))
    $wrap = New-Object System.Windows.Controls.WrapPanel
    foreach ($en in ($catCounts.GetEnumerator() | Sort-Object @{Expression = { $_.Value }; Descending = $true }, @{Expression = { $_.Key }; Descending = $false })) {
        $lbl = [string]$catLabels[[string]$en.Key]
        [void]$wrap.Children.Add((New-GuiPill -Text ('{0}×{1}' -f $lbl, $en.Value) -Bg '#EEF2F6' -Fg '#3D4854'))
    }
    [void]$body.Children.Add($wrap)
    [void]$body.Children.Add((New-GuiText -Text $T.ImpactKinds -Size 11.5 -Color '#69727D' -Top 8 -Bottom 2))
    $wrap2 = New-Object System.Windows.Controls.WrapPanel
    foreach ($en in ($kindCounts.GetEnumerator() | Sort-Object @{Expression = { $_.Value }; Descending = $true }, @{Expression = { $_.Key }; Descending = $false })) {
        [void]$wrap2.Children.Add((New-GuiPill -Text ('{0}×{1}' -f [string]$en.Key, $en.Value) -Bg '#E7F3F4' -Fg '#0A5D63'))
    }
    [void]$body.Children.Add($wrap2)
    if ($adminCount -gt 0) {
        [void]$body.Children.Add((New-GuiInfoBar -Text ($T.ImpactAdminWarn -f $adminCount) -Bg '#FDF1DF' -Fg '#8A5308' -Border '#F1DFC0'))
    } else {
        [void]$body.Children.Add((New-GuiInfoBar -Text $T.ImpactNoAdmin -Bg '#E7F5EC' -Fg '#12683F' -Border '#CDE8D8'))
    }
    if ($big.Count -gt 0) {
        $names = @()
        $n = 0
        foreach ($it in $big) {
            if ($n -ge 3) { break }
            $names += [string]$it.Name
            $n++
        }
        $nameText = $names -join ', '
        if ($big.Count -gt 3) { $nameText = $nameText + '…' }
        [void]$body.Children.Add((New-GuiText -Text $T.ImpactBig -Size 11.5 -Color '#69727D' -Top 12 -Bottom 2))
        [void]$body.Children.Add((New-GuiInfoBar -Text ($T.ImpactBigWarn -f $nameText) -Bg '#FDE8EC' -Fg '#A3243D' -Border '#F5C7CF'))
    }
    if ($traced.Count -gt 0) {
        [void]$body.Children.Add((New-GuiText -Text $T.ImpactTrace -Size 11.5 -Color '#69727D' -Top 12 -Bottom 2))
        $shown = 0
        foreach ($it in $traced) {
            if ($shown -ge 5) { break }
            $line = '• ' + [string]$it.Name + ' ← ' + [string]$it.Source
            [void]$body.Children.Add((New-GuiText -Text $line -Size 11.5 -Color '#46525E' -Top 2))
            $shown++
        }
        if ($traced.Count -gt $shown) {
            [void]$body.Children.Add((New-GuiText -Text ($T.ImpactTraceMore -f ($traced.Count - $shown)) -Size 11 -Color '#69727D' -Top 2))
        }
    }
    [void]$body.Children.Add((New-GuiText -Text $T.ImpactBackup -Size 11.5 -Color '#69727D' -Top 14))
}

function Set-GuiSelectionAll {
    param([bool]$Select)
    # [S6] 全选只作用于「当前筛选后可见的行」；清空作用于全部（含被筛掉的）
    if ($Select) {
        $vis = $script:GuiVisible
        if ($null -eq $vis) { $vis = $script:GuiItems }
        foreach ($it in $script:GuiItems) {
            if ($it.Ignored -or -not $it.IsRemovable) { $it.IsSelected = $false; continue }
            $it.IsSelected = ($vis -contains $it)
        }
    } else {
        foreach ($it in $script:GuiItems) {
            if ($it.Ignored -or -not $it.IsRemovable) { $it.IsSelected = $false; continue }
            $it.IsSelected = $false
        }
    }
    # 差异3：C# 行模型靠 PropertyChanged 自动刷新勾选框；PSCustomObject 退路没有通知机制，
    # 必须让 DataGrid 重建单元格才能把新的 IsSelected 显示出来。
    $refs = $script:GuiRefs
    if ($null -ne $refs -and $null -ne $refs['ResultsGrid']) {
        if ($null -eq ('WinTrash.GuiRow' -as [type])) {
            try { $refs['ResultsGrid'].Items.Refresh() } catch { }
        }
    }
    Refresh-GuiRowTint
    Update-GuiSelection
}

function Update-GuiBackupList {
    # [M8] 备份治理视图：顶部治理摘要 + 批次卡片（建议清理 / 保留标记、归档 / 删除）+ 归档包（zip）
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['BackupList']
    $panel.Children.Clear()
    $T = $script:GuiTextCur
    $root = Join-Path $script:GuiRoot 'WinTrashBackups'
    $gov = $null
    try { $gov = Get-BackupGovernance -Root $root -PrefsFile $script:GuiPrefsFile } catch { $gov = $null }
    if ($null -eq $gov) { return }
    $busy = ($null -ne $script:GuiJob)

    # —— 顶部治理摘要 ——
    $sum = New-Object System.Windows.Controls.Border
    $sum.Background = New-GuiBrush '#FFFFFF'
    $sum.BorderBrush = New-GuiBrush '#E3E7EC'
    $sum.BorderThickness = [System.Windows.Thickness]::new(1)
    $sum.CornerRadius = [System.Windows.CornerRadius]::new(9)
    $sum.Padding = [System.Windows.Thickness]::new(16, 13, 16, 13)
    $sum.Margin = [System.Windows.Thickness]::new(0, 0, 0, 10)
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-GuiText -Text ([string]$T.BackupCleanTitle) -Size 14.5 -Weight 'SemiBold'))
    [void]$sp.Children.Add((New-GuiText -Text (($T.BackupGovSummary) -f [int]$gov.BatchCount, [int]$gov.ZipCount, [double]$gov.TotalMB, [double]$gov.ZipMB) -Size 12.5 -Color '#4B5763' -Top 5))
    [void]$sp.Children.Add((New-GuiText -Text (($T.BackupPolicy) -f [int]$gov.Policy.Keep, [int]$gov.Policy.Days) -Size 11.5 -Color '#69727D' -Top 3))
    $ops = New-Object System.Windows.Controls.StackPanel
    $ops.Orientation = [System.Windows.Controls.Orientation]::Horizontal
    $ops.Margin = [System.Windows.Thickness]::new(0, 10, 0, 0)

    $bArchOld = New-GuiButton -Text ([string]$T.BackupBtnArchiveOld) -StyleKey 'BtnStyle'
    $bArchOld.IsEnabled = (-not $busy) -and ([int]$gov.BatchCount -gt 0)
    $bArchOld.Add_Click({
        param($s, $e)
        if ($null -ne $script:GuiJob) { return }
        $T2 = $script:GuiTextCur
        $g2 = $null
        try { $g2 = Get-BackupGovernance -Root (Join-Path $script:GuiRoot 'WinTrashBackups') -PrefsFile $script:GuiPrefsFile } catch { $g2 = $null }
        if ($null -eq $g2) { return }
        $dirs = @(); $names = @()
        foreach ($b in @($g2.Batches)) { if ([bool]$b.Suggested) { $dirs += [string]$b.Dir; $names += [string]$b.Name } }
        if ($dirs.Count -eq 0) { Show-GuiToast ([string]$T2.BackupNoSuggested) 3; return }
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupArchiveOldAsk) -f $dirs.Count, ($names -join ', ')), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        Start-GuiBackupJob -Action 'archive' -Payload @{ Dirs = @($dirs) }
    })
    [void]$ops.Children.Add($bArchOld)

    $bDelOld = New-GuiButton -Text ([string]$T.BackupBtnDeleteOld) -StyleKey 'BtnStyle'
    $bDelOld.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
    $bDelOld.IsEnabled = (-not $busy) -and ([int]$gov.BatchCount -gt 0)
    $bDelOld.Add_Click({
        param($s, $e)
        if ($null -ne $script:GuiJob) { return }
        $T2 = $script:GuiTextCur
        $g2 = $null
        try { $g2 = Get-BackupGovernance -Root (Join-Path $script:GuiRoot 'WinTrashBackups') -PrefsFile $script:GuiPrefsFile } catch { $g2 = $null }
        if ($null -eq $g2) { return }
        $dirs = @(); $mb = 0.0
        foreach ($b in @($g2.Batches)) { if ([bool]$b.Suggested) { $dirs += [string]$b.Dir; $mb += [double]$b.MB } }
        if ($dirs.Count -eq 0) { Show-GuiToast ([string]$T2.BackupNoSuggested) 3; return }
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupDeleteOldAsk) -f $dirs.Count, [math]::Round($mb, 1)), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Warning)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        Start-GuiBackupJob -Action 'delete' -Payload @{ Kind = 'batch'; Paths = @($dirs) }
    })
    [void]$ops.Children.Add($bDelOld)

    $bMig = New-GuiButton -Text ([string]$T.BackupBtnMigrate) -StyleKey 'BtnStyle'
    $bMig.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
    $bMig.IsEnabled = (-not $busy)
    $bMig.Add_Click({
        param($s, $e)
        if ($null -ne $script:GuiJob) { return }
        $T2 = $script:GuiTextCur
        $inc = $false
        $ck = $null
        if ($null -ne $script:GuiRefs) { $ck = $script:GuiRefs['ChkMigrateBackups'] }
        if ($null -ne $ck -and $ck.IsChecked -eq $true) { $inc = $true }
        $root2 = Join-Path $script:GuiRoot 'WinTrashBackups'
        if (-not (Test-Path -LiteralPath $root2)) {
            try { New-Item -ItemType Directory -Path $root2 -Force | Out-Null } catch { }
        }
        $dest = Join-Path $root2 ('WinTrashMigrate_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.zip')
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupMigrateAsk) -f $dest), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        Start-GuiBackupJob -Action 'migrate' -Payload @{ Dest = $dest; IncludeBackups = $inc }
    })
    [void]$ops.Children.Add($bMig)

    $chk = New-Object System.Windows.Controls.CheckBox
    $chk.Content = [string]$T.BackupIncludeBackups
    $chk.FontSize = 12
    $chk.Margin = [System.Windows.Thickness]::new(12, 0, 0, 0)
    $chk.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
    $chk.IsEnabled = (-not $busy)
    [void]$ops.Children.Add($chk)
    $script:GuiRefs['ChkMigrateBackups'] = $chk
    [void]$sp.Children.Add($ops)
    $sum.Child = $sp
    [void]$panel.Children.Add($sum)

    $batches = @($gov.Batches)
    $zips = @($gov.Zips)
    if ($batches.Count -eq 0 -and $zips.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.BackupEmpty) -Size 13 -Color '#69727D'))
        return
    }

    foreach ($b in $batches) {
        $row = New-Object System.Windows.Controls.Border
        $row.Background = New-GuiBrush '#FFFFFF'
        $row.BorderBrush = New-GuiBrush '#E3E7EC'
        $row.BorderThickness = [System.Windows.Thickness]::new(1)
        $row.CornerRadius = [System.Windows.CornerRadius]::new(9)
        $row.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
        $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
        $g = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition
        $c2 = New-Object System.Windows.Controls.ColumnDefinition
        $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
        $g.ColumnDefinitions.Add($c1)
        $g.ColumnDefinitions.Add($c2)
        $spl = New-Object System.Windows.Controls.StackPanel
        $headRow = New-Object System.Windows.Controls.StackPanel
        $headRow.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        [void]$headRow.Children.Add((New-GuiText -Text ([string]$b.Name) -Size 13 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Wrap $false))
        if ([bool]$b.Suggested) { [void]$headRow.Children.Add((New-GuiPill -Text ([string]$T.BackupSuggested) -Bg '#FDF1DF' -Fg '#8A5308')) }
        elseif ([bool]$b.KeepFlag) { [void]$headRow.Children.Add((New-GuiPill -Text ([string]$T.BackupRetained) -Bg '#E7F5EC' -Fg '#12683F')) }
        [void]$spl.Children.Add($headRow)
        $sub = ([string]$b.DateText + ' · ' + [string]$b.AgeDays + 'd · ' + (($T.BackupSubRow) -f [int]$b.Files, [double]$b.MB))
        [void]$spl.Children.Add((New-GuiText -Text $sub -Size 12 -Color '#69727D' -Wrap $false))
        [void]$g.Children.Add($spl)

        $btns = New-Object System.Windows.Controls.StackPanel
        $btns.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        $btns.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $bRestore = New-GuiButton -Text ([string]$T.Restore) -StyleKey 'BtnPrimaryStyle'
        $bRestore.IsEnabled = (-not $busy)
        $bRestore.Tag = [string]$b.Dir
        $bRestore.Add_Click({
            param($s, $e)
            $dir = [string]$s.Tag
            $T2 = $script:GuiTextCur
            $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, ($T2.RestoreAsk -f $dir), $T2.RestoreTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
            if ($ans -eq [System.Windows.MessageBoxResult]::OK) { Start-GuiRestoreJob -Dir $dir }
        })
        [void]$btns.Children.Add($bRestore)
        $bOpen = New-GuiButton -Text ([string]$T.OpenDir) -StyleKey 'BtnSmallStyle' -PadX 10
        $bOpen.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
        $bOpen.Tag = [string]$b.Dir
        $bOpen.Add_Click({
            param($s, $e)
            try { Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + [string]$s.Tag + '"') | Out-Null } catch { }
        })
        [void]$btns.Children.Add($bOpen)
        $bArch = New-GuiButton -Text ([string]$T.BackupBtnArchiveOne) -StyleKey 'BtnSmallStyle' -PadX 10
        $bArch.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
        $bArch.IsEnabled = (-not $busy)
        $bArch.Tag = [string]$b.Dir
        $bArch.Add_Click({
            param($s, $e)
            if ($null -ne $script:GuiJob) { return }
            $T2 = $script:GuiTextCur
            $dir = [string]$s.Tag
            $name = Split-Path $dir -Leaf
            $files = 0; $mb = 0.0
            try {
                $st = Get-BackupDirStats -Dir $dir
                $files = [int]$st.Files
                $mb = [math]::Round([double]$st.Bytes / 1MB, 1)
            } catch { }
            $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupArchiveAsk) -f $name, ($name + '.zip')), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
            if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
            if ($files -gt 5000 -or $mb -ge 2048.0) {
                $ans2 = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupArchiveBigAsk) -f $files, $mb), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Warning)
                if ($ans2 -ne [System.Windows.MessageBoxResult]::OK) { return }
            }
            Start-GuiBackupJob -Action 'archive' -Payload @{ Dirs = @($dir) }
        })
        [void]$btns.Children.Add($bArch)
        $bDel = New-GuiButton -Text ([string]$T.BackupBtnDeleteOne) -StyleKey 'BtnSmallStyle' -PadX 10
        $bDel.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
        $bDel.IsEnabled = (-not $busy)
        $bDel.Tag = [string]$b.Dir
        $bDel.Add_Click({
            param($s, $e)
            if ($null -ne $script:GuiJob) { return }
            $T2 = $script:GuiTextCur
            $dir = [string]$s.Tag
            $name = Split-Path $dir -Leaf
            $mb = 0.0
            try { $st = Get-BackupDirStats -Dir $dir; $mb = [math]::Round([double]$st.Bytes / 1MB, 1) } catch { }
            $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupDeleteAsk) -f $name, $mb), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Warning)
            if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
            Start-GuiBackupJob -Action 'delete' -Payload @{ Kind = 'batch'; Paths = @($dir) }
        })
        [void]$btns.Children.Add($bDel)
        [System.Windows.Controls.Grid]::SetColumn($btns, 1)
        [void]$g.Children.Add($btns)
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }

    if ($zips.Count -gt 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.BackupZipSection) -Size 12 -Color '#69727D' -Top 6 -Bottom 6))
        foreach ($z in $zips) {
            $zr = New-Object System.Windows.Controls.Border
            $zr.Background = New-GuiBrush '#F7FAFA'
            $zr.BorderBrush = New-GuiBrush '#DCEEEE'
            $zr.BorderThickness = [System.Windows.Thickness]::new(1)
            $zr.CornerRadius = [System.Windows.CornerRadius]::new(9)
            $zr.Padding = [System.Windows.Thickness]::new(14, 9, 14, 9)
            $zr.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
            $zg = New-Object System.Windows.Controls.Grid
            $zc1 = New-Object System.Windows.Controls.ColumnDefinition
            $zc2 = New-Object System.Windows.Controls.ColumnDefinition
            $zc2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
            $zg.ColumnDefinitions.Add($zc1)
            $zg.ColumnDefinitions.Add($zc2)
            $zsp = New-Object System.Windows.Controls.StackPanel
            [void]$zsp.Children.Add((New-GuiText -Text ([string]$z.Name) -Size 12.5 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Wrap $false))
            [void]$zsp.Children.Add((New-GuiText -Text (([string]$z.DateText + ' · ' + [string]$z.MB + ' MB')) -Size 11.5 -Color '#69727D' -Wrap $false))
            [void]$zg.Children.Add($zsp)
            $zDel = New-GuiButton -Text ([string]$T.BackupBtnDeleteOne) -StyleKey 'BtnSmallStyle' -PadX 10
            $zDel.IsEnabled = (-not $busy)
            $zDel.Tag = [string]$z.Path
            $zDel.Add_Click({
                param($s, $e)
                if ($null -ne $script:GuiJob) { return }
                $T2 = $script:GuiTextCur
                $pth = [string]$s.Tag
                $name = Split-Path $pth -Leaf
                $mb = 0.0
                try { $mb = [math]::Round([double](Get-Item -LiteralPath $pth).Length / 1MB, 1) } catch { $mb = 0.0 }
                $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T2.BackupDeleteZipAsk) -f $name, $mb), [string]$T2.BackupCleanTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Warning)
                if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
                Start-GuiBackupJob -Action 'delete' -Payload @{ Kind = 'zip'; Paths = @($pth) }
            })
            [System.Windows.Controls.Grid]::SetColumn($zDel, 1)
            $zDel.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
            [void]$zg.Children.Add($zDel)
            $zr.Child = $zg
            [void]$panel.Children.Add($zr)
        }
    }
}

function Refresh-GuiIgnoreState {
    $hash = @{}
    foreach ($id in @(Get-IgnoreList)) { $hash[[string]$id] = $true }
    foreach ($it in $script:GuiItems) {
        $it.Ignored = $hash.ContainsKey([string]$it.Id)
        if ($it.Ignored) { $it.IsSelected = $false }
    }
    Update-GuiVendorFilter
    Update-GuiChips
    Update-GuiTable
    Update-GuiSelection
    Update-GuiScanStats
    if ($script:GuiView -eq 'export') { Update-GuiExportInfo }
}

function Update-GuiIgnoreList {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['IgnoreList']
    $panel.Children.Clear()
    $T = $script:GuiTextCur
    $ids = @(Get-IgnoreList)
    if ($ids.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text $T.IgnoreEmpty -Size 13 -Color '#69727D'))
        return
    }
    foreach ($id in $ids) {
        $sid = [string]$id
        $parts = @($sid -split '\|')
        $cat = ''
        $nm = ''
        $tgt = ''
        if ($parts.Count -ge 1) { $cat = [string]$parts[0] }
        if ($parts.Count -ge 2) { $nm = [string]$parts[1] }
        if ($parts.Count -ge 3) { $tgt = ($parts[2..($parts.Count - 1)] -join '|') }
        $cat = Get-GuiLangLabel -Cat $cat
        $row = New-Object System.Windows.Controls.Border
        $row.Background = New-GuiBrush '#FFFFFF'
        $row.BorderBrush = New-GuiBrush '#E3E7EC'
        $row.BorderThickness = [System.Windows.Thickness]::new(1)
        $row.CornerRadius = [System.Windows.CornerRadius]::new(9)
        $row.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
        $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
        $g = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition
        $c2 = New-Object System.Windows.Controls.ColumnDefinition
        $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
        $g.ColumnDefinitions.Add($c1)
        $g.ColumnDefinitions.Add($c2)
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-GuiText -Text $nm -Size 13 -Weight 'SemiBold' -Bottom 2))
        [void]$sp.Children.Add((New-GuiText -Text ($cat + ' · ' + $tgt) -Size 11.5 -Color '#69727D' -Font (Get-GuiFontStack -Kind 'mono')))
        [void]$g.Children.Add($sp)
        $b = New-Object System.Windows.Controls.Button
        $b.Style = $script:GuiWindow.FindResource('BtnSmallStyle')
        $b.Content = $T.IgnoreRemove
        $b.Tag = $sid
        $b.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $b.Add_Click({
            param($s, $e)
            Remove-GuiIgnoreId -Id ([string]$s.Tag)
        })
        [System.Windows.Controls.Grid]::SetColumn($b, 1)
        [void]$g.Children.Add($b)
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }
}

function Remove-GuiIgnoreId {
    param([string]$Id)
    $ids = @(Get-IgnoreList)
    $new = @()
    foreach ($x in $ids) { if ([string]$x -ne $Id) { $new += [string]$x } }
    Save-IgnoreList -Ids $new
    Refresh-GuiIgnoreState
    Update-GuiIgnoreList
    Show-GuiToast $script:GuiTextCur.IgnoreRemoved
}

function Clear-GuiIgnore {
    Save-IgnoreList -Ids @()
    Refresh-GuiIgnoreState
    Update-GuiIgnoreList
    Show-GuiToast $script:GuiTextCur.IgnoreCleared
}

function Update-GuiExportInfo {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if (-not $script:GuiScanned -or $script:GuiItems.Count -eq 0) {
        $refs['TxtExportInfo'].Text = $T.ScanStatsNone
        return
    }
    $sum = 0.0
    foreach ($it in $script:GuiItems) { $sum += [double]$it.SizeMB }
    $refs['TxtExportInfo'].Text = ($T.ScanStats -f $script:GuiItems.Count, [math]::Round($sum, 1), $script:GuiScanElapsed)
}

# ── [S5] 规则编辑器视图 ──
function Get-GuiRuleState {
    if ($null -eq $script:GuiRuleState) {
        try { $script:GuiRuleState = New-CnRuleEditorState -File (Get-CnVendorRulesFile) } catch { $script:GuiRuleState = $null }
    }
    return $script:GuiRuleState
}

function Complete-GuiRuleGridEdit {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $grid = $refs['RuleGrid']
    if ($null -eq $grid -or $grid.IsReadOnly) { return }
    try {
        [void]$grid.CommitEdit([System.Windows.Controls.DataGridEditingUnit]::Cell, $true)
        [void]$grid.CommitEdit([System.Windows.Controls.DataGridEditingUnit]::Row, $true)
    } catch { }
}

function New-GuiRuleRow {
    $t = 'WinTrash.RuleRow' -as [type]
    if ($null -ne $t) { return (New-Object $t.FullName) }
    return [pscustomobject]@{ Type = ''; Hive = ''; Path = ''; Name = ''; Severity = 'Medium'; Note = '' }
}

function Set-GuiRuleButtons {
    param($Item, [bool]$Locked, [bool]$LegacyFile)
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $has = ($null -ne $Item)
    $canEdit = ($has -and -not $Locked -and -not $LegacyFile)
    $org = if ($has) { [string]$Item.Origin } else { '' }
    $grid = $refs['RuleGrid']
    if ($null -ne $refs['BtnRuleTest']) { $refs['BtnRuleTest'].IsEnabled = $has }
    if ($null -ne $refs['BtnRuleCloneVendor']) { $refs['BtnRuleCloneVendor'].IsEnabled = ($has -and -not $LegacyFile) }
    if ($null -ne $refs['BtnRuleDeleteVendor']) { $refs['BtnRuleDeleteVendor'].IsEnabled = ($has -and -not $LegacyFile) }
    if ($null -ne $refs['BtnRuleToggleVendor']) { $refs['BtnRuleToggleVendor'].IsEnabled = ($has -and -not $LegacyFile) }
    if ($null -ne $refs['BtnRuleAddRow']) { $refs['BtnRuleAddRow'].IsEnabled = $canEdit }
    if ($null -ne $refs['BtnRuleDelRow']) {
        $rowSel = ($null -ne $grid -and $null -ne $grid.SelectedItem)
        $refs['BtnRuleDelRow'].IsEnabled = ($canEdit -and $rowSel)
    }
    if ($null -ne $refs['BtnRuleRestore']) {
        $restorable = ($has -and -not $LegacyFile -and ($org -eq 'override' -or $org -eq 'custom' -or ($org -eq 'builtin' -and -not [bool]$Item.Enabled)))
        $refs['BtnRuleRestore'].IsEnabled = $restorable
    }
}

function Show-GuiRuleVendorDetail {
    param($Item)
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $st = $script:GuiRuleState
    $legacyFile = ($null -ne $st -and [bool]$st.Legacy)
    $script:GuiRuleLoading = $true
    try {
        if ($null -eq $Item) {
            $refs['TxtRuleVendorId'].Text = ''
            $refs['TxtRuleDisplay'].Text = ''
            $refs['TxtRulePatterns'].Text = ''
            $refs['TxtRuleFolders'].Text = ''
            $refs['TxtRuleRegKeys'].Text = ''
            $refs['RuleGrid'].ItemsSource = $null
            $refs['RuleGrid'].IsReadOnly = $true
            foreach ($n in @('TxtRuleVendorId', 'TxtRuleDisplay', 'TxtRulePatterns', 'TxtRuleFolders', 'TxtRuleRegKeys')) { $refs[$n].IsEnabled = $false }
            if ($null -ne $refs['TxtRuleNotice']) { $refs['TxtRuleNotice'].Text = $(if ($legacyFile) { [string]$T.RuleLegacyReadonly } else { [string]$T.RuleNotice }) }
            if ($null -ne $refs['TxtRuleTestOut']) { $refs['TxtRuleTestOut'].Text = [string]$T.RuleTestHint }
            Set-GuiRuleButtons -Item $null -Locked $true -LegacyFile $legacyFile
            return
        }
        $origin = [string]$Item.Origin
        $locked = ($origin -eq 'builtin' -or $origin -eq 'legacy' -or $legacyFile)
        $refs['TxtRuleVendorId'].Text = [string]$Item.Vendor
        $refs['TxtRuleDisplay'].Text = [string]$Item.Display
        $refs['TxtRulePatterns'].Text = [string]$Item.NamePatterns
        $refs['TxtRuleFolders'].Text = [string]$Item.Folders
        $refs['TxtRuleRegKeys'].Text = [string]$Item.RegistryKeys
        $refs['TxtRuleVendorId'].IsEnabled = ($origin -eq 'custom' -and -not $legacyFile)
        foreach ($n in @('TxtRuleDisplay', 'TxtRulePatterns', 'TxtRuleFolders', 'TxtRuleRegKeys')) { $refs[$n].IsEnabled = (-not $locked) }
        $rows = [System.Collections.Generic.List[object]]::new()
        foreach ($r in $Item.Rules) {
            if ($null -eq $r) { continue }
            $o = New-GuiRuleRow
            $o.Type = [string]$r.Type
            $o.Hive = [string]$r.Hive
            $o.Path = [string]$r.Path
            $o.Name = [string]$r.Name
            $o.Severity = [string]$r.Severity
            $o.Note = [string]$r.Note
            [void]$rows.Add($o)
        }
        $Item.Rules = $rows
        $refs['RuleGrid'].ItemsSource = $rows
        $refs['RuleGrid'].IsReadOnly = $locked
        if ($null -ne $refs['TxtRuleTestOut']) { $refs['TxtRuleTestOut'].Text = [string]$T.RuleTestHint }
        if ($null -ne $refs['TxtRuleNotice']) {
            if ($legacyFile) { $refs['TxtRuleNotice'].Text = [string]$T.RuleLegacyReadonly }
            elseif ($origin -eq 'builtin' -or $origin -eq 'legacy') { $refs['TxtRuleNotice'].Text = [string]$T.RuleBuiltinLocked }
            else { $refs['TxtRuleNotice'].Text = [string]$T.RuleNotice }
        }
        Set-GuiRuleButtons -Item $Item -Locked $locked -LegacyFile $legacyFile
    } finally { $script:GuiRuleLoading = $false }
}

function Update-GuiRules {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st) {
        $refs['TxtRuleNotice'].Text = ($T.RuleSaveFail -f 'rules state')
        return
    }
    $legacy = [bool]$st.Legacy
    $refs['TxtRuleNotice'].Text = $(if ($legacy) { [string]$T.RuleLegacyReadonly } else { [string]$T.RuleNotice })
    $refs['BtnRuleConvert'].IsEnabled = $legacy
    $refs['BtnRuleSave'].IsEnabled = (-not $legacy)
    $list = $refs['RuleVendorList']
    $script:GuiRuleLoading = $true
    try {
        $list.Items.Clear()
        $selIdx = -1
        $i = 0
        foreach ($it in $st.Items) {
            if ($null -eq $it) { continue }
            $id = [string]$it.Vendor
            $disp = if ($it.Display) { [string]$it.Display } else { $id }
            $org = [string]$it.Origin
            if ($org -eq 'builtin') { $org = [string]$T.RuleOriginBuiltin }
            elseif ($org -eq 'override') { $org = [string]$T.RuleOriginOverride }
            elseif ($org -eq 'custom') { $org = [string]$T.RuleOriginCustom }
            elseif ($org -eq 'legacy') { $org = [string]$T.RuleOriginLegacy }
            $text = ($disp + ' · ' + $org)
            if (-not [bool]$it.Enabled) { $text = $text + ' (' + [string]$T.RuleStateDisabled + ')' }
            $li = New-Object System.Windows.Controls.ListBoxItem
            $li.Content = $text
            $li.Tag = $it
            [void]$list.Items.Add($li)
            if ($null -ne $script:GuiRuleSelItem -and [object]::ReferenceEquals($it, $script:GuiRuleSelItem)) { $selIdx = $i }
            $i++
        }
        if ($selIdx -lt 0) {
            $script:GuiRuleSelItem = $null
            if ($list.Items.Count -gt 0) {
                $selIdx = 0
                $first = $list.Items[0]
                if ($null -ne $first -and $null -ne $first.Tag) { $script:GuiRuleSelItem = $first.Tag }
            }
        }
        if ($selIdx -ge 0) { $list.SelectedIndex = $selIdx }
    } finally { $script:GuiRuleLoading = $false }
    Show-GuiRuleVendorDetail -Item $script:GuiRuleSelItem
}

function Invoke-GuiRuleSave {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    Complete-GuiRuleGridEdit
    $r = Save-CnRulesState -State $st
    if ([bool]$r.Ok) {
        Show-GuiToast ((($T.RuleSaved) -f [string]$r.Path, ([string]$r.Json).Length)) 4
        Update-GuiRules
    } else {
        [System.Windows.MessageBox]::Show($script:GuiWindow, (($T.RuleSaveFail) -f [string]$r.Error), [string]$T.RulesTitle, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Warning) | Out-Null
    }
}

function Invoke-GuiRuleReload {
    $T = $script:GuiTextCur
    $st = $script:GuiRuleState
    if ($null -ne $st -and [bool]$st.Dirty) {
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, [string]$T.RuleReloadAsk, [string]$T.RulesTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
    }
    $selId = ''
    if ($null -ne $script:GuiRuleSelItem) { $selId = [string]$script:GuiRuleSelItem.Vendor }
    $script:GuiRuleState = $null
    $script:GuiRuleSelItem = $null
    $newSt = Get-GuiRuleState
    if ($null -ne $newSt -and $selId) {
        foreach ($it in $newSt.Items) {
            if ($null -ne $it -and [string]$it.Vendor -eq $selId) { $script:GuiRuleSelItem = $it; break }
        }
    }
    Update-GuiRules
}

function Invoke-GuiRuleRestore {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    Complete-GuiRuleGridEdit
    $id = ([string]$it.Vendor).Trim().ToLowerInvariant()
    $fresh = $null
    try { $fresh = New-CnRuleEditorState -File (Get-CnVendorRulesFile) } catch { $fresh = $null }
    $freshItem = $null
    if ($null -ne $fresh) {
        foreach ($fi in $fresh.Items) {
            if ($null -ne $fi -and ([string]$fi.Vendor).Trim().ToLowerInvariant() -eq $id) { $freshItem = $fi; break }
        }
    }
    if ($null -ne $freshItem) {
        $idx = $st.Items.IndexOf($it)
        if ($idx -ge 0) { $st.Items[$idx] = $freshItem } else { [void]$st.Items.Add($freshItem) }
        $script:GuiRuleSelItem = $freshItem
        $st.Dirty = $true
        Show-GuiToast ((($T.RuleRestored) -f [string]$freshItem.Vendor)) 4
        Update-GuiRules
        return
    }
    $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T.RuleRestoreRemoveAsk) -f [string]$it.Vendor), [string]$T.RulesTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
    if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
    $removedId = [string]$it.Vendor
    [void]$st.Items.Remove($it)
    $script:GuiRuleSelItem = $null
    $st.Dirty = $true
    Show-GuiToast ((($T.RuleRestoreRemoved) -f $removedId)) 4
    Update-GuiRules
}

function Invoke-GuiRuleConvert {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or -not [bool]$st.Legacy) { return }
    Convert-CnLegacyStateToV2 -State $st
    Show-GuiToast ([string]$T.RuleConverted) 4
    Update-GuiRules
}

function Invoke-GuiRuleTest {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    Complete-GuiRuleGridEdit
    $vendor = $null
    try { $vendor = ConvertFrom-CnEditorVendor -Item $it } catch { Show-GuiToast (($T.ErrorToast) -f $_.Exception.Message) 5; return }
    $label = if ($it.Display) { [string]$it.Display } else { [string]$it.Vendor }
    $res = $null
    try { $res = Invoke-CnVendorRuleTest -Vendor $vendor -Label $label } catch { Show-GuiToast (($T.ErrorToast) -f $_.Exception.Message) 5; return }
    if ($null -eq $res) { return }
    $ruleRes = @($res.RuleResults)
    $total = $ruleRes.Count
    $hitCount = 0
    foreach ($rr in $ruleRes) { if ([bool]$rr.Hit) { $hitCount++ } }
    $lines = [System.Collections.Generic.List[string]]::new()
    if ([bool]$res.Present) {
        [void]$lines.Add((($T.RuleTestPresent) -f $label))
    } else {
        [void]$lines.Add((($T.RuleTestAbsent) -f $label, $hitCount, $total))
    }
    foreach ($rr in $ruleRes) {
        $mark = if ([bool]$rr.Hit) { [string]$T.RuleTestHitMark } else { [string]$T.RuleTestMissMark }
        $desc = ('[{0}] {1}' -f [string]$rr.Type, [string]$rr.Target)
        if ([bool]$rr.Hit) {
            $size = if ([double]$rr.SizeMB -gt 0) { ('  {0:N1} MB' -f [double]$rr.SizeMB) } else { '' }
            [void]$lines.Add(('  [{0}] {1} -> {2}  [{3}]{4}' -f $mark, $desc, [string]$rr.HitTarget, [string]$rr.Severity, $size))
        } else {
            [void]$lines.Add(('  [{0}] {1}' -f $mark, $desc))
        }
    }
    if ($total -eq 0) { [void]$lines.Add([string]$T.RuleTestNoRules) }
    $refs['TxtRuleTestOut'].Text = [string]::Join([Environment]::NewLine, $lines.ToArray())
    Show-GuiToast ([string]$lines[0]) 4
}

function Invoke-GuiRuleNewVendor {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    $existing = @{}
    foreach ($it in $st.Items) { if ($null -ne $it) { $existing[([string]$it.Vendor).ToLowerInvariant()] = $true } }
    $n = 1
    $id = 'custom1'
    while ($existing.ContainsKey($id.ToLowerInvariant())) { $n++; $id = 'custom' + [string]$n }
    $raw = [pscustomobject]@{ vendor = $id; display = [string]$T.RuleNewVendor; presence = [pscustomobject]@{}; rules = @() }
    $item = ConvertTo-CnEditorVendor -Vendor $raw -Origin 'custom' -Enabled $true
    $st.Dirty = $true
    [void]$st.Items.Add($item)
    $script:GuiRuleSelItem = $item
    Update-GuiRules
}

function Invoke-GuiRuleCloneVendor {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    $src = $script:GuiRuleSelItem
    if ($null -eq $src) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    if ([string]$src.Origin -eq 'builtin') {
        # 内置厂商：原地转为可编辑覆盖项（保存时写入 vendors 覆盖内置）
        $src.Origin = 'override'
        $st.Dirty = $true
        Show-GuiToast ([string]$T.RuleCloned) 4
        Update-GuiRules
        return
    }
    $existing = @{}
    foreach ($it in $st.Items) { if ($null -ne $it) { $existing[([string]$it.Vendor).ToLowerInvariant()] = $true } }
    $baseId = [string]$src.Vendor
    $n = 2
    $newId = $baseId + '_copy'
    while ($existing.ContainsKey($newId.ToLowerInvariant())) { $newId = $baseId + '_copy' + [string]$n; $n++ }
    $raw = ConvertFrom-CnEditorVendor -Item $src
    $raw['vendor'] = $newId
    $raw['display'] = ([string]$src.Display + ' (' + [string]$T.RuleCopySuffix + ')')
    $item = ConvertTo-CnEditorVendor -Vendor $raw -Origin 'custom' -Enabled $true
    $st.Dirty = $true
    [void]$st.Items.Add($item)
    $script:GuiRuleSelItem = $item
    Update-GuiRules
}

function Invoke-GuiRuleDeleteVendor {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    $id = [string]$it.Vendor
    $isBuiltin = $st.BuiltinMap.ContainsKey($id.ToLowerInvariant())
    if ($isBuiltin) {
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T.RuleDeleteBuiltinAsk) -f $id), [string]$T.RulesTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        $it.Enabled = $false
        $st.Dirty = $true
    } else {
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, (($T.RuleDeleteAsk) -f $id), [string]$T.RulesTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        [void]$st.Items.Remove($it)
        $script:GuiRuleSelItem = $null
        $st.Dirty = $true
    }
    Update-GuiRules
}

function Invoke-GuiRuleToggleVendor {
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $st -or [bool]$st.Legacy) { return }
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    $it.Enabled = (-not [bool]$it.Enabled)
    $st.Dirty = $true
    Update-GuiRules
}

function Invoke-GuiRuleAddRow {
    $refs = $script:GuiRefs
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $refs -or $null -eq $st -or [bool]$st.Legacy) { return }
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { Show-GuiToast ([string]$T.RuleTestNoVendor) 3; return }
    if ([string]$it.Origin -eq 'builtin' -or [string]$it.Origin -eq 'legacy') { return }
    Complete-GuiRuleGridEdit
    $row = New-GuiRuleRow
    $row.Type = 'folder'
    $row.Hive = ''
    $row.Path = ''
    $row.Name = ''
    $row.Severity = 'Medium'
    $row.Note = ''
    [void]$it.Rules.Add($row)
    $st.Dirty = $true
    $refs['RuleGrid'].ItemsSource = $null
    $refs['RuleGrid'].ItemsSource = $it.Rules
    try { $refs['RuleGrid'].ScrollIntoView($row) } catch { }
}

function Invoke-GuiRuleDelRow {
    $refs = $script:GuiRefs
    $T = $script:GuiTextCur
    $st = Get-GuiRuleState
    if ($null -eq $refs -or $null -eq $st -or [bool]$st.Legacy) { return }
    $it = $script:GuiRuleSelItem
    if ($null -eq $it) { return }
    if ([string]$it.Origin -eq 'builtin' -or [string]$it.Origin -eq 'legacy') { return }
    Complete-GuiRuleGridEdit
    $grid = $refs['RuleGrid']
    $row = $grid.SelectedItem
    if ($null -eq $row) { Show-GuiToast ([string]$T.RuleRowNeedSelect) 3; return }
    [void]$it.Rules.Remove($row)
    $st.Dirty = $true
    $grid.ItemsSource = $null
    $grid.ItemsSource = $it.Rules
    Set-GuiRuleButtons -Item $it -Locked $false -LegacyFile $false
}

function Initialize-GuiRuleGrid {
    param([hashtable]$T)
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $grid = $refs['RuleGrid']
    if ($null -eq $grid) { return }
    $grid.Columns.Clear()
    $defs = @(
        @{ H = $T.RuleColType; B = 'Type'; W = 86 },
        @{ H = $T.RuleColHive; B = 'Hive'; W = 58 },
        @{ H = $T.RuleColPath; B = 'Path'; W = 190 },
        @{ H = $T.RuleColName; B = 'Name'; W = 96 },
        @{ H = $T.RuleColSeverity; B = 'Severity'; W = 70 },
        @{ H = $T.RuleColNote; B = 'Note'; W = 100; Star = $true }
    )
    foreach ($d in $defs) {
        $col = New-Object System.Windows.Controls.DataGridTextColumn
        $col.Header = [string]$d.H
        $col.Binding = New-Object System.Windows.Data.Binding([string]$d.B)
        if ($d.ContainsKey('Star') -and [bool]$d.Star) {
            $col.Width = [System.Windows.Controls.DataGridLength]::new([double]1, [System.Windows.Controls.DataGridLengthUnitType]::Star)
            $col.MinWidth = 100
        } else {
            $col.Width = [System.Windows.Controls.DataGridLength]::new([double]$d.W)
            $col.MinWidth = [double]$d.W
            $col.MaxWidth = [double]$d.W
        }
        $grid.Columns.Add($col)
    }
}

# ── [M2] 体检视图安全审计面板 + 后台任务 ──
function Start-GuiAuditJob {
    if ($null -ne $script:GuiAuditJob) { return }
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $job = Start-GuiBackground -ScriptText $script:GuiAuditRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue)
    $job.Type = 'audit'
    $script:GuiAuditJob = $job
    $script:GuiAuditResult = $null
    $refs = $script:GuiRefs
    if ($null -ne $refs -and $null -ne $refs['AuditList']) { $refs['AuditList'].Children.Clear() }
    Update-GuiAuditPanel
}

function Update-GuiAuditPanel {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    if ($null -ne $refs['BtnHealthAudit']) { $refs['BtnHealthAudit'].IsEnabled = ($null -eq $script:GuiAuditJob -and $null -eq $script:GuiJob) }
    $panel = $refs['AuditList']
    if ($null -eq $panel) { return }
    if ($null -eq $refs['TxtAuditSummary']) { return }
    if ($null -ne $script:GuiAuditJob) { $refs['TxtAuditSummary'].Text = [string]$T.AuditRunning; return }
    $res = $script:GuiAuditResult
    if ($null -eq $res) {
        $panel.Children.Clear()
        $refs['TxtAuditSummary'].Text = [string]$T.AuditIdle
        return
    }
    $panel.Children.Clear()
    $total = [int]$res.Total
    $tagged = [int]$res.Tagged
    $fmt = '{0} / {1} / {2:N2}'
    if ($null -ne $L -and $L.ContainsKey('AuditCliSummary')) { $fmt = [string]$L.AuditCliSummary }
    $refs['TxtAuditSummary'].Text = ($fmt -f $total, $tagged, [double]$res.Elapsed)
    if ($total -eq 0) {
        $txt = 'No startup items.'
        if ($null -ne $L -and $L.ContainsKey('AuditCliEmpty')) { $txt = [string]$L.AuditCliEmpty }
        [void]$panel.Children.Add((New-GuiText -Text $txt -Size 12.5 -Color '#69727D'))
        return
    }
    if ($tagged -eq 0) {
        $txt = 'No flagged startup items.'
        if ($null -ne $L -and $L.ContainsKey('AuditCliNone')) { $txt = [string]$L.AuditCliNone }
        [void]$panel.Children.Add((New-GuiText -Text $txt -Size 12.5 -Color '#12683F'))
        return
    }
    $shown = 0
    foreach ($e in @($res.Results)) {
        if ($shown -ge 200) { break }
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-GuiBrush '#FFFFFF'
        $card.BorderBrush = New-GuiBrush '#E3E7EC'
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(8)
        $card.Padding = [System.Windows.Thickness]::new(12, 9, 12, 9)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)
        $sp = New-Object System.Windows.Controls.StackPanel
        $head = New-Object System.Windows.Controls.StackPanel
        $head.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        foreach ($tg in @($e.Tags)) {
            $lbl = Get-AuditTagLabel -Id ([string]$tg.Id) -L $L
            [void]$head.Children.Add((New-GuiPill -Text $lbl -Bg '#FDF1DF' -Fg '#8A5308'))
        }
        [void]$sp.Children.Add($head)
        [void]$sp.Children.Add((New-GuiText -Text (('[' + [string]$e.Source + '] ' + [string]$e.Name)) -Size 12.5 -Weight 'SemiBold'))
        if (-not [string]::IsNullOrWhiteSpace([string]$e.Command)) {
            [void]$sp.Children.Add((New-GuiText -Text ([string]$e.Command) -Size 11.5 -Color '#46525E' -Top 2 -Font (Get-GuiFontStack -Kind 'mono')))
        }
        foreach ($tg in @($e.Tags)) {
            if ([string]::IsNullOrWhiteSpace([string]$tg.Detail)) { continue }
            $lbl = Get-AuditTagLabel -Id ([string]$tg.Id) -L $L
            [void]$sp.Children.Add((New-GuiText -Text ('- ' + $lbl + ': ' + [string]$tg.Detail) -Size 11.5 -Color '#69727D' -Top 1))
        }
        $card.Child = $sp
        [void]$panel.Children.Add($card)
        $shown++
    }
}

# ── [M1] 空间分析视图（按需后台、只读统计；可勾选 24h 前文件走既有清理管线） ──
function Start-GuiSpaceJob {
    if ($null -ne $script:GuiSpaceJob -or $null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $refs = $script:GuiRefs
    if ($null -ne $refs -and $null -ne $refs['TxtSpaceSummary']) {
        $refs['TxtSpaceSummary'].Text = [string]$T.SpaceBusy
    }
    $script:GuiSpaceResult = $null
    $job = Start-GuiBackground -ScriptText $script:GuiSpaceRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue)
    $job.Type = 'space'
    $script:GuiSpaceJob = $job
    Update-GuiSpacePanel
}

function Update-GuiSpaceButtons {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $busy = ($null -ne $script:GuiSpaceJob -or $null -ne $script:GuiJob)
    $res = $script:GuiSpaceResult
    $cats = if ($null -ne $res) { @($res.Categories) } else { @() }
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    $sel = Get-SpaceSelectionSummary -Categories $cats -Selected $script:GuiSpaceSelected
    if ($null -ne $refs['BtnSpaceClean']) { $refs['BtnSpaceClean'].IsEnabled = (-not $busy -and [bool]$sel.HasSelection) }
    if ($null -ne $refs['BtnSpaceSelectAll']) { $refs['BtnSpaceSelectAll'].IsEnabled = (-not $busy -and $null -ne $res) }
    if ($null -ne $refs['BtnSpaceSelectNone']) { $refs['BtnSpaceSelectNone'].IsEnabled = (-not $busy -and [bool]$sel.HasSelection) }
}

function Update-GuiSpaceCardStates {
    $nodes = $script:GuiSpaceCardNodes
    if ($null -eq $nodes) { return }
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    foreach ($id in @($nodes.Keys)) {
        $n = $nodes[$id]
        $key = [string]$id
        $sel = ($script:GuiSpaceSelected.ContainsKey($key) -and [bool]$script:GuiSpaceSelected[$key])
        if ($null -ne $n.Check) { $n.Check.IsChecked = $sel }
        if ($sel) {
            $n.Card.Background = New-GuiBrush '#EAF6F7'
            $n.Card.BorderBrush = New-GuiBrush '#0A5D63'
        } else {
            if ([bool]$n.Selectable) { $n.Card.Background = New-GuiBrush '#FFFFFF' } else { $n.Card.Background = New-GuiBrush '#FAFBFC' }
            $n.Card.BorderBrush = New-GuiBrush '#E3E7EC'
        }
    }
    Update-GuiSpaceButtons
}

function Invoke-GuiSpaceCardClick {
    param([string]$Id)
    if ($null -ne $script:GuiSpaceJob -or $null -ne $script:GuiJob) { return }
    $res = $script:GuiSpaceResult
    if ($null -eq $res) { return }
    $cat = $null
    foreach ($c in @($res.Categories)) { if ([string]$c.Id -eq $Id) { $cat = $c; break } }
    if ($null -eq $cat) { return }
    if (-not [bool]$cat.Cleanable -or [int]$cat.OldFiles -le 0) { return }
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    $cur = ($script:GuiSpaceSelected.ContainsKey($Id) -and [bool]$script:GuiSpaceSelected[$Id])
    $script:GuiSpaceSelected[$Id] = (-not $cur)
    Update-GuiSpaceCardStates
    Update-GuiImpactBody
}

function Clear-GuiSpaceSelection {
    $script:GuiSpaceSelected = @{}
    Update-GuiSpaceCardStates
    Update-GuiImpactBody
}

function Set-GuiSpaceSelectionAll {
    if ($null -ne $script:GuiSpaceJob -or $null -ne $script:GuiJob) { return }
    $script:GuiSpaceSelected = @{}
    $res = $script:GuiSpaceResult
    if ($null -ne $res) {
        foreach ($c in @($res.Categories)) {
            if ([bool]$c.Cleanable -and [int]$c.OldFiles -gt 0) { $script:GuiSpaceSelected[[string]$c.Id] = $true }
        }
    }
    Update-GuiSpaceCardStates
    Update-GuiImpactBody
}

function Update-GuiSpaceImpactBody {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    $body = $refs['ImpactBody']
    if ($null -eq $body) { return }
    $body.Children.Clear()
    $res = $script:GuiSpaceResult
    $busy = ($null -ne $script:GuiSpaceJob -or $null -ne $script:GuiJob)
    $refs['TxtImpactTitle'].Text = [string]$T.ImpactTitle
    $refs['BtnImpactClear'].Content = [string]$T.ClearSel
    $refs['BtnImpactClean'].Content = [string]$T.SpaceCleanBtn
    $refs['BtnImpactClean'].ToolTip = [string]$T.SpaceImpactHint
    if ($null -eq $res) {
        $refs['BtnImpactClear'].IsEnabled = $false
        $refs['BtnImpactClean'].IsEnabled = $false
        [void]$body.Children.Add((New-GuiText -Text ([string]$T.SpaceImpactEmpty) -Size 12.5 -Color '#69727D'))
        return
    }
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    $sel = Get-SpaceSelectionSummary -Categories @($res.Categories) -Selected $script:GuiSpaceSelected
    if (-not [bool]$sel.HasSelection) {
        $refs['BtnImpactClear'].IsEnabled = $false
        $refs['BtnImpactClean'].IsEnabled = $false
        [void]$body.Children.Add((New-GuiText -Text ([string]$T.SpaceImpactNone) -Size 12.5 -Color '#69727D'))
        return
    }
    $refs['BtnImpactClear'].IsEnabled = $true
    $refs['BtnImpactClean'].IsEnabled = (-not $busy)
    [void]$body.Children.Add((New-GuiText -Text ($T.ImpactSummary -f [int]$sel.Files, [double]$sel.SizeMB) -Size 19 -Weight 'SemiBold' -Bottom 4))
    [void]$body.Children.Add((New-GuiText -Text ([string]$T.ImpactCats) -Size 11.5 -Color '#69727D' -Top 10 -Bottom 2))
    $wrap = New-Object System.Windows.Controls.WrapPanel
    foreach ($c in @($sel.Categories)) {
        $lbl = Get-SpaceCategoryLabel -Id ([string]$c.Id) -L $L
        [void]$wrap.Children.Add((New-GuiPill -Text ('{0}×{1}' -f $lbl, [int]$c.OldFiles) -Bg '#EEF2F6' -Fg '#3D4854'))
    }
    [void]$body.Children.Add($wrap)
    [void]$body.Children.Add((New-GuiText -Text ([string]$T.ImpactKinds) -Size 11.5 -Color '#69727D' -Top 8 -Bottom 2))
    $wrap2 = New-Object System.Windows.Controls.WrapPanel
    [void]$wrap2.Children.Add((New-GuiPill -Text ('{0}×{1}' -f [string]$T.SpaceImpactRecycle, [int]$sel.Files) -Bg '#E7F3F4' -Fg '#0A5D63'))
    [void]$body.Children.Add($wrap2)
    [void]$body.Children.Add((New-GuiInfoBar -Text ([string]$T.ImpactNoAdmin) -Bg '#E7F5EC' -Fg '#12683F' -Border '#CDE8D8'))
    $big = New-Object System.Collections.Generic.List[object]
    foreach ($f in @($res.TopFiles)) {
        if (-not [bool]$f.Cleanable) { continue }
        if ([double]$f.SizeMB -lt 1024) { continue }
        $fid = [string]$f.Category
        if (-not $script:GuiSpaceSelected.ContainsKey($fid) -or -not [bool]$script:GuiSpaceSelected[$fid]) { continue }
        [void]$big.Add($f)
    }
    if ($big.Count -gt 0) {
        $names = @(); $n = 0
        foreach ($f in $big) {
            if ($n -ge 3) { break }
            $names += [System.IO.Path]::GetFileName([string]$f.Path)
            $n++
        }
        $nameText = $names -join ', '
        if ($big.Count -gt 3) { $nameText = $nameText + '…' }
        [void]$body.Children.Add((New-GuiText -Text ([string]$T.ImpactBig) -Size 11.5 -Color '#69727D' -Top 12 -Bottom 2))
        [void]$body.Children.Add((New-GuiInfoBar -Text ($T.ImpactBigWarn -f $nameText) -Bg '#FDE8EC' -Fg '#A3243D' -Border '#F5C7CF'))
    }
    [void]$body.Children.Add((New-GuiInfoBar -Text ([string]$T.SpaceImpactHint) -Bg '#FDF6E7' -Fg '#8A5308' -Border '#F1DFC0'))
}

function Update-GuiSpacePanel {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    $busy = ($null -ne $script:GuiSpaceJob)
    $res = $script:GuiSpaceResult
    $refs['BtnSpaceRun'].IsEnabled = (-not $busy -and $null -eq $script:GuiJob)
    $refs['BtnSpaceRun'].Content = [string]$T.SpaceRunBtn
    if ($null -ne $res -and $T.ContainsKey('SpaceRunBtnAgain')) { $refs['BtnSpaceRun'].Content = [string]$T.SpaceRunBtnAgain }
    $catPanel = $refs['SpaceCatList']
    $topPanel = $refs['SpaceTopList']
    if ($null -eq $catPanel -or $null -eq $topPanel) { return }
    $catPanel.Children.Clear()
    $topPanel.Children.Clear()
    $script:GuiSpaceCardNodes = @{}
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    if ($null -eq $res) {
        if (-not $busy) { $refs['TxtSpaceSummary'].Text = [string]$T.SpaceIdle }
        Update-GuiSpaceButtons
        Update-GuiImpactBody
        return
    }
    $sum = [string]$T.SpaceSummary -f [int]$res.Categories.Count, [double]$res.TotalSizeMB, [double]$res.CleanableSizeMB, [int]$res.CleanableFiles, [int]$res.CleanHours, [double]$res.Elapsed
    if ([bool]$res.Truncated) { $sum = $sum + '  ' + [string]$T.SpaceTruncated }
    $refs['TxtSpaceSummary'].Text = $sum
    foreach ($c in @($res.Categories)) {
        $id = [string]$c.Id
        $selectable = ([bool]$c.Cleanable -and [int]$c.OldFiles -gt 0)
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-GuiBrush '#FFFFFF'
        $card.BorderBrush = New-GuiBrush '#E3E7EC'
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(8)
        $card.Padding = [System.Windows.Thickness]::new(12, 9, 12, 9)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)
        $card.Tag = $id
        $sp = New-Object System.Windows.Controls.StackPanel
        $head = New-Object System.Windows.Controls.StackPanel
        $head.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        $chk = New-Object System.Windows.Controls.CheckBox
        $chk.IsHitTestVisible = $false
        $chk.Focusable = $false
        $chk.Margin = [System.Windows.Thickness]::new(0, 0, 8, 0)
        $chk.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        if ([bool]$c.Cleanable) {
            $chk.IsEnabled = $selectable
            $chk.IsChecked = ($selectable -and $script:GuiSpaceSelected.ContainsKey($id) -and [bool]$script:GuiSpaceSelected[$id])
        } else {
            $chk.Visibility = [System.Windows.Visibility]::Collapsed
        }
        [void]$head.Children.Add($chk)
        [void]$head.Children.Add((New-GuiText -Text (Get-SpaceCategoryLabel -Id $id -L $L) -Size 13 -Weight 'SemiBold'))
        $tag = [string]$T.SpaceReadOnlyTag; $bg = '#EEF2F6'; $fg = '#3D4854'
        if ([bool]$c.HintOnly) { $tag = [string]$T.SpaceHintTag; $bg = '#FDF1DF'; $fg = '#8A5308' }
        elseif ([bool]$c.Cleanable -and [int]$c.OldFiles -gt 0) { $tag = [string]$T.SpaceCleanableTag; $bg = '#E2F2F3'; $fg = '#0A5D63' }
        elseif ([bool]$c.Cleanable) { $tag = [string]$T.SpaceNoOldFiles; $bg = '#EEF2F6'; $fg = '#69727D' }
        [void]$head.Children.Add((New-GuiPill -Text $tag -Bg $bg -Fg $fg))
        if ([bool]$c.Truncated) { [void]$head.Children.Add((New-GuiPill -Text ([string]$T.SpaceTruncated) -Bg '#FDE8EC' -Fg '#A3243D')) }
        [void]$sp.Children.Add($head)
        $fmtFiles = if ($L.ContainsKey('SpaceCatFiles')) { [string]$L.SpaceCatFiles } else { '{0:N1} MB · {1} files' }
        $line = $fmtFiles -f [double]$c.SizeMB, [int]$c.Files
        if ([bool]$c.Cleanable) {
            $fmtOld = if ($L.ContainsKey('SpaceCatOldFiles')) { [string]$L.SpaceCatOldFiles } else { 'Can clean: {0} old files / {1:N1} MB' }
            $line = $line + '  |  ' + ($fmtOld -f [int]$c.OldFiles, [double]$c.OldSizeMB)
        }
        [void]$sp.Children.Add((New-GuiText -Text $line -Size 12 -Color '#4B5763' -Top 3))
        if ([string]$c.Path) {
            $ptb = New-GuiText -Text ([string]$c.Path) -Size 11 -Color '#69727D' -Top 2 -Font (Get-GuiFontStack -Kind 'mono') -Wrap $false
            $ptb.TextTrimming = [System.Windows.TextTrimming]::CharacterEllipsis
            $ptb.ToolTip = [string]$c.Path
            [void]$sp.Children.Add($ptb)
        }
        $card.Child = $sp
        if ($selectable) {
            $card.Cursor = [System.Windows.Input.Cursors]::Hand
            $card.Add_MouseLeftButtonDown({ param($s, $e) Invoke-GuiSpaceCardClick -Id ([string]$s.Tag) })
        } else {
            $card.Background = New-GuiBrush '#FAFBFC'
        }
        $script:GuiSpaceCardNodes[$id] = @{ Card = $card; Check = $chk; Selectable = $selectable }
        [void]$catPanel.Children.Add($card)
    }
    $top = @($res.TopFiles)
    if ($top.Count -eq 0) {
        [void]$topPanel.Children.Add((New-GuiText -Text ([string]$T.SpaceTopEmpty) -Size 12.5 -Color '#69727D'))
    } else {
        for ($i = 0; $i -lt $top.Count; $i++) {
            $f = $top[$i]
            $row = New-Object System.Windows.Controls.StackPanel
            $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 7)
            $headTxt = ('{0,2}. {1,9:N1} MB  ·  {2}' -f ($i + 1), [double]$f.SizeMB, (Get-SpaceCategoryLabel -Id ([string]$f.Category) -L $L))
            [void]$row.Children.Add((New-GuiText -Text $headTxt -Size 12 -Color $(if ([bool]$f.Cleanable) { '#0A5D63' } else { '#4B5763' }) -Wrap $false))
            $ptb = New-GuiText -Text ([string]$f.Path) -Size 11 -Color '#69727D' -Top 1 -Font (Get-GuiFontStack -Kind 'mono') -Wrap $false
            $ptb.TextTrimming = [System.Windows.TextTrimming]::CharacterEllipsis
            $ptb.ToolTip = [string]$f.Path
            [void]$row.Children.Add($ptb)
            [void]$topPanel.Children.Add($row)
        }
    }
    Update-GuiSpaceCardStates
    Update-GuiImpactBody
}

function Invoke-GuiSpaceClean {
    if ($null -ne $script:GuiJob -or $null -ne $script:GuiSpaceJob) { return }
    $T = $script:GuiTextCur
    $res = $script:GuiSpaceResult
    if ($null -eq $res) { Show-GuiToast ([string]$T.SpaceCleanSelectOne) 4; return }
    if ($null -eq $script:GuiSpaceSelected) { $script:GuiSpaceSelected = @{} }
    $sel = Get-SpaceSelectionSummary -Categories @($res.Categories) -Selected $script:GuiSpaceSelected
    if (-not [bool]$sel.HasSelection) { Show-GuiToast ([string]$T.SpaceCleanSelectOne) 4; return }
    $catIds = @()
    foreach ($c in @($sel.Categories)) { $catIds += [string]$c.Id }
    $found = Get-SpaceCleanableFindings -Categories $catIds -CleanHours 24 -MaxFiles 20000 -L $script:GuiLangTable
    $items = @($found.Findings)
    if ($items.Count -eq 0) { Show-GuiToast ([string]$T.SpaceCleanNothing) 4; return }
    $mb = [math]::Round((($items | Measure-Object SizeMB -Sum).Sum), 1)
    Show-GuiToast (([string]$T.SpaceCleanToast) -f $items.Count, $mb) 4
    Show-GuiConfirm -Items $items
}

# ── [M3] Appx 孤儿目录审计（只读 + 打开目录，不删除） ──
function Start-GuiAppxJob {
    if ($null -ne $script:GuiAppxJob -or $null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $refs = $script:GuiRefs
    if ($null -ne $refs -and $null -ne $refs['TxtAppxSummary']) { $refs['TxtAppxSummary'].Text = [string]$T.AppxRunning }
    $script:GuiAppxResult = $null
    $job = Start-GuiBackground -ScriptText $script:GuiAppxRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue)
    $job.Type = 'appx'
    $script:GuiAppxJob = $job
    Update-GuiAppxPanel
}

function Update-GuiAppxPanel {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    if ($null -ne $refs['BtnHealthAppx']) { $refs['BtnHealthAppx'].IsEnabled = ($null -eq $script:GuiAppxJob -and $null -eq $script:GuiJob) }
    $panel = $refs['AppxList']
    if ($null -eq $panel) { return }
    $panel.Children.Clear()
    $res = $script:GuiAppxResult
    if ($null -ne $script:GuiAppxJob) { return }
    if ($null -eq $res) { return }
    $scope = if ([string]$res.Scope -eq 'AllUsers') { [string]$L.AppxScopeAll } else { [string]$L.AppxScopeUser }
    $fmt = if ($L.ContainsKey('AppxSummary')) { [string]$L.AppxSummary } else { '{0} / {1} / {2} / {3} / {4}' }
    $sum = $fmt -f $scope, [int]$res.Total, [int]$res.ThirdParty, [int]$res.Whitelisted, [int]$res.Orphans, [double]$res.Elapsed
    if ([bool]$res.Degraded) {
        $msg = if ([string]$res.DegradeReason -eq 'AllUsersFailed') { [string]$L.AppxDegradedFail } else { [string]$L.AppxDegradedAdmin }
        $sum = $sum + '  ' + $msg
    }
    $refs['TxtAppxSummary'].Text = $sum
    $items = New-Object System.Collections.Generic.List[object]
    foreach ($p in @($res.Packages)) {
        [void]$items.Add(@{ Title = [string]$p.Name; Sub = [string]$p.Publisher; Path = [string]$p.InstallLocation; HasVhdx = [bool]$p.HasVhdx; Orphan = $false })
    }
    foreach ($o in @($res.OrphanDirs)) {
        [void]$items.Add(@{ Title = [string]$o.Name; Sub = [string]$L.AppxOrphanTitle; Path = [string]$o.Path; HasVhdx = [bool]$o.HasVhdx; Orphan = $true })
    }
    if ($items.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.AppxNone) -Size 12.5 -Color '#69727D'))
        return
    }
    $shown = 0
    foreach ($it in $items) {
        if ($shown -ge 120) { break }
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-GuiBrush '#FFFFFF'
        $card.BorderBrush = New-GuiBrush '#E3E7EC'
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(8)
        $card.Padding = [System.Windows.Thickness]::new(12, 9, 12, 9)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-GuiText -Text ([string]$it.Title) -Size 12.5 -Weight 'SemiBold'))
        if ([string]$it.Sub) { [void]$sp.Children.Add((New-GuiText -Text ([string]$it.Sub) -Size 11.5 -Color '#69727D' -Top 2)) }
        if ([string]$it.Path) { [void]$sp.Children.Add((New-GuiText -Text ([string]$it.Path) -Size 11.5 -Color '#46525E' -Top 2 -Font (Get-GuiFontStack -Kind 'mono'))) }
        if ([bool]$it.HasVhdx) { [void]$sp.Children.Add((New-GuiText -Text ('! ' + [string]$L.AppxVhdxHint) -Size 11.5 -Color '#8A5308' -Top 2)) }
        if ([string]$it.Path -and (Test-Path -LiteralPath $it.Path -ErrorAction SilentlyContinue)) {
            $row = New-Object System.Windows.Controls.StackPanel
            $row.Orientation = [System.Windows.Controls.Orientation]::Horizontal
            $row.Margin = [System.Windows.Thickness]::new(0, 6, 0, 0)
            $btn = New-GuiButton -Text ([string]$T.AppxOpenDir) -StyleKey 'BtnSmallStyle'
            $btn.Tag = [string]$it.Path
            $btn.Add_Click({
                param($s, $e)
                $p = [string]$s.Tag
                if ($p -and (Test-Path -LiteralPath $p -ErrorAction SilentlyContinue)) {
                    $fake = [pscustomobject]@{ Target = $p; RemoveData = $null }
                    $loc = Get-GuiOpenLocation -Item $fake
                    if ($null -ne $loc -and $loc.Path) { Start-Process explorer.exe -ArgumentList ('"' + $loc.Path + '"') }
                }
            })
            [void]$row.Children.Add($btn)
            [void]$sp.Children.Add($row)
        }
        $card.Child = $sp
        [void]$panel.Children.Add($card)
        $shown++
    }
}

# ── [M5] 字体 / 文件关联只读审计 ──
function Start-GuiAssocJob {
    if ($null -ne $script:GuiAssocJob -or $null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $refs = $script:GuiRefs
    if ($null -ne $refs -and $null -ne $refs['TxtAssocSummary']) { $refs['TxtAssocSummary'].Text = [string]$T.AssocRunning }
    $script:GuiAssocResult = $null
    $job = Start-GuiBackground -ScriptText $script:GuiAssocRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue)
    $job.Type = 'assoc'
    $script:GuiAssocJob = $job
    Update-GuiAssocPanel
}

function Update-GuiAssocPanel {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if ($null -ne $refs['BtnHealthAssoc']) { $refs['BtnHealthAssoc'].IsEnabled = ($null -eq $script:GuiAssocJob -and $null -eq $script:GuiJob) }
    $panel = $refs['AssocList']
    if ($null -eq $panel) { return }
    $panel.Children.Clear()
    $res = $script:GuiAssocResult
    if ($null -ne $script:GuiAssocJob -or $null -eq $res) { return }
    $refs['TxtAssocSummary'].Text = ([string]$T.AssocSummary -f [int]$res.Count, [double]$res.Elapsed)
    if ([int]$res.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.AssocNone) -Size 12.5 -Color '#69727D'))
        return
    }
    $shown = 0
    foreach ($e in @($res.Entries)) {
        if ($shown -ge 40) { break }
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-GuiBrush '#FFFFFF'
        $card.BorderBrush = New-GuiBrush '#E3E7EC'
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(8)
        $card.Padding = [System.Windows.Thickness]::new(12, 9, 12, 9)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-GuiText -Text ([string]$e.Title) -Size 12.5 -Weight 'SemiBold'))
        [void]$sp.Children.Add((New-GuiText -Text ([string]$e.Target) -Size 11.5 -Color '#46525E' -Top 2 -Font (Get-GuiFontStack -Kind 'mono')))
        [void]$sp.Children.Add((New-GuiText -Text ([string]$e.Detail) -Size 11.5 -Color '#69727D' -Top 2))
        $card.Child = $sp
        [void]$panel.Children.Add($card)
        $shown++
    }
    if ([bool]$res.Truncated) { [void]$panel.Children.Add((New-GuiText -Text ([string]$T.AssocTruncated) -Size 11.5 -Color '#8A5308' -Top 4)) }
}

# ── [M9] 体检页顶部评分卡 + 扣分明细 + 最近 12 次趋势 + 战报 ──
function Update-GuiHealthScore {
    $refs = $script:GuiRefs
    if ($null -eq $refs -or $null -eq $refs['HealthScoreCard']) { return }
    $card = $refs['HealthScoreCard']
    $card.Children.Clear()
    $L = $script:GuiLangTable
    $T = $script:GuiTextCur
    if (-not $script:GuiScanned -or $script:GuiItems.Count -eq 0) {
        [void]$card.Children.Add((New-GuiText -Text ([string]$T.HealthEmpty) -Size 13 -Color '#69727D'))
        return
    }
    $score = Get-HealthScore -Items $script:GuiItems
    $trend = @(Get-ScanHistoryTrend -Max 12)
    $battle = Get-CleanBattleReport
    $gradeKey = 'HealthGrade' + [string]$score.Grade
    $gradeLbl = if ($L.ContainsKey($gradeKey)) { [string]$L[$gradeKey] } else { [string]$score.Grade }
    $border = New-Object System.Windows.Controls.Border
    $border.Background = New-GuiBrush '#FFFFFF'
    $border.BorderBrush = New-GuiBrush '#E3E7EC'
    $border.BorderThickness = [System.Windows.Thickness]::new(1)
    $border.CornerRadius = [System.Windows.CornerRadius]::new(9)
    $border.Padding = [System.Windows.Thickness]::new(16, 13, 16, 13)
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-GuiText -Text ([string]$L.HealthScoreTitle) -Size 14.5 -Weight 'SemiBold'))
    $head = New-Object System.Windows.Controls.StackPanel
    $head.Orientation = [System.Windows.Controls.Orientation]::Horizontal
    [void]$head.Children.Add((New-GuiText -Text ([string]$score.Score + ' / 100') -Size 22 -Weight 'Bold' -Color '#0A5D63' -Top 4))
    $bg = '#EEF2F6'; $fg = '#3D4854'
    if ($score.Score -ge 90) { $bg = '#E7F5EC'; $fg = '#12683F' }
    elseif ($score.Score -lt 50) { $bg = '#FDE8EC'; $fg = '#A3243D' }
    $pill = New-GuiPill -Text $gradeLbl -Bg $bg -Fg $fg
    $pill.Margin = [System.Windows.Thickness]::new(10, 8, 0, 0)
    [void]$head.Children.Add($pill)
    [void]$sp.Children.Add($head)
    $bar = New-Object System.Windows.Controls.ProgressBar
    $bar.Maximum = 100; $bar.Value = [double]$score.Score; $bar.Height = 8
    $bar.Margin = [System.Windows.Thickness]::new(0, 8, 0, 0)
    [void]$sp.Children.Add($bar)
    $fmt = if ($L.ContainsKey('HealthScoreLine')) { [string]$L.HealthScoreLine } else { '{0} ({1}) · {2} items · {3:N1} MB' }
    [void]$sp.Children.Add((New-GuiText -Text ($fmt -f [int]$score.Score, $gradeLbl, [int]$score.Count, [double]$score.SizeMB) -Size 12 -Color '#4B5763' -Top 6))
    if (@($score.Details).Count -eq 0) {
        [void]$sp.Children.Add((New-GuiText -Text ('  ' + [string]$L.HealthScoreClean) -Size 12 -Color '#12683F' -Top 3))
    } else {
        foreach ($d in @($score.Details)) {
            $lbl = Get-HealthScoreDetailLabel -Id ([string]$d.Id) -L $L
            [void]$sp.Children.Add((New-GuiText -Text ('  - ' + $lbl + ': -' + [int]$d.Points) -Size 12 -Color '#8A5308' -Top 2))
        }
    }
    [void]$sp.Children.Add((New-GuiText -Text ([string]$L.HealthTrendTitle) -Size 12.5 -Weight 'SemiBold' -Top 10))
    if (@($trend).Count -eq 0) {
        [void]$sp.Children.Add((New-GuiText -Text ('  ' + [string]$L.HealthTrendEmpty) -Size 11.5 -Color '#69727D' -Top 2))
    } else {
        foreach ($r in @($trend)) {
            $sc = if ($null -eq $r.Score) { [string]$L.HealthTrendLegacy } else { ('{0}' -f [int]$r.Score) }
            $line = ('  {0,-18}  {1,-6} | {2,4} items | {3,8:N1} MB | High {4}' -f [string]$r.Date, $sc, [int]$r.Count, [double]$r.SizeMB, [int]$r.High)
            [void]$sp.Children.Add((New-GuiText -Text $line -Size 11.5 -Color '#4B5763' -Top 1 -Font (Get-GuiFontStack -Kind 'mono')))
        }
    }
    if ($L.ContainsKey('HealthBattleLine')) {
        [void]$sp.Children.Add((New-GuiText -Text ([string]$L.HealthBattleTitle) -Size 12.5 -Weight 'SemiBold' -Top 10))
        [void]$sp.Children.Add((New-GuiText -Text ('  ' + ([string]$L.HealthBattleLine -f [int]$battle.Batches, [int]$battle.Ok, [int]$battle.Fail)) -Size 11.5 -Color '#4B5763' -Top 2))
        [void]$sp.Children.Add((New-GuiText -Text ('  ' + [string]$L.HealthBattleNote) -Size 11 -Color '#69727D' -Top 1))
    }
    $border.Child = $sp
    [void]$card.Children.Add($border)
}

# ── [M8] 备份治理后台任务 ──
function New-GuiButton {
    param([string]$Text, [string]$StyleKey = 'BtnStyle', [double]$PadX = 12, [double]$PadY = 5)
    $b = New-Object System.Windows.Controls.Button
    $b.Style = $script:GuiWindow.FindResource($StyleKey)
    $b.Content = $Text
    $b.Padding = [System.Windows.Thickness]::new($PadX, $PadY, $PadX, $PadY)
    return $b
}

function Start-GuiBackupJob {
    param([string]$Action, $Payload)
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    Set-GuiBusy -Visible $true -Title ([string]$T.BackupBusyTitle) -Log ('[' + $Action + ']')
    $json = ''
    try { $json = ConvertTo-Json -InputObject $Payload -Depth 6 -Compress } catch { $json = '{}' }
    $job = Start-GuiBackground -ScriptText $script:GuiBackupRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiRoot, $script:GuiQueue, $Action, $json)
    $job.Type = 'backup'
    $script:GuiJob = $job
}

function Update-GuiView {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $v = [string]$script:GuiView
    Set-GuiVisible $refs['ViewScan'] ($v -eq 'scan')
    Set-GuiVisible $refs['ViewTasks'] ($v -eq 'tasks')
    Set-GuiVisible $refs['ViewBackup'] ($v -eq 'backup')
    Set-GuiVisible $refs['ViewIgnore'] ($v -eq 'ignore')
    Set-GuiVisible $refs['ViewRules'] ($v -eq 'rules')
    Set-GuiVisible $refs['ViewSpace'] ($v -eq 'space')
    Set-GuiVisible $refs['ViewExport'] ($v -eq 'export')
    Set-GuiVisible $refs['ViewSchedule'] ($v -eq 'schedule')
    Set-GuiVisible $refs['ViewHealth'] ($v -eq 'health')
    Set-GuiVisible $refs['ViewSnapshot'] ($v -eq 'snapshots')
    Set-GuiVisible $refs['ViewSettings'] ($v -eq 'settings')
    # 影响面面板只在有「待清理选择集」的视图显示（扫描结果 / 空间分析），其余视图隐藏并让出宽度
    $showImpact = ($v -eq 'scan' -or $v -eq 'space')
    Set-GuiVisible $refs['ImpactPanel'] $showImpact
    if ($null -ne $refs['ImpactCol']) {
        if ($showImpact) { $refs['ImpactCol'].Width = [System.Windows.GridLength]::new(318) }
        else { $refs['ImpactCol'].Width = [System.Windows.GridLength]::new(0) }
    }
    if ($v -eq 'tasks') { Update-GuiTasks }
    if ($v -eq 'schedule') { Update-GuiSchedule }
    if ($v -eq 'health') { Update-GuiHealth }
    if ($v -eq 'snapshots') { Update-GuiSnapshots }
    foreach ($pair in @(@('NavScan', 'scan'), @('NavTasks', 'tasks'), @('NavHealth', 'health'), @('NavSnapshots', 'snapshots'), @('NavBackup', 'backup'), @('NavIgnore', 'ignore'), @('NavRules', 'rules'), @('NavSpace', 'space'), @('NavExport', 'export'), @('NavSchedule', 'schedule'), @('NavSettings', 'settings'))) {
        $b = $refs[$pair[0]]
        if ($null -ne $b) {
            if ($v -eq $pair[1]) {
                $b.Background = New-GuiBrush '#DCE9EA'
                $b.Foreground = New-GuiBrush '#0A5D63'
                $b.FontWeight = [System.Windows.FontWeights]::SemiBold
            } else {
                $b.Background = New-GuiBrush '#00000000'
                $b.Foreground = New-GuiBrush '#4B5763'
                $b.FontWeight = [System.Windows.FontWeights]::Normal
            }
        }
    }
    if ($v -eq 'backup') { Update-GuiBackupList }
    elseif ($v -eq 'ignore') { Update-GuiIgnoreList }
    elseif ($v -eq 'rules') { Update-GuiRules }
    elseif ($v -eq 'space') { Update-GuiSpacePanel }
    elseif ($v -eq 'export') { Update-GuiExportInfo }
    elseif ($v -eq 'scan') { Update-GuiImpactBody }
}

function Get-GuiScheduleConfigFromUi {
    # 从界面控件读出计划配置（GUI 与 CLI 共用 wintrash.schedule.json）
    $refs = $script:GuiRefs
    $cfg = Get-ScheduleConfig
    if ($null -eq $refs) { return $cfg }
    $fi = $refs['CmbFreq'].SelectedItem
    if ($null -ne $fi -and $null -ne $fi.Tag) { $cfg.frequency = [string]$fi.Tag }
    $di = $refs['CmbDay'].SelectedItem
    if ($null -ne $di -and $null -ne $di.Tag) { $cfg.day = [int]$di.Tag }
    $wi = $refs['CmbWeekday'].SelectedItem
    if ($null -ne $wi -and $null -ne $wi.Tag) { $cfg.weekday = [int]$wi.Tag }
    $tm = [string]$refs['TxtSchedTime'].Text
    if ($tm.Trim()) { $cfg.time = $tm.Trim() }
    $nm = [string]$refs['TxtSchedName'].Text
    if ($nm.Trim()) { $cfg.taskName = $nm.Trim() }
    $cfg.scanOtherUsers = ($refs['ChkOtherUsers'].IsChecked -eq $true)
    $cfg.enabled = $true
    return $cfg
}

function Update-GuiSchedule {
    # [B3] 计划任务视图：读配置 -> 填控件 + 显示任务状态
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    $cfg = Get-ScheduleConfig

    $cmbF = $refs['CmbFreq']
    $cmbF.Items.Clear()
    $idxF = 0
    $fi = 0
    foreach ($k in @('monthly', 'weekly', 'daily')) {
        $it = New-Object System.Windows.Controls.ComboBoxItem
        $label = [string]$k
        if ($null -ne $L -and $null -ne $L.SchedFreqs -and $L.SchedFreqs.ContainsKey($k)) { $label = [string]$L.SchedFreqs[$k] }
        $it.Content = $label
        $it.Tag = $k
        [void]$cmbF.Items.Add($it)
        if ($k -eq [string]$cfg.frequency) { $idxF = $fi }
        $fi++
    }
    $cmbF.SelectedIndex = $idxF

    $cmbD = $refs['CmbDay']
    $cmbD.Items.Clear()
    $idxD = 0
    for ($d = 1; $d -le 31; $d++) {
        $it = New-Object System.Windows.Controls.ComboBoxItem
        $it.Content = [string]$d
        $it.Tag = $d
        [void]$cmbD.Items.Add($it)
        if ($d -eq [int]$cfg.day) { $idxD = $d - 1 }
    }
    $cmbD.SelectedIndex = $idxD

    $cmbW = $refs['CmbWeekday']
    $cmbW.Items.Clear()
    $idxW = 0
    for ($w = 0; $w -le 6; $w++) {
        $it = New-Object System.Windows.Controls.ComboBoxItem
        $label = [string]$w
        if ($null -ne $L -and $null -ne $L.SchedWeekdays) {
            $lk = [string]$L.SchedWeekdays[[string]$w]
            if ($lk) { $label = $lk }
        }
        $it.Content = $label
        $it.Tag = $w
        [void]$cmbW.Items.Add($it)
        if ($w -eq [int]$cfg.weekday) { $idxW = $w }
    }
    $cmbW.SelectedIndex = $idxW

    $refs['TxtSchedTime'].Text = [string]$cfg.time
    $refs['TxtSchedName'].Text = [string]$cfg.taskName
    $refs['ChkOtherUsers'].IsChecked = ([bool]$cfg.scanOtherUsers)

    $task = $null
    try { $task = Get-ScheduleTask -TaskName ([string]$cfg.taskName) } catch { $task = $null }
    $state = $L.SchedNotExists
    if ($null -ne $task) { $state = $L.SchedExists }
    $summary = ''
    try { $summary = Get-ScheduleSummary -Config $cfg -L $L } catch { $summary = '' }
    $refs['TxtSchedState'].Text = ([string]$cfg.taskName + ' - ' + [string]$state + ' - ' + $summary)
    $refs['TxtSchedKind'].Text = [string]$T.TaskReadOnly
}

function Invoke-GuiScheduleSave {
    # [B3] 保存 wintrash.schedule.json
    $T = $script:GuiTextCur
    try {
        $cfg = Get-GuiScheduleConfigFromUi
        Save-ScheduleConfig -Config $cfg
        Show-GuiToast ($T.SchedSaved -f [string]$script:scheduleFile) 3.5
        Update-GuiSchedule
    } catch {
        Show-GuiToast ($T.SchedFail -f $_.Exception.Message) 5
    }
}

function Invoke-GuiScheduleApply {
    # [B3] 创建 / 更新计划任务（动作永远是 -Action scan）
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    try {
        $cfg = Get-GuiScheduleConfigFromUi
        Save-ScheduleConfig -Config $cfg
        $r = Invoke-ScheduleTaskApply -Config $cfg -ScriptPath $script:GuiSelfPath
        if ($r.Ok) {
            $summary = ''
            try { $summary = Get-ScheduleSummary -Config $cfg -L $L } catch { $summary = '' }
            Show-GuiToast ($L.SchedCreated -f [string]$cfg.taskName, $summary) 4.5
        } else {
            Show-GuiToast ($T.SchedFail -f [string]$r.Code) 5
        }
        Update-GuiSchedule
    } catch {
        Show-GuiToast ($T.SchedFail -f $_.Exception.Message) 5
    }
}

function Invoke-GuiScheduleDelete {
    # [B3] 删除计划任务
    $T = $script:GuiTextCur
    $L = $script:GuiLangTable
    try {
        $cfg = Get-GuiScheduleConfigFromUi
        $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.DeleteTask + '? ' + [string]$cfg.taskName), $T.SchedTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
        if ($ans -ne [System.Windows.MessageBoxResult]::OK) { return }
        $r = Invoke-ScheduleTaskDelete -Config $cfg
        if ($r.Ok) { Show-GuiToast $T.SchedDeleted 4 }
        else { Show-GuiToast ($T.SchedFail -f [string]$r.Code) 5 }
        Update-GuiSchedule
    } catch {
        Show-GuiToast ($T.SchedFail -f $_.Exception.Message) 5
    }
}

function Invoke-GuiScheduleOpenFolder {
    # 打开配置文件所在目录
    try {
        $dir = Split-Path -Parent ([string]$script:scheduleFile)
        if ($dir -and (Test-Path -LiteralPath $dir)) {
            Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $dir + '"') | Out-Null
        }
    } catch { }
}

function Update-GuiTasks {
    # 任务视图：当前后台任务 + 备份快照
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['TaskList']
    $panel.Children.Clear()
    $T = $script:GuiTextCur

    $row = New-Object System.Windows.Controls.Border
    $row.Background = New-GuiBrush '#FFFFFF'
    $row.BorderBrush = New-GuiBrush '#E3E7EC'
    $row.BorderThickness = [System.Windows.Thickness]::new(1)
    $row.CornerRadius = [System.Windows.CornerRadius]::new(9)
    $row.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
    $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((New-GuiText -Text ([string]$T.TaskState) -Size 13 -Weight 'SemiBold'))
    $state = '-'
    if ($null -ne $script:GuiJob) { $state = [string]$script:GuiJob.Type }
    [void]$sp.Children.Add((New-GuiText -Text $state -Size 12 -Color '#69727D'))
    [void]$sp.Children.Add((New-GuiText -Text ([string]$T.TaskKind + ': ' + [string]$T.TaskReadOnly) -Size 12 -Color '#69727D' -Top 3))
    $row.Child = $sp
    [void]$panel.Children.Add($row)

    $root = Join-Path $script:GuiRoot 'WinTrashBackups'
    $dirs = @()
    if (Test-Path -LiteralPath $root) {
        $dirs = @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
    }
    if ($dirs.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.TaskEmpty) -Size 13 -Color '#69727D'))
        return
    }
    foreach ($d in $dirs) {
        $files = @(Get-ChildItem -LiteralPath $d.FullName -File -Recurse -ErrorAction SilentlyContinue)
        $bytes = 0.0
        foreach ($f in $files) { $bytes += [double]$f.Length }
        $mb = [math]::Round($bytes / 1MB, 1)
        $r2 = New-Object System.Windows.Controls.Border
        $r2.Background = New-GuiBrush '#FFFFFF'
        $r2.BorderBrush = New-GuiBrush '#E3E7EC'
        $r2.BorderThickness = [System.Windows.Thickness]::new(1)
        $r2.CornerRadius = [System.Windows.CornerRadius]::new(9)
        $r2.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
        $r2.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
        $g = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition
        $c2 = New-Object System.Windows.Controls.ColumnDefinition
        $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
        $g.ColumnDefinitions.Add($c1)
        $g.ColumnDefinitions.Add($c2)
        $sp2 = New-Object System.Windows.Controls.StackPanel
        [void]$sp2.Children.Add((New-GuiText -Text ([string]$T.Snapshots) -Size 12 -Weight 'SemiBold'))
        [void]$sp2.Children.Add((New-GuiText -Text ([string]$d.Name) -Size 13 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Top 2))
        [void]$sp2.Children.Add((New-GuiText -Text ($T.BackupSubRow -f $files.Count, $mb) -Size 12 -Color '#69727D' -Wrap $false))
        [void]$g.Children.Add($sp2)
        $btns = New-Object System.Windows.Controls.StackPanel
        $btns.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        $btns.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $bRestore = New-Object System.Windows.Controls.Button
        $bRestore.Style = $script:GuiWindow.FindResource('BtnPrimaryStyle')
        $bRestore.Content = $T.Restore
        $bRestore.Padding = [System.Windows.Thickness]::new(12, 5, 12, 5)
        $bRestore.Tag = $d.FullName
        $bRestore.Add_Click({
            param($s, $e)
            $dir = [string]$s.Tag
            $T2 = $script:GuiTextCur
            $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, ($T2.RestoreAsk -f $dir), $T2.RestoreTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
            if ($ans -eq [System.Windows.MessageBoxResult]::OK) { Start-GuiRestoreJob -Dir $dir }
        })
        [void]$btns.Children.Add($bRestore)
        [System.Windows.Controls.Grid]::SetColumn($btns, 1)
        [void]$g.Children.Add($btns)
        $r2.Child = $g
        [void]$panel.Children.Add($r2)
    }
}

function Update-GuiHealth {
    # [C2] 一键体检：把扫描结果分成三步（基础清理 / 深度清理 / 安全审计）
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['HealthList']
    $panel.Children.Clear()
    $T = $script:GuiTextCur
    $busy = ($null -ne $script:GuiJob)
    $refs['BtnHealthRun'].IsEnabled = (-not $busy)
    $refs['BtnHealthRescan'].IsEnabled = (-not $busy)
    Update-GuiHealthScore
    Update-GuiAuditPanel
    Update-GuiAppxPanel
    if (-not $script:GuiScanned -or $script:GuiItems.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.HealthEmpty) -Size 13 -Color '#69727D'))
        return
    }
    foreach ($rep in @(Get-HealthReport -Items $script:GuiItems)) {
        $card = New-Object System.Windows.Controls.Border
        $card.Background = New-GuiBrush '#FFFFFF'
        $card.BorderBrush = New-GuiBrush '#E3E7EC'
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(9)
        $card.Padding = [System.Windows.Thickness]::new(16, 13, 16, 13)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 10)
        $sp = New-Object System.Windows.Controls.StackPanel

        $head = New-Object System.Windows.Controls.StackPanel
        $head.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        [void]$head.Children.Add((New-GuiText -Text (Get-HealthStepTitle -Step $rep -L $T) -Size 14.5 -Weight 'SemiBold'))
        $riskLabel = Get-HealthRiskLabel -Risk ([string]$rep.Risk) -L $T
        $riskBg = '#EEF2F6'; $riskFg = '#3D4854'
        if ([string]$rep.Risk -eq 'High') { $riskBg = '#FDE8EC'; $riskFg = '#A3243D' }
        elseif ([string]$rep.Risk -eq 'Medium') { $riskBg = '#FDF1DF'; $riskFg = '#8A5308' }
        [void]$head.Children.Add((New-GuiPill -Text $riskLabel -Bg $riskBg -Fg $riskFg))
        [void]$sp.Children.Add($head)

        $desc = Get-HealthStepDesc -Step $rep -L $T
        if ($desc) { [void]$sp.Children.Add((New-GuiText -Text $desc -Size 12 -Color '#69727D' -Top 4)) }

        $sumText = ([string]$T.HealthStepSummary) -f ([int]$rep.Count), ([double]$rep.SizeMB), ([string]$riskLabel)
        [void]$sp.Children.Add((New-GuiText -Text $sumText -Size 12.5 -Color '#4B5763' -Top 6))
        if ($rep.Cleanable) {
            $cleanText = ([string]$T.HealthCleanable) -f ([int]$rep.Removable)
            [void]$sp.Children.Add((New-GuiText -Text $cleanText -Size 12 -Color '#0A5D63' -Top 2))
        } else {
            [void]$sp.Children.Add((New-GuiText -Text ([string]$T.HealthAuditOnly) -Size 12 -Color '#8A5308' -Top 2))
        }

        $shown = 0
        foreach ($it in @($rep.Items)) {
            if ($shown -ge 6) { break }
            if ($it.Ignored) { continue }
            [void]$sp.Children.Add((New-GuiText -Text ('• [' + [string]$it.CatLabel + '] ' + [string]$it.Name) -Size 12 -Color '#69727D' -Top 3 -Font (Get-GuiFontStack -Kind 'mono')))
            $shown++
        }

        if ($rep.Cleanable -and [int]$rep.Removable -gt 0) {
            $row = New-Object System.Windows.Controls.StackPanel
            $row.Orientation = [System.Windows.Controls.Orientation]::Horizontal
            $row.Margin = [System.Windows.Thickness]::new(0, 10, 0, 0)
            $btn = New-Object System.Windows.Controls.Button
            $btn.Style = $script:GuiWindow.FindResource('BtnPrimaryStyle')
            $btn.Content = [string]$T.HealthCleanBtn
            $btn.Padding = [System.Windows.Thickness]::new(12, 5, 12, 5)
            $btn.Tag = [string]$rep.Id
            $btn.Add_Click({ param($s, $e) Invoke-GuiHealthClean -Step ([string]$s.Tag) })
            [void]$row.Children.Add($btn)
            [void]$sp.Children.Add($row)
        }

        $card.Child = $sp
        [void]$panel.Children.Add($card)
    }
}

function Invoke-GuiHealthRun {
    # [C2] 开始体检：还没扫过就先扫一次，扫过就直接出报告
    if ($null -ne $script:GuiJob) { return }
    $script:GuiView = 'health'
    Update-GuiView
    if (-not $script:GuiScanned -or $script:GuiItems.Count -eq 0) {
        Start-GuiScan
        return
    }
    Update-GuiHealth
}

function Invoke-GuiHealthRescan {
    # [C2] 重新扫描后再体检
    if ($null -ne $script:GuiJob) { return }
    $script:GuiView = 'health'
    Update-GuiView
    Start-GuiScan
}

function Invoke-GuiHealthClean {
    # [C2] 清理某一步：直接带本步目标弹确认（不改写扫描勾选、不跳转视图）
    param([string]$Step)
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $rep = $null
    foreach ($r in @(Get-HealthReport -Items $script:GuiItems)) {
        if ([string]$r.Id -eq $Step) { $rep = $r; break }
    }
    if ($null -eq $rep -or -not [bool]$rep.Cleanable) { return }
    $targets = New-Object System.Collections.Generic.List[object]
    foreach ($it in $script:GuiItems) {
        $hit = $false
        foreach ($cat in @($rep.Categories)) {
            if ([string]$it.Category -eq [string]$cat) { $hit = $true; break }
        }
        if ($hit -and [string]$it.RemoveKind -ne 'None' -and -not $it.Ignored) { [void]$targets.Add($it) }
    }
    if ($targets.Count -eq 0) {
        Show-GuiToast ([string]$T.HealthNothing) 4
        return
    }
    Show-GuiToast (([string]$T.HealthCleanSelected) -f $targets.Count) 4
    Show-GuiConfirm -Items @($targets.ToArray())
}

function Update-GuiSnapshots {
    # [C4] 快照对比与回滚中心：快照列表 + 最近两次差异 + 可回滚批次
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $panel = $refs['SnapList']
    $bpanel = $refs['SnapBatchList']
    if ($null -eq $panel -or $null -eq $bpanel) { return }
    $panel.Children.Clear()
    $bpanel.Children.Clear()
    $T = $script:GuiTextCur

    $snapRoot = Join-Path $script:GuiRoot 'WinTrashSnapshots'
    $snaps = @(Get-SnapshotList -Root $snapRoot)
    if ($snaps.Count -ge 2) {
        $oldSnap = Get-SnapshotDetail -Path $snaps[1].Path
        $newSnap = Get-SnapshotDetail -Path $snaps[0].Path
        if ($null -ne $oldSnap -and $null -ne $newSnap) {
            $cmp = Compare-SnapshotState -Old $oldSnap -New $newSnap
            $parts = @(
                ([string]$T.SnapAdded -f @($cmp.Added).Count),
                ([string]$T.SnapRemoved -f @($cmp.Removed).Count),
                ([string]$T.SnapKept -f [int]$cmp.Kept),
                ([string]$T.SnapSysChanged -f @($cmp.SystemChanges).Count)
            )
            $refs['TxtSnapDiff'].Text = [string]::Join('   |   ', $parts)
        } else {
            $refs['TxtSnapDiff'].Text = [string]$T.SnapEmpty
        }
    } else {
        $refs['TxtSnapDiff'].Text = [string]$T.SnapEmpty
    }

    if ($snaps.Count -eq 0) {
        [void]$panel.Children.Add((New-GuiText -Text ([string]$T.SnapEmpty) -Size 13 -Color '#69727D'))
    } else {
        foreach ($s in $snaps) {
            $row = New-Object System.Windows.Controls.Border
            $row.Background = New-GuiBrush '#FFFFFF'
            $row.BorderBrush = New-GuiBrush '#E3E7EC'
            $row.BorderThickness = [System.Windows.Thickness]::new(1)
            $row.CornerRadius = [System.Windows.CornerRadius]::new(9)
            $row.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
            $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
            $g = New-Object System.Windows.Controls.Grid
            $c1 = New-Object System.Windows.Controls.ColumnDefinition
            $c2 = New-Object System.Windows.Controls.ColumnDefinition
            $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
            $g.ColumnDefinitions.Add($c1)
            $g.ColumnDefinitions.Add($c2)
            $sp = New-Object System.Windows.Controls.StackPanel
            [void]$sp.Children.Add((New-GuiText -Text ([string]$s.Name) -Size 13 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Bottom 2))
            $sub = ([string]$s.Date + ' · ' + [string]$s.Label + ' · ' + [string]$s.Total + ' items · ' + [string]$s.SizeMB + ' MB')
            [void]$sp.Children.Add((New-GuiText -Text $sub -Size 12 -Color '#69727D' -Wrap $false))
            [void]$g.Children.Add($sp)
            $bDel = New-Object System.Windows.Controls.Button
            $bDel.Style = $script:GuiWindow.FindResource('BtnStyle')
            $bDel.Content = $T.SnapDelete
            $bDel.Padding = [System.Windows.Thickness]::new(10, 5, 10, 5)
            $bDel.Tag = [string]$s.Path
            $bDel.Add_Click({
                param($s2, $e)
                [void](Remove-SnapshotState -Path ([string]$s2.Tag))
                Update-GuiSnapshots
            })
            [System.Windows.Controls.Grid]::SetColumn($bDel, 1)
            [void]$g.Children.Add($bDel)
            $row.Child = $g
            [void]$panel.Children.Add($row)
        }
    }

    $batches = @(Get-BackupBatchInfo -Root (Join-Path $script:GuiRoot 'WinTrashBackups'))
    if ($batches.Count -eq 0) {
        [void]$bpanel.Children.Add((New-GuiText -Text ([string]$T.SnapBatchEmpty) -Size 13 -Color '#69727D'))
        return
    }
    foreach ($b in $batches) {
        $row = New-Object System.Windows.Controls.Border
        $row.Background = New-GuiBrush '#FFFFFF'
        $row.BorderBrush = New-GuiBrush '#E3E7EC'
        $row.BorderThickness = [System.Windows.Thickness]::new(1)
        $row.CornerRadius = [System.Windows.CornerRadius]::new(9)
        $row.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
        $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
        $g = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition
        $c2 = New-Object System.Windows.Controls.ColumnDefinition
        $c2.Width = [System.Windows.GridLength]::new(0, [System.Windows.GridUnitType]::Auto)
        $g.ColumnDefinitions.Add($c1)
        $g.ColumnDefinitions.Add($c2)
        $sp = New-Object System.Windows.Controls.StackPanel
        [void]$sp.Children.Add((New-GuiText -Text ([string]$b.Name) -Size 13 -Weight 'SemiBold' -Font (Get-GuiFontStack -Kind 'mono') -Bottom 2))
        $sub = ([string]$b.Items + ' items · ' + [string]$b.Reg + ' reg · ' + [string]$b.Tasks + ' task · ' + [string]$b.SizeMB + ' MB')
        [void]$sp.Children.Add((New-GuiText -Text $sub -Size 12 -Color '#69727D' -Wrap $false))
        [void]$g.Children.Add($sp)
        $bRb = New-Object System.Windows.Controls.Button
        $bRb.Style = $script:GuiWindow.FindResource('BtnPrimaryStyle')
        $bRb.Content = $T.SnapRollback
        $bRb.Padding = [System.Windows.Thickness]::new(12, 5, 12, 5)
        $bRb.Tag = [string]$b.Dir
        $bRb.Add_Click({
            param($s3, $e)
            $dir = [string]$s3.Tag
            $T2 = $script:GuiTextCur
            $ans = [System.Windows.MessageBox]::Show($script:GuiWindow, ($T2.SnapRollbackAsk -f $dir), $T2.SnapTitle, [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Warning)
            if ($ans -eq [System.Windows.MessageBoxResult]::OK) { Start-GuiSnapshotRollbackJob -Dir $dir }
        })
        [System.Windows.Controls.Grid]::SetColumn($bRb, 1)
        [void]$g.Children.Add($bRb)
        $row.Child = $g
        [void]$bpanel.Children.Add($row)
    }
}

function Start-GuiSnapshotRollbackJob {
    # [C4] 整批回滚（后台 runspace，避免界面卡住）
    param([string]$Dir)
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    Set-GuiBusy -Visible $true -Title $T.SnapTitle -Log $T.SnapRollback
    $job = Start-GuiBackground -ScriptText $script:GuiSnapshotRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue, $Dir)
    $job.Type = 'rollback'
    $script:GuiJob = $job
}

function Show-GuiToast {
    param([string]$Text, [double]$Seconds = 2.8)
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $refs['TxtToast'].Text = $Text
    $refs['Toast'].Visibility = [System.Windows.Visibility]::Visible
    if ($script:GuiToastTimer) {
        $script:GuiToastTimer.Stop()
        $script:GuiToastTimer.Interval = [TimeSpan]::FromSeconds($Seconds)
        $script:GuiToastTimer.Start()
    }
}

$script:GuiUpdateJob = $null
$script:GuiPendingUpdate = $null
$script:GuiUpdateStatusText = ''
$script:GuiUpdDlgActions = @{}
$script:GuiStageDir = ''

function Update-GuiSettingsAbout {
    $refs = $script:GuiRefs
    if ($null -eq $refs -or $null -eq $refs['TxtAboutDesc']) { return }
    $T = $script:GuiTextCur
    $refs['TxtAboutLabel'].Text = [string]$T.AboutLabel
    if ([string]$script:GuiUpdateStatusText -ne '') {
        $refs['TxtAboutDesc'].Text = [string]$script:GuiUpdateStatusText
    } else {
        $refs['TxtAboutDesc'].Text = ([string]$T.AboutDesc -f [string]$script:WinTrashVersion)
    }
    $refs['BtnCheckUpdate'].Content = [string]$T.BtnCheckUpdate
    $refs['BtnOpenRepo'].Content = [string]$T.BtnOpenRepo
    $refs['BtnCheckUpdate'].IsEnabled = ($null -eq $script:GuiUpdateJob)
}

function Show-GuiUpdateDialog {
    param(
        [string]$Title, [string]$Body, [string]$Notes = '',
        [string]$MainText = '', [string]$AltText = '', [string]$CancelText = '',
        [bool]$ShowMain = $false, [bool]$ShowAlt = $false,
        [hashtable]$Actions = @{}
    )
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $script:GuiUpdDlgActions = $Actions
    $refs['TxtUpdDlgTitle'].Text = $Title
    $refs['TxtUpdDlgBody'].Text = $Body
    $refs['TxtUpdDlgNotes'].Text = $Notes
    $refs['UpdNotesBox'].Visibility = if ([string]::IsNullOrWhiteSpace($Notes)) { [System.Windows.Visibility]::Collapsed } else { [System.Windows.Visibility]::Visible }
    $refs['BtnUpdDlgMain'].Content = $MainText
    $refs['BtnUpdDlgMain'].Visibility = if ($ShowMain -and $MainText) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
    $refs['BtnUpdDlgAlt'].Content = $AltText
    $refs['BtnUpdDlgAlt'].Visibility = if ($ShowAlt -and $AltText) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
    $refs['BtnUpdDlgCancel'].Content = if ($CancelText) { $CancelText } else { [string]$T.UpdBtnCancel }
    $refs['UpdateOverlay'].Visibility = [System.Windows.Visibility]::Visible
}

function Close-GuiUpdateDialog {
    if ($script:GuiRefs -and $script:GuiRefs['UpdateOverlay']) {
        $script:GuiRefs['UpdateOverlay'].Visibility = [System.Windows.Visibility]::Collapsed
    }
    $script:GuiUpdDlgActions = @{}
}

function Show-GuiStarConfirm {
    $T = $script:GuiTextCur
    Show-GuiUpdateDialog -Title ([string]$T.StarTitle) -Body ([string]$T.StarBody) `
        -MainText ([string]$T.StarBtnOpen) -CancelText ([string]$T.UpdBtnCancel) `
        -ShowMain $true -ShowAlt $false -Actions @{ Main = 'open-star'; Cancel = 'close' }
}

function Show-GuiOpenRepoConfirm {
    $T = $script:GuiTextCur
    Show-GuiUpdateDialog -Title ([string]$T.BtnOpenRepo) -Body ([string]$T.StarBody) `
        -MainText ([string]$T.StarBtnOpen) -CancelText ([string]$T.UpdBtnCancel) `
        -ShowMain $true -ShowAlt $false -Actions @{ Main = 'open-star'; Cancel = 'close' }
}

function Show-GuiUpdateCheckConfirm {
    if ($null -ne $script:GuiUpdateJob) { Show-GuiToast ([string]$script:GuiTextCur.UpdateCheckingToast) 3; return }
    $T = $script:GuiTextCur
    Show-GuiUpdateDialog -Title ([string]$T.UpdCheckTitle) -Body ([string]$T.UpdCheckBody) `
        -MainText ([string]$T.UpdBtnConsent) -AltText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnCancel) `
        -ShowMain $true -ShowAlt $true -Actions @{ Main = 'start-check'; Alt = 'open-releases'; Cancel = 'close' }
}

function Invoke-GuiOpenExternalUrl {
    param([string]$Url)
    $T = $script:GuiTextCur
    if (Open-WtRepoInBrowser -Url $Url) {
        Show-GuiToast ([string]$T.RepoOpenedToast) 3
    }
}

function Invoke-GuiUpdateDialogButton {
    param([string]$Slot)
    $act = ''
    if ($null -ne $script:GuiUpdDlgActions -and $script:GuiUpdDlgActions.ContainsKey($Slot)) {
        $act = [string]$script:GuiUpdDlgActions[$Slot]
    }
    Close-GuiUpdateDialog
    switch ($act) {
        'close' { return }
        'start-check' { Start-GuiUpdateCheckJob; return }
        'open-releases' { Invoke-GuiOpenExternalUrl -Url $script:WtReleaseLatestUrl; return }
        'open-release-tag' {
            $u = $script:WtReleaseLatestUrl
            if ($null -ne $script:GuiPendingUpdate -and [string]$script:GuiPendingUpdate.HtmlUrl) { $u = [string]$script:GuiPendingUpdate.HtmlUrl }
            Invoke-GuiOpenExternalUrl -Url $u
            return
        }
        'open-star' { Invoke-GuiOpenExternalUrl -Url $script:WtRepoUrl; return }
        'start-download' { Start-GuiUpdateDownloadJob; return }
        'open-stage' {
            $d = [string]$script:GuiStageDir
            if ($d -and (Test-Path -LiteralPath $d)) { Start-Process -FilePath 'explorer.exe' -ArgumentList @($d) | Out-Null }
            return
        }
        'open-current-dir' {
            $T = $script:GuiTextCur
            $cur = Split-Path -Parent $script:GuiSelfPath
            if ($cur -and (Test-Path -LiteralPath $cur)) { Start-Process -FilePath 'explorer.exe' -ArgumentList @($cur) | Out-Null }
            else { Show-GuiToast ([string]$T.UpdCurDirMissing) 3 }
            return
        }
    }
}

function Start-GuiUpdateCheckJob {
    if ($null -ne $script:GuiUpdateJob) { return }
    $T = $script:GuiTextCur
    $script:GuiUpdateStatusText = ([string]$T.UpdateChecking -f [string]$script:WinTrashVersion)
    Update-GuiSettingsAbout
    Show-GuiToast ([string]$T.UpdateCheckingToast) 3
    $job = Start-GuiBackground -ScriptText $script:GuiUpdateCheckRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue)
    $job.Type = 'update-check'
    $script:GuiUpdateJob = $job
}

function Complete-GuiUpdateCheck {
    param($EventData)
    $T = $script:GuiTextCur
    if (-not [bool]$EventData.Ok -or $null -eq $EventData.Release) {
        Show-GuiUpdateDialog -Title ([string]$T.UpdFailTitle) -Body ([string]$T.UpdFailBody -f [string]$EventData.Error) `
            -MainText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnClose) `
            -ShowMain $true -ShowAlt $false -Actions @{ Main = 'open-releases'; Cancel = 'close' }
        return
    }
    $rel = $EventData.Release
    $script:GuiPendingUpdate = $rel
    $cmp = Get-WtUpdateComparison -Current $script:WinTrashVersion -Release $rel
    if ($cmp -eq 'UpdateAvailable') {
        $script:GuiUpdateStatusText = ([string]$T.AboutStatusFound -f [string]$script:WinTrashVersion, [string]$rel.Version)
        Update-GuiSettingsAbout
        $notes = Format-WtReleaseNotes -Body ([string]$rel.Notes) -MaxLines 8 -MaxChars 420
        $zip = Select-WtUpdateZipAsset -Release $rel
        $body = ([string]$T.UpdFoundBody -f [string]$rel.Version, [string]$script:WinTrashVersion)
        if ($null -ne $zip) {
            Show-GuiUpdateDialog -Title ([string]$T.UpdFoundTitle -f [string]$rel.Version) -Body $body -Notes $notes `
                -MainText ([string]$T.UpdBtnDownload) -AltText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnLater) `
                -ShowMain $true -ShowAlt $true -Actions @{ Main = 'start-download'; Alt = 'open-release-tag'; Cancel = 'close' }
        } else {
            $body = $body + ([Environment]::NewLine) + [string]$T.UpdNoPkgHint
            Show-GuiUpdateDialog -Title ([string]$T.UpdFoundTitle -f [string]$rel.Version) -Body $body -Notes $notes `
                -MainText '' -AltText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnLater) `
                -ShowMain $false -ShowAlt $true -Actions @{ Alt = 'open-release-tag'; Cancel = 'close' }
        }
    } elseif ($cmp -eq 'UpToDate') {
        Show-GuiUpdateDialog -Title ([string]$T.UpdUpToDateTitle) `
            -Body ([string]$T.UpdUpToDateBody -f [string]$script:WinTrashVersion, [string]$rel.Version) `
            -CancelText ([string]$T.UpdBtnOk) -ShowMain $false -ShowAlt $false -Actions @{ Cancel = 'close' }
    } else {
        Show-GuiUpdateDialog -Title ([string]$T.UpdNoRelTitle) -Body ([string]$T.UpdNoRelBody) `
            -AltText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnOk) `
            -ShowMain $false -ShowAlt $true -Actions @{ Alt = 'open-release-tag'; Cancel = 'close' }
    }
}

function Start-GuiUpdateDownloadJob {
    if ($null -ne $script:GuiUpdateJob -or $null -eq $script:GuiPendingUpdate) { return }
    $T = $script:GuiTextCur
    $script:GuiUpdateStatusText = ([string]$T.UpdateDownloading -f [string]$script:WinTrashVersion)
    Update-GuiSettingsAbout
    Show-GuiToast ([string]$T.UpdateDownloadingToast) 3
    $job = Start-GuiBackground -ScriptText $script:GuiUpdateDownloadRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue, $script:GuiPendingUpdate, (Get-WtDataDir))
    $job.Type = 'update-dl'
    $script:GuiUpdateJob = $job
}

function Complete-GuiUpdateDownload {
    param($EventData)
    $T = $script:GuiTextCur
    if ([bool]$EventData.Ok) {
        $script:GuiStageDir = [string]$EventData.Dir
        $body = [string]$T.UpdDlDoneBody + ([Environment]::NewLine) + [string]$EventData.Dir
        Show-GuiUpdateDialog -Title ([string]$T.UpdDlDoneTitle) -Body $body `
            -MainText ([string]$T.UpdBtnOpenStage) -AltText ([string]$T.UpdBtnOpenCurDir) -CancelText ([string]$T.UpdBtnClose) `
            -ShowMain $true -ShowAlt $true -Actions @{ Main = 'open-stage'; Alt = 'open-current-dir'; Cancel = 'close' }
        return
    }
    $code = [string]$EventData.Code
    $reason = [string]$EventData.Error
    if ($code -eq 'NoZip') { $reason = [string]$T.UpdErrNoZip }
    elseif ($code -eq 'NoSha256') { $reason = [string]$T.UpdErrNoSha }
    elseif ($code -eq 'HashMismatch') { $reason = [string]$T.UpdErrHash }
    Show-GuiUpdateDialog -Title ([string]$T.UpdDlFailTitle) -Body ([string]$T.UpdDlFailBody -f $reason) `
        -MainText ([string]$T.UpdBtnOpenRel) -CancelText ([string]$T.UpdBtnClose) `
        -ShowMain $true -ShowAlt $false -Actions @{ Main = 'open-releases'; Cancel = 'close' }
}

function Set-GuiBusy {
    param([bool]$Visible, [string]$Title = '', [string]$Log = '')
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    if ($Title) { $refs['TxtBusyTitle'].Text = $Title }
    if ($Log) { $refs['TxtBusyLog'].Text = $Log }
    if ($Visible) {
        $refs['BusyProgress'].Value = 0
        $refs['BusyOverlay'].Visibility = [System.Windows.Visibility]::Visible
    } else {
        $refs['BusyOverlay'].Visibility = [System.Windows.Visibility]::Collapsed
    }
}

function Start-GuiScan {
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    Set-GuiBusy -Visible $true -Title $T.ScanBusyTitle -Log $T.ScanBusyPrep
    $script:GuiScanned = $false
    $script:GuiScanProg = $null
    $script:GuiCacheSelectedIds = @()
    $script:GuiFilterVendor = ''
    $script:GuiItems = New-Object 'System.Collections.Generic.List[object]'
    Update-GuiVendorFilter
    Update-GuiChips
    Update-GuiTable
    Update-GuiSelection
    Update-GuiScanStats
    $job = Start-GuiBackground -ScriptText $script:GuiScanRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiQueue)
    $job.Type = 'scan'
    $script:GuiJob = $job
}

function Start-GuiCleanJob {
    param([object[]]$Items, [bool]$RestorePoint = $false)
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    $payload = New-Object 'System.Collections.Generic.List[object]'
    foreach ($it in $Items) {
        $payload.Add([pscustomobject]@{
            Category = [string]$it.Category
            Severity = [string]$it.Severity
            Name = [string]$it.Name
            Target = [string]$it.Target
            Detail = [string]$it.Detail
            SizeMB = [double]$it.SizeMB
            RemoveKind = [string]$it.RemoveKind
            RemoveData = $it.RemoveData
            Source = [string]$it.Source
            Vendor = [string]$it.Vendor
        })
    }
    $json = ''
    try {
        $json = ConvertTo-Json -InputObject @($payload.ToArray()) -Depth 8 -Compress
    } catch {
        Show-GuiToast ($T.ErrorToast -f $_.Exception.Message) 5
        return
    }
    Set-GuiBusy -Visible $true -Title $T.CleanBusyTitle -Log $T.CleanBusyPrep
    $job = Start-GuiBackground -ScriptText $script:GuiCleanRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue, $json, [bool]$RestorePoint)
    $job.Type = 'clean'
    $script:GuiJob = $job
}

function Start-GuiRestoreJob {
    param([string]$Dir)
    if ($null -ne $script:GuiJob) { return }
    $T = $script:GuiTextCur
    Set-GuiBusy -Visible $true -Title $T.RestoreTitle -Log $T.RestoreProgress
    $job = Start-GuiBackground -ScriptText $script:GuiRestoreRunspaceScript -Arguments @($script:GuiSelfPath, $script:GuiLang, $script:GuiQueue, $Dir)
    $job.Type = 'restore'
    $script:GuiJob = $job
}

function Show-GuiConfirm {
    param([object[]]$Items = $null)
    if ($null -ne $script:GuiJob) { return }
    if ($null -ne $Items -and @($Items).Count -gt 0) {
        $sel = @($Items)
        $script:GuiConfirmItems = $sel
    } else {
        $script:GuiConfirmItems = $null
        $sel = @(Get-GuiSelectedItems)
    }
    if ($sel.Count -eq 0) { return }
    $T = $script:GuiTextCur
    $refs = $script:GuiRefs
    $sum = 0.0
    foreach ($it in $sel) { $sum += [double]$it.SizeMB }
    $mb = [math]::Round($sum, 1)
    $refs['TxtConfirmTitle'].Text = ($T.ConfirmTitle -f $sel.Count)
    $refs['TxtConfirmSummary'].Text = ($T.ConfirmSummary -f $sel.Count, $mb)
    $lines = New-Object 'System.Collections.Generic.List[string]'
    $n = 0
    foreach ($it in $sel) {
        if ($n -ge 6) { break }
        $catLbl = [string]$it.CatLabel
        if (-not $catLbl) { $catLbl = [string]$it.Category }
        $lines.Add('• [' + $catLbl + '] ' + [string]$it.Name)
        $n++
    }
    if ($sel.Count -gt 6) { $lines.Add(($T.ConfirmMore -f ($sel.Count - 6))) }
    $refs['TxtConfirmList'].Text = [string]::Join([Environment]::NewLine, $lines.ToArray())
    $refs['TxtConfirmBackupLabel'].Text = $T.ConfirmBackup
    $refs['TxtConfirmBackupPath'].Text = 'WinTrashBackups' + [IO.Path]::DirectorySeparatorChar + (Get-Date -Format 'yyyyMMdd_HHmmss')
    $refs['TxtConfirmNote'].Text = $T.ConfirmNote
    $refs['ChkRestorePoint'].Content = $T.ConfirmRestorePoint
    $refs['ConfirmOverlay'].Visibility = [System.Windows.Visibility]::Visible
}

function Confirm-GuiClean {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    $wantRestorePoint = ($refs['ChkRestorePoint'].IsChecked -eq $true)
    $refs['ConfirmOverlay'].Visibility = [System.Windows.Visibility]::Collapsed
    if ($null -ne $script:GuiJob) { return }
    $pending = $script:GuiConfirmItems
    $script:GuiConfirmItems = $null
    if ($null -ne $pending -and @($pending).Count -gt 0) { $sel = @($pending) } else { $sel = @(Get-GuiSelectedItems) }
    if ($sel.Count -eq 0) { return }
    $adminSel = @()
    foreach ($it in $sel) { if ($it.NeedsAdmin) { $adminSel += $it } }
    if (-not (Test-IsAdmin) -and $adminSel.Count -gt 0) {
        $cacheFile = ''
        try {
            $dir = Join-Path $script:GuiRoot 'WinTrashBackups'
            if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
            $ids = @()
            foreach ($it in $adminSel) { $ids += [string]$it.Id }
            $file = Join-Path $dir 'pending-clean.json'
            ConvertTo-Json -InputObject @($ids) | Set-Content -LiteralPath $file -Encoding UTF8
            # 已扫完的结果带过去：提权后不再重扫全量，只补扫管理员专属模块
            $cacheFile = Save-GuiScanCacheForElevate -IncludeSelection $false
            $exe = (Get-Process -Id $PID).Path
            $argList = @()
            if ((Split-Path $exe -Leaf) -match '^pwsh') { $argList += '-STA' }
            $argList += @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $script:GuiSelfPath + '"'), '-Action', 'gui', '-Language', $script:GuiLang)
            $argList += @('-DataDir', ('"' + $script:GuiRoot + '"'))
            if ($cacheFile) { $argList += @('-GuiCachePath', ('"' + $cacheFile + '"')) }
            Start-Process -FilePath $exe -Verb RunAs -ArgumentList $argList | Out-Null
            Show-GuiToast ($T.ElevateAsk -f $adminSel.Count) 4
            $script:GuiWindow.Close()
        } catch {
            if ($cacheFile) { try { Remove-Item -LiteralPath $cacheFile -Force -ErrorAction SilentlyContinue } catch { } }
            Show-GuiToast ($T.ElevateFail -f $_.Exception.Message) 5
        } finally {
            [Environment]::SetEnvironmentVariable('WINTRASH_GUI_CACHE', $null)
        }
        return
    }
    Start-GuiCleanJob -Items $sel -RestorePoint $wantRestorePoint
}

function Start-GuiElevate {
    $T = $script:GuiTextCur
    $cacheFile = ''
    try {
        $cacheFile = Save-GuiScanCacheForElevate -IncludeSelection $true
        $exe = (Get-Process -Id $PID).Path
        $argList = @()
        if ((Split-Path $exe -Leaf) -match '^pwsh') { $argList += '-STA' }
        $argList += @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $script:GuiSelfPath + '"'), '-Action', 'gui', '-Language', $script:GuiLang)
        if ($cacheFile) { $argList += @('-GuiCachePath', ('"' + $cacheFile + '"')) }
        Start-Process -FilePath $exe -Verb RunAs -ArgumentList $argList | Out-Null
        $script:GuiWindow.Close()
    } catch {
        if ($cacheFile) { try { Remove-Item -LiteralPath $cacheFile -Force -ErrorAction SilentlyContinue } catch { } }
        [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.ElevateFail -f $_.Exception.Message), $T.Title, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Warning) | Out-Null
    } finally {
        [Environment]::SetEnvironmentVariable('WINTRASH_GUI_CACHE', $null)
    }
}

function Apply-GuiLanguage {
    $refs = $script:GuiRefs
    $item = $refs['CmbLang'].SelectedItem
    $code = ''
    if ($null -ne $item) { $code = [string]$item.Tag }
    if (-not $code) { return }
    if ($code -eq $script:GuiLang) { return }
    $script:GuiReloadLang = $code
    $script:GuiReload = $true
    $script:GuiWindow.Close()
}

function Invoke-GuiExport {
    param([string]$Kind)
    $T = $script:GuiTextCur
    try {
        if ($script:GuiItems.Count -eq 0) {
            Show-GuiToast $T.ExportNoData
            return
        }
        Sync-GuiFindings
        $stamp = Get-Date -Format 'yyyyMMdd_HHmm'
        $path = ''
        if ($Kind -eq 'html') {
            $path = Join-Path $script:GuiRoot ('wintrash-report_' + $stamp + '.html')
            Export-HtmlReport -Path $path
        } elseif ($Kind -eq 'csv') {
            $path = Join-Path $script:GuiRoot ('wintrash-findings_' + $stamp + '.csv')
            [void](Export-FindingsCsv -Path $path)
        } elseif ($Kind -eq 'json') {
            $path = Join-Path $script:GuiRoot ('wintrash-findings_' + $stamp + '.json')
            [void](Export-FindingsJson -Path $path)
        }
        if ($path) { Show-GuiToast ($T.ExportDone -f $path) 4 }
    } catch {
        Show-GuiToast ($T.ErrorToast -f $_.Exception.Message) 5
    }
}

function Invoke-GuiDiagnose {
    try {
        $pkg = New-WtDiagnosePackage -Root $script:GuiRoot -OutputDir $script:GuiRoot
        Show-GuiToast ($script:GuiTextCur.ExportDone -f $pkg.ZipPath) 5
    } catch {
        Show-GuiToast ($script:GuiTextCur.ErrorToast -f $_.Exception.Message) 5
    }
}

function Invoke-GuiRestoreBackup {
    param([string]$Dir, [scriptblock]$Progress)
    $r = Invoke-WtBackupRollbackCore -Dir $Dir -Progress $Progress
    if ($null -ne $Progress) { & $Progress @{ Type = 'restore-done'; Ok = [int]$r.Ok; Fail = [int]$r.Fail } }
}

function Check-GuiPendingClean {
    $dir = Join-Path $script:GuiRoot 'WinTrashBackups'
    $pending = Join-Path $dir 'pending-clean.json'
    if (-not (Test-Path -LiteralPath $pending)) { return }
    $ids = @()
    try { $ids = @(Get-Content -LiteralPath $pending -Raw | ConvertFrom-Json) } catch { $ids = @() }
    try { Remove-Item -LiteralPath $pending -Force -ErrorAction SilentlyContinue } catch { }
    if ($ids.Count -eq 0) { return }
    $idHash = @{}
    foreach ($id in $ids) { $idHash[[string]$id] = $true }
    $count = 0
    foreach ($it in $script:GuiItems) {
        if ($it.IsRemovable -and $idHash.ContainsKey([string]$it.Id)) {
            $it.IsSelected = $true
            $count++
        }
    }
    Update-GuiSelection
    if ($count -gt 0) { Show-GuiConfirm }
}

# [S6] 右键「打开所在目录」：把一条发现的 Target / RemoveData 解析成可打开的本地位置
function Get-GuiOpenLocation {
    param($Item)
    if ($null -eq $Item) { return $null }
    $target = [string]$Item.Target
    $rd = $Item.RemoveData
    # 1) 文件 / 目录类：优先 RemoveData.Path
    if ($null -ne $rd) {
        $p = ''
        try { if ($rd.Path) { $p = [string]$rd.Path } } catch { }
        if ($p -and (Test-Path -LiteralPath $p)) {
            if (Test-Path -LiteralPath $p -PathType Container) { return @{ Kind = 'folder'; Path = $p } }
            return @{ Kind = 'select'; Path = $p }
        }
    }
    # 2) Target 本身是文件或目录
    if ($target -match '^[A-Za-z]:\\' -or $target.StartsWith('\\')) {
        $t = $target.Trim('"')
        if (Test-Path -LiteralPath $t) {
            if (Test-Path -LiteralPath $t -PathType Container) { return @{ Kind = 'folder'; Path = $t } }
            return @{ Kind = 'select'; Path = $t }
        }
        $parent = Split-Path $t -Parent -ErrorAction SilentlyContinue
        if ($parent -and (Test-Path -LiteralPath $parent)) { return @{ Kind = 'folder'; Path = $parent } }
        return $null
    }
    # 3) 注册表类：RemoveData 里的注册表路径或 Target 本身（去掉末尾注释括号）
    $regPath = ''
    if ($null -ne $rd) {
        try {
            if ($rd.PSPath) { $regPath = [string]$rd.PSPath }
            elseif ($rd.Paths) { $first = @($rd.Paths)[0]; if ($first) { $regPath = [string]$first } }
        } catch { }
    }
    if (-not $regPath -and $target -match '^(HKLM:|HKCU:|HKCR:|HKU:|Registry::|Microsoft\.PowerShell\.Core\\Registry::)') {
        $regPath = ($target -replace '\s+\([^)]*\)\s*$', '')
    }
    if ($regPath) {
        $exePath = (ConvertTo-RegExePath -PSPath $regPath) -replace '\s+\([^)]*\)\s*$', ''
        $hivePs = $regPath -replace '^Registry::', '' -replace '^Microsoft\.PowerShell\.Core\\Registry::', ''
        $hivePs = $hivePs -replace '^HKEY_LOCAL_MACHINE\\', 'HKLM:\' -replace '^HKEY_CURRENT_USER\\', 'HKCU:\'
        try {
            if (-not (Test-Path -Path $hivePs)) {
                $cut = $hivePs.LastIndexOf('\')
                if ($cut -gt 0) { $hivePs = $hivePs.Substring(0, $cut) }
            }
        } catch { }
        return @{ Kind = 'reg'; Path = $exePath }
    }
    return $null
}

function Initialize-GuiGrid {
    param($Window, [hashtable]$T)
    $grid = $Window.FindName('ResultsGrid')
    $grid.Columns.Clear()
    [void](Initialize-GuiRowModel)
    $ns = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"'
    # UpdateSourceTrigger=PropertyChanged：勾选框一翻转就回写行模型，不等 DataGrid 的单元格提交
    # （模板列的提交依赖可编辑单元格，最初两个疑点都栽在这里：只改 UI 不改数据）
    $checkX = '<DataTemplate ' + $ns + '><CheckBox IsChecked="{Binding IsSelected, Mode=TwoWay, UpdateSourceTrigger=PropertyChanged}" IsEnabled="{Binding IsRemovable}" HorizontalAlignment="Center" VerticalAlignment="Center" ToolTip="{Binding RowTip}"/></DataTemplate>'
    $sevX = '<DataTemplate ' + $ns + '><Border Background="{Binding SevBg}" CornerRadius="9" Padding="8,2" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="8,0"><TextBlock Text="{Binding SevLabel}" Foreground="{Binding SevFg}" FontSize="11" FontWeight="SemiBold"/></Border></DataTemplate>'
    $nameX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding Name}" ToolTip="{Binding Name}" Margin="8,0" VerticalAlignment="Center" FontSize="12.5" FontWeight="SemiBold" Foreground="#1B1F24" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $catX = '<DataTemplate ' + $ns + '><Border Background="#EEF2F6" CornerRadius="5" Padding="7,2" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="8,0"><TextBlock Text="{Binding CatLabel}" Foreground="#4A5560" FontSize="11"/></Border></DataTemplate>'
    $monoFont = Get-GuiFontStack -Kind 'mono'
    $targetX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding Target}" ToolTip="{Binding Target}" Margin="8,0" VerticalAlignment="Center" FontFamily="' + $monoFont + '" FontSize="11.5" Foreground="#2A3138" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $sourceX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding Source}" ToolTip="{Binding Source}" Margin="8,0" VerticalAlignment="Center" FontFamily="' + $monoFont + '" FontSize="11" Foreground="#46525E" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $sizeX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding SizeText}" HorizontalAlignment="Right" Margin="0,0,8,0" VerticalAlignment="Center" FontSize="12" Foreground="#3D4854"/></DataTemplate>'
    $kindX = '<DataTemplate ' + $ns + '><TextBlock Text="{Binding KindLabel}" ToolTip="{Binding KindLabel}" Margin="8,0" VerticalAlignment="Center" FontSize="11.5" Foreground="#3D4854" TextTrimming="CharacterEllipsis"/></DataTemplate>'
    $cols = @(
        @{ H = ''; W = 34; X = $checkX; Star = $false; RO = $false; Key = '' },
        @{ H = $T.ColSev; W = 60; X = $sevX; Star = $false; RO = $true; Key = 'Severity' },
        @{ H = $T.ColName; W = 140; X = $nameX; Star = $false; RO = $true; Key = 'Name' },
        @{ H = $T.ColCat; W = 86; X = $catX; Star = $false; RO = $true; Key = 'Category' },
        @{ H = $T.ColTarget; W = 150; X = $targetX; Star = $true; RO = $true; Key = 'Target' },
        @{ H = $T.ColSource; W = 150; X = $sourceX; Star = $false; RO = $true; Key = 'Source' },
        @{ H = $T.ColSize; W = 58; X = $sizeX; Star = $false; RO = $true; Key = 'SizeMB' },
        @{ H = $T.ColKind; W = 92; X = $kindX; Star = $false; RO = $true; Key = 'RemoveKind' }
    )
    foreach ($cd in $cols) {
        $col = New-Object System.Windows.Controls.DataGridTemplateColumn
        $col.Header = $cd.H
        $col.CellTemplate = [System.Windows.Markup.XamlReader]::Parse($cd.X)
        $col.IsReadOnly = [bool]$cd.RO
        # [S6] 列头排序：SortMemberPath 作为排序键，真正的排序在 Sorting 事件里手工做
        if ($cd.Key) { $col.SortMemberPath = $cd.Key } else { $col.CanUserSort = $false }
        if ($cd.Star) {
            $col.Width = [System.Windows.Controls.DataGridLength]::new([double]1, [System.Windows.Controls.DataGridLengthUnitType]::Star)
            $col.MinWidth = 150
        } else {
            $col.Width = [System.Windows.Controls.DataGridLength]::new([double]$cd.W)
            $col.MinWidth = [double]$cd.W
            $col.MaxWidth = [double]$cd.W
        }
        $grid.Columns.Add($col)
    }
    # [S6] 列头排序：点同一列 asc -> desc -> 取消排序（恢复扫描顺序）
    $grid.add_Sorting({
        param($s, $e)
        $e.Handled = $true
        $key = [string]$e.Column.SortMemberPath
        if (-not $key) { return }
        if ([string]$script:GuiSortKey -eq $key) {
            if ($script:GuiSortAsc) { $script:GuiSortAsc = $false } else { $script:GuiSortKey = '' }
        } else {
            $script:GuiSortKey = $key
            $script:GuiSortAsc = $true
        }
        $g = $script:GuiRefs['ResultsGrid']
        foreach ($c in $g.Columns) { $c.SortDirection = $null }
        if ([string]$script:GuiSortKey) {
            $dir = if ($script:GuiSortAsc) { [System.ComponentModel.ListSortDirection]::Ascending } else { [System.ComponentModel.ListSortDirection]::Descending }
            $e.Column.SortDirection = $dir
        }
        Update-GuiTable
    })
    # [S6] 结果行右键菜单：忽略此项 / 打开所在目录 / 复制溯源
    $menu = New-Object System.Windows.Controls.ContextMenu
    $miIgnore = New-Object System.Windows.Controls.MenuItem
    $miIgnore.Header = [string]$T.CtxIgnore
    $miIgnore.Add_Click({
        $g = $script:GuiRefs['ResultsGrid']
        $it = $g.SelectedItem
        if ($null -eq $it) { return }
        try {
            Add-ToIgnoreList -Ids @([string]$it.Id)
            Refresh-GuiIgnoreState
            Update-GuiIgnoreList
        } catch { }
    })
    [void]$menu.Items.Add($miIgnore)
    $miOpen = New-Object System.Windows.Controls.MenuItem
    $miOpen.Header = [string]$T.CtxOpenFolder
    $miOpen.Add_Click({
        $g = $script:GuiRefs['ResultsGrid']
        $it = $g.SelectedItem
        if ($null -eq $it) { return }
        $loc = Get-GuiOpenLocation -Item $it
        if (-not $loc) { return }
        try {
            if ($loc.Kind -eq 'folder') {
                Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + [string]$loc.Path + '"') | Out-Null
            } elseif ($loc.Kind -eq 'select') {
                Start-Process -FilePath 'explorer.exe' -ArgumentList ('/select,"' + [string]$loc.Path + '"') | Out-Null
            } elseif ($loc.Kind -eq 'reg') {
                Start-Process -FilePath 'regedit.exe' -ArgumentList ('"' + [string]$loc.Path + '"') | Out-Null
            }
        } catch { }
    })
    [void]$menu.Items.Add($miOpen)
    $miCopy = New-Object System.Windows.Controls.MenuItem
    $miCopy.Header = [string]$T.CtxCopySource
    $miCopy.Add_Click({
        $g = $script:GuiRefs['ResultsGrid']
        $it = $g.SelectedItem
        if ($null -eq $it) { return }
        $lines = @(
            [string]$it.Name,
            [string]$it.CatLabel,
            [string]$it.Target,
            [string]$it.Detail,
            [string]$it.Source,
            ('RemoveKind: ' + [string]$it.RemoveKind)
        )
        try { [System.Windows.Clipboard]::SetText([string]::Join([Environment]::NewLine, $lines)) } catch { }
    })
    [void]$menu.Items.Add($miCopy)
    $menu.Add_Opened({
        $g = $script:GuiRefs['ResultsGrid']
        $it = $g.SelectedItem
        foreach ($mi in $g.ContextMenu.Items) { $mi.IsEnabled = ($null -ne $it) }
        if ($null -ne $it) {
            $openMi = $g.ContextMenu.Items[1]
            $openMi.IsEnabled = [bool](Get-GuiOpenLocation -Item $it)
        }
    })
    $grid.ContextMenu = $menu
    # 右键点到哪一行就选中哪一行（WPF 默认不选中）；点空白处清掉选中，避免误操作旧行
    $grid.AddHandler([System.Windows.UIElement]::PreviewMouseRightButtonDownEvent, [System.Windows.Input.MouseButtonEventHandler]{
        param($s, $e)
        $g = $script:GuiRefs['ResultsGrid']
        if ($null -eq $g) { return }
        $g.SelectedItem = $null
        try {
            $dep = $e.OriginalSource
            $guard = 0
            while ($null -ne $dep -and -not ($dep -is [System.Windows.Controls.DataGridRow]) -and $guard -lt 30) {
                $dep = [System.Windows.Media.VisualTreeHelper]::GetParent($dep)
                $guard++
            }
            if ($dep -is [System.Windows.Controls.DataGridRow]) { $g.SelectedItem = $dep.Item }
        } catch { }
    }, $true)
    $grid.AddHandler([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent, [System.Windows.RoutedEventHandler]{
        param($s, $e)
        # 差异1：Click 是冒泡事件，sender 是挂着处理器的 DataGrid，真正的 CheckBox 在 OriginalSource。
        # 原写法 `if ($s -is [CheckBox])` 永远为假 → 勾选后没有任何代码被执行，这就是「勾选无反应」的根因。
        $src = $e.OriginalSource
        if (-not ($src -is [System.Windows.Controls.CheckBox])) { return }
        $it = $src.DataContext
        if ($null -eq $it -or -not $it.IsRemovable) { return }
        # 差异2：显式回写行模型，不依赖绑定（PSCustomObject 的 TwoWay 绑定不会回写）
        $it.IsSelected = [bool]$src.IsChecked
        $p = $src
        $guard = 0
        while ($null -ne $p -and -not ($p -is [System.Windows.Controls.DataGridRow]) -and $guard -lt 20) {
            $p = [System.Windows.Media.VisualTreeHelper]::GetParent($p)
            $guard++
        }
        if ($null -ne $p) {
            if ($it.IsSelected) { $p.Background = New-GuiBrush '#EDF7F8' } else { $p.ClearValue([System.Windows.Controls.Control]::BackgroundProperty) }
        }
        Update-GuiSelection
    }, $true)
    $grid.add_LoadingRow({
        param($s, $e)
        $row = $e.Row
        if ($null -eq $row) { return }
        $it = $row.Item
        if ($null -ne $it -and $it.IsSelected) { $row.Background = New-GuiBrush '#EDF7F8' } else { $row.ClearValue([System.Windows.Controls.Control]::BackgroundProperty) }
    })
    # “全选/清空”不经鼠标，看不到勾选框翻转，只能靠 PropertyChanged 刷新行底色
    $grid.add_CurrentCellChanged({
        param($s, $e)
        Refresh-GuiRowTint
    })
}

# 按行模型的 IsSelected 重刷底色：只处理虚拟化下已真实存在的行（滚动时由 LoadingRow 补上）
function Refresh-GuiRowTint {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $grid = $refs['ResultsGrid']
    if ($null -eq $grid) { return }
    $rows = New-Object System.Collections.ArrayList
    $q = New-Object System.Collections.Queue
    try { $q.Enqueue($grid) } catch { return }
    $guard = 0
    while ($q.Count -gt 0 -and $guard -lt 20000) {
        $cur = $q.Dequeue()
        $guard++
        if ($cur -is [System.Windows.Controls.DataGridRow]) { [void]$rows.Add($cur); continue }
        $n = 0
        try { $n = [System.Windows.Media.VisualTreeHelper]::GetChildrenCount($cur) } catch { $n = 0 }
        for ($k = 0; $k -lt $n; $k++) {
            try { $q.Enqueue([System.Windows.Media.VisualTreeHelper]::GetChild($cur, $k)) } catch { }
        }
    }
    foreach ($row in $rows) {
        $it = $row.Item
        if ($null -ne $it -and $it.IsSelected) { $row.Background = New-GuiBrush '#EDF7F8' } else { $row.ClearValue([System.Windows.Controls.Control]::BackgroundProperty) }
    }
}

function Show-GuiWindowOnce {
    param([string]$Lang)
    $Lang = Get-LangCode -Code $Lang   # [WinTrash-CN][B5] chuẩn hoá mã ngôn ngữ (zh-tw -> zh-TW)
    $T = Get-GuiLangText -Lang $Lang
    $script:GuiLang = $Lang
    $script:GuiTextCur = $T
    $script:GuiLangTable = Get-LangTable -Code $Lang
    $script:GuiQueue = [System.Collections.Queue]::Synchronized((New-Object System.Collections.Queue))
    $script:GuiJob = $null
    $script:GuiItems = New-Object 'System.Collections.Generic.List[object]'
    $script:GuiFilterCat = ''
    $script:GuiFilterSev = ''
    $script:GuiFilterVendor = ''
    $script:GuiVendorLoading = $false
    $script:GuiRuleState = $null
    $script:GuiRuleSelItem = $null
    $script:GuiRuleLoading = $false
    $script:GuiAuditJob = $null
    $script:GuiAuditResult = $null
    $script:GuiSpaceJob = $null
    $script:GuiSpaceResult = $null
    $script:GuiSpaceSelected = @{}
    $script:GuiSpaceCardNodes = $null
    $script:GuiConfirmItems = $null
    $script:GuiAppxJob = $null
    $script:GuiAppxResult = $null
    $script:GuiAssocJob = $null
    $script:GuiAssocResult = $null
    $script:GuiSearch = ''
    $script:GuiView = 'scan'
    $script:GuiScanElapsed = 0.0
    $script:GuiScanned = $false
    $script:GuiScanProg = $null
    $script:GuiCacheSelectedIds = @()
    $script:GuiCacheFile = ''
    # 命令行参数优先（提权子进程一定能拿到），环境变量仅作同进程兜底
    if ($script:GuiCacheArg -and (Test-Path -LiteralPath $script:GuiCacheArg)) { $script:GuiCacheFile = $script:GuiCacheArg }
    $script:GuiCacheArg = ''
    if (-not $script:GuiCacheFile) {
        $cacheEnv = [string]$env:WINTRASH_GUI_CACHE
        if ($cacheEnv -and (Test-Path -LiteralPath $cacheEnv)) { $script:GuiCacheFile = $cacheEnv }
    }
    [Environment]::SetEnvironmentVariable('WINTRASH_GUI_CACHE', $null)
    $script:GuiSortKey = ''
    $script:GuiSortAsc = $true
    $script:GuiVisible = $null
    $script:GuiReload = $false
    $script:GuiReloadLang = $Lang
    $guiPrefs = Get-GuiPrefs

    $window = [System.Windows.Markup.XamlReader]::Parse($script:GuiXaml)
    $script:GuiWindow = $window
    try {
        if ([double]$guiPrefs.Width -ge 720) { $window.Width = [double]$guiPrefs.Width }
        if ([double]$guiPrefs.Height -ge 480) { $window.Height = [double]$guiPrefs.Height }
        if ([bool]$guiPrefs.Maximized) { $window.WindowState = [System.Windows.WindowState]::Maximized }
    } catch { }

    $refNames = @('TxtSubtitle', 'TxtVersion', 'AdminBanner', 'TxtAdminBanner', 'BtnElevate', 'TxtSideFoot',
        'NavScan', 'NavTasks', 'NavHealth', 'NavBackup', 'NavIgnore', 'NavRules', 'NavSpace', 'NavExport', 'NavSchedule', 'NavSettings',
        'ViewTasks', 'TxtTasksTitle', 'TxtTasksTag', 'TxtTasksSub', 'TaskList',
        'ViewSchedule', 'TxtSchedTitle', 'TxtSchedTag', 'TxtSchedIntro', 'TxtSchedStateLabel', 'TxtSchedState', 'TxtSchedKind', 'TxtSchedCfgTitle',
        'TxtFreqLabel', 'CmbFreq', 'TxtDayLabel', 'CmbDay', 'TxtWeekLabel', 'CmbWeekday', 'TxtTimeLabel', 'TxtSchedTime', 'TxtTaskNameLabel', 'TxtSchedName',
        'TxtOtherLabel', 'ChkOtherUsers', 'BtnSchedSave', 'BtnSchedApply', 'BtnSchedDelete', 'BtnSchedFolder',
        'ViewHealth', 'TxtHealthTitle', 'TxtHealthTag', 'TxtHealthIntro', 'BtnHealthRun', 'BtnHealthRescan', 'BtnHealthAudit', 'BtnHealthAppx', 'HealthScoreCard', 'HealthList',
        'TxtAuditTitle', 'TxtAuditSummary', 'TxtAuditDisclaimer', 'AuditList',
        'TxtAppxTitle', 'TxtAppxSummary', 'TxtAppxDisclaimer', 'AppxList',
        'BtnHealthAssoc', 'TxtAssocTitle', 'TxtAssocSummary', 'TxtAssocDisclaimer', 'AssocList',
        'ViewSpace', 'TxtSpaceTitle', 'TxtSpaceIntro', 'BtnSpaceRun', 'BtnSpaceClean', 'BtnSpaceSelectAll', 'BtnSpaceSelectNone', 'TxtSpaceChkHint',
        'TxtSpaceSummary', 'TxtSpaceCatTitle', 'SpaceCatList', 'TxtSpaceTopTitle', 'SpaceTopList', 'TxtSpaceDisclaimer',
        'NavSnapshots', 'ViewSnapshot', 'TxtSnapTitle', 'TxtSnapTag', 'TxtSnapIntro', 'TxtSnapDiffTitle', 'TxtSnapDiff',
        'TxtSnapListTitle', 'SnapList', 'TxtSnapBatchTitle', 'SnapBatchList',
        'TxtSettingsSchedLabel', 'TxtSettingsSchedDesc', 'BtnSettingsSched',
        'ViewScan', 'TxtScanTitle', 'TxtScanStats', 'BtnRescan', 'BtnQuickHtml', 'CatChips', 'TxtSearch', 'SearchHint', 'CmbVendor', 'CmbSev', 'BtnSelectAll', 'BtnSelectNone', 'ResultsGrid', 'TxtSelStatus', 'TxtReadOnlyHint', 'BtnClean',
        'ViewBackup', 'TxtBackupTitle', 'TxtBackupSub', 'BackupList',
        'ViewIgnore', 'TxtIgnoreTitle', 'TxtIgnoreSub', 'BtnIgnoreClear', 'IgnoreList',
        'ViewRules', 'TxtRulesTitle', 'TxtRulesSub', 'TxtRuleNotice', 'BtnRuleSave', 'BtnRuleTest', 'BtnRuleConvert', 'BtnRuleReload',
        'RuleVendorList', 'TxtRuleFieldId', 'TxtRuleVendorId', 'TxtRuleFieldDisplay', 'TxtRuleDisplay', 'TxtRuleFieldPatterns', 'TxtRulePatterns',
        'TxtRuleFieldFolders', 'TxtRuleFolders', 'TxtRuleFieldRegKeys', 'TxtRuleRegKeys', 'BtnRuleNewVendor', 'BtnRuleCloneVendor', 'BtnRuleDeleteVendor',
        'BtnRuleToggleVendor', 'BtnRuleRestore', 'BtnRuleAddRow', 'BtnRuleDelRow', 'RuleGrid', 'TxtRuleTestOut',
        'ViewExport', 'TxtExportTitle', 'TxtExportSub', 'TxtExportInfo', 'TxtExportHtmlCard', 'TxtExportHtmlDesc', 'BtnExportHtml2', 'TxtExportCsvCard', 'TxtExportCsvDesc', 'BtnExportCsv', 'TxtExportJsonCard', 'TxtExportJsonDesc', 'BtnExportJson', 'TxtExportDiagCard', 'TxtExportDiagDesc', 'BtnExportDiag',
        'ViewSettings', 'TxtSettingsTitle', 'TxtSettingsSub', 'TxtLangLabel', 'TxtLangDesc', 'CmbLang', 'BtnApplyLang', 'TxtAboutLabel', 'TxtAboutDesc', 'BtnOpenRepo', 'BtnCheckUpdate', 'BtnStarRepo', 'UpdateOverlay', 'TxtUpdDlgTitle', 'TxtUpdDlgBody', 'UpdNotesBox', 'TxtUpdDlgNotes', 'BtnUpdDlgCancel', 'BtnUpdDlgAlt', 'BtnUpdDlgMain',
        'ImpactPanel', 'ImpactCol', 'TxtImpactTitle', 'ImpactBody', 'BtnImpactClear', 'BtnImpactClean',
        'BusyOverlay', 'TxtBusyTitle', 'BusyProgress', 'TxtBusyLog',
        'ConfirmOverlay', 'TxtConfirmTitle', 'TxtConfirmSummary', 'TxtConfirmList', 'TxtConfirmBackupLabel', 'TxtConfirmBackupPath', 'TxtConfirmNote', 'ChkRestorePoint', 'BtnCancelClean', 'BtnConfirmClean',
        'Toast', 'TxtToast')
    $refs = @{}
    foreach ($n in $refNames) { $refs[$n] = $window.FindName($n) }
    $script:GuiRefs = $refs
    # [S6] 确认面板的「先创建还原点」勾选：沿用上次选择（默认不勾）
    if ($null -ne $refs['ChkRestorePoint']) {
        $refs['ChkRestorePoint'].Content = [string]$T.ConfirmRestorePoint
        $refs['ChkRestorePoint'].IsChecked = [bool]$guiPrefs.RestorePoint
    }

    # [WinTrash-CN][B5] đặt font theo ngôn ngữ (Ja/Ko/zh-TW cần font CJK tương ứng)
    try {
        $uiFont = New-Object System.Windows.Media.FontFamily (Get-GuiFontStack -Kind 'ui')
        $monoFontFamily = New-Object System.Windows.Media.FontFamily (Get-GuiFontStack -Kind 'mono')
        $window.FontFamily = $uiFont
        if ($refs['TxtBusyLog']) { $refs['TxtBusyLog'].FontFamily = $monoFontFamily }
        if ($refs['TxtConfirmBackupPath']) { $refs['TxtConfirmBackupPath'].FontFamily = $monoFontFamily }
    } catch { }

    $window.Title = $T.Title
    $refs['TxtSubtitle'].Text = $T.Subtitle
    $refs['TxtVersion'].Text = 'v' + [string]$script:WinTrashVersion
    $refs['NavScan'].Content = $T.NavScan
    $refs['NavBackup'].Content = $T.NavBackup
    $refs['NavIgnore'].Content = $T.NavIgnore
    $refs['NavRules'].Content = $T.NavRules
    $refs['NavSpace'].Content = $T.NavSpace
    $refs['NavExport'].Content = $T.NavExport
    $refs['NavSettings'].Content = $T.NavSettings
    $refs['NavTasks'].Content = $T.NavTasks
    $refs['NavSchedule'].Content = $T.NavSchedule
    $refs['NavHealth'].Content = $T.NavHealth
    $refs['TxtSideFoot'].Text = ([string]$T.SideFoot + [Environment]::NewLine + [string]$T.SideFoot2)
    $refs['TxtScanTitle'].Text = $T.ScanTitle
    $refs['BtnRescan'].Content = $T.Rescan
    $refs['BtnQuickHtml'].Content = $T.ExportHtml
    $refs['SearchHint'].Text = $T.SearchHint
    $refs['BtnSelectAll'].Content = $T.SelectAll
    $refs['BtnSelectNone'].Content = $T.SelectNone
    $refs['TxtReadOnlyHint'].Text = $T.ReadOnlyHint
    $refs['BtnClean'].Content = $T.CleanBtn
    $refs['TxtImpactTitle'].Text = $T.ImpactTitle
    $refs['BtnImpactClear'].Content = $T.ClearSel
    $refs['BtnImpactClean'].Content = $T.BackupClean
    $refs['BtnImpactClean'].ToolTip = $null
    $refs['TxtBackupTitle'].Text = $T.BackupTitle
    $refs['TxtBackupSub'].Text = $T.BackupSub
    $refs['TxtIgnoreTitle'].Text = $T.IgnoreTitle
    $refs['TxtIgnoreSub'].Text = $T.IgnoreSub
    $refs['BtnIgnoreClear'].Content = $T.IgnoreClear
    $refs['TxtExportTitle'].Text = $T.ExportTitle
    $refs['TxtExportSub'].Text = $T.ExportSub
    $refs['TxtExportHtmlCard'].Text = $T.ExportHtmlCard
    $refs['TxtExportHtmlDesc'].Text = $T.ExportHtmlDesc
    $refs['BtnExportHtml2'].Content = $T.ExportHtmlBtn
    $refs['TxtExportCsvCard'].Text = $T.ExportCsvCard
    $refs['TxtExportCsvDesc'].Text = $T.ExportCsvDesc
    $refs['BtnExportCsv'].Content = $T.ExportCsvBtn
    $refs['TxtExportJsonCard'].Text = $T.ExportJsonCard
    $refs['TxtExportJsonDesc'].Text = $T.ExportJsonDesc
    $refs['BtnExportJson'].Content = $T.ExportJsonBtn
    $refs['TxtExportDiagCard'].Text = $T.ExportDiagCard
    $refs['TxtExportDiagDesc'].Text = $T.ExportDiagDesc
    $refs['BtnExportDiag'].Content = $T.ExportDiagBtn
    $refs['TxtSettingsTitle'].Text = $T.SettingsTitle
    $refs['TxtSettingsSub'].Text = ($T.SettingsSub -f [string]$script:WinTrashVersion)
    $refs['TxtLangLabel'].Text = $T.LangLabel
    $refs['TxtLangDesc'].Text = $T.LangDesc
    $refs['BtnApplyLang'].Content = $T.ApplyLang
    Update-GuiSettingsAbout
    $refs['BtnStarRepo'].Content = $T.NavStar
    # [B3] GUI: 自动扫描计划（tác vụ = 计划任务）
    $refs['TxtTasksTitle'].Text = $T.TasksTitle
    $refs['TxtTasksTag'].Text = $T.G_Tasks
    $refs['TxtTasksSub'].Text = $T.TaskSub
    $refs['TxtSchedTitle'].Text = $T.SchedTitle
    $refs['TxtSchedTag'].Text = $T.G_Schedule
    $refs['TxtSchedIntro'].Text = $T.SchedIntro
    $refs['TxtSchedStateLabel'].Text = $T.TaskState
    $refs['TxtSchedCfgTitle'].Text = $T.SchedCfgTitle
    $refs['TxtFreqLabel'].Text = $T.SchedFreq
    $refs['TxtDayLabel'].Text = $T.SchedDay
    $refs['TxtWeekLabel'].Text = $T.SchedWeek
    $refs['TxtTimeLabel'].Text = $T.SchedTime
    $refs['TxtTaskNameLabel'].Text = $T.SchedTaskName
    $refs['TxtOtherLabel'].Text = $T.SchedOtherUsers
    $refs['BtnSchedSave'].Content = $T.SaveCfg
    $refs['BtnSchedApply'].Content = $T.ApplyTask
    $refs['BtnSchedDelete'].Content = $T.DeleteTask
    $refs['BtnSchedFolder'].Content = $T.SchedFolder
    $refs['TxtHealthTitle'].Text = $T.HealthTitle
    $refs['TxtHealthTag'].Text = '[C2]'
    $refs['TxtHealthIntro'].Text = $T.HealthIntro
    $refs['BtnHealthRun'].Content = $T.HealthRunBtn
    $refs['BtnHealthRescan'].Content = $T.HealthRescanBtn
    $refs['BtnHealthAudit'].Content = $T.HealthAuditBtn
    $refs['BtnHealthAppx'].Content = $T.AppxBtn
    $Lg0 = $script:GuiLangTable
    $refs['TxtAuditTitle'].Text = [string]$Lg0.AuditCliTitle
    $refs['TxtAuditSummary'].Text = [string]$T.AuditIdle
    $refs['TxtAuditDisclaimer'].Text = [string]$Lg0.AuditCliDisclaimer
    $refs['TxtAppxTitle'].Text = [string]$T.AppxTitle
    $refs['TxtAppxSummary'].Text = [string]$T.AppxRunning
    $refs['TxtAppxDisclaimer'].Text = [string]$Lg0.AppxDisclaimer
    $refs['BtnHealthAssoc'].Content = [string]$T.HealthAssocBtn
    $refs['TxtAssocTitle'].Text = [string]$T.AssocTitle
    $refs['TxtAssocSummary'].Text = [string]$T.AssocRunning
    $refs['TxtAssocDisclaimer'].Text = [string]$T.AssocDisclaimer
    # [M1] 空间分析视图
    $refs['TxtSpaceTitle'].Text = [string]$T.SpaceTitle
    $refs['TxtSpaceIntro'].Text = [string]$T.SpaceIntro
    $refs['BtnSpaceRun'].Content = [string]$T.SpaceRunBtn
    $refs['BtnSpaceClean'].Content = [string]$T.SpaceCleanBtn
    $refs['BtnSpaceClean'].ToolTip = [string]$T.SpaceImpactHint
    $refs['BtnSpaceSelectAll'].Content = [string]$T.SpaceSelectAllBtn
    $refs['BtnSpaceSelectNone'].Content = [string]$T.SpaceSelectNoneBtn
    $refs['TxtSpaceChkHint'].Text = [string]$T.SpaceChkHint
    $refs['TxtSpaceSummary'].Text = [string]$T.SpaceIdle
    $refs['TxtSpaceCatTitle'].Text = [string]$T.SpaceCatTitle
    $refs['TxtSpaceTopTitle'].Text = [string]$T.SpaceTopTitle
    $refs['TxtSpaceDisclaimer'].Text = [string]$T.SpaceDisclaimer
    # [S5] 规则编辑器视图
    $refs['TxtRulesTitle'].Text = [string]$T.RulesTitle
    $refs['TxtRulesSub'].Text = [string]$T.RulesSub
    $refs['TxtRuleNotice'].Text = [string]$T.RuleNotice
    $refs['BtnRuleSave'].Content = [string]$T.RuleSave
    $refs['BtnRuleTest'].Content = [string]$T.RuleTest
    $refs['BtnRuleConvert'].Content = [string]$T.RuleConvert
    $refs['BtnRuleReload'].Content = [string]$T.RuleReload
    $refs['TxtRuleFieldId'].Text = [string]$T.RuleFieldId
    $refs['TxtRuleFieldDisplay'].Text = [string]$T.RuleFieldDisplay
    $refs['TxtRuleFieldPatterns'].Text = [string]$T.RuleFieldPatterns
    $refs['TxtRuleFieldFolders'].Text = [string]$T.RuleFieldFolders
    $refs['TxtRuleFieldRegKeys'].Text = [string]$T.RuleFieldRegKeys
    $refs['BtnRuleNewVendor'].Content = [string]$T.RuleNewVendor
    $refs['BtnRuleCloneVendor'].Content = [string]$T.RuleCloneVendor
    $refs['BtnRuleDeleteVendor'].Content = [string]$T.RuleDeleteVendor
    $refs['BtnRuleToggleVendor'].Content = [string]$T.RuleToggleVendor
    $refs['BtnRuleRestore'].Content = [string]$T.RuleRestoreVendor
    $refs['BtnRuleAddRow'].Content = [string]$T.RuleAddRow
    $refs['BtnRuleDelRow'].Content = [string]$T.RuleDelRow
    $refs['TxtRuleTestOut'].Text = [string]$T.RuleTestHint
    $refs['NavSnapshots'].Content = $T.NavSnapshots
    $refs['TxtSnapTitle'].Text = $T.SnapTitle
    $refs['TxtSnapTag'].Text = $T.G_Snapshots
    $refs['TxtSnapIntro'].Text = $T.SnapIntro
    $refs['TxtSnapDiffTitle'].Text = $T.SnapDiffTitle
    $refs['TxtSnapListTitle'].Text = $T.SnapListTitle
    $refs['TxtSnapBatchTitle'].Text = $T.SnapBatchTitle
    $refs['TxtSettingsSchedLabel'].Text = $T.SettingsSchedLabel
    $refs['TxtSettingsSchedDesc'].Text = $T.SettingsSchedDesc
    $refs['BtnSettingsSched'].Content = $T.SettingsSchedBtn
    $refs['TxtConfirmBackupLabel'].Text = $T.ConfirmBackup
    $refs['TxtConfirmNote'].Text = $T.ConfirmNote
    $refs['BtnCancelClean'].Content = $T.Cancel
    $refs['BtnConfirmClean'].Content = $T.ConfirmClean

    $L0 = $script:GuiLangTable
    if (Test-IsAdmin) {
        $refs['AdminBanner'].Background = New-GuiBrush '#E7F5EC'
        $refs['AdminBanner'].BorderBrush = New-GuiBrush '#CDE8D8'
        $refs['TxtAdminBanner'].Text = [string]$L0.AdminYes
        $refs['TxtAdminBanner'].Foreground = New-GuiBrush '#12683F'
        $refs['BtnElevate'].Visibility = [System.Windows.Visibility]::Collapsed
    } else {
        $refs['TxtAdminBanner'].Text = [string]$L0.AdminNo
        $refs['BtnElevate'].Content = $T.ElevateBtn
    }

    $cmb = $refs['CmbSev']
    $cmb.Items.Clear()
    [void]$cmb.Items.Add($T.SevAll)
    [void]$cmb.Items.Add($T.SevHigh)
    [void]$cmb.Items.Add($T.SevMed)
    [void]$cmb.Items.Add($T.SevInfo)
    $cmb.SelectedIndex = 0

    $cl = $refs['CmbLang']
    $cl.Items.Clear()
    # [WinTrash-CN][B5] danh sách ngôn ngữ lấy động từ $script:LangOrder
    $langItems = @()
    foreach ($lc in $script:LangOrder) {
        $langItems += , @{ Code = $lc; Label = (Get-LangName -Code $lc) }
    }
    $selIdx = 0
    for ($li = 0; $li -lt $langItems.Count; $li++) {
        $item = New-Object System.Windows.Controls.ComboBoxItem
        $item.Content = $langItems[$li].Label
        $item.Tag = $langItems[$li].Code
        [void]$cl.Items.Add($item)
        if ($langItems[$li].Code -eq $Lang) { $selIdx = $li }
    }
    $cl.SelectedIndex = $selIdx

    Initialize-GuiGrid -Window $window -T $T
    Initialize-GuiRuleGrid -T $T
    Update-GuiVendorFilter

    $refs['BtnRescan'].Add_Click({ Start-GuiScan })
    $refs['BtnQuickHtml'].Add_Click({ Invoke-GuiExport -Kind 'html' })
    $refs['BtnExportHtml2'].Add_Click({ Invoke-GuiExport -Kind 'html' })
    $refs['BtnExportCsv'].Add_Click({ Invoke-GuiExport -Kind 'csv' })
    $refs['BtnExportJson'].Add_Click({ Invoke-GuiExport -Kind 'json' })
    $refs['BtnExportDiag'].Add_Click({ Invoke-GuiDiagnose })
    $refs['BtnClean'].Add_Click({ Show-GuiConfirm })
    $refs['BtnImpactClean'].Add_Click({
        if ([string]$script:GuiView -eq 'space') { Invoke-GuiSpaceClean } else { Show-GuiConfirm }
    })
    $refs['BtnImpactClear'].Add_Click({
        if ([string]$script:GuiView -eq 'space') { Clear-GuiSpaceSelection } else { Set-GuiSelectionAll -Select $false }
    })
    $refs['BtnSelectAll'].Add_Click({ Set-GuiSelectionAll -Select $true })
    $refs['BtnSelectNone'].Add_Click({ Set-GuiSelectionAll -Select $false })
    $refs['BtnCancelClean'].Add_Click({
        $script:GuiConfirmItems = $null
        $script:GuiRefs['ConfirmOverlay'].Visibility = [System.Windows.Visibility]::Collapsed
    })
    $refs['BtnConfirmClean'].Add_Click({ Confirm-GuiClean })
    $refs['BtnIgnoreClear'].Add_Click({ Clear-GuiIgnore })
    $refs['BtnApplyLang'].Add_Click({ Apply-GuiLanguage })
    $refs['BtnElevate'].Add_Click({ Start-GuiElevate })
    $refs['BtnSchedSave'].Add_Click({ Invoke-GuiScheduleSave })
    $refs['BtnSchedApply'].Add_Click({ Invoke-GuiScheduleApply })
    $refs['BtnSchedDelete'].Add_Click({ Invoke-GuiScheduleDelete })
    $refs['BtnSchedFolder'].Add_Click({ Invoke-GuiScheduleOpenFolder })
    $refs['BtnSettingsSched'].Add_Click({
        $script:GuiView = 'schedule'
        Update-GuiView
    })
    $refs['BtnStarRepo'].Add_Click({ Show-GuiStarConfirm })
    $refs['BtnOpenRepo'].Add_Click({ Show-GuiOpenRepoConfirm })
    $refs['BtnCheckUpdate'].Add_Click({ Show-GuiUpdateCheckConfirm })
    $refs['BtnUpdDlgCancel'].Add_Click({ Invoke-GuiUpdateDialogButton -Slot 'Cancel' })
    $refs['BtnUpdDlgAlt'].Add_Click({ Invoke-GuiUpdateDialogButton -Slot 'Alt' })
    $refs['BtnUpdDlgMain'].Add_Click({ Invoke-GuiUpdateDialogButton -Slot 'Main' })
    $refs['BtnHealthRun'].Add_Click({ Invoke-GuiHealthRun })
    $refs['BtnHealthRescan'].Add_Click({ Invoke-GuiHealthRescan })
    $refs['BtnHealthAudit'].Add_Click({ Start-GuiAuditJob })
    $refs['BtnHealthAppx'].Add_Click({ Start-GuiAppxJob })
    $refs['BtnHealthAssoc'].Add_Click({ Start-GuiAssocJob })
    $refs['BtnSpaceRun'].Add_Click({ Start-GuiSpaceJob })
    $refs['BtnSpaceClean'].Add_Click({ Invoke-GuiSpaceClean })
    $refs['BtnSpaceSelectAll'].Add_Click({ Set-GuiSpaceSelectionAll })
    $refs['BtnSpaceSelectNone'].Add_Click({ Clear-GuiSpaceSelection })

    # [S5] 规则编辑器事件
    $refs['BtnRuleSave'].Add_Click({ Invoke-GuiRuleSave })
    $refs['BtnRuleReload'].Add_Click({ Invoke-GuiRuleReload })
    $refs['BtnRuleConvert'].Add_Click({ Invoke-GuiRuleConvert })
    $refs['BtnRuleTest'].Add_Click({ Invoke-GuiRuleTest })
    $refs['BtnRuleNewVendor'].Add_Click({ Invoke-GuiRuleNewVendor })
    $refs['BtnRuleCloneVendor'].Add_Click({ Invoke-GuiRuleCloneVendor })
    $refs['BtnRuleDeleteVendor'].Add_Click({ Invoke-GuiRuleDeleteVendor })
    $refs['BtnRuleToggleVendor'].Add_Click({ Invoke-GuiRuleToggleVendor })
    $refs['BtnRuleRestore'].Add_Click({ Invoke-GuiRuleRestore })
    $refs['BtnRuleAddRow'].Add_Click({ Invoke-GuiRuleAddRow })
    $refs['BtnRuleDelRow'].Add_Click({ Invoke-GuiRuleDelRow })
    $refs['RuleGrid'].Add_SelectionChanged({
        param($s, $e)
        if ($script:GuiRuleLoading) { return }
        $st = $script:GuiRuleState
        $legacyFile = ($null -ne $st -and [bool]$st.Legacy)
        $it = $script:GuiRuleSelItem
        $org = if ($null -ne $it) { [string]$it.Origin } else { '' }
        $locked = ($null -eq $it -or $org -eq 'builtin' -or $org -eq 'legacy' -or $legacyFile)
        Set-GuiRuleButtons -Item $it -Locked $locked -LegacyFile $legacyFile
    })
    $refs['RuleGrid'].Add_CellEditEnding({
        param($s, $e)
        if ($script:GuiRuleLoading) { return }
        $st = $script:GuiRuleState
        if ($null -ne $st) { $st.Dirty = $true }
    })
    $refs['RuleVendorList'].Add_SelectionChanged({
        param($s, $e)
        if ($script:GuiRuleLoading) { return }
        Complete-GuiRuleGridEdit
        $it = $null
        if ($null -ne $s.SelectedItem -and $null -ne $s.SelectedItem.Tag) { $it = $s.SelectedItem.Tag }
        $script:GuiRuleSelItem = $it
        Show-GuiRuleVendorDetail -Item $it
    })
    $ruleTextHandler = {
        param($s, $e)
        if ($script:GuiRuleLoading) { return }
        $it = $script:GuiRuleSelItem
        if ($null -eq $it) { return }
        $st = $script:GuiRuleState
        if ($null -eq $st -or [bool]$st.Legacy) { return }
        $org = [string]$it.Origin
        if ($org -eq 'builtin' -or $org -eq 'legacy') { return }
        $r = $script:GuiRefs
        $txt = [string]$s.Text
        if ([object]::ReferenceEquals($s, $r['TxtRuleVendorId'])) { $it.Vendor = $txt.Trim() }
        elseif ([object]::ReferenceEquals($s, $r['TxtRuleDisplay'])) { $it.Display = $txt }
        elseif ([object]::ReferenceEquals($s, $r['TxtRulePatterns'])) { $it.NamePatterns = $txt }
        elseif ([object]::ReferenceEquals($s, $r['TxtRuleFolders'])) { $it.Folders = $txt }
        elseif ([object]::ReferenceEquals($s, $r['TxtRuleRegKeys'])) { $it.RegistryKeys = $txt }
        $st.Dirty = $true
    }
    foreach ($rn in @('TxtRuleVendorId', 'TxtRuleDisplay', 'TxtRulePatterns', 'TxtRuleFolders', 'TxtRuleRegKeys')) {
        $refs[$rn].Add_TextChanged($ruleTextHandler)
    }

    # [M10] 厂商筛选下拉（Tag 存厂商名；每次新扫描重置为全部，不写偏好）
    $refs['CmbVendor'].Add_SelectionChanged({
        param($s, $e)
        if ($script:GuiVendorLoading) { return }
        $tag = ''
        if ($null -ne $s.SelectedItem -and $null -ne $s.SelectedItem.Tag) { $tag = [string]$s.SelectedItem.Tag }
        $script:GuiFilterVendor = $tag
        if ($null -ne $script:GuiRefs) { Update-GuiTable }
    })

    $navHandler = {
        param($s, $e)
        $script:GuiView = [string]$s.Tag
        Update-GuiView
    }
    foreach ($navName in @('NavScan', 'NavTasks', 'NavHealth', 'NavBackup', 'NavIgnore', 'NavRules', 'NavSpace', 'NavExport', 'NavSchedule', 'NavSnapshots', 'NavSettings')) {
        $refs[$navName].Add_Click($navHandler)
    }

    $refs['CmbSev'].Add_SelectionChanged({
        param($s, $e)
        $idx = [int]$s.SelectedIndex
        $sev = ''
        if ($idx -eq 1) { $sev = 'High' } elseif ($idx -eq 2) { $sev = 'Medium' } elseif ($idx -eq 3) { $sev = 'Info' }
        $script:GuiFilterSev = $sev
        if ($null -ne $script:GuiRefs) { Update-GuiTable }
    })
    $refs['TxtSearch'].Add_TextChanged({
        param($s, $e)
        $txt = [string]$s.Text
        $script:GuiSearch = $txt.Trim().ToLowerInvariant()
        if ($txt.Length -eq 0) { $script:GuiRefs['SearchHint'].Visibility = [System.Windows.Visibility]::Visible } else { $script:GuiRefs['SearchHint'].Visibility = [System.Windows.Visibility]::Collapsed }
        if ($null -ne $script:GuiRefs) { Update-GuiTable }
    })

    $script:GuiToastTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:GuiToastTimer.Interval = [TimeSpan]::FromSeconds(2.8)
    $script:GuiToastTimer.Add_Tick({
        $script:GuiToastTimer.Stop()
        if ($null -ne $script:GuiRefs) { $script:GuiRefs['Toast'].Visibility = [System.Windows.Visibility]::Collapsed }
    })
    $script:GuiTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:GuiTimer.Interval = [TimeSpan]::FromMilliseconds(120)
    $script:GuiTimer.Add_Tick({
        Update-GuiQueue
        Update-GuiScanProgressLive
    })
    $script:GuiTimer.Start()

    $window.Add_Loaded({
        param($s, $e)
        Update-GuiView
        Update-GuiScanStats
        Update-GuiSelection
        if ($script:GuiCacheFile) {
            if (Import-GuiScanCache -Path $script:GuiCacheFile) {
                Start-GuiAdminSupplementScan
            } else {
                Start-GuiScan
            }
        } else {
            Start-GuiScan
        }
    })
    $window.Add_Closing({
        param($s, $e)
        # [S6] 关闭时记住窗口尺寸 / 当前筛选 / 还原点勾选
        try {
            if ($null -ne $script:GuiRefs) {
                $w = $script:GuiWindow
                $isMax = ($w.WindowState -eq [System.Windows.WindowState]::Maximized)
                $rw = if ($isMax -and $w.RestoreBounds.Width -gt 0) { $w.RestoreBounds.Width } else { $w.ActualWidth }
                $rh = if ($isMax -and $w.RestoreBounds.Height -gt 0) { $w.RestoreBounds.Height } else { $w.ActualHeight }
                $ck = $script:GuiRefs['ChkRestorePoint']
                Save-GuiPrefs @{
                    Width = $rw; Height = $rh; Maximized = $isMax
                    Search = [string]$script:GuiRefs['TxtSearch'].Text
                    Severity = [int]$script:GuiRefs['CmbSev'].SelectedIndex
                    Category = [string]$script:GuiFilterCat
                    RestorePoint = ($null -ne $ck -and $ck.IsChecked -eq $true)
                }
            }
        } catch { }
        if ($script:GuiTimer) { $script:GuiTimer.Stop() }
        if ($script:GuiToastTimer) { $script:GuiToastTimer.Stop() }
        if ($script:GuiJob) {
            $j = $script:GuiJob
            $script:GuiJob = $null
            Stop-GuiJob -Job $j
        }
        if ($script:GuiAuditJob) {
            $aj = $script:GuiAuditJob
            $script:GuiAuditJob = $null
            Stop-GuiJob -Job $aj
        }
        if ($script:GuiSpaceJob) {
            $sj = $script:GuiSpaceJob
            $script:GuiSpaceJob = $null
            Stop-GuiJob -Job $sj
        }
        if ($script:GuiAppxJob) {
            $pj = $script:GuiAppxJob
            $script:GuiAppxJob = $null
            Stop-GuiJob -Job $pj
        }
        if ($script:GuiUpdateJob) {
            $uj = $script:GuiUpdateJob
            $script:GuiUpdateJob = $null
            Stop-GuiJob -Job $uj
        }
    })

    Update-GuiView
    Update-GuiScanStats
    Update-GuiSelection
    [void]$window.ShowDialog()
    if ($script:GuiTimer) { $script:GuiTimer.Stop() }
    if ($script:GuiToastTimer) { $script:GuiToastTimer.Stop() }
    if ($script:GuiReload) { return @{ Reload = $true; Lang = [string]$script:GuiReloadLang } }
    return @{ Reload = $false }
}

function Update-GuiQueue {
    $refs = $script:GuiRefs
    if ($null -eq $refs) { return }
    $T = $script:GuiTextCur
    if ($null -eq $script:GuiQueue) { return }
    while ($script:GuiQueue.Count -gt 0) {
        $ev = $script:GuiQueue.Dequeue()
        if ($null -eq $ev) { continue }
        $type = [string]$ev.Type
        if ($type -eq 'progress') {
            if ($null -eq $ev.Index) { continue }   # 'init' 事件没有 Index
            $idx = [int]$ev.Index
            $tot = [int]$ev.Total
            $nm = [string]$ev.Name
            if ($null -ne $ev.Elapsed) {
                # 记录模块起始时刻：Update-GuiScanProgressLive 用 120ms 计时器平滑刷新已用秒数
                $script:GuiScanProg = @{ Index = $idx; Total = $tot; Name = $nm; Base = [double]$ev.Elapsed; At = [DateTime]::UtcNow }
                $refs['TxtBusyLog'].Text = ($T.ScanBusyModuleElapsed -f $idx, $tot, $nm, [double]$ev.Elapsed)
            } else {
                $refs['TxtBusyLog'].Text = ($T.ScanBusyModule -f $idx, $tot, $nm)
            }
            $refs['BusyProgress'].Value = (100.0 * [double]$idx / [double][math]::Max(1, $tot))
        } elseif ($type -eq 'scan-done') {
            $arr = @($ev.Findings)
            $script:GuiScanProg = $null
            $isAdminSup = ($null -ne $script:GuiJob -and [string]$script:GuiJob.Type -eq 'scan-admin')
            if ($isAdminSup) {
                # 提权后的补充扫描：只合并新发现，保留缓存里的筛选 / 排序 / 选择
                [void](Merge-GuiFindings -Findings $arr)
                $script:GuiScanElapsed = [double]$script:GuiScanElapsed + [double]$ev.Seconds
                if (@($script:GuiCacheSelectedIds).Count -gt 0) {
                    $selHash = @{}
                    foreach ($id in $script:GuiCacheSelectedIds) { $selHash[[string]$id] = $true }
                    foreach ($it in $script:GuiItems) {
                        if ($it.IsRemovable -and $selHash.ContainsKey([string]$it.Id)) { $it.IsSelected = $true }
                    }
                }
                $script:GuiCacheSelectedIds = @()
                if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
                Set-GuiBusy -Visible $false
                Update-GuiVendorFilter
                Update-GuiChips
                Update-GuiTable
                Update-GuiSelection
                Update-GuiScanStats
                Show-GuiToast ($T.ScanDoneToast -f $script:GuiItems.Count, $script:GuiScanElapsed)
                if ($script:GuiView -eq 'health') { Update-GuiHealth }
                Check-GuiPendingClean
            } else {
                $script:GuiScanElapsed = [double]$ev.Seconds
                Set-GuiItemsFromFindings -Findings $arr
                Restore-GuiFilterPrefs
                $script:GuiScanned = $true
                Update-GuiVendorFilter
                Update-GuiChips
                Update-GuiTable
                Update-GuiSelection
                Update-GuiScanStats
                if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
                Set-GuiBusy -Visible $false
                Update-GuiSelection
                Show-GuiToast ($T.ScanDoneToast -f $script:GuiItems.Count, $script:GuiScanElapsed)
                if ($script:GuiView -eq 'health') { Update-GuiHealth }
                Check-GuiPendingClean
            }
        } elseif ($type -eq 'rp-ok') {
            Show-GuiToast ([string]$T.RpCreatedToast) 3
        } elseif ($type -eq 'rp-failed') {
            Show-GuiToast ($T.RpFailToast -f [string]$ev.Message) 5
        } elseif ($type -eq 'clean-ok') {
            $refs['TxtBusyLog'].Text = ($T.CleanBusyItem -f [int]$ev.Index, [int]$ev.Total, [string]$ev.Category, [string]$ev.Name)
            $refs['BusyProgress'].Value = (100.0 * [double]$ev.Index / [double][math]::Max(1, [int]$ev.Total))
        } elseif ($type -eq 'clean-fail') {
            $refs['TxtBusyLog'].Text = ($T.CleanBusyItem -f [int]$ev.Index, [int]$ev.Total, [string]$ev.Category, [string]$ev.Name)
            $refs['BusyProgress'].Value = (100.0 * [double]$ev.Index / [double][math]::Max(1, [int]$ev.Total))
        } elseif ($type -eq 'clean-done') {
            $ok = [int]$ev.Ok
            $fail = [int]$ev.Fail
            $bdir = [string]$ev.BackupDir
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            Set-GuiBusy -Visible $false
            Show-GuiToast ($T.CleanDoneToast -f $ok, $fail, $bdir) 4.5
            [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.CleanDoneMsg -f $ok, $fail, $bdir), $T.CleanBusyTitle, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
            foreach ($it in $script:GuiItems) { $it.IsSelected = $false }
            Update-GuiSelection
            if ($script:GuiView -eq 'space') { Start-GuiSpaceJob }
            Start-GuiScan
        } elseif ($type -eq 'restore-progress') {
            $refs['TxtBusyLog'].Text = [string]$ev.Text
        } elseif ($type -eq 'restore-done') {
            $ok = [int]$ev.Ok
            $fail = [int]$ev.Fail
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            Set-GuiBusy -Visible $false
            [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.RestoreDoneMsg -f $ok, $fail), $T.RestoreTitle, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
            Update-GuiBackupList
        } elseif ($type -eq 'rollback-done') {
            $ok = [int]$ev.Ok
            $fail = [int]$ev.Fail
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            Set-GuiBusy -Visible $false
            [System.Windows.MessageBox]::Show($script:GuiWindow, ($T.SnapRollbackDone -f $ok, $fail), $T.SnapTitle, [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
            Update-GuiSnapshots
        } elseif ($type -eq 'audit-done') {
            if ($script:GuiAuditJob) { Stop-GuiJob -Job $script:GuiAuditJob; $script:GuiAuditJob = $null }
            $script:GuiAuditResult = $ev
            Update-GuiAuditPanel
        } elseif ($type -eq 'audit-error') {
            if ($script:GuiAuditJob) { Stop-GuiJob -Job $script:GuiAuditJob; $script:GuiAuditJob = $null }
            Show-GuiToast ($T.ErrorToast -f [string]$ev.Message) 5
            Update-GuiAuditPanel
        } elseif ($type -eq 'space-done') {
            if ($script:GuiSpaceJob) { Stop-GuiJob -Job $script:GuiSpaceJob; $script:GuiSpaceJob = $null }
            $script:GuiSpaceResult = $ev
            if ($script:GuiView -eq 'space') { Update-GuiSpacePanel }
        } elseif ($type -eq 'space-error') {
            if ($script:GuiSpaceJob) { Stop-GuiJob -Job $script:GuiSpaceJob; $script:GuiSpaceJob = $null }
            Show-GuiToast ($T.ErrorToast -f [string]$ev.Message) 5
            Update-GuiSpacePanel
        } elseif ($type -eq 'appx-done') {
            if ($script:GuiAppxJob) { Stop-GuiJob -Job $script:GuiAppxJob; $script:GuiAppxJob = $null }
            $script:GuiAppxResult = $ev
            Update-GuiAppxPanel
        } elseif ($type -eq 'appx-error') {
            if ($script:GuiAppxJob) { Stop-GuiJob -Job $script:GuiAppxJob; $script:GuiAppxJob = $null }
            Show-GuiToast ($T.ErrorToast -f [string]$ev.Message) 5
            Update-GuiAppxPanel
        } elseif ($type -eq 'assoc-done') {
            if ($script:GuiAssocJob) { Stop-GuiJob -Job $script:GuiAssocJob; $script:GuiAssocJob = $null }
            $script:GuiAssocResult = $ev
            Update-GuiAssocPanel
        } elseif ($type -eq 'assoc-error') {
            if ($script:GuiAssocJob) { Stop-GuiJob -Job $script:GuiAssocJob; $script:GuiAssocJob = $null }
            Show-GuiToast ($T.ErrorToast -f [string]$ev.Message) 5
            Update-GuiAssocPanel
        } elseif ($type -eq 'update-check-done') {
            if ($script:GuiUpdateJob) { Stop-GuiJob -Job $script:GuiUpdateJob; $script:GuiUpdateJob = $null }
            $script:GuiUpdateStatusText = ''
            Update-GuiSettingsAbout
            Complete-GuiUpdateCheck -EventData $ev
        } elseif ($type -eq 'update-dl-done') {
            if ($script:GuiUpdateJob) { Stop-GuiJob -Job $script:GuiUpdateJob; $script:GuiUpdateJob = $null }
            $script:GuiUpdateStatusText = ''
            Update-GuiSettingsAbout
            Complete-GuiUpdateDownload -EventData $ev
        } elseif ($type -eq 'backup-op-progress') {
            $refs['TxtBusyLog'].Text = [string]$ev.Text
        } elseif ($type -eq 'backup-op-done') {
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            Set-GuiBusy -Visible $false
            $act = [string]$ev.Action
            $okN = [int]$ev.Ok
            $failN = [int]$ev.Fail
            if ($okN -gt 0 -and $failN -eq 0) {
                if ($act -eq 'archive') { Show-GuiToast (($T.BackupArchiveDone) -f [string]$ev.Name, [int]$ev.Files, [int]$ev.Entries) 4.5 }
                elseif ($act -eq 'delete') { Show-GuiToast (($T.BackupDeleteDone) -f [string]$ev.Name) 4 }
                else { Show-GuiToast (($T.BackupMigrateDone) -f [string]$ev.Path, [int]$ev.Files) 5 }
            } else {
                if ($act -eq 'archive') { Show-GuiToast (($T.BackupArchiveFail) -f [string]$ev.Error) 5 }
                elseif ($act -eq 'delete') { Show-GuiToast (($T.BackupDeleteFail) -f [string]$ev.Error) 5 }
                else { Show-GuiToast (($T.BackupMigrateFail) -f [string]$ev.Error) 5 }
            }
            if ($script:GuiView -eq 'backup') { Update-GuiBackupList }
        } elseif ($type -eq 'error') {
            $msg = [string]$ev.Message
            $script:GuiScanProg = $null
            if ($script:GuiJob) { Stop-GuiJob -Job $script:GuiJob; $script:GuiJob = $null }
            Set-GuiBusy -Visible $false
            Show-GuiToast ($T.ErrorToast -f $msg) 5
            Update-GuiSelection
        }
    }
}

function Show-WinTrashGui {
    param([hashtable]$L)
    $ap = [System.Threading.Thread]::CurrentThread.GetApartmentState()
    if ($ap -ne [System.Threading.ApartmentState]::STA) {
        try {
            $exe = (Get-Process -Id $PID).Path
            $argList = @()
            if ((Split-Path $exe -Leaf) -match '^pwsh') { $argList += '-STA' }
            $argList += @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $script:GuiSelfPath + '"'), '-Action', 'gui')
            if ($script:Language) { $argList += @('-Language', [string]$script:Language) }
            Start-Process -FilePath $exe -ArgumentList $argList | Out-Null
        } catch { }
        return
    }
    Add-Type -AssemblyName PresentationFramework
    Add-Type -AssemblyName PresentationCore
    Add-Type -AssemblyName WindowsBase
    $prevGuiEnv = $env:WINTRASH_GUI
    $env:WINTRASH_GUI = '1'
    $lang = [string]$script:Language
    if (-not $lang) { $lang = 'zh' }
    try {
        while ($true) {
            $res = Show-GuiWindowOnce -Lang $lang
            if ($res -and $res.Reload) {
                $lang = [string]$res.Lang
                $script:Language = $lang
                continue
            }
            break
        }
    } finally {
        if ($null -eq $prevGuiEnv) { [Environment]::SetEnvironmentVariable('WINTRASH_GUI', $null) } else { $env:WINTRASH_GUI = $prevGuiEnv }
    }
}
# ════════════════════════ B6：静默模式（-Quiet） ════════════════════════
# 对应设计文档 §6.2 B6：-Action scan -Quiet 只输出 JSON，供 CI / 脚本消费。
# 规则（安全底线）：
#   - 只读：只扫描，绝不删除任何东西
#   - 零副作用：不写 HTML 报告、不写 ScanHistory、不写任何文件（除非显式给 -QuietPath）
#   - stdout 只有一份 JSON，可以直接 | ConvertFrom-Json
#
# 为什么必须遮蔽 Write-Host：Windows PowerShell 5.1 里 Write-Host / Write-Warning
# 写的是 stdout（不是 stderr），不遮蔽就会把 JSON 污染成没法解析。

function Enable-QuietMode {
    # 用脚本作用域的空壳函数遮蔽 Write-Host / Write-Warning。
    # 脚本作用域的函数优先级高于 cmdlet，所以 src/ 各处的 Write-Host 全部失效。
    $script:QuietMode = $true
    $script:LangNoNotice = $true
    $hostStub = {
        param(
            [Parameter(Position = 0, ValueFromRemainingArguments = $true)][object[]]$Object,
            [object]$ForegroundColor,
            [object]$BackgroundColor,
            [object]$Separator,
            [switch]$NoNewline
        )
    }
    try { Set-Item -Path 'Function:script:Write-Host' -Value $hostStub -ErrorAction Stop } catch { }
    $warnStub = {
        param([Parameter(Position = 0, ValueFromRemainingArguments = $true)][object[]]$Message)
    }
    try { Set-Item -Path 'Function:script:Write-Warning' -Value $warnStub -ErrorAction Stop } catch { }
}

function Test-QuietFailArgs {
    # [E6] 校验 -FailOn / -Threshold；非法参数一律返回 2（而不是 PowerShell 默认的 1）
    param([string]$FailOn = 'high', [object]$Threshold = $null)
    $mode = ([string]$FailOn).ToLowerInvariant()
    if ($mode -notin @('high', 'medium', 'any', 'score')) {
        return @{ Valid = $false; Message = ('-FailOn 只支持 high|medium|any|score，收到：' + [string]$FailOn) }
    }
    if ($null -eq $Threshold -or [string]::IsNullOrWhiteSpace([string]$Threshold)) {
        return @{ Valid = $true; Message = '' }
    }
    $t = 0
    if (-not [int]::TryParse([string]$Threshold, [ref]$t)) {
        return @{ Valid = $false; Message = ('-Threshold 必须是整数，收到：' + [string]$Threshold) }
    }
    if ($mode -eq 'score') {
        if ($t -lt 1 -or $t -gt 100) {
            return @{ Valid = $false; Message = '-FailOn score 时 -Threshold 需在 1-100 之间（允许的最低健康评分）' }
        }
    } elseif ($t -lt 1) {
        return @{ Valid = $false; Message = '-Threshold 至少要为 1' }
    }
    return @{ Valid = $true; Message = '' }
}

function Get-QuietThreshold {
    # high/medium/any 默认 1；score 默认 90（评分低于 90 判失败）
    param([string]$FailOn = 'high', [object]$Threshold = $null)
    if ($null -ne $Threshold -and -not [string]::IsNullOrWhiteSpace([string]$Threshold)) {
        $t = 0
        if ([int]::TryParse([string]$Threshold, [ref]$t)) { return $t }
    }
    if (([string]$FailOn).ToLowerInvariant() -eq 'score') { return 90 }
    return 1
}

function Get-QuietFailCode {
    # [E6] 返回结果码：0 = 未超阈值 / 1 = 超阈值 / 2 = 扫描过程出错
    param([object[]]$Findings = @(), [string]$FailOn = 'high', [object]$Threshold = $null, [int]$ScanErrorCount = 0)
    if ([int]$ScanErrorCount -gt 0) { return 2 }
    $mode = ([string]$FailOn).ToLowerInvariant()
    if ($mode -notin @('high', 'medium', 'any', 'score')) { return 2 }
    $t = Get-QuietThreshold -FailOn $mode -Threshold $Threshold
    $items = @($Findings | ForEach-Object { $_ })
    if ($mode -eq 'score') {
        $score = [int](Get-HealthScore -Items $items).Score
        return $(if ($score -lt $t) { 1 } else { 0 })
    }
    $high = 0; $med = 0
    foreach ($f in $items) {
        if ($null -eq $f) { continue }
        if ([string]$f.Severity -eq 'High') { $high++ }
        elseif ([string]$f.Severity -eq 'Medium') { $med++ }
    }
    $hit = switch ($mode) {
        'high'   { $high }
        'medium' { $high + $med }
        'any'    { $items.Count }
    }
    return $(if ([int]$hit -ge $t) { 1 } else { 0 })
}

function Invoke-FlowQuietScan {
    # [B6] -Action scan -Quiet：只读扫描 + stdout 一份 JSON + [E6] 退出码
    param([hashtable]$L, [string]$Path = '')
    $script:ScanErrors.Clear()
    try {
        if ($script:ScanOtherUsers) {
            Request-MultiUserScan -L $L -Auto | Out-Null
        } else {
            Request-MultiUserScan -L $L | Out-Null
        }
        Invoke-AllScans -L $L | Out-Null
    } catch {
        $script:ScanErrors.Add([string]$_.Exception.Message)
    }
    $doc = Get-FindingsJsonDocument
    $json = $doc | ConvertTo-Json -Depth 6
    if (-not [string]::IsNullOrWhiteSpace($Path)) {
        $full = $Path
        if (-not [System.IO.Path]::IsPathRooted($full)) { $full = Join-Path $PSScriptRoot $full }
        [System.IO.File]::WriteAllText($full, $json, (New-Object System.Text.UTF8Encoding($false)))
    }
    $script:ScanExitCode = Get-QuietFailCode -Findings @($script:findings) -FailOn $script:FailOn `
        -Threshold $script:Threshold -ScanErrorCount $script:ScanErrors.Count
    if ($script:ScanErrors.Count -gt 0) {
        [Console]::Error.WriteLine('WinTrash scan error: ' + ($script:ScanErrors -join '; '))
    }
    Write-Output $json
}
# ════════════════════════ B3：计划任务可配置 ════════════════════════
# 对应设计文档 §6.2 B3：以前计划任务固定「每月 1 号 09:03」，现在由
# wintrash.schedule.json 配置（频率 / 日期 / 星期 / 时间 / 任务名 / 是否扫其他用户）。
#
# 安全底线：计划任务永远只跑 -Action scan（只读），绝不接 clean；
#           /TR 由本脚本生成，用户在界面上无法改成删除动作。

$script:scheduleFile = Join-Path (Get-WtDataDir) 'wintrash.schedule.json'

function Get-ScheduleDefaults {
    return @{
        enabled        = $false
        frequency      = 'monthly'
        day            = 1
        weekday        = 1
        time           = '09:03'
        taskName       = 'WinTrash Monthly Scan'
        scanOtherUsers = $false
    }
}

function Get-ScheduleConfig {
    # 读 wintrash.schedule.json；文件不存在 / 解析失败 -> 回落到默认值（向后兼容）
    $cfg = Get-ScheduleDefaults
    if (Test-Path -LiteralPath $script:scheduleFile) {
        $raw = $null
        try { $raw = Get-Content -LiteralPath $script:scheduleFile -Raw | ConvertFrom-Json } catch { $raw = $null }
        if ($null -ne $raw) {
            foreach ($k in @($cfg.Keys)) {
                if ($raw.PSObject.Properties.Name -contains $k) { $cfg[$k] = $raw.$k }
            }
        }
    }
    # 归一化：非法值一律回落默认值，绝不把脏数据喂给 schtasks
    $freq = [string]$cfg.frequency
    if (@('monthly', 'weekly', 'daily') -notcontains $freq) { $freq = 'monthly' }
    $cfg.frequency = $freq

    $day = 0
    if ([int]::TryParse([string]$cfg.day, [ref]$day)) { $cfg.day = $day } else { $cfg.day = 1 }
    if ($cfg.day -lt 1 -or $cfg.day -gt 31) { $cfg.day = 1 }

    $wd = 0
    if ([int]::TryParse([string]$cfg.weekday, [ref]$wd)) { $cfg.weekday = $wd } else { $cfg.weekday = 1 }
    if ($cfg.weekday -lt 0 -or $cfg.weekday -gt 6) { $cfg.weekday = 1 }

    $time = [string]$cfg.time
    if ($time -notmatch '^\d{1,2}:\d{1,2}$') {
        $time = '09:03'
    } else {
        $hh = [int]$time.Split(':')[0]
        $mm = [int]$time.Split(':')[1]
        if ($hh -lt 0 -or $hh -gt 23 -or $mm -lt 0 -or $mm -gt 59) { $time = '09:03' }
        else { $time = ('{0:00}:{1:00}' -f $hh, $mm) }
    }
    $cfg.time = $time

    $name = [string]$cfg.taskName
    if ([string]::IsNullOrWhiteSpace($name)) { $name = 'WinTrash Monthly Scan' }
    $cfg.taskName = $name

    $cfg.enabled = [bool]$cfg.enabled
    $cfg.scanOtherUsers = [bool]$cfg.scanOtherUsers
    return $cfg
}

function Save-ScheduleConfig {
    # 写回 wintrash.schedule.json（UTF-8 无 BOM，字段顺序固定，便于人工编辑）
    param([hashtable]$Config)
    $doc = [ordered]@{
        enabled        = [bool]$Config.enabled
        frequency      = [string]$Config.frequency
        day            = [int]$Config.day
        weekday        = [int]$Config.weekday
        time           = [string]$Config.time
        taskName       = [string]$Config.taskName
        scanOtherUsers = [bool]$Config.scanOtherUsers
    }
    $json = $doc | ConvertTo-Json -Depth 3
    [System.IO.File]::WriteAllText($script:scheduleFile, $json, (New-Object System.Text.UTF8Encoding($false)))
}

function Get-ScheduleWeekdayName {
    # weekday: 0 = 周日 ... 6 = 周六（与 schtasks 的 MON/TUE/... 对应）
    param([hashtable]$Config)
    $names = @('SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT')
    $idx = [int]$Config.weekday
    if ($idx -lt 0 -or $idx -gt 6) { $idx = 1 }
    return $names[$idx]
}

function Get-ScheduleTaskCommand {
    # 任务动作永远是只读扫描：-Action scan，绝不接 clean
    param([hashtable]$Config, [string]$ScriptPath = '')
    if (-not $ScriptPath) { $ScriptPath = $PSCommandPath }
    $lang = $script:Language
    if (-not $lang) { $lang = 'zh' }
    $cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "{0}" -Language {1} -Role User -Action scan' -f $ScriptPath, $lang
    if ($Config.scanOtherUsers) { $cmd += ' -ScanOtherUsers' }
    return $cmd
}

function New-ScheduleTaskArgs {
    # 生成 schtasks.exe 的参数数组（不执行，方便测试与预览）
    param([hashtable]$Config, [string]$ScriptPath = '')
    $argList = New-Object System.Collections.Generic.List[string]
    $sc = 'MONTHLY'
    $dayArg = ''
    switch ([string]$Config.frequency) {
        'weekly' { $sc = 'WEEKLY'; $dayArg = Get-ScheduleWeekdayName -Config $Config }
        'daily'  { $sc = 'DAILY' }
        default  { $sc = 'MONTHLY'; $dayArg = [string]$Config.day }
    }
    [void]$argList.Add('/Create')
    [void]$argList.Add('/SC')
    [void]$argList.Add($sc)
    if ($dayArg) {
        [void]$argList.Add('/D')
        [void]$argList.Add($dayArg)
    }
    [void]$argList.Add('/ST')
    [void]$argList.Add([string]$Config.time)
    [void]$argList.Add('/TN')
    [void]$argList.Add([string]$Config.taskName)
    [void]$argList.Add('/TR')
    [void]$argList.Add((Get-ScheduleTaskCommand -Config $Config -ScriptPath $ScriptPath))
    [void]$argList.Add('/F')
    return ,$argList.ToArray()
}

function Get-ScheduleSummary {
    # 人类可读的当前配置（频率 + 日期/星期 + 时间）
    param([hashtable]$Config, [hashtable]$L)
    $freq = [string]$Config.frequency
    if ($null -ne $L -and $null -ne $L.SchedFreqs -and $L.SchedFreqs.ContainsKey($freq)) {
        $freq = [string]$L.SchedFreqs[$freq]
    }
    $parts = @($freq)
    if ([string]$Config.frequency -eq 'monthly') {
        $parts += ("{0} {1}" -f $L.SchedCfgDay, $Config.day)
    } elseif ([string]$Config.frequency -eq 'weekly') {
        $wd = ''
        if ($null -ne $L -and $null -ne $L.SchedWeekdays) { $wd = [string]$L.SchedWeekdays[[string]$Config.weekday] }
        if (-not $wd) { $wd = [string]$Config.weekday }
        $parts += ("{0} {1}" -f $L.SchedCfgWeek, $wd)
    }
    $parts += [string]$Config.time
    return ($parts -join ', ')
}

function Get-ScheduleTask {
    param([string]$TaskName)
    if (-not $TaskName) { return $null }
    try { return Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue } catch { return $null }
}

function Set-ScheduleTask {
    # 创建 / 更新计划任务（schtasks /F 会覆盖同名任务）
    param([hashtable]$Config, [hashtable]$L)
    $schedArgs = New-ScheduleTaskArgs -Config $Config
    & {
        param($a)
        # PS 7.3+ 默认 PSNativeCommandArgumentPassing='Windows' 会把 \" 二次转义，
        # 任务里就会存字面量 \" 指向一个不存在的路径 -> 永远跑不起来。
        # 在子作用域强制 Legacy（PS 5.1 上这个变量无害）。
        $PSNativeCommandArgumentPassing = 'Legacy'
        schtasks.exe @a 2>$null
    } $schedArgs | Out-Null
    $code = $LASTEXITCODE
    if ($code -eq 0) {
        Write-Host ($L.SchedCreated -f $Config.taskName, (Get-ScheduleSummary -Config $Config -L $L)) -ForegroundColor Green
        return $true
    }
    Write-Host ("× schtasks exit code {0}" -f $code) -ForegroundColor Red
    return $false
}

function Remove-ScheduleTask {
    param([hashtable]$Config, [hashtable]$L)
    $taskName = [string]$Config.taskName
    & {
        param($name)
        $PSNativeCommandArgumentPassing = 'Legacy'
        schtasks.exe /Delete /TN $name /F 2>$null
    } $taskName | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host $L.SchedRemoved -ForegroundColor Green
        return $true
    }
    Write-Host $L.SchedNotExists -ForegroundColor Yellow
    return $false
}

function Invoke-ScheduleTaskApply {
    # GUI / 静默调用：执行 schtasks，不往 console 写任何东西
    # 返回 @{ Ok = $true/$false; Code = schtasks 退出码 }
    param([hashtable]$Config, [string]$ScriptPath = '')
    $schedArgs = New-ScheduleTaskArgs -Config $Config -ScriptPath $ScriptPath
    & {
        param($a)
        $PSNativeCommandArgumentPassing = 'Legacy'
        schtasks.exe @a 2>$null
    } $schedArgs | Out-Null
    $code = $LASTEXITCODE
    return @{ Ok = ($code -eq 0); Code = $code }
}

function Invoke-ScheduleTaskDelete {
    # GUI / 静默调用：删除计划任务，不往 console 写任何东西
    param([hashtable]$Config)
    $taskName = [string]$Config.taskName
    & {
        param($name)
        $PSNativeCommandArgumentPassing = 'Legacy'
        schtasks.exe /Delete /TN $name /F 2>$null
    } $taskName | Out-Null
    $code = $LASTEXITCODE
    return @{ Ok = ($code -eq 0); Code = $code }
}

function Invoke-FlowSchedule {
    # [B3] -Action schedule：配置并管理自动扫描计划任务（只读扫描，绝不自动清理）
    param([hashtable]$L)
    $cfg = Get-ScheduleConfig
    while ($true) {
        Write-Host ''
        Write-Host ('=' * 60) -ForegroundColor Cyan
        Write-Host ("  " + $L.SchedTitle) -ForegroundColor Cyan
        Write-Host ('=' * 60) -ForegroundColor Cyan
        Write-Host ("  {0}: {1}" -f $L.SchedCfgTask, $cfg.taskName)
        Write-Host ("  {0}: {1}" -f $L.SchedCfgFreq, (Get-ScheduleSummary -Config $cfg -L $L))
        Write-Host ("  {0}: {1}" -f $L.SchedCfgOther, $(if ($cfg.scanOtherUsers) { 'Y' } else { 'N' }))
        $exists = $null -ne (Get-ScheduleTask -TaskName $cfg.taskName)
        Write-Host ("  {0}: {1}" -f $L.SchedState, $(if ($exists) { $L.SchedExists } else { $L.SchedNotExists }))
        Write-Host ''
        Write-Host ("  1. {0}" -f $L.SchedOptCreate)
        Write-Host ("  2. {0}" -f $L.SchedOptDelete)
        Write-Host ("  3. {0}" -f $L.SchedOptFreq)
        Write-Host ("  4. {0}" -f $L.SchedOptDay)
        Write-Host ("  5. {0}" -f $L.SchedOptTime)
        Write-Host ("  6. {0}" -f $L.SchedOptName)
        Write-Host ("  7. {0}" -f $L.SchedOptOther)
        Write-Host ("  0. {0}" -f $L.Back)
        if (-not (Test-Interactive)) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
        $ans = Read-Host $L.Prompt
        switch ($ans) {
            '1' {
                $cfg.enabled = $true
                Save-ScheduleConfig -Config $cfg
                [void](Set-ScheduleTask -Config $cfg -L $L)
            }
            '2' {
                [void](Remove-ScheduleTask -Config $cfg -L $L)
            }
            '3' {
                Write-Host ("  1. {0}" -f $L.SchedFreqs.monthly)
                Write-Host ("  2. {0}" -f $L.SchedFreqs.weekly)
                Write-Host ("  3. {0}" -f $L.SchedFreqs.daily)
                $pick = Read-Host $L.Prompt
                switch ($pick) {
                    '1' { $cfg.frequency = 'monthly' }
                    '2' { $cfg.frequency = 'weekly' }
                    '3' { $cfg.frequency = 'daily' }
                    default { Write-Host $L.Invalid -ForegroundColor Red; continue }
                }
                Save-ScheduleConfig -Config $cfg
            }
            '4' {
                if ($cfg.frequency -eq 'monthly') {
                    Write-Host ("  {0}: 1-31" -f $L.SchedCfgDay)
                    $val = Read-Host $L.Prompt
                    $num = 0
                    if ([int]::TryParse($val, [ref]$num) -and $num -ge 1 -and $num -le 31) {
                        $cfg.day = $num
                        Save-ScheduleConfig -Config $cfg
                    } else { Write-Host $L.Invalid -ForegroundColor Red }
                } elseif ($cfg.frequency -eq 'weekly') {
                    for ($i = 0; $i -le 6; $i++) {
                        Write-Host ("  {0}. {1}" -f $i, $L.SchedWeekdays[[string]$i])
                    }
                    $val = Read-Host $L.Prompt
                    $num = 0
                    if ([int]::TryParse($val, [ref]$num) -and $num -ge 0 -and $num -le 6) {
                        $cfg.weekday = $num
                        Save-ScheduleConfig -Config $cfg
                    } else { Write-Host $L.Invalid -ForegroundColor Red }
                } else {
                    Write-Host $L.SchedNoDay -ForegroundColor Yellow
                }
            }
            '5' {
                $val = Read-Host ("{0} (HH:mm)" -f $L.SchedCfgTime)
                if ($val -match '^\d{1,2}:\d{2}$') {
                    $cfg.time = $val
                    Save-ScheduleConfig -Config $cfg
                } else { Write-Host $L.Invalid -ForegroundColor Red }
            }
            '6' {
                $val = Read-Host ("{0}:" -f $L.SchedCfgTask)
                if (-not [string]::IsNullOrWhiteSpace($val)) {
                    $cfg.taskName = $val.Trim()
                    Save-ScheduleConfig -Config $cfg
                } else { Write-Host $L.Invalid -ForegroundColor Red }
            }
            '7' {
                $val = Read-Host ("{0}? [y/N]" -f $L.SchedCfgOther)
                $cfg.scanOtherUsers = ($val -match '^[yY]')
                Save-ScheduleConfig -Config $cfg
            }
            '0' { return }
            default { Write-Host $L.Invalid -ForegroundColor Red }
        }
    }
}
# ════════════════════════ MAIN ════════════════════════

# Chế độ test (Pester): dot-source script để lấy các hàm, không chạy main
if ($env:WINTRASH_TEST -eq '1' -or $MyInvocation.InvocationName -eq '.') { return }

$tagline = 'WinTrash-CN — Windows 残留清理工具 / leftovers scanner & cleaner | MIT License'

function Invoke-OneAction {
    param([hashtable]$L, [string]$Key)
    switch ($Key) {
        'scan'             { if ($Quiet) { Invoke-FlowQuietScan -L $L -Path $QuietPath } else { Invoke-FlowScan -L $L } }
        'gui'              { Show-WinTrashGui -L $L }
        'clean'            { Invoke-FlowClean -L $L }
        'downloads'        { Invoke-FlowDownloads -L $L }
        'temp'             { Invoke-FlowTemp -L $L }
        'restore'          { Invoke-FlowRestore -L $L }
        'schedule'         { Invoke-FlowSchedule -L $L }
        'health'           { Invoke-FlowHealth -L $L }
        'snapshot'         { Invoke-FlowSnapshot -L $L }
        'ram'              { Invoke-FlowRamClean -L $L }
        'license'          { Invoke-FlowLicenseCheck -L $L }
        'devscan'          { Invoke-FlowClean -L $L -DevOnly }
        'install-devradar' { Invoke-FlowInstall -L $L -Package 'devradar' }
        'install-claudefy' { Invoke-FlowInstall -L $L -Package 'claudefy' }
        'clean-resume'     { Invoke-FlowCleanResume -L $L }
        'export'           { Invoke-FlowExport -L $L }
        'ignore-manage'    { Invoke-FlowIgnoreManage -L $L }
        'vendor'           { Invoke-FlowVendor -L $L -Name $Name }
        'audit'            { Invoke-FlowAudit -L $L }
        'space'            { Invoke-FlowSpace -L $L }
        'appx'             { Invoke-FlowAppx -L $L }
        'assoc'            { [void](Invoke-FlowAssoc -L $L) }
        'rules'            { [void](Invoke-FlowVendorRules -L $L) }
        'diagnose'         { [void](Invoke-FlowDiagnose -L $L) }
    }
}

# ---- Chế độ chạy thẳng (-Action): không wizard, không Clear-Host ----
# [B6] -Quiet mà không kèm -Action -> coi như -Action scan (chỉ đọc, JSON ra stdout)
if ($Quiet -and -not $Action) { $Action = 'scan' }
# [v1.8.3] Mặc định mở GUI; -NoGui (hoặc -Role) mới quay lại menu console
if (-not $Action) {
    $wantConsole = $NoGui -or $PSBoundParameters.ContainsKey('Role')
    if (-not $wantConsole) { $Action = 'gui' }
}
if ($Action) {
    if (-not $Language) { $Language = 'zh' }   # [WinTrash-CN] 默认中文
    if (-not $Role) { $Role = 'User' }
    $script:Language = Get-LangCode -Code $Language
    $L = Get-LangTable -Code $script:Language
    if ($Quiet -and $Action -ne 'scan') {
        Write-Host $L.QuietBadAction -ForegroundColor Yellow
        exit 2
    }
    # [E6] 先校验退出码参数，非法一律 exit 2（不污染 stdout）
    $argCheck = Test-QuietFailArgs -FailOn $script:FailOn -Threshold $script:Threshold
    if (-not $argCheck.Valid) {
        [Console]::Error.WriteLine('WinTrash: ' + $argCheck.Message)
        exit 2
    }
    $script:ScanOtherUsers = [bool]$ScanOtherUsers
    if ($Quiet) { Enable-QuietMode }   # [B6] phải tắt tiếng trước mọi thứ khác in ra
    Write-LangFallbackNotice -Code $script:Language -L $L
    if ($Action -eq 'gui') { Show-WinTrashGui -L $L; return }
    Show-Banner -Tagline $tagline
    Show-Spinner -Label $L.Init
    Show-AdminStatusHint -L $L
    Invoke-OneAction -L $L -Key $Action
    # Cửa sổ admin mở riêng cho clean-resume: giữ lại để người dùng đọc kết quả
    if ($Action -eq 'clean-resume' -and (Test-Interactive)) { Read-Host $L.PressEnter | Out-Null }
    # [E6] -Action scan（含 -Quiet）按 -FailOn / -Threshold 返回退出码
    if ($Action -eq 'scan' -and $script:ScanExitCode -ne 0) { exit $script:ScanExitCode }
    return
}

# ---- Không tương tác mà cũng không có -Action: hướng dẫn rồi thoát ----
if (-not (Test-Interactive)) {
    $script:Language = if ($Language) { $Language } else { 'vi' }
    Show-Banner -Tagline $tagline
    Write-Host ('Console non-interactive mode. Usage: .\WinTrash.ps1 -Language vi -Role User -Action scan|clean|temp|restore|downloads|schedule|health|snapshot|ram|license   (languages: ' + ($script:LangOrder -join ' ') + ')')
    return
}

# ---- WIZARD: mỗi bước một màn hình sạch (banner giữ trên đỉnh), có Quay lại ----
function Show-WizardScreen {
    Stop-LeakedSpinner      # dập spinner nền còn sót (nếu có) trước khi vẽ màn mới
    Clear-PendingInput      # nuốt phím Enter bấm thừa để không nhảy màn hình
    Clear-Screen            # xóa viewport + scrollback + con trỏ về (0,0)
    Show-Banner -Tagline $tagline
}

$langChoice = $Language
$roleChoice = $Role

while ($true) {
    # Bước 1: chọn ngôn ngữ
    if (-not $langChoice) {
        Show-WizardScreen
        Write-Host $i18n.vi.ChooseLang -ForegroundColor Cyan
        # [WinTrash-CN][B5] 中文优先（面向国内用户）；菜单项由 $script:LangOrder 数据驱动
        $langIdx = 0
        foreach ($lc in $script:LangOrder) {
            $langIdx++
            $lbl = Get-LangName -Code $lc
            if ($lc -eq 'zh') { Write-Host ('  {0}. {1}' -f $langIdx, $lbl) -ForegroundColor White }
            else { Write-Host ('  {0}. {1}' -f $langIdx, $lbl) }
        }
        $choice = Read-Host '>'
        $pick = 0
        if ([int]::TryParse($choice, [ref]$pick) -and $pick -ge 1 -and $pick -le $script:LangOrder.Count) {
            $langChoice = $script:LangOrder[$pick - 1]
        } else {
            $langChoice = $null
        }
        if (-not $langChoice) { continue }   # gõ sai -> hỏi lại
    }
    $script:Language = Get-LangCode -Code $langChoice
    $L = Get-LangTable -Code $script:Language
    Write-LangFallbackNotice -Code $script:Language -L $L

    # Kiểm tra cập nhật MỘT lần, ngay sau khi chọn ngôn ngữ
    if (-not $script:updateChecked) {
        $script:updateChecked = $true
        if (Test-UpdatePrompt -L $L) {
            # Đã thay file bằng bản mới -> chạy lại chính mình với ngôn ngữ đã chọn
            & $PSCommandPath -Language $langChoice
            return
        }
    }

    # Bước 2: chọn vai trò (0 = quay lại chọn ngôn ngữ)
    if (-not $roleChoice) {
        Show-WizardScreen
        Write-Host $L.ChooseRole -ForegroundColor Cyan
        Write-Host ("  1. {0}" -f $L.RoleUser)
        Write-Host ("  2. {0}" -f $L.RoleDev)
        Write-Host ("  0. {0}" -f $L.Back) -ForegroundColor DarkGray
        $choice = Read-Host '>'
        if ($choice -eq '0') { $langChoice = $null; continue }
        $roleChoice = switch ($choice) { '1' { 'User' } '2' { 'Developer' } default { $null } }
        if (-not $roleChoice) { continue }
    }
    $Role = $roleChoice

    # Bước 3: menu chính (B = đổi ngôn ngữ/vai trò, 0 = thoát)
    $menuItems = [System.Collections.Generic.List[object]]::new()
    $menuItems.Add(@{ Key = 'gui';       Label = $L.MenuGui })
    $menuItems.Add(@{ Key = 'scan';      Label = $L.MenuScan })
    $menuItems.Add(@{ Key = 'clean';     Label = $L.MenuClean })
    $menuItems.Add(@{ Key = 'downloads'; Label = $L.MenuDl })
    $menuItems.Add(@{ Key = 'temp';      Label = $L.MenuTemp })
    $menuItems.Add(@{ Key = 'restore';   Label = $L.MenuRestore })
    $menuItems.Add(@{ Key = 'schedule';  Label = $L.MenuSched })
    $menuItems.Add(@{ Key = 'health';    Label = $L.MenuHealth })
    $menuItems.Add(@{ Key = 'snapshot';  Label = $L.MenuSnapshot })
    $menuItems.Add(@{ Key = 'ram';       Label = $L.MenuRam })
    $menuItems.Add(@{ Key = 'license';   Label = $L.MenuLicense })
    $menuItems.Add(@{ Key = 'export';    Label = $L.MenuExport })
    $menuItems.Add(@{ Key = 'ignore-manage'; Label = $L.MenuIgnore })
    $menuItems.Add(@{ Key = 'space';         Label = $L.MenuSpace })
    $menuItems.Add(@{ Key = 'appx';          Label = $L.MenuAppx })
    $menuItems.Add(@{ Key = 'assoc';         Label = $L.MenuAssoc })
    $menuItems.Add(@{ Key = 'rules';         Label = $L.MenuRulesCheck })
    $menuItems.Add(@{ Key = 'diagnose';      Label = $L.MenuDiagnose })
    if ($Role -eq 'Developer') {
        $menuItems.Add(@{ Key = 'devscan';          Label = $L.MenuDevScan })
        $menuItems.Add(@{ Key = 'install-devradar'; Label = $L.MenuRadar })
        $menuItems.Add(@{ Key = 'install-claudefy'; Label = $L.MenuClaudefy })
    }

    $backToSetup = $false
    while ($true) {
        Show-WizardScreen
        Show-AdminStatusHint -L $L
        Write-Host ('═' * 60) -ForegroundColor Cyan
        Write-Host ("  {0}   [{1} | {2}]" -f $L.MenuTitle, $script:Language.ToUpper(), $Role) -ForegroundColor Cyan
        Write-Host ('═' * 60) -ForegroundColor Cyan
        for ($mi = 0; $mi -lt $menuItems.Count; $mi++) {
            Write-Host ("  {0}. {1}" -f ($mi + 1), $menuItems[$mi].Label)
        }
        Write-Host ("  B. {0}" -f $L.MenuSwitch) -ForegroundColor DarkGray
        Write-Host ("  0. {0}" -f $L.MenuExit)

        $choice = Read-Host $L.Prompt
        if ($choice -eq '0') { return }
        if ($choice -match '^[bB]$') { $roleChoice = $null; $backToSetup = $true; break }
        $sel = 0
        if ([int]::TryParse($choice, [ref]$sel) -and $sel -ge 1 -and $sel -le $menuItems.Count) {
            Show-WizardScreen
            Invoke-OneAction -L $L -Key $menuItems[$sel - 1].Key
            Stop-LeakedSpinner
            Clear-PendingInput
            Read-Host $L.PressEnter | Out-Null
        } else {
            Write-Host $L.Invalid -ForegroundColor Red
            Start-Sleep -Milliseconds 700
        }
    }
    if ($backToSetup) { continue }
}

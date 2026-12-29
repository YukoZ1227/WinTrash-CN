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

$script:WinTrashVersion = [version]'1.9.4'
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


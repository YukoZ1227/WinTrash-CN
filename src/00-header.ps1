<#
.SYNOPSIS
    WinTrash Toolkit - ALL-IN-ONE. Quét 20 loại tàn dư ứng dụng Windows,
    cho CHỌN TỪNG MỤC bằng phím Space rồi mới dọn (luôn backup trước khi xóa).

.DESCRIPTION
    Một file duy nhất gồm:
      - Menu đa ngôn ngữ (中文 / English / Tiếng Việt / Русский / 日本語 / 한국어 / 繁體中文)
      - 2 vai trò: User / Developer
      - 20 module quét (PATH, EnvVars, Folders, Services, Startup, Tasks,
        Uninstall, AppPaths, Shortcuts, Firewall, Defender, Certs, IFEO,
        NativeMsg, Protocols, VendorReg, Docker, WSL,
        BrowserExt, CnVendor [WinTrash-CN])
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
    install-devradar | install-claudefy (ram không tương tác luôn chạy chế độ nhẹ)

.PARAMETER Quiet
    Chỉ dùng cùng -Action scan: chế độ im lặng [B6]. Không in gì ra console,
    chỉ trả về đúng một JSON (stdout) để CI / script tiêu thụ. Chỉ đọc, không xóa gì.

.PARAMETER NoGui
    Không mở GUI: quay lại menu console (mặc định chạy không có -Action sẽ mở GUI).

.PARAMETER QuietPath
    Ghi thêm bản JSON của chế độ im lặng vào file này (tùy chọn).

.PARAMETER ScanOtherUsers
    Quét luôn hồ sơ của user khác (cần chạy với quyền Administrator).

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
    [ValidateSet('scan', 'clean', 'downloads', 'devscan', 'install-devradar', 'install-claudefy', 'restore', 'temp', 'schedule', 'health', 'snapshot', 'clean-resume', 'ram', 'license', 'export', 'ignore-manage', 'gui')]
    [string]$Action,
    [switch]$Quiet,
    [string]$QuietPath,
    [switch]$ScanOtherUsers,
    [switch]$NoGui
)

$ErrorActionPreference = 'Continue'
# Tắt progress bar mặc định của các cmdlet hệ thống (Get/Remove-NetFirewallRule,
# Invoke-WebRequest...) - chúng vẽ khối xanh to chèn lên giao diện của mình
$ProgressPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

$script:WinTrashVersion = [version]'1.8.7'
$script:QuietMode = $false   # [B6] -Quiet: tắt toàn bộ output console, chỉ xuất JSON
$script:UpdateRawBase = ''   # [WinTrash-CN fork] 上游更新通道已禁用（见 CHANGELOG-CN.md；恢复：改为 fork raw 地址）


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

.PARAMETER Language
    vi | en | zh | ru | ja | ko | zh-TW - bỏ qua bước hỏi ngôn ngữ.

.PARAMETER Role
    User | Developer - bỏ qua bước hỏi vai trò.

.PARAMETER Action
    Chạy thẳng: scan | clean | gui | downloads | temp | restore | schedule | ram | license | devscan |
    install-devradar | install-claudefy (ram không tương tác luôn chạy chế độ nhẹ)

.EXAMPLE
    .\WinTrash.ps1
    .\WinTrash.ps1 -Language vi -Role Developer -Action scan

.NOTES
    Giấy phép MIT. Tương thích Windows PowerShell 5.1 và PowerShell 7+.
#>

[CmdletBinding()]
param(
    [ValidateSet('vi', 'en', 'zh', 'ru', 'ja', 'ko', 'zh-TW')]
    [string]$Language,
    [ValidateSet('User', 'Developer')]
    [string]$Role,
    [ValidateSet('scan', 'clean', 'downloads', 'devscan', 'install-devradar', 'install-claudefy', 'restore', 'temp', 'schedule', 'clean-resume', 'ram', 'license', 'export', 'ignore-manage', 'gui')]
    [string]$Action
)

$ErrorActionPreference = 'Continue'
# Tắt progress bar mặc định của các cmdlet hệ thống (Get/Remove-NetFirewallRule,
# Invoke-WebRequest...) - chúng vẽ khối xanh to chèn lên giao diện của mình
$ProgressPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

$script:WinTrashVersion = [version]'1.8.1'
$script:UpdateRawBase = ''   # [WinTrash-CN fork] 上游更新通道已禁用（见 CHANGELOG-CN.md；恢复：改为 fork raw 地址）


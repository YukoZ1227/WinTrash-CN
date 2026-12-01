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


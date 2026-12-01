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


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


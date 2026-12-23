# ════════════════════════ FLOWS ════════════════════════

$scanModules = @(
    @{ Name = 'Path';      Fn = { Invoke-ScanPath } },
    @{ Name = 'EnvVars';   Fn = { Invoke-ScanEnvVars } },
    @{ Name = 'Folders';   Fn = { Invoke-ScanFolders } },
    @{ Name = 'Services';  Fn = { Invoke-ScanServices } },
    @{ Name = 'Startup';   Fn = { Invoke-ScanStartup } },
    @{ Name = 'Tasks';     Fn = { Invoke-ScanTasks } },
    @{ Name = 'Uninstall'; Fn = { Invoke-ScanUninstall } },
    @{ Name = 'AppPaths';  Fn = { Invoke-ScanAppPaths } },
    @{ Name = 'Shortcuts'; Fn = { Invoke-ScanShortcuts } },
    @{ Name = 'Firewall';  Fn = { Invoke-ScanFirewall } },
    @{ Name = 'Defender';  Fn = { Invoke-ScanDefender }; AdminExtra = $true },
    @{ Name = 'Certs';     Fn = { Invoke-ScanCerts } },
    @{ Name = 'IFEO';      Fn = { Invoke-ScanIFEO }; AdminExtra = $true },
    @{ Name = 'NativeMsg'; Fn = { Invoke-ScanNativeMsg } },
    @{ Name = 'Protocols'; Fn = { Invoke-ScanProtocols } },
    @{ Name = 'VendorReg'; Fn = { Invoke-ScanVendorReg } },
    @{ Name = 'Docker';    Fn = { Invoke-ScanDocker } },
    @{ Name = 'WSL';       Fn = { Invoke-ScanWSL } },
    @{ Name = 'BrowserExt'; Fn = { Invoke-ScanBrowserExt } },
    @{ Name = 'CnVendor';  Fn = { Invoke-ScanCnVendor } },
    @{ Name = 'ShellExt';  Fn = { Invoke-ScanShellExt } },
    @{ Name = 'NetConfig'; Fn = { Invoke-ScanNetConfig } }
)


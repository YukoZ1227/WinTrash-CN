# WinTrash-CN - build the Windows launcher exe.
#
# Design notes (learned from local AV false positives, 2026-12-16):
#   * The launcher hosts the Windows PowerShell 5.1 runtime IN-PROCESS.
#     It never spawns powershell.exe and never passes -ExecutionPolicy Bypass.
#   * It does NOT hide windows and does NOT unpack embedded resources to disk.
#     Both of those patterns made the local endpoint-protection product flag the
#     binary as Suspicious.Win32.Save.a.
#   * The script ships next to the exe as WinTrash.ps1 (see build/merge.ps1).
#
# The binaries stay unsigned, so code signing is still the only way to remove
# false positives entirely on other machines.

[CmdletBinding()]
param(
    [string]$OutDir = ''
)

$ErrorActionPreference = 'Stop'

$pkgDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent (Split-Path -Parent $pkgDir)
if ([string]::IsNullOrWhiteSpace($OutDir)) { $OutDir = Join-Path $rootDir 'dist' }

function Test-PathOk([string]$p) { return (Test-Path -LiteralPath $p) }

$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-PathOk $csc)) {
    $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
}
if (-not (Test-PathOk $csc)) { throw 'csc.exe not found' }

# System.Management.Automation from the GAC (Windows PowerShell 5.1 runtime).
# Compile-time reference only: at run time the CLR resolves it from the GAC,
# so the exe does not ship the runtime and stays tiny.
$smaCandidates = @(
    (Join-Path $env:WINDIR 'Microsoft.NET\assembly\GAC_MSIL\System.Management.Automation\v4.0_3.0.0.0__31bf3856ad364e35\System.Management.Automation.dll'),
    (Join-Path $env:WINDIR 'assembly\GAC_MSIL\System.Management.Automation\v4.0_3.0.0.0__31bf3856ad364e35\System.Management.Automation.dll')
)
$sma = $null
foreach ($c in $smaCandidates) { if (Test-PathOk $c) { $sma = $c; break } }
if (-not $sma) {
    $found = Get-ChildItem -Path (Join-Path $env:WINDIR 'Microsoft.NET\assembly') -Filter 'System.Management.Automation.dll' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { $sma = $found.FullName }
}
if (-not $sma) { throw 'System.Management.Automation.dll (GAC) not found' }

if (-not (Test-PathOk $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

$src = Join-Path $pkgDir 'Launcher.cs'

Write-Host ('[build-exe] csc     : ' + $csc)
Write-Host ('[build-exe] SMA ref : ' + $sma)

$targets = @(
    @{ Name = 'WinTrash.exe';     Target = 'winexe' },  # windowed: double-click opens the GUI
    @{ Name = 'WinTrash.Cli.exe'; Target = 'exe' }      # console: for scripts and pipelines
)

foreach ($t in $targets) {
    $exe = Join-Path $OutDir $t.Name
    $cscArgs = @(
        '/nologo',
        '/optimize+',
        ('/target:' + $t.Target),
        '/platform:anycpu',
        ('/out:' + $exe),
        ('/reference:' + $sma),
        $src
    )
    & $csc $cscArgs
    if ($LASTEXITCODE -ne 0) { throw ('csc failed for ' + $t.Name + ' with exit code ' + $LASTEXITCODE) }
    Write-Host ('[build-exe] built   : ' + $exe + ' (' + (Get-Item -LiteralPath $exe).Length + ' bytes)')
}

# The launcher runs WinTrash.ps1 from its own folder: stage a copy next to it.
$scriptSrc = Join-Path $rootDir 'WinTrash.ps1'
if (Test-PathOk $scriptSrc) {
    $dst = Join-Path $OutDir 'WinTrash.ps1'
    Copy-Item -LiteralPath $scriptSrc -Destination $dst -Force
    Write-Host ('[build-exe] staged  : ' + $dst)
}

Write-Host '[build-exe] done.'
Write-Host '[build-exe]   WinTrash.exe      double-click -> GUI (windowed build)'
Write-Host '[build-exe]   WinTrash.Cli.exe  console build for scripts and pipelines'
Write-Host '[build-exe] The PowerShell runtime is hosted in-process: no child powershell.exe.'

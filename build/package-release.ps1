# WinTrash-CN - 一键打包 GitHub Release 整包（zip + SHA256SUMS.txt）
#
# 用法（在本机普通 PowerShell 窗口运行，无需管理员权限）：
#   powershell -NoProfile -ExecutionPolicy Bypass -File build/package-release.ps1
#
# 产物（默认在 dist\ 下，已加入 .gitignore）：
#   WinTrash-CN-<VERSION>.zip   内含 WinTrash.exe、WinTrash.Cli.exe、WinTrash.ps1（平铺，无外层文件夹）
#   SHA256SUMS.txt              "<64位sha256>  WinTrash-CN-<VERSION>.zip"
# 上传 Release 时把这两个文件一起拖到 tag v<VERSION> 的 Release 资产里即可；
# 软件端「联网下载更新包」会精确识别这个 zip 名，并优先用 GitHub API 自带的 digest 校验 SHA256。

[CmdletBinding()]
param(
    [string]$OutDir = ''
)

$ErrorActionPreference = 'Stop'

$rootDir = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutDir)) { $OutDir = Join-Path $rootDir 'dist' }

$verFile = Join-Path $rootDir 'VERSION'
if (-not (Test-Path -LiteralPath $verFile)) { throw "找不到 VERSION 文件：$verFile" }
$ver = (Get-Content -LiteralPath $verFile -Raw -Encoding UTF8).Trim()
if ($ver -notmatch '^\d+\.\d+\.\d+(\.\d+)?$') { throw "VERSION 格式非法：'$ver'" }

# 1) 合并 src/** -> WinTrash.ps1，保证 exe 旁边的脚本就是最新源码
$mergeScript = Join-Path $rootDir 'build\merge.ps1'
& $mergeScript
$rootPs1 = Join-Path $rootDir 'WinTrash.ps1'
if (-not (Test-Path -LiteralPath $rootPs1)) { throw "merge.ps1 未生成 $rootPs1" }

if (-not (Test-Path -LiteralPath $OutDir)) { [void][System.IO.Directory]::CreateDirectory($OutDir) }
$tmpDir = Join-Path $OutDir ('.pkg-' + $ver + '-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
[void][System.IO.Directory]::CreateDirectory($tmpDir)

try {
    # 2) 编译 WinTrash.exe / WinTrash.Cli.exe（build-exe.ps1 会把 WinTrash.ps1 复制到同目录）
    $buildExe = Join-Path $rootDir 'build\packaging\build-exe.ps1'
    & $buildExe -OutDir $tmpDir

    $names = @('WinTrash.exe', 'WinTrash.Cli.exe', 'WinTrash.ps1')
    $srcFiles = @()
    foreach ($n in $names) {
        $p = Join-Path $tmpDir $n
        if (-not (Test-Path -LiteralPath $p)) { throw "缺少打包文件：$p" }
        $srcFiles += $p
    }

    # 3) 打成平铺整包 zip（直接指定 3 个文件，避免把临时目录里其它杂物打进去）
    $zipName = ('WinTrash-CN-{0}.zip' -f $ver)
    $zipPath = Join-Path $OutDir $zipName
    if (Test-Path -LiteralPath $zipPath) { [System.IO.File]::Delete($zipPath) }
    Compress-Archive -LiteralPath $srcFiles -DestinationPath $zipPath -CompressionLevel Optimal

    # 校验 zip 条目数与根级文件名
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
    $z = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        $entries = @($z.Entries | Where-Object { $_.FullName -notlike '*/' -and $_.FullName -ne '' })
        if ($entries.Count -ne 3) { throw "zip 条目数异常：期望 3，实际 $($entries.Count)" }
        foreach ($n in $names) {
            if ($entries.FullName -notcontains $n) { throw "zip 根目录缺少 $n（禁止多套一层目录）" }
        }
    } finally {
        $z.Dispose()
    }

    # 4) 生成 SHA256SUMS.txt（同时把 3 个散装文件也放一份到 dist 根目录备用）
    $hash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    $sumsPath = Join-Path $OutDir 'SHA256SUMS.txt'
    $sumsLine = ('{0}  {1}' -f $hash, $zipName) + [Environment]::NewLine
    [System.IO.File]::WriteAllText($sumsPath, $sumsLine, (New-Object System.Text.UTF8Encoding($false)))
    # 备用散装文件仅作便利复制：若 dist 下的 WinTrash.exe 正被运行占用，只警告不中断（zip 与哈希已就绪）
    foreach ($p in $srcFiles) {
        try {
            Copy-Item -LiteralPath $p -Destination (Join-Path $OutDir (Split-Path -Leaf $p)) -Force -ErrorAction Stop
        } catch {
            Write-Warning "备用散装文件复制跳过（文件正被占用）：$($_.Exception.Message)"
        }
    }

    $sizeKB = [math]::Round((Get-Item -LiteralPath $zipPath).Length / 1KB, 1)
    Write-Host ''
    Write-Host ('[package-release] 完成 v' + $ver) -ForegroundColor Green
    Write-Host ('  zip        : ' + $zipPath + ' (' + $sizeKB + ' KB)')
    Write-Host ('  SHA256SUMS : ' + $sumsPath)
    Write-Host ('  SHA256     : ' + $hash)
    Write-Host ''
    Write-Host ('下一步（由你手动）：在 GitHub 创建 Release tag v' + $ver + '，把上面 zip 和 SHA256SUMS.txt 一起上传为 Release 资产。') -ForegroundColor Cyan
} finally {
    if (Test-Path -LiteralPath $tmpDir) {
        try { [System.IO.Directory]::Delete($tmpDir, $true) } catch { }
    }
}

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

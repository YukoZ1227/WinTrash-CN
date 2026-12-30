# ════════════════════════ [M6] 回滚闭环补全 ════════════════════════
# 备份目录除了 .reg / .xml / PATH_*.txt 外，另存结构化清单：
#   services_manifest.json  服务启动类型 / 可执行路径 / 依赖（回滚不自动拉起服务）
#   firewall_rules.json     防火墙规则完整字段（回滚用 New-NetFirewallRule 回建）
#   env_manifest.json       PATH 之外的环境变量条目（回滚按条目写回）
# 清理逐项进行时另写同名 .jsonl 增量文件（一行一条 JSON），收尾再汇总成上述 .json；
# 若中途强杀或停止导致汇总未完成，Get-WtBackupManifest 会自动回退读取 .jsonl，
# 保证强杀前已处理项的服务 / 防火墙 / 环境变量回滚数据不丢。
# 旧备份目录没有这些清单时，仍按原逻辑回滚（.reg / 计划任务 / PATH），完全兼容。

function Add-WtBackupManifestLine {
    # 逐条追加增量清单：不缓存到内存，强杀也不丢已写入的回滚数据
    param([string]$Dir, [string]$Name, [object]$Item)
    if ([string]::IsNullOrWhiteSpace($Dir) -or [string]::IsNullOrWhiteSpace($Name) -or $null -eq $Item) { return $false }
    try {
        $json = ConvertTo-Json -InputObject $Item -Depth 5 -Compress
        [System.IO.File]::AppendAllText((Join-Path $Dir $Name), ($json + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
        return $true
    } catch { return $false }
}

function Write-WtBackupManifest {
    param([string]$Dir, [string]$Name, [object[]]$Items)
    if ([string]::IsNullOrWhiteSpace($Dir) -or [string]::IsNullOrWhiteSpace($Name)) { return $false }
    if ($null -eq $Items -or $Items.Count -eq 0) { return $false }
    try {
        $json = @($Items) | ConvertTo-Json -Depth 5
        [System.IO.File]::WriteAllText((Join-Path $Dir $Name), $json, (New-Object System.Text.UTF8Encoding($false)))
        return $true
    } catch { return $false }
}

function Get-WtBackupManifest {
    param([string]$Dir, [string]$Name)
    $path = Join-Path $Dir $Name
    $jsonlPath = [System.IO.Path]::ChangeExtension($path, '.jsonl')
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        # 汇总 .json 不存在（中途停止 / 强杀）时，回退读逐条落盘的 .jsonl
        if (-not (Test-Path -LiteralPath $jsonlPath -PathType Leaf)) { return @() }
        try {
            $items = New-Object 'System.Collections.Generic.List[object]'
            foreach ($line in [System.IO.File]::ReadAllLines($jsonlPath, [System.Text.Encoding]::UTF8)) {
                if ([string]::IsNullOrWhiteSpace($line)) { continue }
                try {
                    $obj = ConvertFrom-Json -InputObject $line
                    if ($null -ne $obj) { [void]$items.Add($obj) }
                } catch { }
            }
            return @($items.ToArray())
        } catch { return @() }
    }
    try {
        $raw = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -eq $raw) { return @() }
        return @($raw | ForEach-Object { $_ })
    } catch { return @() }
}

function Get-WtServiceStartArg {
    # Win32_Service.StartMode -> sc.exe start= 参数
    param([string]$StartMode)
    switch (([string]$StartMode).ToLowerInvariant()) {
        'auto'    { return 'auto' }
        'manual'  { return 'demand' }
        'disabled' { return 'disabled' }
        'boot'    { return 'boot' }
        'system'  { return 'system' }
        default   { return 'demand' }
    }
}

function Get-WtFirewallRebuildParams {
    # 把 firewall_rules.json 的一条记录映射成 New-NetFirewallRule 的 splat 参数。
    # 只保留非空字段；Profile / InterfaceType 拆成数组；Program 与 ServiceName 互斥。
    param([object]$Rule)
    if ($null -eq $Rule) { return @{} }
    $p = @{}
    $textFields = @{
        Name = 'Name'; DisplayName = 'DisplayName'; Description = 'Description'
        Direction = 'Direction'; Action = 'Action'; Protocol = 'Protocol'
        LocalPort = 'LocalPort'; RemotePort = 'RemotePort'
        LocalAddress = 'LocalAddress'; RemoteAddress = 'RemoteAddress'
        Program = 'Program'; Group = 'Group'; EdgeTraversalPolicy = 'EdgeTraversalPolicy'
    }
    foreach ($k in $textFields.Keys) {
        $v = [string]$Rule.($textFields[$k])
        if (-not [string]::IsNullOrWhiteSpace($v) -and $v -ne 'Any' -and $v -ne '*') {
            # Protocol=Any / Port=Any 属于通配值，不传可让 New-NetFirewallRule 采用默认 Any
            if ($k -eq 'Protocol' -and $v -eq 'Any') { continue }
            if (($k -eq 'LocalPort' -or $k -eq 'RemotePort' -or $k -eq 'LocalAddress' -or $k -eq 'RemoteAddress') -and $v -eq '*') { continue }
            if ($k -eq 'Program' -and (-not [string]::IsNullOrWhiteSpace([string]$Rule.ServiceName))) { continue }
            $p[$k] = $v
        }
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$Rule.ServiceName)) { $p['Service'] = [string]$Rule.ServiceName }
    $en = [string]$Rule.Enabled
    if ($en -match '^(True|1|Enabled)$') { $p['Enabled'] = 'True' }
    elseif ($en -match '^(False|0|Disabled)$') { $p['Enabled'] = 'False' }
    foreach ($multi in @('Profile', 'InterfaceType')) {
        $v = [string]$Rule.$multi
        if ([string]::IsNullOrWhiteSpace($v) -or $v -eq 'Any') { continue }
        $parts = @($v -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne 'Any' })
        if ($parts.Count -gt 0) { $p[$multi] = $parts }
    }
    return $p
}

function Get-WtEnvVarRestorePlan {
    # PATH 之外环境变量按条目还原；Path 交给 PATH_*.txt 整串还原，避免互相覆盖
    param([object[]]$Entries)
    $plan = [System.Collections.Generic.List[object]]::new()
    $seen = @{}
    foreach ($e in @($Entries)) {
        if ($null -eq $e) { continue }
        $scope = [string]$e.Scope
        $name = [string]$e.Name
        if ($scope -notin @('Machine', 'User')) { continue }
        if ([string]::IsNullOrWhiteSpace($name) -or $name -ieq 'Path') { continue }
        $key = $scope + '|' + $name.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        [void]$plan.Add([pscustomobject]@{
            Scope = $scope
            Name  = $name
            Value = [string]$e.Value
            Kind  = if ([string]$e.Kind -eq 'String') { 'String' } else { 'ExpandString' }
        })
    }
    return $plan.ToArray()
}

function Restore-WtEnvVarEntries {
    param([string]$Dir, [scriptblock]$Progress = $null)
    $ok = 0; $fail = 0
    $entries = Get-WtEnvVarRestorePlan -Entries (Get-WtBackupManifest -Dir $Dir -Name 'env_manifest.json')
    foreach ($e in $entries) {
        try {
            $subKey = if ($e.Scope -eq 'Machine') { 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' } else { 'Environment' }
            $root = if ($e.Scope -eq 'Machine') { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }
            $key = $root.OpenSubKey($subKey, $true)
            if ($null -eq $key) { throw 'env key missing' }
            try {
                $kind = if ($e.Kind -eq 'String') { [Microsoft.Win32.RegistryValueKind]::String } else { [Microsoft.Win32.RegistryValueKind]::ExpandString }
                $key.SetValue($e.Name, $e.Value, $kind)
            } finally { $key.Close() }
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   env ' + $e.Scope + ': ' + $e.Name) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL env ' + $e.Scope + ': ' + $e.Name) } }
        }
    }
    return @{ Ok = $ok; Fail = $fail }
}

function Restore-WtServiceConfigs {
    # 只还原服务项与启动配置，绝不 Start-Service（避免回滚时意外拉起服务）
    param([string]$Dir, [scriptblock]$Progress = $null)
    $ok = 0; $fail = 0
    $services = Get-WtBackupManifest -Dir $Dir -Name 'services_manifest.json'
    foreach ($s in $services) {
        $name = [string]$s.Name
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        try {
            $startArg = Get-WtServiceStartArg -StartMode ([string]$s.StartMode)
            $exists = $null
            try { $exists = Get-CimInstance Win32_Service -Filter ("Name='{0}'" -f ($name -replace "'", "''")) -ErrorAction Stop } catch { $exists = $null }
            if ($null -eq $exists) {
                $binPath = [string]$s.PathName
                if ([string]::IsNullOrWhiteSpace($binPath)) { throw 'no ImagePath in manifest' }
                & sc.exe create $name ("binPath= " + $binPath) ("start= " + $startArg) | Out-Null
                if ($LASTEXITCODE -ne 0) { throw ('sc create exit ' + $LASTEXITCODE) }
            } else {
                & sc.exe config $name ("start= " + $startArg) | Out-Null
                if ($LASTEXITCODE -ne 0) { throw ('sc config start exit ' + $LASTEXITCODE) }
            }
            $binPath = [string]$s.PathName
            if (-not [string]::IsNullOrWhiteSpace($binPath)) {
                & sc.exe config $name ("binPath= " + $binPath) | Out-Null
                if ($LASTEXITCODE -ne 0) { throw ('sc config binPath exit ' + $LASTEXITCODE) }
            }
            $deps = @($s.Dependencies | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) })
            if ($deps.Count -gt 0) {
                & sc.exe config $name ("depend= " + ($deps -join '/')) | Out-Null
            }
            $display = [string]$s.DisplayName
            if (-not [string]::IsNullOrWhiteSpace($display)) {
                & sc.exe config $name ('displayName= "' + ($display -replace '"', '\"') + '"') | Out-Null
            }
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   service ' + $name) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL service ' + $name + ' - ' + $_.Exception.Message) } }
        }
    }
    return @{ Ok = $ok; Fail = $fail }
}

function Restore-WtFirewallRules {
    param([string]$Dir, [scriptblock]$Progress = $null)
    $ok = 0; $fail = 0
    $rules = Get-WtBackupManifest -Dir $Dir -Name 'firewall_rules.json'
    foreach ($r in $rules) {
        $name = [string]$r.Name
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        try {
            $existing = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
            if ($existing) {
                $ok++
                if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   firewall ' + $name + ' (exists)') } }
                continue
            }
            $params = Get-WtFirewallRebuildParams -Rule $r
            New-NetFirewallRule @params -ErrorAction Stop | Out-Null
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   firewall ' + $name) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL firewall ' + $name + ' - ' + $_.Exception.Message) } }
        }
    }
    return @{ Ok = $ok; Fail = $fail }
}

function Invoke-WtBackupRollbackCore {
    # 统一回滚核心：CLI (-Action restore / snapshot)、GUI「恢复备份」与「回滚中心」共用
    # 兼容旧备份：没有 *.json 清单时只做传统的 .reg / 计划任务 / PATH 还原
    param([string]$Dir, [scriptblock]$Progress = $null)
    $ok = 0; $fail = 0
    if ([string]::IsNullOrWhiteSpace($Dir) -or -not (Test-Path -LiteralPath $Dir)) {
        return [pscustomobject]@{ Ok = 0; Fail = 1; Detail = 'missing-dir' }
    }
    # 1. 导入所有 .reg（含注册表键、环境变量值、服务键 service_*.reg）
    foreach ($regFile in @(Get-ChildItem -LiteralPath $Dir -Filter '*.reg' -File -ErrorAction SilentlyContinue)) {
        try {
            & reg.exe import $regFile.FullName 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { $ok++ } else { $fail++ }
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = (('OK   ' + [string]$regFile.Name)) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL ' + [string]$regFile.Name) } }
        }
    }
    # 2. 计划任务
    $manifest = Join-Path $Dir 'tasks_manifest.txt'
    if (Test-Path -LiteralPath $manifest) {
        foreach ($line in @(Get-Content -LiteralPath $manifest)) {
            $parts = @([string]$line -split '\|')
            if ($parts.Count -lt 3) { continue }
            $xmlPath = Join-Path $Dir $parts[0]
            if (-not (Test-Path -LiteralPath $xmlPath)) { continue }
            try {
                Register-ScheduledTask -Xml (Get-Content -LiteralPath $xmlPath -Raw) -TaskPath $parts[1] -TaskName $parts[2] -Force -ErrorAction Stop | Out-Null
                $ok++
                if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   task ' + $parts[1] + $parts[2]) } }
            } catch {
                $fail++
                if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL task ' + $parts[2]) } }
            }
        }
    }
    # 3. PATH（整串还原）
    foreach ($scope in @('Machine', 'User')) {
        $pathFile = Join-Path $Dir ('PATH_' + $scope + '.txt')
        if (-not (Test-Path -LiteralPath $pathFile)) { continue }
        try {
            $raw = (Get-Content -LiteralPath $pathFile -Raw).TrimEnd([char]13, [char]10)
            $subKey = 'Environment'
            if ($scope -eq 'Machine') { $subKey = 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' }
            $root = [Microsoft.Win32.Registry]::CurrentUser
            if ($scope -eq 'Machine') { $root = [Microsoft.Win32.Registry]::LocalMachine }
            $key = $root.OpenSubKey($subKey, $true)
            try { $key.SetValue('Path', $raw, [Microsoft.Win32.RegistryValueKind]::ExpandString) } finally { $key.Close() }
            $ok++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('OK   PATH ' + $scope) } }
        } catch {
            $fail++
            if ($null -ne $Progress) { & $Progress @{ Type = 'restore-progress'; Text = ('FAIL PATH ' + $scope) } }
        }
    }
    # 4. PATH 之外的环境变量（按条目）
    $r = Restore-WtEnvVarEntries -Dir $Dir -Progress $Progress
    $ok += [int]$r.Ok; $fail += [int]$r.Fail
    # 5. 服务配置（不自动拉起服务）
    $r = Restore-WtServiceConfigs -Dir $Dir -Progress $Progress
    $ok += [int]$r.Ok; $fail += [int]$r.Fail
    # 6. 防火墙规则回建
    $r = Restore-WtFirewallRules -Dir $Dir -Progress $Progress
    $ok += [int]$r.Ok; $fail += [int]$r.Fail
    return [pscustomobject]@{ Ok = $ok; Fail = $fail }
}

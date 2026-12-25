# ════════════════════════ [S5] 规则编辑器模型（纯逻辑，GUI 与测试共用） ════════════════════════
# 编辑器状态 = 厂商列表（含内置/自定义/覆盖/禁用标记）+ 每个厂商的在场判定字段与规则表。
# 保存时只把「自定义 / 覆盖 / 禁用」部分写入 wintrash.cn-rules.json（schema 2，与内置合并）。
$script:CnRuleTypes = @('folder', 'file', 'registryKey', 'service', 'protocol', 'shortcut', 'envVar', 'firewallRule', 'task', 'fileAssoc', 'shellExt')
$script:CnRuleSeverities = @('High', 'Medium', 'Info')
$script:CnRuleNameTypes = @('service', 'protocol', 'envVar', 'firewallRule', 'task')
$script:CnRuleHiveTypes = @('registryKey', 'fileAssoc', 'shellExt', 'envVar')

function Split-CnRuleListText {
    # 编辑器里的多值文本框：分号（半角/全角）或换行分隔
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return @() }
    $out = [System.Collections.Generic.List[string]]::new()
    foreach ($part in @([regex]::Split($Text, '[;；\r\n]+'))) {
        $t = ([string]$part).Trim()
        # 区分大小写去重（-notcontains 会把仅大小写不同的 namePatterns 如 wemeet/WeMeet 吞掉）
        if ($t -and ($out -cnotcontains $t)) { [void]$out.Add($t) }
    }
    return $out.ToArray()
}

function Join-CnRuleListText {
    param($List)
    $vals = @($List | Where-Object { $null -ne $_ -and [string]$_ -ne '' } | ForEach-Object { [string]$_ })
    return ($vals -join '; ')
}

function ConvertTo-CnRuleRecord {
    # 规则 JSON 对象 -> 编辑器行（文本列，便于 DataGrid 直接编辑）
    param($Rule)
    return [pscustomobject]@{
        Type     = [string]$Rule.type
        Hive     = [string]$Rule.hive
        Path     = [string]$Rule.path
        Name     = [string]$Rule.name
        Severity = $(if ($Rule.severity) { [string]$Rule.severity } else { 'Medium' })
        Note     = [string]$Rule.note
    }
}

function ConvertFrom-CnRuleRecord {
    # 编辑器行 -> 规则 JSON 对象（有序字典）；按类型只输出相关字段，空行返回 $null
    param($Record)
    if ($null -eq $Record) { return $null }
    $t = ([string]$Record.Type).Trim()
    $path = ([string]$Record.Path).Trim()
    $name = ([string]$Record.Name).Trim()
    $hive = ([string]$Record.Hive).Trim()
    if (-not $t -and -not $path -and -not $name) { return $null }
    $o = [ordered]@{ type = $t }
    if ($script:CnRuleHiveTypes -contains $t) {
        if ($hive) { $o['hive'] = $hive.ToUpperInvariant() }
    }
    if ($script:CnRuleNameTypes -contains $t) {
        if ($name) { $o['name'] = $name }
        if ($t -eq 'task' -and $path) { $o['path'] = $path }
    } else {
        if ($path) { $o['path'] = $path }
    }
    $sev = ([string]$Record.Severity).Trim()
    if (-not $sev) { $sev = 'Medium' }
    $o['severity'] = $sev
    $note = ([string]$Record.Note).Trim()
    if ($note) { $o['note'] = $note }
    return $o
}

function Get-CnVendorFingerprint {
    # 厂商内容指纹：用于判断内置厂商是否被编辑过（被编辑则存为覆盖项）
    param($Vendor)
    if ($null -eq $Vendor) { return '' }
    $ruleParts = @(@($Vendor.rules) | Where-Object { $null -ne $_ } | ForEach-Object {
        ([string]$_.type + '|' + [string]$_.hive + '|' + [string]$_.path + '|' + [string]$_.name + '|' + [string]$_.severity + '|' + [string]$_.note)
    })
    $pats = @($Vendor.presence.namePatterns) -join ';'
    $flds = @($Vendor.presence.folders) -join ';'
    $regs = @($Vendor.presence.registryKeys) -join ';'
    return ([string]$Vendor.vendor + '::' + [string]$Vendor.display + '::' + $pats + '::' + $flds + '::' + $regs + '::' + ($ruleParts -join '||'))
}

function ConvertTo-CnEditorVendor {
    # 厂商 JSON 对象 -> 编辑器条目
    param($Vendor, [string]$Origin = 'builtin', [bool]$Enabled = $true)
    $rules = [System.Collections.Generic.List[object]]::new()
    foreach ($r in @($Vendor.rules)) {
        if ($null -ne $r) { [void]$rules.Add((ConvertTo-CnRuleRecord -Rule $r)) }
    }
    $presence = $Vendor.presence
    return [pscustomobject]@{
        Vendor       = [string]$Vendor.vendor
        Display      = [string]$Vendor.display
        Enabled      = $Enabled
        Origin       = $Origin
        NamePatterns = (Join-CnRuleListText -List @($presence.namePatterns))
        Folders      = (Join-CnRuleListText -List @($presence.folders))
        RegistryKeys = (Join-CnRuleListText -List @($presence.registryKeys))
        Rules        = $rules
        BuiltinKey   = ''
    }
}

function ConvertFrom-CnEditorVendor {
    # 编辑器条目 -> 厂商对象（有序字典）；可直接传给 Test-CnVendorPresent / Invoke-CnVendorRuleTest
    param($Item)
    $presence = [ordered]@{}
    $pats = @(Split-CnRuleListText -Text ([string]$Item.NamePatterns))
    if ($pats.Count -gt 0) { $presence['namePatterns'] = $pats }
    $folders = @(Split-CnRuleListText -Text ([string]$Item.Folders))
    if ($folders.Count -gt 0) { $presence['folders'] = $folders }
    $regs = @(Split-CnRuleListText -Text ([string]$Item.RegistryKeys))
    if ($regs.Count -gt 0) { $presence['registryKeys'] = $regs }
    $rules = [System.Collections.Generic.List[object]]::new()
    foreach ($rec in $Item.Rules) {
        $conv = ConvertFrom-CnRuleRecord -Record $rec
        if ($null -ne $conv) { [void]$rules.Add($conv) }
    }
    return [ordered]@{
        vendor   = ([string]$Item.Vendor).Trim()
        display  = ([string]$Item.Display).Trim()
        presence = $presence
        rules    = @($rules.ToArray())
    }
}

function New-CnRuleEditorState {
    # 从内置 + 当前外部规则文件构建编辑器状态
    param([string]$File = '')
    $cfg = Get-CnVendorRulesConfig -File $File
    $builtin = Get-CnVendorBuiltinConfig
    $builtinList = @()
    if ($null -ne $builtin -and $null -ne $builtin.vendors) { $builtinList = @($builtin.vendors | Where-Object { $null -ne $_ }) }
    $builtinMap = @{}
    foreach ($bv in $builtinList) {
        $k = ([string]$bv.vendor).ToLowerInvariant()
        if ($k) { $builtinMap[$k] = $bv }
    }
    $items = [System.Collections.Generic.List[object]]::new()
    if ($cfg.Mode -eq 'legacy') {
        foreach ($v in @($cfg.Vendors)) {
            if ($null -ne $v) { [void]$items.Add((ConvertTo-CnEditorVendor -Vendor $v -Origin 'legacy')) }
        }
    } elseif ($cfg.Mode -eq 'replace') {
        foreach ($v in @($cfg.Vendors)) {
            if ($null -eq $v) { continue }
            $k = ([string]$v.vendor).ToLowerInvariant()
            $org = if ($builtinMap.ContainsKey($k)) { 'override' } else { 'custom' }
            [void]$items.Add((ConvertTo-CnEditorVendor -Vendor $v -Origin $org))
        }
    } else {
        $extMap = @{}
        foreach ($ev in @($cfg.ExtVendors)) {
            if ($null -ne $ev -and $ev.vendor) { $extMap[([string]$ev.vendor).ToLowerInvariant()] = $ev }
        }
        $seen = @{}
        foreach ($bv in $builtinList) {
            $id = [string]$bv.vendor
            $k = $id.ToLowerInvariant()
            $seen[$k] = $true
            $disabledNow = (@($cfg.Disabled) -contains $id)
            $it = $null
            if ($disabledNow) {
                if ($extMap.ContainsKey($k)) { $it = ConvertTo-CnEditorVendor -Vendor $extMap[$k] -Origin 'override' -Enabled $false }
                else { $it = ConvertTo-CnEditorVendor -Vendor $bv -Origin 'builtin' -Enabled $false }
            } elseif ($extMap.ContainsKey($k)) {
                $it = ConvertTo-CnEditorVendor -Vendor $extMap[$k] -Origin 'override' -Enabled $true
            } else {
                $it = ConvertTo-CnEditorVendor -Vendor $bv -Origin 'builtin' -Enabled $true
            }
            $it.BuiltinKey = (Get-CnVendorFingerprint -Vendor $bv)
            [void]$items.Add($it)
        }
        foreach ($ev in @($cfg.ExtVendors)) {
            if ($null -eq $ev) { continue }
            $k = ([string]$ev.vendor).ToLowerInvariant()
            if (-not $k -or $seen.ContainsKey($k)) { continue }
            $seen[$k] = $true
            [void]$items.Add((ConvertTo-CnEditorVendor -Vendor $ev -Origin 'custom' -Enabled ($ev.disabled -ne $true)))
        }
    }
    $effectiveFile = if ($File) { $File } else { Get-CnVendorRulesFile }
    return [pscustomobject]@{
        File        = $effectiveFile
        Mode        = [string]$cfg.Mode
        Legacy      = ($cfg.Mode -eq 'legacy')
        Replace     = [bool]$cfg.Replace
        InvalidFile = [bool]$cfg.Invalid
        BuiltinMap  = $builtinMap
        Items       = $items
        Dirty       = $false
    }
}

function Convert-CnLegacyStateToV2 {
    # schema v1 文件（整体替换）转为 v2 合并：文件里的厂商成为覆盖/自定义项，内置重新补回并生效
    param($State)
    if ($null -eq $State) { return }
    $byKey = @{}
    foreach ($it in $State.Items) {
        if ($null -eq $it) { continue }
        $k = ([string]$it.Vendor).ToLowerInvariant()
        if ($k -and -not $byKey.ContainsKey($k)) { $byKey[$k] = $it }
    }
    $newItems = [System.Collections.Generic.List[object]]::new()
    $seen = @{}
    $builtin = Get-CnVendorBuiltinConfig
    if ($null -ne $builtin -and $null -ne $builtin.vendors) {
        foreach ($bv in @($builtin.vendors)) {
            if ($null -eq $bv) { continue }
            $k = ([string]$bv.vendor).ToLowerInvariant()
            if (-not $k -or $seen.ContainsKey($k)) { continue }
            $seen[$k] = $true
            if ($byKey.ContainsKey($k)) {
                $it = $byKey[$k]
                $it.Origin = 'override'
                $it.BuiltinKey = (Get-CnVendorFingerprint -Vendor $bv)
                [void]$newItems.Add($it)
            } else {
                $it = ConvertTo-CnEditorVendor -Vendor $bv -Origin 'builtin' -Enabled $true
                $it.BuiltinKey = (Get-CnVendorFingerprint -Vendor $bv)
                [void]$newItems.Add($it)
            }
        }
    }
    foreach ($it in $State.Items) {
        if ($null -eq $it) { continue }
        $k = ([string]$it.Vendor).ToLowerInvariant()
        if (-not $k -or $seen.ContainsKey($k)) { continue }
        $seen[$k] = $true
        $it.Origin = 'custom'
        [void]$newItems.Add($it)
    }
    $State.Items = $newItems
    $State.Legacy = $false
    $State.Replace = $false
    $State.Mode = 'merge'
    $State.Dirty = $true
}

function Get-CnRuleEditorErrors {
    # 保存前校验：返回错误信息数组（空数组 = 通过）
    param($State)
    $errs = [System.Collections.Generic.List[string]]::new()
    if ($null -eq $State) { return @('state missing') }
    $seen = @{}
    $idx = 0
    foreach ($it in $State.Items) {
        $idx++
        $id = ([string]$it.Vendor).Trim()
        if (-not $id) { [void]$errs.Add(('vendor #{0}: vendor id required' -f $idx)); continue }
        $k = $id.ToLowerInvariant()
        if ($seen.ContainsKey($k)) { [void]$errs.Add(('vendor "{0}": duplicate vendor id' -f $id)) } else { $seen[$k] = $true }
        if (-not $it.Enabled) { continue }
        if ($it.Origin -eq 'legacy') { [void]$errs.Add(('vendor "{0}": schema v1 is read-only, convert to v2 first' -f $id)); continue }
        if ($it.Origin -eq 'builtin') {
            # 未编辑的内置项不写盘、无需校验；被编辑过的内置项按普通覆盖项校验
            $curFp = Get-CnVendorFingerprint -Vendor (ConvertFrom-CnEditorVendor -Item $it)
            if ($curFp -eq [string]$it.BuiltinKey) { continue }
        }
        foreach ($pat in @(Split-CnRuleListText -Text ([string]$it.NamePatterns))) {
            try { $null = [regex]::new($pat) } catch { [void]$errs.Add(('vendor "{0}": invalid namePattern "{1}"' -f $id, $pat)) }
        }
        foreach ($rk in @(Split-CnRuleListText -Text ([string]$it.RegistryKeys))) {
            if (@(Get-CnPresenceRegPaths -Spec $rk).Count -eq 0) {
                [void]$errs.Add(('vendor "{0}": presence.registryKeys must start with HKCU\ or HKLM\: "{1}"' -f $id, $rk))
            }
        }
        $ri = 0
        foreach ($rec in $it.Rules) {
            if ($null -eq $rec) { continue }
            $ri++
            $t = ([string]$rec.Type).Trim()
            $path = ([string]$rec.Path).Trim()
            $name = ([string]$rec.Name).Trim()
            if (-not $t -and -not $path -and -not $name) { continue }
            if ($script:CnRuleTypes -notcontains $t) {
                [void]$errs.Add(('vendor "{0}" rule #{1}: unknown type "{2}"' -f $id, $ri, $t)); continue
            }
            $sev = ([string]$rec.Severity).Trim()
            if (-not $sev) { $sev = 'Medium' }
            if ($script:CnRuleSeverities -notcontains $sev) {
                [void]$errs.Add(('vendor "{0}" rule #{1}: severity must be High/Medium/Info' -f $id, $ri))
            }
            if ($script:CnRuleNameTypes -contains $t) {
                if (-not $name) { [void]$errs.Add(('vendor "{0}" rule #{1}: {2} requires name' -f $id, $ri, $t)) }
            } elseif (-not $path) {
                [void]$errs.Add(('vendor "{0}" rule #{1}: {2} requires path' -f $id, $ri, $t))
            }
            $hv = ([string]$rec.Hive).Trim().ToUpperInvariant()
            if ($script:CnRuleHiveTypes -contains $t) {
                if ($t -eq 'envVar') {
                    if ($hv -and -not (@('HKLM', 'HKCU') -contains $hv)) {
                        [void]$errs.Add(('vendor "{0}" rule #{1}: envVar hive must be HKLM/HKCU' -f $id, $ri))
                    }
                } elseif ($hv -and -not (@('HKLM', 'HKCU', 'HKCR') -contains $hv)) {
                    [void]$errs.Add(('vendor "{0}" rule #{1}: hive must be HKLM/HKCU/HKCR' -f $id, $ri))
                }
            }
        }
    }
    return $errs.ToArray()
}

function ConvertTo-CnRulesPayload {
    # 生成写入外部文件的 JSON 对象（schema 2 合并模式只含自定义/覆盖/禁用；replace 模式保留全量）
    param($State)
    $vendors = [System.Collections.Generic.List[object]]::new()
    $disabled = [System.Collections.Generic.List[string]]::new()
    if ($null -eq $State) { return [ordered]@{ schema = 2; replace = $false; disabled = @(); vendors = @() } }
    if ($State.Replace) {
        foreach ($it in $State.Items) {
            if ($it.Enabled) { [void]$vendors.Add((ConvertFrom-CnEditorVendor -Item $it)) }
        }
        return [ordered]@{ schema = 2; replace = $true; vendors = @($vendors.ToArray()) }
    }
    foreach ($it in $State.Items) {
        $id = ([string]$it.Vendor).Trim()
        if (-not $id) { continue }
        $k = $id.ToLowerInvariant()
        $isBuiltin = $State.BuiltinMap.ContainsKey($k)
        if ($isBuiltin) {
            if (-not $it.Enabled) { [void]$disabled.Add($id); continue }
            if ($it.Origin -eq 'builtin') {
                $now = Get-CnVendorFingerprint -Vendor (ConvertFrom-CnEditorVendor -Item $it)
                if ($now -ne [string]$it.BuiltinKey) { $it.Origin = 'override' }
            }
            if ($it.Origin -eq 'override') { [void]$vendors.Add((ConvertFrom-CnEditorVendor -Item $it)) }
        } else {
            if (-not $it.Enabled) { continue }
            [void]$vendors.Add((ConvertFrom-CnEditorVendor -Item $it))
        }
    }
    return [ordered]@{ schema = 2; replace = $false; disabled = @($disabled.ToArray()); vendors = @($vendors.ToArray()) }
}

function ConvertTo-CnRulesJson {
    param($State)
    $payload = ConvertTo-CnRulesPayload -State $State
    return ($payload | ConvertTo-Json -Depth 12)
}

function Save-CnRulesState {
    # 校验 -> 写临时文件 -> 原子替换；返回 @{ Ok; Error; Errors; Path; Json }
    param($State)
    $errs = @(Get-CnRuleEditorErrors -State $State)
    if ($errs.Count -gt 0) { return @{ Ok = $false; Error = ($errs -join '; '); Errors = $errs } }
    $file = [string]$State.File
    if (-not $file) { $file = Get-CnVendorRulesFile }
    $tmp = ''
    try {
        $json = ConvertTo-CnRulesJson -State $State
        $dir = Split-Path -Parent $file
        if ($dir -and -not (Test-Path -LiteralPath $dir)) { throw ('directory not found: ' + $dir) }
        $tmp = Join-Path $dir ('wintrash.cn-rules.' + [guid]::NewGuid().ToString('N') + '.tmp')
        [System.IO.File]::WriteAllText($tmp, $json, (New-Object System.Text.UTF8Encoding($true)))
        Move-Item -LiteralPath $tmp -Destination $file -Force -ErrorAction Stop
        $State.File = $file
        $State.Dirty = $false
        $State.Legacy = $false
        $State.InvalidFile = $false
        return @{ Ok = $true; Error = ''; Errors = @(); Path = $file; Json = $json }
    } catch {
        if ($tmp -and (Test-Path -LiteralPath $tmp)) { try { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue } catch { } }
        return @{ Ok = $false; Error = [string]$_.Exception.Message; Errors = @([string]$_.Exception.Message) }
    }
}

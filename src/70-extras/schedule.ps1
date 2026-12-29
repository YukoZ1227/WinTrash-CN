# ════════════════════════ B3：计划任务可配置 ════════════════════════
# 对应设计文档 §6.2 B3：以前计划任务固定「每月 1 号 09:03」，现在由
# wintrash.schedule.json 配置（频率 / 日期 / 星期 / 时间 / 任务名 / 是否扫其他用户）。
#
# 安全底线：计划任务永远只跑 -Action scan（只读），绝不接 clean；
#           /TR 由本脚本生成，用户在界面上无法改成删除动作。

$script:scheduleFile = Join-Path (Get-WtDataDir) 'wintrash.schedule.json'

function Get-ScheduleDefaults {
    return @{
        enabled        = $false
        frequency      = 'monthly'
        day            = 1
        weekday        = 1
        time           = '09:03'
        taskName       = 'WinTrash Monthly Scan'
        scanOtherUsers = $false
    }
}

function Get-ScheduleConfig {
    # 读 wintrash.schedule.json；文件不存在 / 解析失败 -> 回落到默认值（向后兼容）
    $cfg = Get-ScheduleDefaults
    if (Test-Path -LiteralPath $script:scheduleFile) {
        $raw = $null
        try { $raw = Get-Content -LiteralPath $script:scheduleFile -Raw | ConvertFrom-Json } catch { $raw = $null }
        if ($null -ne $raw) {
            foreach ($k in @($cfg.Keys)) {
                if ($raw.PSObject.Properties.Name -contains $k) { $cfg[$k] = $raw.$k }
            }
        }
    }
    # 归一化：非法值一律回落默认值，绝不把脏数据喂给 schtasks
    $freq = [string]$cfg.frequency
    if (@('monthly', 'weekly', 'daily') -notcontains $freq) { $freq = 'monthly' }
    $cfg.frequency = $freq

    $day = 0
    if ([int]::TryParse([string]$cfg.day, [ref]$day)) { $cfg.day = $day } else { $cfg.day = 1 }
    if ($cfg.day -lt 1 -or $cfg.day -gt 31) { $cfg.day = 1 }

    $wd = 0
    if ([int]::TryParse([string]$cfg.weekday, [ref]$wd)) { $cfg.weekday = $wd } else { $cfg.weekday = 1 }
    if ($cfg.weekday -lt 0 -or $cfg.weekday -gt 6) { $cfg.weekday = 1 }

    $time = [string]$cfg.time
    if ($time -notmatch '^\d{1,2}:\d{1,2}$') {
        $time = '09:03'
    } else {
        $hh = [int]$time.Split(':')[0]
        $mm = [int]$time.Split(':')[1]
        if ($hh -lt 0 -or $hh -gt 23 -or $mm -lt 0 -or $mm -gt 59) { $time = '09:03' }
        else { $time = ('{0:00}:{1:00}' -f $hh, $mm) }
    }
    $cfg.time = $time

    $name = [string]$cfg.taskName
    if ([string]::IsNullOrWhiteSpace($name)) { $name = 'WinTrash Monthly Scan' }
    $cfg.taskName = $name

    $cfg.enabled = [bool]$cfg.enabled
    $cfg.scanOtherUsers = [bool]$cfg.scanOtherUsers
    return $cfg
}

function Save-ScheduleConfig {
    # 写回 wintrash.schedule.json（UTF-8 无 BOM，字段顺序固定，便于人工编辑）
    param([hashtable]$Config)
    $doc = [ordered]@{
        enabled        = [bool]$Config.enabled
        frequency      = [string]$Config.frequency
        day            = [int]$Config.day
        weekday        = [int]$Config.weekday
        time           = [string]$Config.time
        taskName       = [string]$Config.taskName
        scanOtherUsers = [bool]$Config.scanOtherUsers
    }
    $json = $doc | ConvertTo-Json -Depth 3
    [System.IO.File]::WriteAllText($script:scheduleFile, $json, (New-Object System.Text.UTF8Encoding($false)))
}

function Get-ScheduleWeekdayName {
    # weekday: 0 = 周日 ... 6 = 周六（与 schtasks 的 MON/TUE/... 对应）
    param([hashtable]$Config)
    $names = @('SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT')
    $idx = [int]$Config.weekday
    if ($idx -lt 0 -or $idx -gt 6) { $idx = 1 }
    return $names[$idx]
}

function Get-ScheduleTaskCommand {
    # 任务动作永远是只读扫描：-Action scan，绝不接 clean
    param([hashtable]$Config, [string]$ScriptPath = '')
    if (-not $ScriptPath) { $ScriptPath = $PSCommandPath }
    $lang = $script:Language
    if (-not $lang) { $lang = 'zh' }
    $cmd = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "{0}" -Language {1} -Role User -Action scan' -f $ScriptPath, $lang
    if ($Config.scanOtherUsers) { $cmd += ' -ScanOtherUsers' }
    return $cmd
}

function New-ScheduleTaskArgs {
    # 生成 schtasks.exe 的参数数组（不执行，方便测试与预览）
    param([hashtable]$Config, [string]$ScriptPath = '')
    $argList = New-Object System.Collections.Generic.List[string]
    $sc = 'MONTHLY'
    $dayArg = ''
    switch ([string]$Config.frequency) {
        'weekly' { $sc = 'WEEKLY'; $dayArg = Get-ScheduleWeekdayName -Config $Config }
        'daily'  { $sc = 'DAILY' }
        default  { $sc = 'MONTHLY'; $dayArg = [string]$Config.day }
    }
    [void]$argList.Add('/Create')
    [void]$argList.Add('/SC')
    [void]$argList.Add($sc)
    if ($dayArg) {
        [void]$argList.Add('/D')
        [void]$argList.Add($dayArg)
    }
    [void]$argList.Add('/ST')
    [void]$argList.Add([string]$Config.time)
    [void]$argList.Add('/TN')
    [void]$argList.Add([string]$Config.taskName)
    [void]$argList.Add('/TR')
    [void]$argList.Add((Get-ScheduleTaskCommand -Config $Config -ScriptPath $ScriptPath))
    [void]$argList.Add('/F')
    return ,$argList.ToArray()
}

function Get-ScheduleSummary {
    # 人类可读的当前配置（频率 + 日期/星期 + 时间）
    param([hashtable]$Config, [hashtable]$L)
    $freq = [string]$Config.frequency
    if ($null -ne $L -and $null -ne $L.SchedFreqs -and $L.SchedFreqs.ContainsKey($freq)) {
        $freq = [string]$L.SchedFreqs[$freq]
    }
    $parts = @($freq)
    if ([string]$Config.frequency -eq 'monthly') {
        $parts += ("{0} {1}" -f $L.SchedCfgDay, $Config.day)
    } elseif ([string]$Config.frequency -eq 'weekly') {
        $wd = ''
        if ($null -ne $L -and $null -ne $L.SchedWeekdays) { $wd = [string]$L.SchedWeekdays[[string]$Config.weekday] }
        if (-not $wd) { $wd = [string]$Config.weekday }
        $parts += ("{0} {1}" -f $L.SchedCfgWeek, $wd)
    }
    $parts += [string]$Config.time
    return ($parts -join ', ')
}

function Get-ScheduleTask {
    param([string]$TaskName)
    if (-not $TaskName) { return $null }
    try { return Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue } catch { return $null }
}

function Set-ScheduleTask {
    # 创建 / 更新计划任务（schtasks /F 会覆盖同名任务）
    param([hashtable]$Config, [hashtable]$L)
    $schedArgs = New-ScheduleTaskArgs -Config $Config
    & {
        param($a)
        # PS 7.3+ 默认 PSNativeCommandArgumentPassing='Windows' 会把 \" 二次转义，
        # 任务里就会存字面量 \" 指向一个不存在的路径 -> 永远跑不起来。
        # 在子作用域强制 Legacy（PS 5.1 上这个变量无害）。
        $PSNativeCommandArgumentPassing = 'Legacy'
        schtasks.exe @a 2>$null
    } $schedArgs | Out-Null
    $code = $LASTEXITCODE
    if ($code -eq 0) {
        Write-Host ($L.SchedCreated -f $Config.taskName, (Get-ScheduleSummary -Config $Config -L $L)) -ForegroundColor Green
        return $true
    }
    Write-Host ("× schtasks exit code {0}" -f $code) -ForegroundColor Red
    return $false
}

function Remove-ScheduleTask {
    param([hashtable]$Config, [hashtable]$L)
    $taskName = [string]$Config.taskName
    & {
        param($name)
        $PSNativeCommandArgumentPassing = 'Legacy'
        schtasks.exe /Delete /TN $name /F 2>$null
    } $taskName | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host $L.SchedRemoved -ForegroundColor Green
        return $true
    }
    Write-Host $L.SchedNotExists -ForegroundColor Yellow
    return $false
}

function Invoke-ScheduleTaskApply {
    # GUI / 静默调用：执行 schtasks，不往 console 写任何东西
    # 返回 @{ Ok = $true/$false; Code = schtasks 退出码 }
    param([hashtable]$Config, [string]$ScriptPath = '')
    $schedArgs = New-ScheduleTaskArgs -Config $Config -ScriptPath $ScriptPath
    & {
        param($a)
        $PSNativeCommandArgumentPassing = 'Legacy'
        schtasks.exe @a 2>$null
    } $schedArgs | Out-Null
    $code = $LASTEXITCODE
    return @{ Ok = ($code -eq 0); Code = $code }
}

function Invoke-ScheduleTaskDelete {
    # GUI / 静默调用：删除计划任务，不往 console 写任何东西
    param([hashtable]$Config)
    $taskName = [string]$Config.taskName
    & {
        param($name)
        $PSNativeCommandArgumentPassing = 'Legacy'
        schtasks.exe /Delete /TN $name /F 2>$null
    } $taskName | Out-Null
    $code = $LASTEXITCODE
    return @{ Ok = ($code -eq 0); Code = $code }
}

function Invoke-FlowSchedule {
    # [B3] -Action schedule：配置并管理自动扫描计划任务（只读扫描，绝不自动清理）
    param([hashtable]$L)
    $cfg = Get-ScheduleConfig
    while ($true) {
        Write-Host ''
        Write-Host ('=' * 60) -ForegroundColor Cyan
        Write-Host ("  " + $L.SchedTitle) -ForegroundColor Cyan
        Write-Host ('=' * 60) -ForegroundColor Cyan
        Write-Host ("  {0}: {1}" -f $L.SchedCfgTask, $cfg.taskName)
        Write-Host ("  {0}: {1}" -f $L.SchedCfgFreq, (Get-ScheduleSummary -Config $cfg -L $L))
        Write-Host ("  {0}: {1}" -f $L.SchedCfgOther, $(if ($cfg.scanOtherUsers) { 'Y' } else { 'N' }))
        $exists = $null -ne (Get-ScheduleTask -TaskName $cfg.taskName)
        Write-Host ("  {0}: {1}" -f $L.SchedState, $(if ($exists) { $L.SchedExists } else { $L.SchedNotExists }))
        Write-Host ''
        Write-Host ("  1. {0}" -f $L.SchedOptCreate)
        Write-Host ("  2. {0}" -f $L.SchedOptDelete)
        Write-Host ("  3. {0}" -f $L.SchedOptFreq)
        Write-Host ("  4. {0}" -f $L.SchedOptDay)
        Write-Host ("  5. {0}" -f $L.SchedOptTime)
        Write-Host ("  6. {0}" -f $L.SchedOptName)
        Write-Host ("  7. {0}" -f $L.SchedOptOther)
        Write-Host ("  0. {0}" -f $L.Back)
        if (-not (Test-Interactive)) { Write-Host $L.NoInteract -ForegroundColor Yellow; return }
        $ans = Read-Host $L.Prompt
        switch ($ans) {
            '1' {
                $cfg.enabled = $true
                Save-ScheduleConfig -Config $cfg
                [void](Set-ScheduleTask -Config $cfg -L $L)
            }
            '2' {
                [void](Remove-ScheduleTask -Config $cfg -L $L)
            }
            '3' {
                Write-Host ("  1. {0}" -f $L.SchedFreqs.monthly)
                Write-Host ("  2. {0}" -f $L.SchedFreqs.weekly)
                Write-Host ("  3. {0}" -f $L.SchedFreqs.daily)
                $pick = Read-Host $L.Prompt
                switch ($pick) {
                    '1' { $cfg.frequency = 'monthly' }
                    '2' { $cfg.frequency = 'weekly' }
                    '3' { $cfg.frequency = 'daily' }
                    default { Write-Host $L.Invalid -ForegroundColor Red; continue }
                }
                Save-ScheduleConfig -Config $cfg
            }
            '4' {
                if ($cfg.frequency -eq 'monthly') {
                    Write-Host ("  {0}: 1-31" -f $L.SchedCfgDay)
                    $val = Read-Host $L.Prompt
                    $num = 0
                    if ([int]::TryParse($val, [ref]$num) -and $num -ge 1 -and $num -le 31) {
                        $cfg.day = $num
                        Save-ScheduleConfig -Config $cfg
                    } else { Write-Host $L.Invalid -ForegroundColor Red }
                } elseif ($cfg.frequency -eq 'weekly') {
                    for ($i = 0; $i -le 6; $i++) {
                        Write-Host ("  {0}. {1}" -f $i, $L.SchedWeekdays[[string]$i])
                    }
                    $val = Read-Host $L.Prompt
                    $num = 0
                    if ([int]::TryParse($val, [ref]$num) -and $num -ge 0 -and $num -le 6) {
                        $cfg.weekday = $num
                        Save-ScheduleConfig -Config $cfg
                    } else { Write-Host $L.Invalid -ForegroundColor Red }
                } else {
                    Write-Host $L.SchedNoDay -ForegroundColor Yellow
                }
            }
            '5' {
                $val = Read-Host ("{0} (HH:mm)" -f $L.SchedCfgTime)
                if ($val -match '^\d{1,2}:\d{2}$') {
                    $cfg.time = $val
                    Save-ScheduleConfig -Config $cfg
                } else { Write-Host $L.Invalid -ForegroundColor Red }
            }
            '6' {
                $val = Read-Host ("{0}:" -f $L.SchedCfgTask)
                if (-not [string]::IsNullOrWhiteSpace($val)) {
                    $cfg.taskName = $val.Trim()
                    Save-ScheduleConfig -Config $cfg
                } else { Write-Host $L.Invalid -ForegroundColor Red }
            }
            '7' {
                $val = Read-Host ("{0}? [y/N]" -f $L.SchedCfgOther)
                $cfg.scanOtherUsers = ($val -match '^[yY]')
                Save-ScheduleConfig -Config $cfg
            }
            '0' { return }
            default { Write-Host $L.Invalid -ForegroundColor Red }
        }
    }
}

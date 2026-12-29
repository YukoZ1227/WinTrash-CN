# ════════════════════════ MAIN ════════════════════════

# Chế độ test (Pester): dot-source script để lấy các hàm, không chạy main
if ($env:WINTRASH_TEST -eq '1' -or $MyInvocation.InvocationName -eq '.') { return }

$tagline = 'WinTrash-CN — Windows 残留清理工具 / leftovers scanner & cleaner | MIT License'

function Invoke-OneAction {
    param([hashtable]$L, [string]$Key)
    switch ($Key) {
        'scan'             { if ($Quiet) { Invoke-FlowQuietScan -L $L -Path $QuietPath } else { Invoke-FlowScan -L $L } }
        'gui'              { Show-WinTrashGui -L $L }
        'clean'            { Invoke-FlowClean -L $L }
        'downloads'        { Invoke-FlowDownloads -L $L }
        'temp'             { Invoke-FlowTemp -L $L }
        'restore'          { Invoke-FlowRestore -L $L }
        'schedule'         { Invoke-FlowSchedule -L $L }
        'health'           { Invoke-FlowHealth -L $L }
        'snapshot'         { Invoke-FlowSnapshot -L $L }
        'ram'              { Invoke-FlowRamClean -L $L }
        'license'          { Invoke-FlowLicenseCheck -L $L }
        'devscan'          { Invoke-FlowClean -L $L -DevOnly }
        'install-devradar' { Invoke-FlowInstall -L $L -Package 'devradar' }
        'install-claudefy' { Invoke-FlowInstall -L $L -Package 'claudefy' }
        'clean-resume'     { Invoke-FlowCleanResume -L $L }
        'export'           { Invoke-FlowExport -L $L }
        'ignore-manage'    { Invoke-FlowIgnoreManage -L $L }
        'vendor'           { Invoke-FlowVendor -L $L -Name $Name }
        'audit'            { Invoke-FlowAudit -L $L }
        'space'            { Invoke-FlowSpace -L $L }
        'appx'             { Invoke-FlowAppx -L $L }
        'assoc'            { [void](Invoke-FlowAssoc -L $L) }
        'rules'            { [void](Invoke-FlowVendorRules -L $L) }
        'diagnose'         { [void](Invoke-FlowDiagnose -L $L) }
    }
}

# ---- Chế độ chạy thẳng (-Action): không wizard, không Clear-Host ----
# [B6] -Quiet mà không kèm -Action -> coi như -Action scan (chỉ đọc, JSON ra stdout)
if ($Quiet -and -not $Action) { $Action = 'scan' }
# [v1.8.3] Mặc định mở GUI; -NoGui (hoặc -Role) mới quay lại menu console
if (-not $Action) {
    $wantConsole = $NoGui -or $PSBoundParameters.ContainsKey('Role')
    if (-not $wantConsole) { $Action = 'gui' }
}
if ($Action) {
    if (-not $Language) { $Language = 'zh' }   # [WinTrash-CN] 默认中文
    if (-not $Role) { $Role = 'User' }
    $script:Language = Get-LangCode -Code $Language
    $L = Get-LangTable -Code $script:Language
    if ($Quiet -and $Action -ne 'scan') {
        Write-Host $L.QuietBadAction -ForegroundColor Yellow
        exit 2
    }
    # [E6] 先校验退出码参数，非法一律 exit 2（不污染 stdout）
    $argCheck = Test-QuietFailArgs -FailOn $script:FailOn -Threshold $script:Threshold
    if (-not $argCheck.Valid) {
        [Console]::Error.WriteLine('WinTrash: ' + $argCheck.Message)
        exit 2
    }
    $script:ScanOtherUsers = [bool]$ScanOtherUsers
    if ($Quiet) { Enable-QuietMode }   # [B6] phải tắt tiếng trước mọi thứ khác in ra
    Write-LangFallbackNotice -Code $script:Language -L $L
    if ($Action -eq 'gui') { Show-WinTrashGui -L $L; return }
    Show-Banner -Tagline $tagline
    Show-Spinner -Label $L.Init
    Show-AdminStatusHint -L $L
    Invoke-OneAction -L $L -Key $Action
    # Cửa sổ admin mở riêng cho clean-resume: giữ lại để người dùng đọc kết quả
    if ($Action -eq 'clean-resume' -and (Test-Interactive)) { Read-Host $L.PressEnter | Out-Null }
    # [E6] -Action scan（含 -Quiet）按 -FailOn / -Threshold 返回退出码
    if ($Action -eq 'scan' -and $script:ScanExitCode -ne 0) { exit $script:ScanExitCode }
    return
}

# ---- Không tương tác mà cũng không có -Action: hướng dẫn rồi thoát ----
if (-not (Test-Interactive)) {
    $script:Language = if ($Language) { $Language } else { 'vi' }
    Show-Banner -Tagline $tagline
    Write-Host ('Console non-interactive mode. Usage: .\WinTrash.ps1 -Language vi -Role User -Action scan|clean|temp|restore|downloads|schedule|health|snapshot|ram|license   (languages: ' + ($script:LangOrder -join ' ') + ')')
    return
}

# ---- WIZARD: mỗi bước một màn hình sạch (banner giữ trên đỉnh), có Quay lại ----
function Show-WizardScreen {
    Stop-LeakedSpinner      # dập spinner nền còn sót (nếu có) trước khi vẽ màn mới
    Clear-PendingInput      # nuốt phím Enter bấm thừa để không nhảy màn hình
    Clear-Screen            # xóa viewport + scrollback + con trỏ về (0,0)
    Show-Banner -Tagline $tagline
}

$langChoice = $Language
$roleChoice = $Role

while ($true) {
    # Bước 1: chọn ngôn ngữ
    if (-not $langChoice) {
        Show-WizardScreen
        Write-Host $i18n.vi.ChooseLang -ForegroundColor Cyan
        # [WinTrash-CN][B5] 中文优先（面向国内用户）；菜单项由 $script:LangOrder 数据驱动
        $langIdx = 0
        foreach ($lc in $script:LangOrder) {
            $langIdx++
            $lbl = Get-LangName -Code $lc
            if ($lc -eq 'zh') { Write-Host ('  {0}. {1}' -f $langIdx, $lbl) -ForegroundColor White }
            else { Write-Host ('  {0}. {1}' -f $langIdx, $lbl) }
        }
        $choice = Read-Host '>'
        $pick = 0
        if ([int]::TryParse($choice, [ref]$pick) -and $pick -ge 1 -and $pick -le $script:LangOrder.Count) {
            $langChoice = $script:LangOrder[$pick - 1]
        } else {
            $langChoice = $null
        }
        if (-not $langChoice) { continue }   # gõ sai -> hỏi lại
    }
    $script:Language = Get-LangCode -Code $langChoice
    $L = Get-LangTable -Code $script:Language
    Write-LangFallbackNotice -Code $script:Language -L $L

    # Kiểm tra cập nhật MỘT lần, ngay sau khi chọn ngôn ngữ
    if (-not $script:updateChecked) {
        $script:updateChecked = $true
        if (Test-UpdatePrompt -L $L) {
            # Đã thay file bằng bản mới -> chạy lại chính mình với ngôn ngữ đã chọn
            & $PSCommandPath -Language $langChoice
            return
        }
    }

    # Bước 2: chọn vai trò (0 = quay lại chọn ngôn ngữ)
    if (-not $roleChoice) {
        Show-WizardScreen
        Write-Host $L.ChooseRole -ForegroundColor Cyan
        Write-Host ("  1. {0}" -f $L.RoleUser)
        Write-Host ("  2. {0}" -f $L.RoleDev)
        Write-Host ("  0. {0}" -f $L.Back) -ForegroundColor DarkGray
        $choice = Read-Host '>'
        if ($choice -eq '0') { $langChoice = $null; continue }
        $roleChoice = switch ($choice) { '1' { 'User' } '2' { 'Developer' } default { $null } }
        if (-not $roleChoice) { continue }
    }
    $Role = $roleChoice

    # Bước 3: menu chính (B = đổi ngôn ngữ/vai trò, 0 = thoát)
    $menuItems = [System.Collections.Generic.List[object]]::new()
    $menuItems.Add(@{ Key = 'gui';       Label = $L.MenuGui })
    $menuItems.Add(@{ Key = 'scan';      Label = $L.MenuScan })
    $menuItems.Add(@{ Key = 'clean';     Label = $L.MenuClean })
    $menuItems.Add(@{ Key = 'downloads'; Label = $L.MenuDl })
    $menuItems.Add(@{ Key = 'temp';      Label = $L.MenuTemp })
    $menuItems.Add(@{ Key = 'restore';   Label = $L.MenuRestore })
    $menuItems.Add(@{ Key = 'schedule';  Label = $L.MenuSched })
    $menuItems.Add(@{ Key = 'health';    Label = $L.MenuHealth })
    $menuItems.Add(@{ Key = 'snapshot';  Label = $L.MenuSnapshot })
    $menuItems.Add(@{ Key = 'ram';       Label = $L.MenuRam })
    $menuItems.Add(@{ Key = 'license';   Label = $L.MenuLicense })
    $menuItems.Add(@{ Key = 'export';    Label = $L.MenuExport })
    $menuItems.Add(@{ Key = 'ignore-manage'; Label = $L.MenuIgnore })
    $menuItems.Add(@{ Key = 'space';         Label = $L.MenuSpace })
    $menuItems.Add(@{ Key = 'appx';          Label = $L.MenuAppx })
    $menuItems.Add(@{ Key = 'assoc';         Label = $L.MenuAssoc })
    $menuItems.Add(@{ Key = 'rules';         Label = $L.MenuRulesCheck })
    $menuItems.Add(@{ Key = 'diagnose';      Label = $L.MenuDiagnose })
    if ($Role -eq 'Developer') {
        $menuItems.Add(@{ Key = 'devscan';          Label = $L.MenuDevScan })
        $menuItems.Add(@{ Key = 'install-devradar'; Label = $L.MenuRadar })
        $menuItems.Add(@{ Key = 'install-claudefy'; Label = $L.MenuClaudefy })
    }

    $backToSetup = $false
    while ($true) {
        Show-WizardScreen
        Show-AdminStatusHint -L $L
        Write-Host ('═' * 60) -ForegroundColor Cyan
        Write-Host ("  {0}   [{1} | {2}]" -f $L.MenuTitle, $script:Language.ToUpper(), $Role) -ForegroundColor Cyan
        Write-Host ('═' * 60) -ForegroundColor Cyan
        for ($mi = 0; $mi -lt $menuItems.Count; $mi++) {
            Write-Host ("  {0}. {1}" -f ($mi + 1), $menuItems[$mi].Label)
        }
        Write-Host ("  B. {0}" -f $L.MenuSwitch) -ForegroundColor DarkGray
        Write-Host ("  0. {0}" -f $L.MenuExit)

        $choice = Read-Host $L.Prompt
        if ($choice -eq '0') { return }
        if ($choice -match '^[bB]$') { $roleChoice = $null; $backToSetup = $true; break }
        $sel = 0
        if ([int]::TryParse($choice, [ref]$sel) -and $sel -ge 1 -and $sel -le $menuItems.Count) {
            Show-WizardScreen
            Invoke-OneAction -L $L -Key $menuItems[$sel - 1].Key
            Stop-LeakedSpinner
            Clear-PendingInput
            Read-Host $L.PressEnter | Out-Null
        } else {
            Write-Host $L.Invalid -ForegroundColor Red
            Start-Sleep -Milliseconds 700
        }
    }
    if ($backToSetup) { continue }
}

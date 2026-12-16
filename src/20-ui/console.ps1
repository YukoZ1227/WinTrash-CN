# ════════════════════════ CONSOLE HELPERS ════════════════════════

function Test-Interactive {
    if ($script:QuietMode) { return $false }   # [B6] chế độ im lặng không bao giờ hỏi
    try { return -not [Console]::IsInputRedirected } catch { return $false }
}

$script:spinIdx = 0
function Get-SpinFrame {
    $frames = '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'
    $script:spinIdx++
    return $frames[$script:spinIdx % $frames.Count]
}

# Terminal hiện đại (Windows Terminal, ConEmu, PS7...) hỗ trợ true-color ANSI:
# dùng RGB thật để màu KHÔNG bị theme remap (tránh tích xanh hóa... tím).
# Console cũ fallback về ConsoleColor thường.
$script:ansiOk = [bool]($env:WT_SESSION -or $env:TERM_PROGRAM -or ($env:ConEmuANSI -eq 'ON') -or $PSVersionTable.PSVersion.Major -ge 7)
$script:trueColors = @{
    'Green'    = '0;200;83'
    'Red'      = '239;83;80'
    'Yellow'   = '255;202;40'
    'Cyan'     = '38;198;218'
    'Blue'     = '66;165;245'
    'Gray'     = '189;189;189'
    'DarkGray' = '130;130;130'
    'White'    = '255;255;255'
}

function Get-SeverityColor {
    param([string]$Severity)
    switch ($Severity) {
        'High'   { return [ConsoleColor]::Red }
        'Medium' { return [ConsoleColor]::Yellow }
        default  { return [ConsoleColor]::Blue }
    }
}

function Write-C {
    # Write-Host có màu: true-color ANSI nếu terminal hỗ trợ, ngược lại ConsoleColor
    param([string]$Text, [ConsoleColor]$Color = [ConsoleColor]::Gray, [switch]$NoNewline)
    $colorName = [string]$Color
    if ($script:ansiOk -and $script:trueColors.ContainsKey($colorName)) {
        $e = [char]27
        Write-Host ("{0}[38;2;{1}m{2}{0}[0m" -f $e, $script:trueColors[$colorName], $Text) -NoNewline:$NoNewline
    } else {
        Write-Host $Text -ForegroundColor $Color -NoNewline:$NoNewline
    }
}

function Show-Banner {
    # Banner ASCII chữ to HASOFTWARE - hiển thị khi khởi động
    param([string]$Tagline = '')
    $redirected = $false
    try { $redirected = [Console]::IsOutputRedirected } catch {}
    if ($redirected) {
        Write-Host '=== HASOFTWARE CN ==='   # [WinTrash-CN] 非交互模式也带 CN 标识
        if ($Tagline) { Write-Host $Tagline }
        return
    }
    # Font khối 5 dòng, mỗi chữ 5 cột - ghép bằng code để không sai pixel
    $glyphs = @{
        'H' = @('#   #', '#   #', '#####', '#   #', '#   #')
        'A' = @(' ### ', '#   #', '#####', '#   #', '#   #')
        'S' = @(' ####', '#    ', ' ### ', '    #', '#### ')
        'O' = @(' ### ', '#   #', '#   #', '#   #', ' ### ')
        'F' = @('#####', '#    ', '#### ', '#    ', '#    ')
        'T' = @('#####', '  #  ', '  #  ', '  #  ', '  #  ')
        'W' = @('#   #', '#   #', '# # #', '## ##', '#   #')
        'R' = @('#### ', '#   #', '#### ', '#  # ', '#   #')
        'E' = @('#####', '#    ', '#### ', '#    ', '#####')
        'C' = @(' ####', '#    ', '#    ', '#    ', ' ####')
        'N' = @('#   #', '##  #', '# # #', '#  ##', '#   #')
        ' ' = @('     ', '     ', '     ', '     ', '     ')   # [WinTrash-CN] 空格字形（缺了它 HASOFTWARE CN 会抛 NullArray）
    }
    # [WinTrash-CN] Logo 末尾加 CN 标识；窗口过窄时自动退回只显示 HASOFTWARE
    $text = 'HASOFTWARE CN'
    $needWidth = ($text.Length * 6) + 4
    $consoleWidth = 120
    try { $consoleWidth = [Console]::WindowWidth } catch {}
    if ($consoleWidth -lt $needWidth) { $text = 'HASOFTWARE' }
    Write-Host ''
    for ($row = 0; $row -lt 5; $row++) {
        $line = ''
        foreach ($ch in $text.ToCharArray()) {
            $g = $null
            $key = [string]$ch
            if ($glyphs.ContainsKey($key)) { $g = $glyphs[$key] }
            if ($null -eq $g) { $g = $glyphs[' '] }   # 未知字符按空格处理，绝不抛 NullArray
            $line += $g[$row] + ' '
        }
        $line = $line.Replace('#', [string][char]0x2588)   # khối đặc █
        # Gradient cyan -> xanh lá theo từng dòng
        $rgb = switch ($row) {
            0 { '0;229;255' } 1 { '0;216;212' } 2 { '0;204;170' } 3 { '0;202;125' } default { '0;200;83' }
        }
        if ($script:ansiOk) {
            $e = [char]27
            Write-Host ("  {0}[38;2;{1}m{2}{0}[0m" -f $e, $rgb, $line)
        } else {
            Write-Host ('  ' + $line) -ForegroundColor Cyan
        }
    }
    if ($Tagline) {
        Write-C ('  ' + $Tagline) -Color DarkGray
        Write-Host ''
    }
    Write-Host ''
}

function Write-StatusLine {
    # In dòng trạng thái đè tại chỗ (kiểu npm/cargo) - KHÔNG dùng Write-Progress
    # -Persist: dòng chốt (giữ lại + xuống dòng). Khi output bị redirect (pipeline/CI):
    # các frame spinner bị bỏ qua, chỉ in dòng chốt để log sạch.
    param([string]$Text, [ConsoleColor]$Color = [ConsoleColor]::DarkGray, [switch]$Persist)
    if ($env:WINTRASH_GUI -eq '1') { return }
    $redirected = $false
    try { $redirected = [Console]::IsOutputRedirected } catch {}
    if ($redirected) {
        if ($Persist -and $Text) { Write-Host $Text -ForegroundColor $Color }
        return
    }
    $w = 120
    try { $w = [Console]::WindowWidth - 1 } catch {}
    if ($Text.Length -gt $w) { $Text = $Text.Substring(0, $w - 1) + '…' }
    Write-Host "`r" -NoNewline
    Write-C ($Text.PadRight($w)) -Color $Color -NoNewline
    if ($Persist) { Write-Host '' }
}

$script:scanStatus = $null        # hashtable đồng bộ chia sẻ với luồng spinner nền
$script:activeSpinner = $null     # handle spinner đang chạy (để dọn khi có sự cố)

function Clear-Screen {
    # Xóa TRIỆT ĐỂ màn hình: viewport + scrollback (ESC[3J) + đưa con trỏ về (0,0).
    # Clear-Host thường chỉ xóa viewport -> đuôi log cũ vẫn lộ ra khi vẽ đè.
    if ($script:ansiOk) {
        $e = [char]27
        [Console]::Write("$e[2J$e[3J$e[H")
    }
    try { [Console]::Clear() } catch { Clear-Host }
    try { [Console]::SetCursorPosition(0, 0) } catch {}
}

function Clear-PendingInput {
    # Nuốt các phím bấm thừa còn nằm trong buffer (Enter bấm liên tục khi đang dọn...)
    # để chúng không "tự trả lời" các prompt kế tiếp làm nhảy màn hình
    try { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } } catch {}
}

function Start-ScanSpinner {
    <# Spinner chạy trên RUNSPACE NỀN riêng - quay đều 80ms/frame kể cả khi
       luồng chính đang bận quét (hết cảnh spinner đứng hình ở module lâu).
       Luồng nền là NGƯỜI GHI DUY NHẤT của dòng trạng thái; luồng chính chỉ
       cập nhật text qua hashtable đồng bộ. Trả về handle để Stop. #>
    param([string]$Text)
    if ($env:WINTRASH_GUI -eq '1') { return $null }
    if ($script:QuietMode) { return $null }   # [B6] spinner ghi thẳng console, che Write-Host không được
    $redirected = $false
    try { $redirected = [Console]::IsOutputRedirected } catch {}
    if ($redirected) { return $null }   # pipeline/CI: không animation

    $hash = [hashtable]::Synchronized(@{ Active = $true; Text = $Text; Prefix = $Text; Suspend = $false; Suspended = $false })
    $script:scanStatus = $hash
    $width = 120
    try { $width = [Console]::WindowWidth - 1 } catch {}

    $ps = [PowerShell]::Create()
    [void]$ps.AddScript({
        param($h, $width, $ansiOk)
        $frames = '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'
        $e = [char]27
        $i = 0
        while ($h.Active) {
            # Handshake "tạm ngưng": luồng chính cần in dòng kết quả -> spinner
            # tự xóa dòng của mình, báo Suspended rồi đứng chờ (không ghi gì)
            if ($h.Suspend) {
                if (-not $h.Suspended) {
                    [Console]::Write("`r" + (' ' * $width) + "`r")
                    $h.Suspended = $true
                }
                Start-Sleep -Milliseconds 15
                continue
            }
            $h.Suspended = $false
            $line = '{0} {1}' -f $frames[$i % $frames.Count], [string]$h.Text
            if ($line.Length -gt $width) { $line = $line.Substring(0, $width - 1) + [char]0x2026 }
            $line = $line.PadRight($width)
            if ($ansiOk) { [Console]::Write("`r$e[38;2;38;198;218m$line$e[0m") }
            else { [Console]::Write("`r$line") }
            $i++
            Start-Sleep -Milliseconds 80
        }
        # Tự dọn dòng của mình trước khi kết thúc -> không race với luồng chính
        [Console]::Write("`r" + (' ' * $width) + "`r")
    }).AddArgument($hash).AddArgument($width).AddArgument($script:ansiOk)
    $async = $ps.BeginInvoke()
    $handle = @{ PS = $ps; Async = $async; Hash = $hash }
    $script:activeSpinner = $handle
    return $handle
}

function Stop-ScanSpinner {
    param($Handle)
    $script:scanStatus = $null
    $script:activeSpinner = $null
    if ($null -eq $Handle) { return }
    $Handle.Hash.Active = $false
    # Chờ luồng nền vẽ xong frame cuối + tự xóa dòng rồi mới trả quyền ghi console
    [void]$Handle.Async.AsyncWaitHandle.WaitOne(1000)
    try { $Handle.PS.EndInvoke($Handle.Async) } catch {}
    $Handle.PS.Dispose()
}

function Stop-LeakedSpinner {
    # Lưới an toàn: nếu spinner nền còn sống sót (module ném lỗi giữa chừng...)
    # thì dập nó trước khi vẽ màn hình mới - tránh 2 luồng ghi console chồng nhau
    if ($script:activeSpinner) { Stop-ScanSpinner -Handle $script:activeSpinner }
}

function Invoke-WithSpinnerPaused {
    # In output qua "cửa sổ nhường": yêu cầu spinner nền tạm ngưng + xóa dòng,
    # chờ nó xác nhận, chạy $Body (in các dòng persist), rồi cho spinner chạy tiếp
    param($Handle, [scriptblock]$Body)
    if ($null -eq $Handle) { & $Body; return }
    $Handle.Hash.Suspend = $true
    $deadline = [datetime]::Now.AddMilliseconds(500)
    while (-not $Handle.Hash.Suspended -and [datetime]::Now -lt $deadline) { Start-Sleep -Milliseconds 10 }
    try { & $Body } finally { $Handle.Hash.Suspend = $false }
}

function Show-Spinner {
    # Spinner ngắn mang tính khởi động (cosmetic)
    param([string]$Label, [int]$Cycles = 8)
    if ($script:QuietMode) { return }   # [B6] không vẽ animation khởi động
    $frames = '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'
    for ($n = 0; $n -lt $Cycles; $n++) {
        Write-Host "`r" -NoNewline
        Write-C ("{0} {1}..." -f $frames[$n % $frames.Count], $Label) -Color Cyan -NoNewline
        Start-Sleep -Milliseconds 70
    }
    Write-Host "`r" -NoNewline
    Write-C ("√ {0}    " -f $Label) -Color Green
}

function Invoke-WithSpinner {
    # Chạy lệnh ngoài (npm/npx) với spinner động; output ghi ra file log
    param([string]$CommandLine, [string]$Label, [string]$LogFile)
    $frames = '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '⠦', '⠧', '⠇', '⠏'
    $proc = Start-Process -FilePath 'cmd.exe' -ArgumentList ('/c ' + $CommandLine + ' > "' + $LogFile + '" 2>&1') -PassThru -WindowStyle Hidden
    $n = 0
    while (-not $proc.HasExited) {
        Write-Host ("`r{0} {1}... " -f $frames[$n % $frames.Count], $Label) -NoNewline -ForegroundColor Cyan
        Start-Sleep -Milliseconds 120
        $n++
    }
    Write-Host ("`r" + (' ' * ([Console]::WindowWidth - 1)) + "`r") -NoNewline
    return $proc.ExitCode
}

function Show-CheckboxMenu {
    <# Danh sách checkbox tương tác: trả về mảng index các mục được chọn.
       ↑/↓ di chuyển, Space chọn, A chọn hết, N bỏ hết, Enter xác nhận, Esc hủy #>
    param(
        [string[]]$Labels,
        [string]$Title,
        [string]$Help,
        [string[]]$Severities,   # tùy chọn: cột mức độ tô màu (High đỏ / Medium vàng / Info xanh dương)
        [switch]$AllowIgnore     # cho phép phím I: ẩn mục vĩnh viễn (ghi vào wintrash.ignore.json)
    )
    $script:pickerIgnored = @()
    if (-not (Test-Interactive)) { return $null }
    $count = $Labels.Count
    if ($count -eq 0) { return @() }

    $checked = New-Object bool[] $count
    $ignoredFlag = New-Object bool[] $count
    $hasSev = ($null -ne $Severities -and $Severities.Count -eq $count)
    $sevFilters = @($null, 'High', 'Medium', 'Info')   # phím F xoay vòng
    $filterIdx = 0
    $cursor = 0
    $offset = 0
    $winH = [Math]::Max(5, [Console]::WindowHeight - 10)
    $width = [Console]::WindowWidth - 1
    $sevColWidth = if ($hasSev) { 7 } else { 0 }   # 'Medium' + 1 space

    # ---- Các hàm vẽ cục bộ: KHÔNG BAO GIỜ xuống dòng -> không bao giờ cuộn màn hình ----
    function Get-PickerView {
        $filter = $sevFilters[$filterIdx]
        $v = [System.Collections.Generic.List[int]]::new()
        for ($j = 0; $j -lt $count; $j++) {
            if ($ignoredFlag[$j]) { continue }
            if ($hasSev -and $filter -and $Severities[$j] -ne $filter) { continue }
            $v.Add($j)
        }
        return , $v
    }
    function Draw-PickerRow {
        param([int]$RowVisual)
        if ($RowVisual -lt 0 -or $RowVisual -ge $winH) { return }
        [Console]::SetCursorPosition(0, $top + $RowVisual)
        $vIdx = $offset + $RowVisual
        if ($vIdx -ge $view.Count) {
            Write-Host (' ' * $width) -NoNewline
            return
        }
        $idx = $view[$vIdx]
        $mark = if ($checked[$idx]) { '[x]' } else { '[ ]' }
        $ptr = if ($vIdx -eq $cursor) { '>' } else { ' ' }
        $stateColor = if ($vIdx -eq $cursor) { [ConsoleColor]::White } elseif ($checked[$idx]) { [ConsoleColor]::Green } else { [ConsoleColor]::Gray }
        $markColor = if ($checked[$idx]) { [ConsoleColor]::Green } else { $stateColor }
        $labelMax = $width - 7 - $sevColWidth
        $label = $Labels[$idx]
        if ($label.Length -gt $labelMax) { $label = $label.Substring(0, $labelMax - 1) + '…' }
        Write-C (' {0} ' -f $ptr) -Color Cyan -NoNewline
        Write-C $mark -Color $markColor -NoNewline
        Write-Host ' ' -NoNewline
        if ($hasSev) {
            Write-C ('{0,-6} ' -f $Severities[$idx]) -Color (Get-SeverityColor -Severity $Severities[$idx]) -NoNewline
        }
        Write-C $label -Color $stateColor -NoNewline
        $used = 7 + $sevColWidth + $label.Length
        if ($used -lt $width) { Write-Host (' ' * ($width - $used)) -NoNewline }
    }
    function Draw-PickerStatus {
        [Console]::SetCursorPosition(0, $top + $winH)
        $selCount = @($checked | Where-Object { $_ }).Count
        $ignCount = @($ignoredFlag | Where-Object { $_ }).Count
        $filter = $sevFilters[$filterIdx]
        $filterText = if ($filter) { " | F:$filter" } else { '' }
        $ignText = if ($ignCount -gt 0) { " | I:$ignCount" } else { '' }
        $status = ' {0}/{1} | √ {2}{3}{4}' -f ([Math]::Min($cursor + 1, $view.Count)), $view.Count, $selCount, $filterText, $ignText
        if ($status.Length -gt $width) { $status = $status.Substring(0, $width) }
        Write-C ($status.PadRight($width)) -Color Cyan -NoNewline
    }
    function Draw-PickerAll {
        for ($r = 0; $r -lt $winH; $r++) { Draw-PickerRow -RowVisual $r }
        Draw-PickerStatus
    }

    Write-Host ''
    Write-Host $Title -ForegroundColor Cyan
    Write-Host $Help -ForegroundColor DarkGray
    # Dành sẵn vùng vẽ cố định (cuộn buffer đúng MỘT lần tại đây) - từ đó về sau
    # mọi thao tác chỉ vẽ đè tại chỗ, màn hình đứng yên tuyệt đối
    for ($r = 0; $r -le $winH; $r++) { Write-Host '' }
    $top = [Console]::CursorTop - ($winH + 1)

    $view = Get-PickerView
    $prevCursorVisible = $true
    try { $prevCursorVisible = [Console]::CursorVisible } catch {}
    try {
        try { [Console]::CursorVisible = $false } catch {}   # ẩn con trỏ nháy khi tương tác
        Draw-PickerAll

        while ($true) {
            $key = [Console]::ReadKey($true)
            $oldCursor = $cursor
            $needFull = $false
            $rebuild = $false
            $touchRow = $false

            switch ($key.Key) {
                'UpArrow'   { if ($cursor -gt 0) { $cursor-- } else { $cursor = [Math]::Max(0, $view.Count - 1) } }
                'DownArrow' { if ($cursor -lt $view.Count - 1) { $cursor++ } else { $cursor = 0 } }
                'PageUp'    { $cursor = [Math]::Max(0, $cursor - $winH) }
                'PageDown'  { $cursor = [Math]::Min([Math]::Max(0, $view.Count - 1), $cursor + $winH) }
                'Home'      { $cursor = 0 }
                'End'       { $cursor = [Math]::Max(0, $view.Count - 1) }
                'Spacebar'  {
                    if ($view.Count -gt 0) {
                        $orig = $view[$cursor]
                        $checked[$orig] = -not $checked[$orig]
                        $touchRow = $true
                    }
                }
                'A'         { foreach ($orig in $view) { $checked[$orig] = $true }; $needFull = $true }
                'N'         { foreach ($orig in $view) { $checked[$orig] = $false }; $needFull = $true }
                'F'         { if ($hasSev) { $filterIdx = ($filterIdx + 1) % $sevFilters.Count; $cursor = 0; $offset = 0; $rebuild = $true } }
                'I'         {
                    if ($AllowIgnore -and $view.Count -gt 0) {
                        $orig = $view[$cursor]
                        $ignoredFlag[$orig] = $true
                        $checked[$orig] = $false
                        $rebuild = $true
                    }
                }
                'Enter'     {
                    $result = [System.Collections.Generic.List[int]]::new()
                    $ign = [System.Collections.Generic.List[int]]::new()
                    for ($j = 0; $j -lt $count; $j++) {
                        if ($checked[$j]) { $result.Add($j) }
                        if ($ignoredFlag[$j]) { $ign.Add($j) }
                    }
                    $script:pickerIgnored = $ign.ToArray()
                    # Bọc dấu phẩy: mảng RỖNG trả thẳng sẽ bị pipeline unwrap thành $null
                    # -> caller nhầm với sentinel "console không tương tác" (return $null ở trên)
                    return , $result.ToArray()
                }
                'Escape'    {
                    $ign = [System.Collections.Generic.List[int]]::new()
                    for ($j = 0; $j -lt $count; $j++) { if ($ignoredFlag[$j]) { $ign.Add($j) } }
                    $script:pickerIgnored = $ign.ToArray()
                    return , @()
                }
            }

            if ($rebuild) {
                $view = Get-PickerView
                if ($view.Count -eq 0 -and $sevFilters[$filterIdx]) { $filterIdx = 0; $view = Get-PickerView }
                if ($cursor -ge $view.Count) { $cursor = [Math]::Max(0, $view.Count - 1) }
                $needFull = $true
            }
            # Cuộn cửa sổ khi con trỏ chạm mép -> phải vẽ lại cả khung
            if ($view.Count -gt 0) {
                if ($cursor -lt $offset) { $offset = $cursor; $needFull = $true }
                elseif ($cursor -ge $offset + $winH) { $offset = $cursor - $winH + 1; $needFull = $true }
            }

            if ($needFull) {
                Draw-PickerAll
            } elseif ($touchRow) {
                # Space: chỉ vẽ lại đúng 1 dòng + thanh trạng thái
                Draw-PickerRow -RowVisual ($cursor - $offset)
                Draw-PickerStatus
            } elseif ($cursor -ne $oldCursor) {
                # Di chuyển trong cùng trang: chỉ vẽ lại 2 dòng (cũ + mới)
                Draw-PickerRow -RowVisual ($oldCursor - $offset)
                Draw-PickerRow -RowVisual ($cursor - $offset)
                Draw-PickerStatus
            }
        }
    }
    finally {
        try { [Console]::CursorVisible = $prevCursorVisible } catch {}
        try {
            [Console]::SetCursorPosition(0, [Math]::Min($top + $winH, [Console]::BufferHeight - 1))
            Write-Host ''
        } catch {}
    }
}


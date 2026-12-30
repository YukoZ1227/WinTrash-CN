# Pester 5 tests cho các hàm thuần túy của WinTrash.ps1
# Chạy: Invoke-Pester -Path tests\
# Cơ chế: đặt WINTRASH_TEST=1 rồi dot-source script -> chỉ nạp hàm, không chạy main.

BeforeAll {
    $env:WINTRASH_TEST = '1'
    . (Join-Path $PSScriptRoot '..\WinTrash.ps1')
    # Pester 6: dot-source 在 BeforeAll 子作用域执行，裸变量 $i18n 不会进入脚本作用域，
    # 显式提升到 $script: 供所有 It 读取（Pester 5 / minipester 下同样安全）。
    $script:i18n = $i18n
}

AfterAll {
    [System.Environment]::SetEnvironmentVariable('WINTRASH_TEST', $null)
}

Describe 'Remove-Diacritics' {
    It 'bỏ dấu tiếng Việt: Cốc Cốc -> Coc Coc' {
        Remove-Diacritics -Text 'Cốc Cốc' | Should -Be 'Coc Coc'
    }
    It 'xử lý chữ đ/Đ' {
        Remove-Diacritics -Text 'Đường dẫn' | Should -Be 'Duong dan'
    }
    It 'giữ nguyên chuỗi ASCII' {
        Remove-Diacritics -Text 'Hello World 123' | Should -Be 'Hello World 123'
    }
}

Describe 'Get-NameTokens' {
    It 'tách token và lowercase' {
        Get-NameTokens -Text 'Adobe Photoshop 2025' | Should -Contain 'adobe'
        Get-NameTokens -Text 'Adobe Photoshop 2025' | Should -Contain 'photoshop'
    }
    It 'loại stop-words' {
        Get-NameTokens -Text 'The Software Company Inc' | Should -Not -Contain 'the'
        Get-NameTokens -Text 'The Software Company Inc' | Should -Not -Contain 'software'
    }
    It 'bỏ dấu trước khi tách: Cốc Cốc -> coc' {
        Get-NameTokens -Text 'Cốc Cốc' | Should -Contain 'coc'
    }
    It 'chuỗi rỗng trả về mảng rỗng' {
        @(Get-NameTokens -Text '') | Should -HaveCount 0
    }
}

Describe 'Resolve-CommandPath' {
    It 'đường dẫn có nháy kép + tham số' {
        Resolve-CommandPath -CommandLine '"C:\Program Files\App\app.exe" --flag' |
            Should -Be 'C:\Program Files\App\app.exe'
    }
    It 'đường dẫn thật không nháy (cmd.exe có thật)' {
        $result = Resolve-CommandPath -CommandLine "$env:SystemRoot\System32\cmd.exe /c echo hi"
        $result | Should -Be "$env:SystemRoot\System32\cmd.exe"
    }
    It 'không sập với nháy kép giữa lệnh (bug cmd /c "rmdir")' {
        { Resolve-CommandPath -CommandLine 'C:\App\run.exe \c "rmdir \S \Q C:\x"' } | Should -Not -Throw
    }
    It 'đường dẫn không nháy có dấu cách, exe đã mất -> bắt theo đuôi .exe' {
        Resolve-CommandPath -CommandLine 'C:\Program Files\Gone App\gone.exe %1' |
            Should -Be 'C:\Program Files\Gone App\gone.exe'
    }
    It 'chuỗi rỗng trả về null' {
        Resolve-CommandPath -CommandLine '' | Should -BeNullOrEmpty
    }
}

Describe 'Test-ExeMissing' {
    It 'file có thật -> false' {
        Test-ExeMissing -ExePath "$env:SystemRoot\System32\cmd.exe" | Should -BeFalse
    }
    It 'file không tồn tại -> true' {
        Test-ExeMissing -ExePath 'C:\definitely\not\here\ghost.exe' | Should -BeTrue
    }
    It 'đường dẫn chứa ký tự bất hợp lệ -> false (không báo nhầm)' {
        Test-ExeMissing -ExePath 'C:\App\x.exe \c "rm"' | Should -BeFalse
    }
    It 'chuỗi rỗng -> false' {
        Test-ExeMissing -ExePath '' | Should -BeFalse
    }
}

Describe 'ConvertTo-RegExePath' {
    It 'HKLM: -> HKEY_LOCAL_MACHINE' {
        ConvertTo-RegExePath -PSPath 'HKLM:\SOFTWARE\Test' | Should -Be 'HKEY_LOCAL_MACHINE\SOFTWARE\Test'
    }
    It 'HKCU: -> HKEY_CURRENT_USER' {
        ConvertTo-RegExePath -PSPath 'HKCU:\Environment' | Should -Be 'HKEY_CURRENT_USER\Environment'
    }
    It 'bóc prefix Registry::' {
        ConvertTo-RegExePath -PSPath 'Registry::HKEY_CLASSES_ROOT\zax' | Should -Be 'HKEY_CLASSES_ROOT\zax'
    }
    It 'bóc prefix Microsoft.PowerShell.Core' {
        ConvertTo-RegExePath -PSPath 'Microsoft.PowerShell.Core\Registry::HKEY_LOCAL_MACHINE\X' |
            Should -Be 'HKEY_LOCAL_MACHINE\X'
    }
}

Describe 'Get-FindingId' {
    It 'sinh ID ổn định Category|Name|Target' {
        $f = [PSCustomObject]@{ Category = 'Path'; Name = 'User #3'; Target = 'C:\x' }
        Get-FindingId $f | Should -Be 'Path|User #3|C:\x'
    }
}

Describe 'Get-SeverityColor' {
    It 'High -> Red'    { Get-SeverityColor -Severity 'High'   | Should -Be ([ConsoleColor]::Red) }
    It 'Medium -> Yellow' { Get-SeverityColor -Severity 'Medium' | Should -Be ([ConsoleColor]::Yellow) }
    It 'Info -> Blue'   { Get-SeverityColor -Severity 'Info'   | Should -Be ([ConsoleColor]::Blue) }
}

Describe 'Get-ChangelogForUpdate' {
    BeforeAll {
        $sampleMd = @"
# Changelog

## [1.3.0] - 2026-07-09

### Thêm
- **Quét Docker**: phát hiện tàn dư Docker Desktop.

## [1.2.2] - 2026-07-07

### Sửa
- **Lỗi X**: đã sửa xong.

## [1.0.0] - 2026-07-06

Phiên bản đầu tiên.
"@
    }
    It 'chỉ lấy các bản trong khoảng (Current, Remote]' {
        $r = @(Get-ChangelogForUpdate -Markdown $sampleMd -Current ([version]'1.2.2') -Remote ([version]'1.3.0'))
        ($r -join "`n") | Should -Match '\[1\.3\.0\]'
        ($r -join "`n") | Should -Not -Match '\[1\.2\.2\]'
        ($r -join "`n") | Should -Not -Match '\[1\.0\.0\]'
    }
    It 'gộp đủ các bản khi người dùng nhảy cóc nhiều phiên bản' {
        $r = @(Get-ChangelogForUpdate -Markdown $sampleMd -Current ([version]'1.0.0') -Remote ([version]'1.3.0'))
        ($r -join "`n") | Should -Match '\[1\.3\.0\]'
        ($r -join "`n") | Should -Match '\[1\.2\.2\]'
        ($r -join "`n") | Should -Not -Match '\[1\.0\.0\]'
    }
    It 'bỏ markdown đậm ** nhưng giữ nội dung' {
        $r = @(Get-ChangelogForUpdate -Markdown $sampleMd -Current ([version]'1.2.2') -Remote ([version]'1.3.0'))
        ($r -join "`n") | Should -Not -Match '\*\*'
        ($r -join "`n") | Should -Match 'Quét Docker'
        ($r -join "`n") | Should -Match 'Thêm:'
    }
    It 'markdown rỗng/null -> danh sách rỗng, không ném lỗi' {
        @(Get-ChangelogForUpdate -Markdown '' -Current ([version]'1.0') -Remote ([version]'2.0')) | Should -HaveCount 0
        @(Get-ChangelogForUpdate -Markdown $null -Current ([version]'1.0') -Remote ([version]'2.0')) | Should -HaveCount 0
    }
    It 'header phiên bản không hợp lệ thì bỏ qua, không sập' {
        $bad = "## [abc] - hỏng`n- dòng rác`n## [2.0.0]`n- dòng thật"
        $r = @(Get-ChangelogForUpdate -Markdown $bad -Current ([version]'1.0') -Remote ([version]'2.0.0'))
        ($r -join "`n") | Should -Match 'dòng thật'
        ($r -join "`n") | Should -Not -Match 'dòng rác'
    }
    It 'section ## không phải phiên bản đặt SAU bản được chọn không lọt vào notes' {
        $md2 = "## [1.5.0]`n- muc moi`n## [Unreleased]`n- chua phat hanh`n## Ghi chu`n- linh tinh"
        $r = @(Get-ChangelogForUpdate -Markdown $md2 -Current ([version]'1.0') -Remote ([version]'2.0'))
        ($r -join "`n") | Should -Match 'muc moi'
        ($r -join "`n") | Should -Not -Match 'chua phat hanh'
        ($r -join "`n") | Should -Not -Match 'linh tinh'
    }
    It 'dòng link-reference kiểu keep-a-changelog bị loại' {
        $md3 = "## [1.5.0]`n- muc moi`n[1.5.0]: https://example.com/diff"
        $r = @(Get-ChangelogForUpdate -Markdown $md3 -Current ([version]'1.0') -Remote ([version]'2.0'))
        ($r -join "`n") | Should -Not -Match 'example.com'
    }
    It 'VERSION 2 thành phần vẫn khớp header 3 thành phần (1.4 vs [1.4.0])' {
        $md4 = "## [1.4.0]`n- noi dung ban moi"
        $r = @(Get-ChangelogForUpdate -Markdown $md4 -Current ([version]'1.3.0') -Remote ([version]'1.4'))
        ($r -join "`n") | Should -Match 'noi dung ban moi'
    }
}

Describe 'ConvertTo-PaddedVersion' {
    It 'đủ 4 thành phần, thiếu điền 0' {
        ConvertTo-PaddedVersion ([version]'1.4') | Should -Be ([version]'1.4.0.0')
        ConvertTo-PaddedVersion ([version]'1.4.0') | Should -Be ([version]'1.4.0.0')
        ConvertTo-PaddedVersion ([version]'2.0.1.7') | Should -Be ([version]'2.0.1.7')
    }
    It '1.4 và 1.4.0 so sánh bằng nhau sau chuẩn hóa' {
        (ConvertTo-PaddedVersion ([version]'1.4')) -eq (ConvertTo-PaddedVersion ([version]'1.4.0')) | Should -BeTrue
    }
}

Describe 'Danh sách module quét' {
    It 'có đúng 22 module, gồm Docker / WSL / BrowserExt / CnVendor / ShellExt / NetConfig' {
        @($scanModules).Count | Should -Be 22
        @($scanModules | ForEach-Object { $_.Name }) | Should -Contain 'Docker'
        @($scanModules | ForEach-Object { $_.Name }) | Should -Contain 'WSL'
        @($scanModules | ForEach-Object { $_.Name }) | Should -Contain 'BrowserExt'
        @($scanModules | ForEach-Object { $_.Name }) | Should -Contain 'CnVendor'
        @($scanModules | ForEach-Object { $_.Name }) | Should -Contain 'ShellExt'
        @($scanModules | ForEach-Object { $_.Name }) | Should -Contain 'NetConfig'
    }
}

Describe 'Select-RamAppCandidates' {
    It 'chỉ lấy tiến trình có cửa sổ, loại shell/console-host và chính mình' {
        $procs = @(
            [PSCustomObject]@{ Id = 100; ProcessName = 'notepad';         MainWindowHandle = [IntPtr]123 },
            [PSCustomObject]@{ Id = 101; ProcessName = 'chrome';          MainWindowHandle = [IntPtr]456 },
            [PSCustomObject]@{ Id = 102; ProcessName = 'svchost';         MainWindowHandle = [IntPtr]::Zero },
            [PSCustomObject]@{ Id = 103; ProcessName = 'explorer';        MainWindowHandle = [IntPtr]789 },
            [PSCustomObject]@{ Id = 104; ProcessName = 'WindowsTerminal'; MainWindowHandle = [IntPtr]11 },
            [PSCustomObject]@{ Id = 105; ProcessName = 'paint';           MainWindowHandle = [IntPtr]::Zero },
            [PSCustomObject]@{ Id = 999; ProcessName = 'code';            MainWindowHandle = [IntPtr]22 }
        )
        $r = @(Select-RamAppCandidates -Processes $procs -SelfId 999)
        @($r | ForEach-Object { $_.Id }) | Should -Be @(100, 101)
    }
    It 'danh sách rỗng không ném lỗi' {
        @(Select-RamAppCandidates -Processes @() -SelfId 1) | Should -HaveCount 0
    }
}

Describe 'Bảng i18n' {
    It '7 ngôn ngữ có cùng tập khóa chuỗi (không được thiếu chuỗi ở ngôn ngữ nào)' {
        $viKeys = (@($i18n.vi.Keys) | Sort-Object) -join ','
        foreach ($lang in 'en', 'zh', 'ru', 'ja', 'ko', 'zh-TW') {
            (@($i18n[$lang].Keys) | Sort-Object) -join ',' | Should -Be $viKeys -Because "ngôn ngữ '$lang' phải đủ khóa như 'vi'"
        }
    }
    It 'mọi ngôn ngữ khai báo trong LangOrder đều có bảng i18n' {
        @($script:LangOrder).Count | Should -Be 7
        foreach ($lang in $script:LangOrder) {
            $i18n.ContainsKey($lang) | Should -BeTrue -Because "thiếu bảng i18n cho '$lang'"
        }
    }
    It 'Get-LangTable trả về đủ khóa cho mọi ngôn ngữ' {
        $enKeys = (@($i18n.en.Keys) | Sort-Object) -join ','
        foreach ($lang in $script:LangOrder) {
            $t = Get-LangTable -Code $lang
            (@($t.Keys) | Sort-Object) -join ',' | Should -Be $enKeys -Because "bảng đã chuẩn hoá của '$lang' phải đủ khóa như 'en'"
        }
    }
    It 'Get-LangCode chuẩn hoá mã ngôn ngữ' {
        Get-LangCode -Code 'zh-tw' | Should -Be 'zh-TW'
        Get-LangCode -Code 'zh_Hant' | Should -Be 'zh-TW'
        Get-LangCode -Code 'ja-JP' | Should -Be 'ja'
        Get-LangCode -Code 'ko-KR' | Should -Be 'ko'
        Get-LangCode -Code 'zh-cn' | Should -Be 'zh'
    }
}

Describe 'Limit-LicText' {
    It 'chuỗi ngắn giữ nguyên' {
        Limit-LicText -Text 'hello' | Should -Be 'hello'
    }
    It 'gộp khoảng trắng thừa và trim' {
        Limit-LicText -Text "  a`t`tb   c  " | Should -Be 'a b c'
    }
    It 'cắt chuỗi dài kèm dấu …' {
        $r = Limit-LicText -Text ('x' * 200) -Max 50
        $r.Length | Should -Be 50
        $r | Should -Match '…$'
    }
}

Describe 'Test-LicKms38' {
    BeforeAll {
        function New-KmsProduct([double]$Minutes) {
            [PSCustomObject]@{
                Name = 'Windows(R), Professional edition'
                LicenseStatus = 1
                Description = 'Windows(R) Operating System, VOLUME_KMSCLIENT channel'
                GracePeriodRemaining = $Minutes
            }
        }
    }
    It 'không có giấy phép KMS nào -> hợp lệ' {
        (Test-LicKms38 -Products @()).Bad | Should -BeFalse
    }
    It 'giấy phép Retail (không phải KMSCLIENT) -> hợp lệ' {
        $p = [PSCustomObject]@{ Name = 'Windows(R), Pro'; LicenseStatus = 1
            Description = 'Windows(R) Operating System, RETAIL channel'; GracePeriodRemaining = 0 }
        (Test-LicKms38 -Products @($p)).Bad | Should -BeFalse
    }
    It 'hạn KMS 180 ngày chuẩn -> hợp lệ' {
        (Test-LicKms38 -Products @(New-KmsProduct 259200)).Bad | Should -BeFalse
    }
    It 'hạn KMS đẩy tới ~2038 -> phát hiện KMS38' {
        (Test-LicKms38 -Products @(New-KmsProduct 6300000)).Bad | Should -BeTrue
    }
    It 'kích hoạt vĩnh viễn trên kênh KMS -> không hợp lệ (TSforge)' {
        (Test-LicKms38 -Products @(New-KmsProduct 0)).Bad | Should -BeTrue
    }
}

Describe 'Test-LicChannelBios' {
    BeforeAll {
        function New-OsProduct([string]$Channel, [string]$Desc) {
            [PSCustomObject]@{ Name = 'Windows(R), Professional edition'; LicenseStatus = 1
                ProductKeyChannel = $Channel; Description = $Desc }
        }
        $svcWithOem = [PSCustomObject]@{
            OA3xOriginalProductKey = 'XXXXX-XXXXX-XXXXX-XXXXX-XXXXX'
            OA3xOriginalProductKeyDescription = 'Win 11 RTM Core OEM:DM'
        }
        $svcNoOem = [PSCustomObject]@{ OA3xOriginalProductKey = ''; OA3xOriginalProductKeyDescription = '' }
    }
    It 'BIOS có key OEM nhưng kích hoạt kênh Volume -> không hợp lệ' {
        $os = New-OsProduct 'Volume:GVLK' 'Windows(R) Operating System, VOLUME_KMSCLIENT channel'
        (Test-LicChannelBios -Products @($os) -Service $svcWithOem -PartOfDomain $false).Bad | Should -BeTrue
    }
    It 'kênh Volume trên máy ngoài domain -> không hợp lệ' {
        $os = New-OsProduct 'Volume:GVLK' 'Windows(R) Operating System, VOLUME_KMSCLIENT channel'
        (Test-LicChannelBios -Products @($os) -Service $svcNoOem -PartOfDomain $false).Bad | Should -BeTrue
    }
    It 'kênh Volume trong domain công ty -> hợp lệ' {
        $os = New-OsProduct 'Volume:GVLK' 'Windows(R) Operating System, VOLUME_KMSCLIENT channel'
        (Test-LicChannelBios -Products @($os) -Service $svcNoOem -PartOfDomain $true).Bad | Should -BeFalse
    }
    It 'kênh Retail không BIOS key -> hợp lệ' {
        $os = New-OsProduct 'Retail' 'Windows(R) Operating System, RETAIL channel'
        (Test-LicChannelBios -Products @($os) -Service $svcNoOem -PartOfDomain $false).Bad | Should -BeFalse
    }
    It 'kênh OEM khớp BIOS key -> hợp lệ' {
        $os = New-OsProduct 'OEM:DM' 'Windows(R) Operating System, OEM_DM channel'
        (Test-LicChannelBios -Products @($os) -Service $svcWithOem -PartOfDomain $false).Bad | Should -BeFalse
    }
    It 'thiếu ProductKeyChannel -> rơi về đọc kênh từ Description' {
        $os = [PSCustomObject]@{ Name = 'Windows(R), Pro'; LicenseStatus = 1
            Description = 'Windows(R) Operating System, VOLUME_KMSCLIENT channel' }
        (Test-LicChannelBios -Products @($os) -Service $svcNoOem -PartOfDomain $false).Bad | Should -BeTrue
    }
    It 'không có giấy phép hoạt động -> không báo xấu, không ném lỗi' {
        (Test-LicChannelBios -Products @() -Service $svcNoOem -PartOfDomain $false).Bad | Should -BeFalse
    }
}

Describe 'Get-LicVerdict' {
    It 'SLWGA chính hãng + đã kích hoạt + 0 phát hiện -> genuine' {
        Get-LicVerdict -GenuineState 0 -LicenseStatus 1 -BadCount 0 | Should -Be 'genuine'
    }
    It 'chính hãng nhưng còn dấu vết tool lậu -> traces' {
        Get-LicVerdict -GenuineState 0 -LicenseStatus 1 -BadCount 3 | Should -Be 'traces'
    }
    It 'giấy phép bị can thiệp (Tampered) -> not-genuine kể cả khi LicenseStatus = 1' {
        Get-LicVerdict -GenuineState 2 -LicenseStatus 1 -BadCount 0 | Should -Be 'not-genuine'
    }
    It 'giấy phép không hợp lệ (Invalid) -> not-genuine' {
        Get-LicVerdict -GenuineState 1 -LicenseStatus 1 -BadCount 0 | Should -Be 'not-genuine'
    }
    It 'chưa kích hoạt (Notification) -> not-genuine' {
        Get-LicVerdict -GenuineState 3 -LicenseStatus 5 -BadCount 0 | Should -Be 'not-genuine'
    }
    It 'SLWGA offline nhưng đã kích hoạt -> rơi về trạng thái kích hoạt = genuine' {
        Get-LicVerdict -GenuineState 3 -LicenseStatus 1 -BadCount 0 | Should -Be 'genuine'
    }
    It 'API lỗi nhưng đã kích hoạt + có dấu vết -> traces' {
        Get-LicVerdict -GenuineState -1 -LicenseStatus 1 -BadCount 1 | Should -Be 'traces'
    }
    It 'SLWGA chính hãng nhưng không đọc được WMI (status -1) -> tin SLWGA = genuine' {
        Get-LicVerdict -GenuineState 0 -LicenseStatus -1 -BadCount 0 | Should -Be 'genuine'
    }
    It 'không đọc được cả hai nguồn -> not-genuine (an toàn)' {
        Get-LicVerdict -GenuineState -1 -LicenseStatus -1 -BadCount 0 | Should -Be 'not-genuine'
    }
}

Describe 'Regression issue #1: cấm GetNewClosure' {
    It 'WinTrash.ps1 không chứa lời gọi .GetNewClosure()' {
        # GetNewClosure buộc scriptblock vào dynamic module; tra cứu lệnh trong module
        # chỉ đi module -> global, BỎ QUA script scope. Chạy script kiểu `.\WinTrash.ps1`
        # (hàm nằm ở script scope, khác với -File đặt hàm vào global) thì mọi hàm của
        # script "biến mất" bên trong closure -> "Write-StatusLine is not recognized"
        # ngay giữa lúc dọn (issue #1). Block thường đã giữ nguyên session state, đủ dùng.
        $tokens = $null; $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile(
            (Join-Path $PSScriptRoot '..\WinTrash.ps1'), [ref]$tokens, [ref]$errors)
        $calls = $ast.FindAll({
            param($node)
            $node -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and
            $node.Member -is [System.Management.Automation.Language.StringConstantExpressionAst] -and
            $node.Member.Value -eq 'GetNewClosure'
        }, $true)
        $calls | Should -HaveCount 0
    }
}
Describe 'A 档 (§6.2): export / ignore / bộ luật' {
    It 'Export-FindingsCsv ghi đủ 9 cột (thêm cột Trace [B2]), escape dấu phẩy và nháy kép' {
        $p = Join-Path $env:TEMP ('wt-csv-' + [guid]::NewGuid().ToString('N') + '.csv')
        $fake = @([PSCustomObject]@{
            Category = 'Test'; Severity = 'High'; Name = 'n'; Target = 'C:\a'
            Detail = 'a,b "c"'; SizeMB = 1.2345; RemoveKind = 'PathEntry'
        })
        $n = Export-FindingsCsv -Path $p -Findings $fake
        try {
            $n | Should -Be 1
            $lines = @(Get-Content -LiteralPath $p -Encoding UTF8)
            $lines.Count | Should -Be 2
            ($lines[0] -split ',').Count | Should -Be 9
            $lines[1] | Should -Match '"a,b ""c"""'
        } finally { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
    }
    It 'Export-FindingsJson tạo JSON hợp lệ có tool / total / categories / findings' {
        $p = Join-Path $env:TEMP ('wt-json-' + [guid]::NewGuid().ToString('N') + '.json')
        $fake = @(
            [PSCustomObject]@{ Category = 'Test'; Severity = 'High';   Name = 'a'; Target = 'C:\a'; Detail = ''; SizeMB = 2; RemoveKind = 'PathEntry' },
            [PSCustomObject]@{ Category = 'Test'; Severity = 'Medium'; Name = 'b'; Target = 'C:\b'; Detail = ''; SizeMB = 3; RemoveKind = 'PathEntry' }
        )
        $n = Export-FindingsJson -Path $p -Findings $fake
        try {
            $n | Should -Be 2
            $doc = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            $doc.tool | Should -Be 'WinTrash-CN'
            $doc.total | Should -Be 2
            $doc.categories.Count | Should -Be 1
            $doc.categories[0].high | Should -Be 1
            $doc.categories[0].sizeMB | Should -Be 5
            $doc.findings[0].id | Should -Not -BeNullOrEmpty
            $doc.findings[0].source | Should -Be ''
        } finally { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
    }
    It 'Save-IgnoreList -> Get-IgnoreList round-trip, bỏ id rỗng và trùng lặp' {
        $old = $script:ignoreFile
        $script:ignoreFile = Join-Path $env:TEMP ('wt-ign-' + [guid]::NewGuid().ToString('N') + '.json')
        try {
            Save-IgnoreList -Ids @('A|n|t', 'A|n|t', 'B|m|u')
            $got = @(Get-IgnoreList)
            $got.Count | Should -Be 2
            $got | Should -Contain 'A|n|t'
            $got[0] | Should -BeOfType [string]
            Save-IgnoreList -Ids @('')
            @(Get-IgnoreList).Count | Should -Be 0
        } finally {
            Remove-Item -LiteralPath $script:ignoreFile -Force -ErrorAction SilentlyContinue
            $script:ignoreFile = $old
        }
    }
    It 'Bộ luật CnVendor có >= 80 hãng và vendor không trùng' {
        $cfg = $script:CnVendorRulesJson | ConvertFrom-Json
        @($cfg.vendors).Count | Should -BeGreaterOrEqual 80
        $names = @($cfg.vendors | ForEach-Object { $_.vendor })
        @($names | Select-Object -Unique).Count | Should -Be $names.Count
        foreach ($v in $cfg.vendors) {
            @($v.presence.namePatterns).Count | Should -BeGreaterThan 0
            @($v.rules).Count | Should -BeGreaterThan 0
        }
    }
    It 'Không hãng nào có thư mục presence trùng hoặc bao trùm mục tiêu luật (nếu không luật vĩnh viễn không bắn)' {
        $cfg = $script:CnVendorRulesJson | ConvertFrom-Json
        $bad = @()
        foreach ($v in $cfg.vendors) {
            $targets = @(foreach ($r in $v.rules) { if ($r.path) { $r.path } elseif ($r.name) { $r.name } })
            foreach ($pf in @($v.presence.folders)) {
                if (-not $pf) { continue }
                foreach ($t in $targets) {
                    if (-not $t) { continue }
                    $a = ([string]$pf).ToLowerInvariant().TrimEnd('\')
                    $b = ([string]$t).ToLowerInvariant().TrimEnd('\')
                    if ($a -eq $b -or $b.StartsWith($a + '\') -or $a.StartsWith($b + '\')) {
                        $bad += ('{0}: presence {1} vs target {2}' -f $v.vendor, $pf, $t)
                    }
                }
            }
        }
        $bad -join "`n" | Should -Be ''
    }
}
Describe 'Path hardening: Expand-SafePath / Get-SafeFolderPath' {
    It 'mở rộng %APPDATA% hợp lệ (biến môi trường có hoặc thiếu đều được)' {
        $got = Expand-SafePath -Path '%APPDATA%\Tencent'
        $got | Should -Not -BeNullOrEmpty
        $got | Should -Match 'Tencent'
        $got | Should -Not -Match '%'
    }
    It 'biến KHÔNG tồn tại thì trả về $null (không tạo thư mục tương đối)' {
        # Dùng tên chắc chắn không tồn tại: %SystemDrive% có thật trên runner CI nên không dùng được.
        Expand-SafePath -Path '%WinTrashDefinitelyNotAVariable%\ProgramData' | Should -BeNullOrEmpty
    }
    It 'placeholder nằm GIỮA đường dẫn (shortcut hỏng) trả về $null — kể cả khi biến CÓ tồn tại' {
        # Shortcut hỏng do installer tạo: nếu expand được %ProgramFiles(x86)% rồi ghép vào giữa
        # 'C:\Users\x\...' sẽ ra đường dẫn rác. Phải chặn TRƯỚC khi expand.
        Expand-SafePath -Path 'C:\Users\x\%ProgramFiles(x86)%\a\b.exe' | Should -BeNullOrEmpty
        Expand-SafePath -Path 'C:\Users\x\%APPDATA%\a.exe' | Should -BeNullOrEmpty
    }
    It 'đường dẫn tuyệt đối bình thường giữ nguyên' {
        Expand-SafePath -Path 'C:\Windows\Temp' | Should -Be 'C:\Windows\Temp'
    }
    It '%ProgramFiles% / %ProgramFiles(x86)% mở rộng đúng gốc hệ thống' {
        Expand-SafePath -Path '%ProgramFiles%\x' | Should -Be 'C:\Program Files\x'
        Expand-SafePath -Path '%ProgramFiles(x86)%\x' | Should -Be 'C:\Program Files (x86)\x'
    }
    It 'chuỗi rỗng trả về $null' {
        Expand-SafePath -Path '' | Should -BeNullOrEmpty
    }
    It 'Resolve-CommandPath từ chối lệnh còn placeholder không phân giải được' {
        Resolve-CommandPath -CommandLine '%WinTrashDefinitelyNotAVariable%\x\a.exe' | Should -BeNullOrEmpty
    }
    It 'Get-SafeFolderPath trả về thư mục có thật cho các tên chuẩn' {
        Get-SafeFolderPath -Name 'LocalAppData' | Should -Not -BeNullOrEmpty
        Get-SafeFolderPath -Name 'ProgramData'   | Should -Be 'C:\ProgramData'
        Get-SafeFolderPath -Name 'ProgramFiles'  | Should -Be 'C:\Program Files'
        Get-SafeFolderPath -Name 'SystemRoot'    | Should -Be 'C:\Windows'
    }
}
Describe 'B 档 (§6.2): B3 lịch quét cấu hình được / B6 chế độ im lặng' {
    It 'B3: cấu hình lịch mặc định và giá trị sai đều rơi về mặc định' {
        $d = Get-ScheduleDefaults
        $d.frequency | Should -Be 'monthly'
        $d.day | Should -Be 1
        $d.time | Should -Be '09:03'
        $d.taskName | Should -Be 'WinTrash Monthly Scan'
        $old = $script:scheduleFile
        $p = Join-Path $env:TEMP ('wt-sched-' + [guid]::NewGuid().ToString('N') + '.json')
        $script:scheduleFile = $p
        try {
            Save-ScheduleConfig -Config @{ enabled = $true; frequency = 'hourly'; day = 99; weekday = 9; time = '25:99'; taskName = '   ' }
            $c = Get-ScheduleConfig
            $c.frequency | Should -Be 'monthly'
            $c.day | Should -Be 1
            $c.weekday | Should -Be 1
            $c.time | Should -Be '09:03'
            $c.taskName | Should -Be 'WinTrash Monthly Scan'
            Save-ScheduleConfig -Config @{ enabled = $true; frequency = 'weekly'; day = 1; weekday = 3; time = '7:5'; taskName = 'WT job'; scanOtherUsers = $true }
            $c2 = Get-ScheduleConfig
            $c2.frequency | Should -Be 'weekly'
            $c2.weekday | Should -Be 3
            $c2.time | Should -Be '07:05'
            $c2.taskName | Should -Be 'WT job'
            $c2.scanOtherUsers | Should -BeTrue
        } finally {
            $script:scheduleFile = $old
            Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
        }
    }
    It 'B3: New-ScheduleTaskArgs sinh đúng tham số schtasks cho monthly / weekly / daily' {
        $m = Get-ScheduleDefaults
        $am = (New-ScheduleTaskArgs -Config $m -ScriptPath 'C:\x\WinTrash.ps1')
        ($am -join ' ') | Should -Match '/Create /SC MONTHLY /D 1 /ST 09:03'
        ($am -join ' ') | Should -Match '/TN WinTrash Monthly Scan'
        $w = Get-ScheduleDefaults
        $w.frequency = 'weekly'
        $w.weekday = 3
        $w.time = '07:05'
        $aw = (New-ScheduleTaskArgs -Config $w -ScriptPath 'C:\x\WinTrash.ps1')
        ($aw -join ' ') | Should -Match '/SC WEEKLY /D WED /ST 07:05'
        $d = Get-ScheduleDefaults
        $d.frequency = 'daily'
        $ad = (New-ScheduleTaskArgs -Config $d -ScriptPath 'C:\x\WinTrash.ps1')
        ($ad -join ' ') | Should -Match '/SC DAILY /ST 09:03'
        ($ad -join ' ') | Should -Not -Match '/D '
    }
    It 'B3: lệnh của task luôn chỉ quét (scan), không bao giờ chạy clean' {
        $c = Get-ScheduleDefaults
        $cmd = Get-ScheduleTaskCommand -Config $c -ScriptPath 'C:\x\WinTrash.ps1'
        $cmd | Should -Match '-Action scan'
        $cmd | Should -Not -Match 'clean'
        $c2 = Get-ScheduleDefaults
        $c2.scanOtherUsers = $true
        $cmd2 = Get-ScheduleTaskCommand -Config $c2 -ScriptPath 'C:\x\WinTrash.ps1'
        $cmd2 | Should -Match '-ScanOtherUsers'
        $cmd2 | Should -Not -Match 'clean'
    }
    It 'B6: có Enable-QuietMode / Invoke-FlowQuietScan và chặn Write-Host ở script scope' {
        (Get-Command Enable-QuietMode -ErrorAction SilentlyContinue) | Should -Not -BeNullOrEmpty
        (Get-Command Invoke-FlowQuietScan -ErrorAction SilentlyContinue) | Should -Not -BeNullOrEmpty
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'Function:script:Write-Host'
        $src | Should -Match 'Function:script:Write-Warning'
    }
    It 'B6: Get-FindingsJsonDocument và Export-FindingsJson dùng chung một schema' {
        $fake = @(
            [PSCustomObject]@{ Category = 'Test'; Severity = 'High'; Name = 'a'; Target = 'C:\a'; Detail = ''; SizeMB = 2; RemoveKind = 'PathEntry' },
            [PSCustomObject]@{ Category = 'Test'; Severity = 'Medium'; Name = 'b'; Target = 'C:\b'; Detail = ''; SizeMB = 3; RemoveKind = 'PathEntry' }
        )
        $doc = Get-FindingsJsonDocument -Findings $fake
        $doc.tool | Should -Be 'WinTrash-CN'
        $doc.total | Should -Be 2
        (@($doc.Keys) -join ',') | Should -Be 'tool,version,generatedAt,host,isAdmin,total,categories,findings'
        $p = Join-Path $env:TEMP ('wt-qjson-' + [guid]::NewGuid().ToString('N') + '.json')
        try {
            [void](Export-FindingsJson -Path $p -Findings $fake)
            $saved = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
            (@($saved.PSObject.Properties.Name) -join ',') | Should -Be 'tool,version,generatedAt,host,isAdmin,total,categories,findings'
        } finally { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
    }
}
Describe 'GUI: đồng bộ B3 (lịch quét) + mặc định mở GUI' {
    It 'GUI: mọi ngôn ngữ có cùng bộ khoá GuiText (đủ 28 khoá B3/C4 mới)' {
        $langs = @('zh', 'en', 'vi', 'ru', 'ja', 'ko', 'zh-TW')
        $base = $null
        foreach ($lg in $langs) {
            $t = Get-GuiLangText -Lang $lg
            $keys = @($t.Keys | Sort-Object)
            if ($null -eq $base) { $base = $keys }
            else {
                $missing = @($base | Where-Object { $keys -notcontains $_ })
                $extra = @($keys | Where-Object { $base -notcontains $_ })
                ($missing -join ',') | Should -Be ''
                ($extra -join ',') | Should -Be ''
            }
        }
        foreach ($k in @('NavSchedule', 'NavTasks', 'SchedTitle', 'SchedIntro', 'SaveCfg', 'ApplyTask', 'DeleteTask', 'TasksTitle', 'SchedCfgTitle', 'SettingsSchedLabel', 'SettingsSchedBtn')) {
            $base -contains $k | Should -BeTrue
        }
    }
    It 'GUI: có đủ hàm đồng bộ B3 và điều hướng 2 view mới' {
        foreach ($fn in @('Get-GuiScheduleConfigFromUi', 'Update-GuiSchedule', 'Invoke-GuiScheduleSave', 'Invoke-GuiScheduleApply', 'Invoke-GuiScheduleDelete', 'Invoke-GuiScheduleOpenFolder', 'Update-GuiTasks')) {
            (Get-Command $fn -ErrorAction SilentlyContinue) | Should -Not -BeNullOrEmpty
        }
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match "ViewTasks"
        $src | Should -Match "ViewSchedule"
        $src | Should -Match "NavTasks"
        $src | Should -Match "NavSchedule"
        $src | Should -Match "Invoke-ScheduleTaskApply"
        $src | Should -Match "Invoke-ScheduleTaskDelete"
    }
    It 'GUI: các hàm lịch chạy im lặng, không ghi ra console' {
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'function Invoke-ScheduleTaskApply'
        $src | Should -Match 'function Invoke-ScheduleTaskDelete'
        # thân hàm gọi từ GUI không được in ra console
        $i = $src.IndexOf('function Invoke-ScheduleTaskApply')
        $j = $src.IndexOf('function Invoke-ScheduleTaskDelete')
        $body = $src.Substring($i, $j - $i)
        $body | Should -Not -Match 'Write-Host'
        $k = $src.IndexOf('function Invoke-ScheduleTaskDelete')
        $m = $src.IndexOf('function Invoke-FlowSchedule')
        $body2 = $src.Substring($k, $m - $k)
        $body2 | Should -Not -Match 'Write-Host'
    }
    It 'mặc định mở GUI; -NoGui mới vào menu console' {
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\[switch\]\$NoGui'
        $src | Should -Match "\$Action = 'gui'"
    }
}

Describe 'C2: kiem tra suc khoe mot cham (health check)' {
    It 'Get-HealthSteps tra ve 3 buoc voi rui ro dung' {
        $steps = @(Get-HealthSteps)
        $steps | Should -HaveCount 3
        $steps[0].Id | Should -Be 'basic'
        $steps[1].Id | Should -Be 'deep'
        $steps[2].Id | Should -Be 'audit'
        $steps[0].Risk | Should -Be 'Low'
        $steps[1].Risk | Should -Be 'Medium'
        $steps[2].Risk | Should -Be 'High'
        $steps[0].Cleanable | Should -BeTrue
        $steps[2].Cleanable | Should -BeFalse
    }
    It 'Get-HealthReport chia muc theo danh muc' {
        $items = @(
            [pscustomobject]@{ Category = 'Folders'; Severity = 'Info'; Name = 'f1'; Target = 't1'; SizeMB = 2.0; RemoveKind = 'RecycleDir'; RemoveData = $null },
            [pscustomobject]@{ Category = 'IFEO'; Severity = 'High'; Name = 'i1'; Target = 't2'; SizeMB = 0.0; RemoveKind = 'None'; RemoveData = $null },
            [pscustomobject]@{ Category = 'Uninstall'; Severity = 'Medium'; Name = 'u1'; Target = 't3'; SizeMB = 3.0; RemoveKind = 'RegKey'; RemoveData = $null }
        )
        $rep = @(Get-HealthReport -Items $items)
        $rep | Should -HaveCount 3
        $rep[0].Count | Should -Be 1
        $rep[0].Removable | Should -Be 1
        $rep[1].Count | Should -Be 1
        $rep[2].Count | Should -Be 1
        $rep[2].Cleanable | Should -BeFalse
        ($rep[0].SizeMB) | Should -Be 2
    }
    It 'Get-HealthStepItems tra ve rong khi Step null' {
        @(Get-HealthStepItems -Step $null -Items @()) | Should -HaveCount 0
    }
    It 'Get-HealthRiskLabel / Get-HealthStepTitle lay ban dich theo L' {
        $L = @{ HealthRiskLow = 'thap'; HealthRiskMedium = 'trung binh'; HealthRiskHigh = 'cao'; HealthBasic = 'Buoc 1'; HealthBasicDesc = 'mo ta' }
        Get-HealthRiskLabel -Risk 'High' -L $L | Should -Be 'cao'
        Get-HealthRiskLabel -Risk 'Low' -L $L | Should -Be 'thap'
        Get-HealthStepTitle -Step (Get-HealthSteps)[0] -L $L | Should -Be 'Buoc 1'
        Get-HealthStepDesc -Step (Get-HealthSteps)[0] -L $L | Should -Be 'mo ta'
    }
    It 'CLI co -Action health va menu' {
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match "'health'"
        $src | Should -Match "Key = 'health'"
        $src | Should -Match 'function Invoke-FlowHealth'
    }
    It 'GUI co ViewHealth / NavHealth va cac ham C2' {
        foreach ($fn in @('Update-GuiHealth', 'Invoke-GuiHealthRun', 'Invoke-GuiHealthRescan', 'Invoke-GuiHealthClean')) {
            (Get-Command $fn -ErrorAction SilentlyContinue) | Should -Not -BeNullOrEmpty
        }
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'ViewHealth'
        $src | Should -Match 'NavHealth'
        $src | Should -Match 'BtnHealthRun'
    }
    It 'GUI: 7 ngon ngu deu co khoa C2' {
        foreach ($code in @('zh', 'en', 'vi', 'ru', 'ja', 'ko', 'zh-TW')) {
            $T = Get-GuiLangText -Lang $code
            foreach ($k in @('NavHealth', 'HealthTitle', 'HealthIntro', 'HealthRunBtn', 'HealthRescanBtn', 'HealthCleanBtn', 'HealthBasic', 'HealthDeep', 'HealthAudit', 'HealthRiskLow', 'HealthRiskMedium', 'HealthRiskHigh', 'HealthCleanable', 'HealthAuditOnly', 'HealthStepSummary')) {
                $T.ContainsKey($k) | Should -BeTrue
            }
        }
    }
}


Describe 'Dong goi exe (packaging): launcher phai sach heuristic' {
    It 'Launcher.cs khong hide cua so va khong giai nen nhung file' {
        $launcher = Join-Path (Split-Path -Parent $PSScriptRoot) 'build\packaging\Launcher.cs'
        Test-Path -LiteralPath $launcher | Should -BeTrue
        $src = [System.IO.File]::ReadAllText($launcher, [System.Text.Encoding]::UTF8)
        # ShowWindow(SW_HIDE) / GetConsoleWindow la hai heuristic gay canh bao virus
        $src | Should -Not -Match 'ShowWindow'
        $src | Should -Not -Match 'SW_HIDE'
        # giai nen embedded resource ra dia bang la heuristic thu hai
        $src | Should -Not -Match 'GetManifestResourceStream'
        $src | Should -Not -Match 'WriteAllBytes'
        # khong duoc spawn powershell.exe hay truyen -ExecutionPolicy Bypass
        $src | Should -Not -Match 'powershell\.exe'
        $src | Should -Not -Match 'PSExecutionPolicyPreference'
        $src | Should -Match 'RunspaceFactory\.CreateRunspace'
        $src | Should -Match 'ApartmentState\.STA'
    }
    It 'build-exe.ps1 khong dung /resource nen script va tao ca 2 ban' {
        $build = Join-Path (Split-Path -Parent $PSScriptRoot) 'build\packaging\build-exe.ps1'
        Test-Path -LiteralPath $build | Should -BeTrue
        $src = [System.IO.File]::ReadAllText($build, [System.Text.Encoding]::UTF8)
        $src | Should -Not -Match '/resource:'
        $src | Should -Match 'winexe'
        $src | Should -Match 'WinTrash\.Cli\.exe'
    }
    It 'ban script luon di kem exe de launcher chay duoc' {
        $build = Join-Path (Split-Path -Parent $PSScriptRoot) 'build\packaging\build-exe.ps1'
        $src = [System.IO.File]::ReadAllText($build, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'WinTrash\.ps1'
        $src | Should -Match 'Copy-Item'
    }
}

Describe 'C4: so sanh anh chup & rollback (snapshot center)' {
    It 'Get-SnapshotFindingState tom tat dung' {
        $items = @(
            [pscustomobject]@{ Category = 'Folders'; Name = 'f1'; Target = 't1'; SizeMB = 2.0 },
            [pscustomobject]@{ Category = 'IFEO'; Name = 'i1'; Target = 't2'; SizeMB = 0.0 },
            [pscustomobject]@{ Category = 'Folders'; Name = 'f2'; Target = 't3'; SizeMB = 1.0 }
        )
        $st = Get-SnapshotFindingState -Items $items
        $st.Total | Should -Be 3
        $st.SizeMB | Should -Be 3
        @($st.Ids) | Should -HaveCount 3
        $st.Ids[0] | Should -Be 'Folders|f1|t1'
        $st.Categories['Folders'] | Should -Be 2
    }
    It 'Get-SnapshotCategories tra ve dem theo danh muc' {
        $items = @(
            [pscustomobject]@{ Category = 'A'; Name = '1'; Target = 'x'; SizeMB = 0 },
            [pscustomobject]@{ Category = 'A'; Name = '2'; Target = 'y'; SizeMB = 0 },
            [pscustomobject]@{ Category = 'B'; Name = '3'; Target = 'z'; SizeMB = 0 }
        )
        $c = Get-SnapshotCategories -Items $items
        $c['A'] | Should -Be 2
        $c['B'] | Should -Be 1
    }
    It 'Compare-SnapshotState tinh them / mat / giu' {
        $old = [pscustomobject]@{ Findings = [pscustomobject]@{ Total = 3; Ids = @('A|1|x', 'A|2|y', 'B|3|z') }; System = [pscustomobject]@{ PathUser = 'p1'; PathMachine = 'm1'; Services = 10; Tasks = 5; Firewall = 3 } }
        $new = [pscustomobject]@{ Findings = [pscustomobject]@{ Total = 3; Ids = @('A|1|x', 'B|3|z', 'C|4|w') }; System = [pscustomobject]@{ PathUser = 'p2'; PathMachine = 'm1'; Services = 10; Tasks = 5; Firewall = 3 } }
        $cmp = Compare-SnapshotState -Old $old -New $new
        @($cmp.Added) | Should -HaveCount 1
        @($cmp.Removed) | Should -HaveCount 1
        $cmp.Kept | Should -Be 2
        @($cmp.SystemChanges) | Should -HaveCount 1
        $cmp.SystemChanges[0].Name | Should -Be 'PathUser'
    }
    It 'Save / Get / Remove anh chup tren dia bang that' {
        $root = Join-Path $env:TEMP ('wtsnap-' + [guid]::NewGuid().ToString('N'))
        try {
            $items = @([pscustomobject]@{ Category = 'Folders'; Name = 'f1'; Target = 't1'; SizeMB = 4.0 })
            $s1 = Save-SnapshotState -Root $root -Label 'pre-clean' -Items $items -Note 'n1' -Light
            (Test-Path -LiteralPath $s1.Path) | Should -BeTrue
            $s1.Total | Should -Be 1
            $list = @(Get-SnapshotList -Root $root)
            $list | Should -HaveCount 1
            $list[0].Label | Should -Be 'pre-clean'
            $detail = Get-SnapshotDetail -Path $s1.Path
            $detail.Schema | Should -Be 'wintrash-snapshot/1'
            $detail.Findings.Total | Should -Be 1
            (Remove-SnapshotState -Path $s1.Path) | Should -BeTrue
            @(Get-SnapshotList -Root $root) | Should -HaveCount 0
        } finally {
            Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    It 'Get-BackupBatchInfo doc cleanup.log' {
        $root = Join-Path $env:TEMP ('wtbatch-' + [guid]::NewGuid().ToString('N'))
        try {
            $d = Join-Path $root '20260101_120000'
            New-Item -ItemType Directory -Path $d -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $d 'cleanup.log') -Value @('OK   [Folders] a -> b', 'OK   [IFEO] c -> d', 'FAIL  [Tasks] e -> f')
            Set-Content -LiteralPath (Join-Path $d 'x.reg') -Value 'x'
            $b = @(Get-BackupBatchInfo -Root $root)
            $b | Should -HaveCount 1
            $b[0].Items | Should -Be 2
            $b[0].Reg | Should -Be 1
            $b[0].HasLog | Should -BeTrue
        } finally {
            Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    It 'CLI co -Action snapshot va menu' {
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'function Invoke-FlowSnapshot'
        $src | Should -Match "Key = 'snapshot'"
    }
    It 'GUI co ViewSnapshot / NavSnapshots va cac ham C4' {
        foreach ($fn in @('Update-GuiSnapshots', 'Start-GuiSnapshotRollbackJob')) {
            (Get-Command $fn -ErrorAction SilentlyContinue) | Should -Not -BeNullOrEmpty
        }
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'ViewSnapshot'
        $src | Should -Match 'NavSnapshots'
        $src | Should -Match 'Invoke-BatchRollback'
    }
    It 'GUI: 7 ngon ngu deu co khoa C4' {
        foreach ($code in @('zh', 'en', 'vi', 'ru', 'ja', 'ko', 'zh-TW')) {
            $T = Get-GuiLangText -Lang $code
            foreach ($k in @('NavSnapshots', 'G_Snapshots', 'SnapTitle', 'SnapIntro', 'SnapEmpty', 'SnapDiffTitle', 'SnapAdded', 'SnapRemoved', 'SnapKept', 'SnapSysChanged', 'SnapListTitle', 'SnapBatchTitle', 'SnapBatchEmpty', 'SnapRollback', 'SnapDelete', 'SnapRollbackAsk', 'SnapRollbackDone')) {
                $T.ContainsKey($k) | Should -BeTrue
            }
        }
    }
}


Describe 'C5: GUI chon dong (fix tick khong co phan hoi - v1.8.7)' {
    It 'Click handler lay CheckBox tu OriginalSource, khong dung sender' {
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\$e\.OriginalSource'
        $src | Should -Not -Match '\$s -is \[System\.Windows\.Controls\.CheckBox\]'
    }
    It 'CheckBox binding co UpdateSourceTrigger=PropertyChanged' {
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'UpdateSourceTrigger=PropertyChanged'
    }
    It 'ResultsGrid IsReadOnly=False de commit duoc cell' {
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'AutoGenerateColumns="False"'
        $src | Should -Match 'IsReadOnly="False"'
    }
    It 'co WinTrash.GuiRow (INotifyPropertyChanged) va Refresh-GuiRowTint' {
        (Get-Command Initialize-GuiRowModel -ErrorAction SilentlyContinue) | Should -Not -BeNullOrEmpty
        (Get-Command Refresh-GuiRowTint -ErrorAction SilentlyContinue) | Should -Not -BeNullOrEmpty
        Initialize-GuiRowModel | Should -BeTrue
        ('WinTrash.GuiRow' -as [type]) | Should -Not -BeNullOrEmpty
    }
    It 'New-GuiRow tao dong, gan IsSelected / IsRemovable doc' {
        Initialize-GuiRowModel | Out-Null
        $row = New-GuiRow
        $row | Should -Not -BeNullOrEmpty
        $row.IsSelected = $true
        $row.IsSelected | Should -BeTrue
        $row.IsRemovable = $false
        $row.IsRemovable | Should -BeFalse
    }
    It 'GuiRow implement INotifyPropertyChanged va bao IsSelected' {
        Initialize-GuiRowModel | Out-Null
        $row = New-GuiRow
        ($row -is [System.ComponentModel.INotifyPropertyChanged]) | Should -BeTrue
        $product = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($product, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'Notify\("IsSelected"\)'
    }
}

Describe 'v1.9 模块接线' {
    It 'scanModules co 22 module, gom ShellExt va NetConfig' {
        @($scanModules).Count | Should -Be 22
        @($scanModules | Where-Object { $_.Name -eq 'ShellExt' }).Count | Should -Be 1
        @($scanModules | Where-Object { $_.Name -eq 'NetConfig' }).Count | Should -Be 1
    }
    It 'ham quet cua hai module moi ton tai' {
        (Get-Command Invoke-ScanShellExt -ErrorAction SilentlyContinue) | Should -Not -BeNullOrEmpty
        (Get-Command Invoke-ScanNetConfig -ErrorAction SilentlyContinue) | Should -Not -BeNullOrEmpty
    }
    It 'manifest co du 40+ file va hai file moi' {
        $mf = Join-Path (Split-Path -Parent $PSScriptRoot) 'build/manifest.json'
        $list = @(Get-Content -LiteralPath $mf -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })
        $list.Count | Should -BeGreaterThan 40
        $list | Should -Contain 'src/40-scan/ShellExt.ps1'
        $list | Should -Contain 'src/40-scan/NetConfig.ps1'
    }
    It 'BrowserExt co 4 trinh duyet noi dia (Cn = $true)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/40-scan/BrowserExt.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        ([regex]::Matches($src, 'Cn = \$true')).Count | Should -Be 4
    }
    It 'removal engine ho tro RegValues' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match "'RegValues' \{"
        $src | Should -Match '-RestorePoint:'
    }
}

Describe 'ShellExt helpers' {
    It 'ConvertTo-ShellExtDllPath: duong dan co ngoac kep + tham so' {
        $p = ConvertTo-ShellExtDllPath -Raw '"C:\Windows\System32\shell32.dll",0'
        $p | Should -Be 'C:\Windows\System32\shell32.dll'
    }
    It 'ConvertTo-ShellExtDllPath: duong dan khong ngoac kep + tham so' {
        $p = ConvertTo-ShellExtDllPath -Raw 'C:\Program Files\X\ext.dll /automation'
        $p | Should -Be 'C:\Program Files\X\ext.dll'
    }
    It 'ConvertTo-ShellExtDllPath: mo rong bien moi truong' {
        $p = ConvertTo-ShellExtDllPath -Raw '%SystemRoot%\System32\shell32.dll'
        $p | Should -Be (Join-Path $env:SystemRoot 'System32\shell32.dll')
    }
    It 'ConvertTo-ShellExtDllPath: chuoi rac -> null' {
        (ConvertTo-ShellExtDllPath -Raw 'not a path') | Should -BeNullOrEmpty
        (ConvertTo-ShellExtDllPath -Raw '') | Should -BeNullOrEmpty
        (ConvertTo-ShellExtDllPath -Raw '\\?\rel\dll') | Should -BeNullOrEmpty
    }
    It 'Test-ShellExtDllMissing: file ton tai -> false, file mat -> true' {
        $exist = Join-Path $env:SystemRoot 'System32\shell32.dll'
        Test-ShellExtDllMissing -Raw $exist | Should -BeFalse
        Test-ShellExtDllMissing -Raw 'C:\NoSuchDir_WinTrash_9f3a\missing.dll' | Should -BeTrue
        (Test-ShellExtDllMissing -Raw 'garbage') | Should -BeNullOrEmpty
    }
}

Describe 'NetConfig helpers' {
    It 'Get-ProxyServerEndpoints: dang don gian' {
        $eps = @(Get-ProxyServerEndpoints -ProxyServer '127.0.0.1:7890')
        $eps.Count | Should -Be 1
        $eps[0].Host | Should -Be '127.0.0.1'
        $eps[0].Port | Should -Be 7890
    }
    It 'Get-ProxyServerEndpoints: dang http=...;https=...' {
        $eps = @(Get-ProxyServerEndpoints -ProxyServer 'http=127.0.0.1:7890;https=localhost:7891;socks=::1:1080')
        $eps.Count | Should -Be 3
        $eps[0].Port | Should -Be 7890
        $eps[1].Host | Should -Be 'localhost'
        $eps[2].Host | Should -Be '::1'
    }
    It 'Get-ProxyServerEndpoints: rong -> mang rong' {
        @(Get-ProxyServerEndpoints -ProxyServer '').Count | Should -Be 0
    }
    It 'Test-IsLoopbackHost phan biet loopback va host ngoai' {
        Test-IsLoopbackHost -Name '127.0.0.1' | Should -BeTrue
        Test-IsLoopbackHost -Name 'localhost' | Should -BeTrue
        Test-IsLoopbackHost -Name '::1' | Should -BeTrue
        Test-IsLoopbackHost -Name '[::1]' | Should -BeTrue
        Test-IsLoopbackHost -Name '10.0.0.1' | Should -BeFalse
        Test-IsLoopbackHost -Name 'proxy.corp.example' | Should -BeFalse
    }
    It 'Get-PacLocalTarget: file:/// va duong dan truc tiep' {
        $t = Get-PacLocalTarget -AutoConfigUrl 'file:///C:/proxy.pac'
        $t.Kind | Should -Be 'file'
        $t.Path | Should -Be 'C:\proxy.pac'
        $t2 = Get-PacLocalTarget -AutoConfigUrl 'C:\dir\my pac.pac'
        $t2.Kind | Should -Be 'file'
        $t2.Path | Should -Be 'C:\dir\my pac.pac'
    }
    It 'Get-PacLocalTarget: http loopback vs remote' {
        $t = Get-PacLocalTarget -AutoConfigUrl 'http://127.0.0.1:8080/p.pac'
        $t.Kind | Should -Be 'loopback'
        $t.Port | Should -Be 8080
        (Get-PacLocalTarget -AutoConfigUrl 'http://example.com/p.pac') | Should -BeNullOrEmpty
    }
    It 'Test-PacLocalDead: file ton tai / thieu / remote' {
        $f = Join-Path $env:TEMP ('wt-pac-' + [guid]::NewGuid().ToString('N') + '.pac')
        Set-Content -LiteralPath $f -Value 'function FindProxyForURL(){return "DIRECT";}' -Encoding ASCII
        try {
            Test-PacLocalDead -AutoConfigUrl ('file:///' + ($f -replace '\\', '/')) | Should -BeFalse
        } finally {
            Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue
        }
        Test-PacLocalDead -AutoConfigUrl 'file:///C:/NoSuchDir_WinTrash_9f3a/p.pac' | Should -BeTrue
        (Test-PacLocalDead -AutoConfigUrl 'http://example.com/p.pac') | Should -BeNullOrEmpty
    }
    It 'Test-LocalTcpAlive: cong dang mo / da dong' {
        $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
        $listener.Start()
        $port = $listener.LocalEndpoint.Port
        try {
            Test-LocalTcpAlive -HostName '127.0.0.1' -Port $port -TimeoutMs 500 | Should -BeTrue
        } finally { $listener.Stop() }
        Test-LocalTcpAlive -HostName '127.0.0.1' -Port $port -TimeoutMs 200 | Should -BeFalse
    }
    It 'Test-LoopbackProxyDead: chet / song / co host ngoai' {
        $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
        $listener.Start()
        $port = $listener.LocalEndpoint.Port
        try {
            Test-LoopbackProxyDead -ProxyServer ("127.0.0.1:" + $port) | Should -BeFalse
        } finally { $listener.Stop() }
        Test-LoopbackProxyDead -ProxyServer ("127.0.0.1:" + $port) | Should -BeTrue
        Test-LoopbackProxyDead -ProxyServer '10.0.0.5:8080' | Should -BeFalse
        Test-LoopbackProxyDead -ProxyServer ("127.0.0.1:" + $port + ';10.0.0.5:8080') | Should -BeFalse
    }
}

Describe 'v1.9 GUI va restore point' {
    It 'Invoke-PreCleanRestorePoint tra ve Ok/Skipped/Message' {
        $r = Invoke-PreCleanRestorePoint -Description 'test'
        $r | Should -Not -BeNullOrEmpty
        ($r.ContainsKey('Ok') -and $r.ContainsKey('Skipped') -and $r.ContainsKey('Message')) | Should -BeTrue
        if (-not (Test-IsAdmin)) { $r.Skipped | Should -BeTrue }
    }
    It 'hop thoai xac nhan co o chon restore point + luu tuy chon GUI' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'x:Name="ChkRestorePoint"'
        $src | Should -Match 'wintrash\.gui\.json'
        $src | Should -Match 'ChkRestorePoint' 
    }
    It '7 ngon ngu deu co nhan ShellExt / NetConfig / CtxIgnore' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        ([regex]::Matches($src, "'ShellExt' = ")).Count | Should -Be 7
        ([regex]::Matches($src, "'NetConfig' = ")).Count | Should -Be 7
        ([regex]::Matches($src, 'CtxIgnore = ')).Count | Should -Be 7
        ([regex]::Matches($src, 'ConfirmRestorePoint = ')).Count | Should -Be 7
    }
    It 'GUI co context menu, sap xep cot, tien do co thoi gian' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'Get-GuiOpenLocation'
        $src | Should -Match 'add_Sorting'
        $src | Should -Match 'ScanBusyModuleElapsed'
        $src | Should -Match 'GuiVisible'
    }
}

Describe 'v1.9.0-fix: quet lai khi elevate + thoi gian quet realtime' {
    It 'chi Defender va IFEO duoc danh dau AdminExtra' {
        $names = @($scanModules | Where-Object { $_.AdminExtra } | ForEach-Object { $_.Name })
        $names | Should -Be @('Defender', 'IFEO')
    }
    It 'runspace quet loc theo AdminSupplement' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'param\(\$ScriptPath, \$Queue, \$AdminSupplement\)'
        $src | Should -Match 'if \(\$AdminSupplement\) \{ \$mods = @\(\$mods \| Where-Object \{ \$_.AdminExtra \}\) \}'
    }
    It 'timer goi Update-GuiScanProgressLive va co 7 ngon ngu ScanAdminSupplement' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'Update-GuiQueue\s+Update-GuiScanProgressLive'
        ([regex]::Matches($src, 'ScanAdminSupplement = ')).Count | Should -Be 7
        $src | Should -Match 'function Update-GuiScanProgressLive'
        $src | Should -Match 'function Start-GuiAdminSupplementScan'
    }
    It 'Save-GuiScanCacheForElevate ghi dung JSON va SelectedIds' {
        $oldScanned = $script:GuiScanned
        $oldJob = $script:GuiJob
        $oldItems = $script:GuiItems
        $oldElapsed = $script:GuiScanElapsed
        $oldEnv = $env:WINTRASH_GUI_CACHE
        $file = ''
        try {
            $script:GuiScanned = $true
            $script:GuiJob = $null
            $script:GuiScanElapsed = 12.5
            $script:GuiItems = New-Object 'System.Collections.Generic.List[object]'
            $script:GuiItems.Add([pscustomobject]@{
                Category = 'ShellExt'; Severity = 'Medium'; Name = 'demo'; Target = 'HKCU:\X'; Detail = 'd'
                SizeMB = 0.0; RemoveKind = 'RegKey'; RemoveData = @{ PSPath = 'HKCU:\X' }; Source = 's'
                Id = 'ShellExt|demo|HKCU:\X'; IsSelected = $true; IsRemovable = $true; Ignored = $false
            })
            $file = Save-GuiScanCacheForElevate -IncludeSelection $true
            $file | Should -Not -BeNullOrEmpty
            (Test-Path -LiteralPath $file) | Should -BeTrue
            $env:WINTRASH_GUI_CACHE | Should -Be $file
            $raw = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
            $raw.Elapsed | Should -Be 12.5
            @($raw.Findings).Count | Should -Be 1
            @($raw.SelectedIds).Count | Should -Be 1
            @($raw.SelectedIds)[0] | Should -Be 'ShellExt|demo|HKCU:\X'
        } finally {
            if ($file) { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
            $script:GuiScanned = $oldScanned
            $script:GuiJob = $oldJob
            $script:GuiItems = $oldItems
            $script:GuiScanElapsed = $oldElapsed
            if ($null -eq $oldEnv) { Remove-Item Env:WINTRASH_GUI_CACHE -ErrorAction SilentlyContinue } else { $env:WINTRASH_GUI_CACHE = $oldEnv }
        }
    }
    It 'Save-GuiScanCacheForElevate: dang quet / chua quet -> khong tao cache' {
        $oldScanned = $script:GuiScanned
        $oldJob = $script:GuiJob
        try {
            $script:GuiScanned = $false
            $script:GuiJob = $null
            (Save-GuiScanCacheForElevate) | Should -BeNullOrEmpty
            $script:GuiScanned = $true
            $script:GuiJob = @{ Type = 'scan' }
            (Save-GuiScanCacheForElevate) | Should -BeNullOrEmpty
        } finally {
            $script:GuiScanned = $oldScanned
            $script:GuiJob = $oldJob
            [System.Environment]::SetEnvironmentVariable('WINTRASH_GUI_CACHE', $null)
        }
    }
    It 'cache duoc truyen qua tham so dong lenh -GuiCachePath (UAC khong ke thua env)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\[string\]\$GuiCachePath'
        $pat = '\$argList \+= @\(''-GuiCachePath'', \(''"'' \+ \$cacheFile \+ ''"''\)\)'
        ([regex]::Matches($src, $pat)).Count | Should -Be 2
        $src | Should -Match 'if \(\$script:GuiCacheArg -and \(Test-Path -LiteralPath \$script:GuiCacheArg\)\) \{ \$script:GuiCacheFile = \$script:GuiCacheArg \}'
        $src | Should -Match "Get-Variable -Name 'GuiCachePath'"
    }
}

Describe 'v1.9.1 S5: bo sua quy tac schema v2' {
    It 'Split-CnRuleListText / Join-CnRuleListText: tach ; ; xuong dong, khu trung' {
        $parts = @(Split-CnRuleListText -Text ("a;b" + [char]0xFF1B + "c`nd`n`na"))
        $parts | Should -Be @('a', 'b', 'c', 'd')
        @(Split-CnRuleListText -Text '   ') | Should -HaveCount 0
        (Join-CnRuleListText -List @('a', 'b', $null, '')) | Should -Be 'a; b'
        (Join-CnRuleListText -List @()) | Should -Be ''
    }
    It 'ConvertTo/From-CnRuleRecord: truong theo loai, mac dinh Medium, dong rong -> null' {
        $rec = ConvertTo-CnRuleRecord -Rule ([pscustomobject]@{ type = 'folder'; path = 'C:\x'; severity = 'High'; note = 'n' })
        $rec.Type | Should -Be 'folder'
        $rec.Severity | Should -Be 'High'
        $rec.Note | Should -Be 'n'
        $o = ConvertFrom-CnRuleRecord -Record $rec
        $o['type'] | Should -Be 'folder'
        $o['path'] | Should -Be 'C:\x'
        ($o.Contains('name')) | Should -BeFalse
        $svc = ConvertFrom-CnRuleRecord -Record ([pscustomobject]@{ Type = 'service'; Name = 'SvcX'; Path = 'C:\ignored'; Severity = '' })
        $svc['name'] | Should -Be 'SvcX'
        ($svc.Contains('path')) | Should -BeFalse
        $svc['severity'] | Should -Be 'Medium'
        $tk = ConvertFrom-CnRuleRecord -Record ([pscustomobject]@{ Type = 'task'; Name = 'T1'; Path = '\Mine\'; Severity = 'Info' })
        $tk['path'] | Should -Be '\Mine\'
        $hk = ConvertFrom-CnRuleRecord -Record ([pscustomobject]@{ Type = 'registryKey'; Hive = 'hkcu'; Path = 'Software\X'; Severity = 'Medium' })
        $hk['hive'] | Should -Be 'HKCU'
        (ConvertFrom-CnRuleRecord -Record ([pscustomobject]@{ Type = ''; Path = ''; Name = ''; Hive = ''; Severity = ''; Note = '' })) | Should -BeNullOrEmpty
        (ConvertFrom-CnRuleRecord -Record $null) | Should -BeNullOrEmpty
    }
    It 'Get-CnVendorFingerprint doi khi sua quy tac / presence' {
        $v1 = [pscustomobject]@{ vendor = 'X'; display = 'X'; presence = [pscustomobject]@{ namePatterns = @('x'); folders = @(); registryKeys = @() }; rules = @([pscustomobject]@{ type = 'folder'; path = 'C:\a'; severity = 'Medium'; note = '' }) }
        $v2 = [pscustomobject]@{ vendor = 'X'; display = 'X'; presence = [pscustomobject]@{ namePatterns = @('x'); folders = @(); registryKeys = @() }; rules = @([pscustomobject]@{ type = 'folder'; path = 'C:\b'; severity = 'Medium'; note = '' }) }
        (Get-CnVendorFingerprint -Vendor $v1) | Should -Be (Get-CnVendorFingerprint -Vendor $v1)
        (Get-CnVendorFingerprint -Vendor $v1) | Should -Not -Be (Get-CnVendorFingerprint -Vendor $v2)
    }
    It 'Get-CnVendorRulesConfig: khong co file -> builtin 87 nha cung cap' {
        $f = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-no-such-' + [guid]::NewGuid().ToString('N') + '.json')
        $cfg = Get-CnVendorRulesConfig -File $f
        $cfg.Mode | Should -Be 'builtin'
        @($cfg.Vendors).Count | Should -Be 87
        $cfg.FileExists | Should -BeFalse
    }
    It 'Get-CnVendorRulesConfig: schema 2 merge (override + them moi + disabled)' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-cfg-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        $f = Join-Path $dir 'wintrash.cn-rules.json'
        try {
            $json = '{"schema":2,"disabled":["QQ"],"vendors":[{"vendor":"WeChat","display":"WeChat Edited","presence":{"namePatterns":["WeChatEdited"]},"rules":[{"type":"folder","path":"C:\\x","severity":"High"}]},{"vendor":"NewVendorX","display":"New X","presence":{"namePatterns":["NewX"]},"rules":[{"type":"service","name":"NewXSvc","severity":"Medium"}]}]}'
            [System.IO.File]::WriteAllText($f, $json, (New-Object System.Text.UTF8Encoding($true)))
            $cfg = Get-CnVendorRulesConfig -File $f
            $cfg.Mode | Should -Be 'merge'
            $cfg.Replace | Should -BeFalse
            $cfg.Disabled | Should -Contain 'QQ'
            @($cfg.Vendors).Count | Should -Be 87
            @($cfg.Vendors | Where-Object { $_.vendor -eq 'WeChat' })[0].display | Should -Be 'WeChat Edited'
            @($cfg.Vendors | Where-Object { $_.vendor -eq 'QQ' }) | Should -HaveCount 0
            @($cfg.Vendors | Where-Object { $_.vendor -eq 'NewVendorX' }) | Should -HaveCount 1
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-CnVendorRulesConfig: schema 1 legacy / replace:true / JSON hong' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-cfg-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $f1 = Join-Path $dir 'legacy.json'
            $json1 = '{"schema":1,"vendors":[{"vendor":"LegacyOnly","display":"Legacy Only","presence":{},"rules":[{"type":"folder","path":"C:\\Legacy","severity":"Medium"}]}]}'
            [System.IO.File]::WriteAllText($f1, $json1, (New-Object System.Text.UTF8Encoding($true)))
            $c1 = Get-CnVendorRulesConfig -File $f1
            $c1.Mode | Should -Be 'legacy'
            @($c1.Vendors).Count | Should -Be 1
            @($c1.Vendors)[0].vendor | Should -Be 'LegacyOnly'
            $f2 = Join-Path $dir 'replace.json'
            $json2 = '{"schema":2,"replace":true,"vendors":[{"vendor":"OnlyOne","display":"Only","presence":{},"rules":[{"type":"folder","path":"C:\\One","severity":"Info"}]}]}'
            [System.IO.File]::WriteAllText($f2, $json2, (New-Object System.Text.UTF8Encoding($true)))
            $c2 = Get-CnVendorRulesConfig -File $f2
            $c2.Mode | Should -Be 'replace'
            $c2.Replace | Should -BeTrue
            @($c2.Vendors).Count | Should -Be 1
            @($c2.Vendors)[0].vendor | Should -Be 'OnlyOne'
            $f3 = Join-Path $dir 'broken.json'
            [System.IO.File]::WriteAllText($f3, '{ not json', (New-Object System.Text.UTF8Encoding($true)))
            $c3 = Get-CnVendorRulesConfig -File $f3
            $c3.Mode | Should -Be 'builtin'
            $c3.Invalid | Should -BeTrue
            @($c3.Vendors).Count | Should -Be 87
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'New-CnRuleEditorState: builtin / override / custom / disabled' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-ed-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        $f = Join-Path $dir 'wintrash.cn-rules.json'
        try {
            $st0 = New-CnRuleEditorState -File $f
            $st0.Mode | Should -Be 'builtin'
            $st0.Legacy | Should -BeFalse
            $st0.Items.Count | Should -Be 87
            @($st0.Items | Where-Object { $_.Origin -ne 'builtin' }) | Should -HaveCount 0
            $json = '{"schema":2,"disabled":["QQ"],"vendors":[{"vendor":"WeChat","display":"WeChat Edited","presence":{"namePatterns":["WeChatEdited"]},"rules":[{"type":"folder","path":"C:\\x","severity":"High"}]},{"vendor":"NewVendorX","display":"New X","presence":{"namePatterns":["NewX"]},"rules":[{"type":"service","name":"NewXSvc","severity":"Medium"}]}]}'
            [System.IO.File]::WriteAllText($f, $json, (New-Object System.Text.UTF8Encoding($true)))
            $st = New-CnRuleEditorState -File $f
            $st.Mode | Should -Be 'merge'
            $st.Items.Count | Should -Be 88
            $wc = @($st.Items | Where-Object { $_.Vendor -eq 'WeChat' })[0]
            $wc.Origin | Should -Be 'override'
            $wc.Display | Should -Be 'WeChat Edited'
            $qq = @($st.Items | Where-Object { $_.Vendor -eq 'QQ' })[0]
            $qq.Origin | Should -Be 'builtin'
            $qq.Enabled | Should -BeFalse
            $nv = @($st.Items | Where-Object { $_.Vendor -eq 'NewVendorX' })[0]
            $nv.Origin | Should -Be 'custom'
            $nv.Enabled | Should -BeTrue
            @($st.Items | Where-Object { $_.Origin -eq 'builtin' }).Count | Should -Be 86
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'schema 1 legacy: chi doc + Convert-CnLegacyStateToV2 khoi phuc builtin' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-lg-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        $f = Join-Path $dir 'wintrash.cn-rules.json'
        try {
            $json = '{"schema":1,"vendors":[{"vendor":"MyLegacyApp","display":"My Legacy","presence":{"namePatterns":["MyLegacyApp"]},"rules":[{"type":"folder","path":"C:\\Legacy","severity":"Medium"}]}]}'
            [System.IO.File]::WriteAllText($f, $json, (New-Object System.Text.UTF8Encoding($true)))
            $st = New-CnRuleEditorState -File $f
            $st.Legacy | Should -BeTrue
            $st.Mode | Should -Be 'legacy'
            $st.Items.Count | Should -Be 1
            $st.Items[0].Origin | Should -Be 'legacy'
            @(Get-CnRuleEditorErrors -State $st).Count | Should -Be 1
            Convert-CnLegacyStateToV2 -State $st
            $st.Legacy | Should -BeFalse
            $st.Mode | Should -Be 'merge'
            $st.Replace | Should -BeFalse
            $st.Items.Count | Should -Be 88
            @($st.Items | Where-Object { $_.Vendor -eq 'MyLegacyApp' })[0].Origin | Should -Be 'custom'
            @($st.Items | Where-Object { $_.Origin -eq 'builtin' }).Count | Should -Be 87
            @(Get-CnRuleEditorErrors -State $st).Count | Should -Be 0
            $payload = ConvertTo-CnRulesPayload -State $st
            $payload['schema'] | Should -Be 2
            $payload['replace'] | Should -BeFalse
            @($payload['vendors']).Count | Should -Be 1
            $pv = @($payload['vendors'])[0]
            $pv['vendor'] | Should -Be 'MyLegacyApp'
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-CnRuleEditorErrors: bat loi nhap lieu truoc khi luu' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-err-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        $f = Join-Path $dir 'wintrash.cn-rules.json'
        try {
            $st = New-CnRuleEditorState -File $f
            $bad = ConvertTo-CnEditorVendor -Vendor ([pscustomobject]@{
                vendor = 'BadVendor'; display = 'Bad'
                presence = [pscustomobject]@{ namePatterns = @('['); folders = @(); registryKeys = @('Software\NoHive') }
                rules = @(
                    [pscustomobject]@{ type = 'bogus'; path = 'C:\x'; severity = 'Medium'; note = '' }
                    [pscustomobject]@{ type = 'folder'; path = ''; severity = 'Medium'; note = '' }
                    [pscustomobject]@{ type = 'service'; name = ''; severity = 'Medium'; note = '' }
                    [pscustomobject]@{ type = 'envVar'; hive = 'HKCR'; name = 'X'; path = ''; severity = 'Low'; note = '' }
                )
            }) -Origin 'custom'
            [void]$st.Items.Add($bad)
            $errs = @(Get-CnRuleEditorErrors -State $st)
            $joined = $errs -join ' | '
            $joined | Should -Match 'invalid namePattern'
            $joined | Should -Match 'presence\.registryKeys must start'
            $joined | Should -Match 'unknown type "bogus"'
            $joined | Should -Match 'folder requires path'
            $joined | Should -Match 'service requires name'
            $joined | Should -Match 'severity must be High/Medium/Info'
            $joined | Should -Match 'envVar hive must be HKLM/HKCU'
            $errs.Count | Should -BeGreaterOrEqual 7
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-CnRuleEditorErrors: thieu / trung vendor id' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-dup-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        $f = Join-Path $dir 'wintrash.cn-rules.json'
        try {
            $st = New-CnRuleEditorState -File $f
            $emptyV = [pscustomobject]@{ vendor = ''; display = 'NoId'; presence = [pscustomobject]@{}; rules = @() }
            [void]$st.Items.Add((ConvertTo-CnEditorVendor -Vendor $emptyV -Origin 'custom'))
            $dup = [pscustomobject]@{ vendor = 'DupVendor'; display = 'Dup'; presence = [pscustomobject]@{}; rules = @() }
            [void]$st.Items.Add((ConvertTo-CnEditorVendor -Vendor $dup -Origin 'custom'))
            [void]$st.Items.Add((ConvertTo-CnEditorVendor -Vendor $dup -Origin 'custom'))
            $errs = @(Get-CnRuleEditorErrors -State $st)
            $errs -join ' | ' | Should -Match 'vendor id required'
            $errs -join ' | ' | Should -Match 'duplicate vendor id'
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'ConvertTo-CnRulesPayload merge: chi ghi phan sua; replace giu toan bo' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-pay-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $st = New-CnRuleEditorState -File (Join-Path $dir 'none.json')
            $p = ConvertTo-CnRulesPayload -State $st
            $p['schema'] | Should -Be 2
            $p['replace'] | Should -BeFalse
            @($p['vendors']).Count | Should -Be 0
            @($p['disabled']).Count | Should -Be 0
            $st.Replace = $true
            $p2 = ConvertTo-CnRulesPayload -State $st
            $p2['replace'] | Should -BeTrue
            @($p2['vendors']).Count | Should -Be 87
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Save-CnRulesState: luu nguyen tu schema 2, chi ghi override/custom/disabled' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-save-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        $f = Join-Path $dir 'wintrash.cn-rules.json'
        try {
            $st = New-CnRuleEditorState -File $f
            $wc = @($st.Items | Where-Object { $_.Vendor -eq 'WeChat' })[0]
            $wc.Display = 'WeChat Edited'
            [void]$wc.Rules.Add([pscustomobject]@{ Type = 'file'; Hive = ''; Path = 'C:\x.dat'; Name = ''; Severity = 'High'; Note = 'custom' })
            $qq = @($st.Items | Where-Object { $_.Vendor -eq 'QQ' })[0]
            $qq.Enabled = $false
            $st.Dirty = $true
            $res = Save-CnRulesState -State $st
            $res.Ok | Should -BeTrue
            $res.Error | Should -Be ''
            (Test-Path -LiteralPath $f) | Should -BeTrue
            @(Get-ChildItem -LiteralPath $dir -Filter '*.tmp').Count | Should -Be 0
            $raw = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json
            $raw.schema | Should -Be 2
            $raw.replace | Should -BeFalse
            @($raw.vendors).Count | Should -Be 1
            $rv = @($raw.vendors)[0]
            $rv.vendor | Should -Be 'WeChat'
            $rv.display | Should -Be 'WeChat Edited'
            @($raw.disabled) | Should -Contain 'QQ'
            $st.Dirty | Should -BeFalse
            $cfg = Get-CnVendorRulesConfig -File $f
            $cfg.Mode | Should -Be 'merge'
            @($cfg.Vendors).Count | Should -Be 86
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Save-CnRulesState: state khong hop le -> khong ghi file, khong con tmp' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-savebad-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        $f = Join-Path $dir 'wintrash.cn-rules.json'
        try {
            $st = New-CnRuleEditorState -File $f
            $badV = [pscustomobject]@{ vendor = 'BadSave'; display = 'Bad'; presence = [pscustomobject]@{}; rules = @([pscustomobject]@{ type = 'nope'; path = 'C:\x'; severity = 'Medium'; note = '' }) }
            [void]$st.Items.Add((ConvertTo-CnEditorVendor -Vendor $badV -Origin 'custom'))
            $res = Save-CnRulesState -State $st
            $res.Ok | Should -BeFalse
            @($res.Errors).Count | Should -BeGreaterThan 0
            (Test-Path -LiteralPath $f) | Should -BeFalse
            @(Get-ChildItem -LiteralPath $dir -Filter '*.tmp').Count | Should -Be 0
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Invoke-CnVendorRuleTest: chi doc, khong them finding, khong xoa gi' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-testrule-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $file = Join-Path $dir 'a.txt'
            [System.IO.File]::WriteAllText($file, 'x')
            $v = [pscustomobject]@{
                vendor = 'TestOnlyVendor'; display = 'Test Only'
                presence = [pscustomobject]@{ namePatterns = @('^WinTrash_NoSuch_Installed_ZZZ$'); folders = @(); registryKeys = @() }
                rules = @([pscustomobject]@{ type = 'folder'; path = $dir; severity = 'High'; note = 'n' })
            }
            $before = $script:findings.Count
            $r = Invoke-CnVendorRuleTest -Vendor $v
            $r.Present | Should -BeFalse
            $r.Label | Should -Be 'Test Only'
            @($r.Hits).Count | Should -Be 1
            @($r.Hits)[0].RemoveKind | Should -Be 'RecycleDir'
            @($r.Hits)[0].Severity | Should -Be 'High'
            $script:findings.Count | Should -Be $before
            (Test-Path -LiteralPath $dir) | Should -BeTrue
            $vPresent = [pscustomobject]@{
                vendor = 'TestPresentVendor'; display = 'P'
                presence = [pscustomobject]@{ namePatterns = @(); folders = @($dir); registryKeys = @() }
                rules = @([pscustomobject]@{ type = 'folder'; path = $dir; severity = 'High'; note = '' })
            }
            $r2 = Invoke-CnVendorRuleTest -Vendor $vPresent
            $r2.Present | Should -BeTrue
            @($r2.Hits).Count | Should -Be 0
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Test-CnVendorPresent: presence.registryKeys bat ky key ton tai -> co mat' {
        $present = [pscustomobject]@{ presence = [pscustomobject]@{ namePatterns = @(); folders = @(); registryKeys = @('HKCU\Software') } }
        (Test-CnVendorPresent -Vendor $present) | Should -BeTrue
        $absent = [pscustomobject]@{ presence = [pscustomobject]@{ namePatterns = @(); folders = @(); registryKeys = @('HKCU\Software\WinTrashNoSuchKey_QZ_999') } }
        (Test-CnVendorPresent -Vendor $absent) | Should -BeFalse
        $none = [pscustomobject]@{ presence = [pscustomobject]@{ namePatterns = @(); folders = @(); registryKeys = @() } }
        (Test-CnVendorPresent -Vendor $none) | Should -BeFalse
    }
    It 'GUI: view Rules + 10 nut + luu/thi/convert/reload duoc noi day' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'x:Name="NavRules"'
        $src | Should -Match 'x:Name="ViewRules"'
        $src | Should -Match 'x:Name="RuleVendorList"'
        $src | Should -Match 'x:Name="RuleGrid"'
        foreach ($fn in 'Get-GuiRuleState', 'Update-GuiRules', 'Invoke-GuiRuleSave', 'Invoke-GuiRuleReload', 'Invoke-GuiRuleConvert', 'Invoke-GuiRuleTest', 'Invoke-GuiRuleNewVendor', 'Invoke-GuiRuleCloneVendor', 'Invoke-GuiRuleDeleteVendor', 'Invoke-GuiRuleToggleVendor', 'Invoke-GuiRuleAddRow', 'Invoke-GuiRuleDelRow', 'Initialize-GuiRuleGrid', 'Show-GuiRuleVendorDetail') {
            $src | Should -Match ('function ' + $fn)
        }
        foreach ($nm in 'BtnRuleSave', 'BtnRuleTest', 'BtnRuleConvert', 'BtnRuleReload', 'BtnRuleNewVendor', 'BtnRuleCloneVendor', 'BtnRuleDeleteVendor', 'BtnRuleToggleVendor', 'BtnRuleRestore', 'BtnRuleAddRow', 'BtnRuleDelRow') {
            $src | Should -Match ('x:Name="' + $nm + '"')
        }
        $src | Should -Match 'Save-CnRulesState'
        $src | Should -Match 'Invoke-CnVendorRuleTest'
        ([regex]::Matches($src, 'RuleOriginBuiltin = ')).Count | Should -Be 7
    }
}

Describe 'v1.9.1 M10: dinh huong nha cung cap' {
    It 'Add-Finding co tham so Vendor va luu vao finding' {
        $cmd = Get-Command Add-Finding
        ($cmd.Parameters.ContainsKey('Vendor')) | Should -BeTrue
        $cmd.Parameters['Vendor'].ParameterType | Should -Be ([string])
        $oldCount = $script:findings.Count
        try {
            Add-Finding -Category 'CnVendor' -Name 'n' -Target 't' -Detail 'd' -Vendor 'WeChat'
            $f = $script:findings[$script:findings.Count - 1]
            $f.Vendor | Should -Be 'WeChat'
            ($null -ne $f.PSObject.Properties['Vendor']) | Should -BeTrue
        } finally {
            while ($script:findings.Count -gt $oldCount) { $script:findings.RemoveAt($script:findings.Count - 1) }
        }
    }
    It 'CLI: -Action vendor/audit + -Name duoc khai bao va phan phoi trong main' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\[string\]\$Name'
        $src | Should -Match "'vendor'"
        $src | Should -Match "'audit'"
        $src | Should -Match 'Invoke-FlowVendor -L \$L -Name \$Name'
        $src | Should -Match 'Invoke-FlowAudit -L \$L'
        $src | Should -Match 'function Invoke-FlowVendor'
        $src | Should -Match 'function Show-StartupAuditReport'
        $src | Should -Match 'function Invoke-FlowAudit'
        $src | Should -Match "if \(\`$Quiet -and \`$Action -ne 'scan'\)"
    }
    It 'i18n co du khoa VendorCli/AuditCli/AuditTag cho ca 7 ngon ngu' {
        $keys = @('VendorCliUsage', 'VendorCliAvailable', 'VendorCliNoMatch', 'VendorCliTitle', 'VendorCliPresent', 'VendorCliAbsent', 'VendorCliNoHits', 'VendorCliHitCount', 'VendorCliHitLine', 'VendorCliDone', 'AuditCliTitle', 'AuditCliSummary', 'AuditCliEmpty', 'AuditCliNone', 'AuditCliDisclaimer', 'AuditCliHint', 'AuditTagUserWritable', 'AuditTagSuspiciousCommand', 'AuditTagSystemServiceUserDir', 'AuditTagDoubleExtension', 'AuditTagHidden', 'AuditTagRandomName', 'AuditTagBadSignature', 'AuditTagSignatureUnchecked')
        foreach ($lang in $script:LangOrder) {
            $t = Get-LangTable -Code $lang
            foreach ($k in $keys) {
                ($t.ContainsKey($k)) | Should -BeTrue -Because ("thieu khoa $k o $lang")
            }
        }
    }
    It 'GUI: CmbVendor loc theo Vendor, reset moi lan quet, khong ghi vao prefs' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'x:Name="CmbVendor"'
        $src | Should -Match 'function Update-GuiVendorFilter'
        $src | Should -Match 'if \(\$script:GuiFilterVendor -and \[string\]\$it\.Vendor -ne \$script:GuiFilterVendor\) \{ continue \}'
        ([regex]::Matches($src, '\$script:GuiFilterVendor = ''''')).Count | Should -BeGreaterOrEqual 3
        ([regex]::Matches($src, 'VendorAll = ')).Count | Should -Be 7
        ([regex]::Matches($src, 'VendorCliTitle = ')).Count | Should -Be 7
        $src | Should -Match 'public string Vendor \{ get; set; \}'
        $src | Should -Match 'GuiVendorLoading'
    }
    It 'GUI: ket qua quet tu runspace giu truong Vendor (dropdown khong con chi co All vendors)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match '(?s)\$script:GuiScanRunspaceScript = @''.*?Source = \[string\]\$f\.Source\s*\r?\n\s*Vendor = \[string\]\$f\.Vendor'
        $src | Should -Match '(?s)function Save-GuiScanCacheForElevate.*?Vendor = \[string\]\$it\.Vendor'
        $src | Should -Match '(?s)function Sync-GuiFindings.*?Vendor = \[string\]\$it\.Vendor'
        $src | Should -Match '(?s)function New-GuiRowFromFinding.*?\$item\.Vendor = \[string\]\$Finding\.Vendor'
        $src | Should -Match '(?s)function Refresh-GuiIgnoreState.*?Update-GuiVendorFilter'
        # runtime: Sync-GuiFindings giu Vendor tu GuiItems
        $oldItems = $script:GuiItems
        $oldFindings = $script:findings
        try {
            $script:GuiItems = [System.Collections.Generic.List[object]]::new()
            $script:GuiItems.Add([pscustomobject]@{
                Category = 'CnVendor'; Severity = 'High'; Name = 'n'; Target = 'C:\x'; Detail = 'd'
                SizeMB = 1.0; RemoveKind = 'RecycleDir'; RemoveData = @{ Path = 'C:\x' }
                Source = 's'; Vendor = 'WeChat'; Ignored = $false
            })
            $script:GuiItems.Add([pscustomobject]@{
                Category = 'TempFile'; Severity = 'Info'; Name = 't'; Target = 'C:\y'; Detail = 'd'
                SizeMB = 0.0; RemoveKind = 'RecycleFile'; RemoveData = @{ Path = 'C:\y' }
                Source = ''; Vendor = ''; Ignored = $false
            })
            Sync-GuiFindings
            $script:findings.Count | Should -Be 2
            $script:findings[0].Vendor | Should -Be 'WeChat'
            $script:findings[1].Vendor | Should -Be ''
        } finally {
            $script:GuiItems = $oldItems
            $script:findings = $oldFindings
        }
    }
}

Describe 'v1.9.1 M2: kiem tra an toan muc tu khoi dong' {
    It 'ConvertTo-AuditExecutable: co nhay / khong nhay / bien moi truong / \\?\\' {
        (ConvertTo-AuditExecutable -Command '"C:\Program Files\App\app.exe" --flag') | Should -Be 'C:\Program Files\App\app.exe'
        (ConvertTo-AuditExecutable -Command 'C:\Program Files\Gone App\gone.exe /x') | Should -Be 'C:\Program Files\Gone App\gone.exe'
        (ConvertTo-AuditExecutable -Command '%SystemRoot%\System32\cmd.exe /c echo hi') | Should -Be (Join-Path $env:SystemRoot 'System32\cmd.exe')
        (ConvertTo-AuditExecutable -Command '\\?\C:\Temp\a.exe') | Should -Be 'C:\Temp\a.exe'
        (ConvertTo-AuditExecutable -Command '') | Should -Be ''
        (ConvertTo-AuditExecutable -Command '   ') | Should -Be ''
    }
    It 'Get-AuditCommandFlags: nhan dien tham so dang ngo' {
        @(Get-AuditCommandFlags -Command 'powershell.exe -EncodedCommand AAAA') | Should -Contain '-EncodedCommand'
        @(Get-AuditCommandFlags -Command 'powershell -w hidden -c x') | Should -Contain '-WindowStyle Hidden'
        @(Get-AuditCommandFlags -Command 'powershell.exe -ExecutionPolicy Bypass -File x.ps1') | Should -Contain '-ExecutionPolicy Bypass'
        @(Get-AuditCommandFlags -Command 'powershell -command [Convert]::FromBase64String("x")') | Should -Contain 'FromBase64String'
        @(Get-AuditCommandFlags -Command 'C:\App\app.exe --normal').Count | Should -Be 0
        @(Get-AuditCommandFlags -Command '').Count | Should -Be 0
    }
    It 'Test-AuditDoubleExtension / Test-AuditRandomName / Test-AuditHiddenFile' {
        (Test-AuditDoubleExtension -Path 'C:\x\invoice.pdf.exe') | Should -BeTrue
        (Test-AuditDoubleExtension -Path 'C:\x\photo.jpg.exe') | Should -BeTrue
        (Test-AuditDoubleExtension -Path 'C:\x\shop.scr') | Should -BeFalse
        (Test-AuditDoubleExtension -Path 'C:\x\app.exe') | Should -BeFalse
        (Test-AuditRandomName -Path 'C:\x\aB3dE5fG7h.exe') | Should -BeTrue
        (Test-AuditRandomName -Path 'C:\x\Abcdef1234.exe') | Should -BeTrue
        (Test-AuditRandomName -Path 'C:\x\Notepad.exe') | Should -BeFalse
        (Test-AuditRandomName -Path 'C:\x\abc1234567.exe') | Should -BeFalse
        (Test-AuditRandomName -Path 'C:\x\Ab3.exe') | Should -BeFalse
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-hidden-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $f = Join-Path $dir 'a.txt'
            [System.IO.File]::WriteAllText($f, 'x')
            (Test-AuditHiddenFile -Path $f) | Should -BeFalse
            [System.IO.File]::SetAttributes($f, [System.IO.FileAttributes]::Hidden)
            (Test-AuditHiddenFile -Path $f) | Should -BeTrue
            [System.IO.File]::SetAttributes($f, [System.IO.FileAttributes]::Normal)
            (Test-AuditHiddenFile -Path (Join-Path $dir 'nope.txt')) | Should -BeFalse
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-AuditSignatureStatus: nguong thoi gian, cache theo exe, bo qua duong dan he thong' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-sig-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $f = Join-Path $dir 'a.exe'
            [System.IO.File]::WriteAllText($f, 'x')
            $ctx = New-AuditSignatureContext -BudgetSeconds 4.0 -Signer { param($p) 'Valid' } -FakeClock { 0.0 }
            $r1 = Get-AuditSignatureStatus -Path $f -Context $ctx
            $r1.Code | Should -Be 'Valid'
            $r2 = Get-AuditSignatureStatus -Path $f -Context $ctx
            $r2.Code | Should -Be 'Valid'
            $ctx.Checked | Should -Be 1
            $ctx.Reused | Should -Be 1
            $ctx2 = New-AuditSignatureContext -BudgetSeconds 4.0 -Signer { 'Valid' } -FakeClock { 10.0 }
            (Get-AuditSignatureStatus -Path $f -Context $ctx2).Code | Should -Be 'Unchecked'
            $ctx3 = New-AuditSignatureContext -Signer { 'NotSigned' } -FakeClock { 0.0 }
            (Get-AuditSignatureStatus -Path $f -Context $ctx3).Code | Should -Be 'Invalid'
            (Get-AuditSignatureStatus -Path (Join-Path $env:SystemRoot 'System32\cmd.exe')).Code | Should -Be 'Skipped'
            (Get-AuditSignatureStatus -Path (Join-Path $dir 'missing.exe')).Code | Should -Be 'Skipped'
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-AuditEntryTags: thu muc nguoi dung + tham so dang ngo + duoi kep + chua kiem chu ky' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-tags-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $exe = Join-Path $dir 'invoice.pdf.exe'
            [System.IO.File]::WriteAllText($exe, 'MZ')
            $ctx = New-AuditSignatureContext -BudgetSeconds 4.0 -Signer { 'Valid' } -FakeClock { 99.0 }
            $e = [pscustomobject]@{ Source = 'Run'; Name = 'upd'; Command = ('"' + $exe + '" -w hidden'); Executable = $exe; Account = ''; EntryFile = '' }
            $tags = @(Get-AuditEntryTags -Entry $e -Context $ctx)
            $ids = @($tags | ForEach-Object { $_.Id })
            $ids | Should -Contain 'UserWritable'
            $ids | Should -Contain 'SuspiciousCommand'
            $ids | Should -Contain 'DoubleExtension'
            $ids | Should -Contain 'SignatureUnchecked'
            $ids | Should -Not -Contain 'BadSignature'
            $ids | Should -Not -Contain 'RandomName'
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-AuditEntryTags: service SYSTEM chay tu thu muc nguoi dung' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-svc-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $exe = Join-Path $dir 'svc.exe'
            [System.IO.File]::WriteAllText($exe, 'MZ')
            $ctx = New-AuditSignatureContext -BudgetSeconds 4.0 -Signer { 'Valid' } -FakeClock { 0.0 }
            $e = [pscustomobject]@{ Source = 'Service'; Name = 'SvcX'; Command = $exe; Executable = $exe; Account = 'LocalSystem'; EntryFile = '' }
            $ids = @(Get-AuditEntryTags -Entry $e -Context $ctx | ForEach-Object { $_.Id })
            $ids | Should -Contain 'SystemServiceUserDir'
            $ids | Should -Contain 'UserWritable'
            $ids | Should -Not -Contain 'BadSignature'
            $e2 = [pscustomobject]@{ Source = 'Service'; Name = 'SvcY'; Command = $exe; Executable = $exe; Account = 'NT AUTHORITY\NetworkService'; EntryFile = '' }
            $ids2 = @(Get-AuditEntryTags -Entry $e2 -Context $ctx | ForEach-Object { $_.Id })
            $ids2 | Should -Not -Contain 'SystemServiceUserDir'
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-AuditEntryTags: chu ky khong hop le -> BadSignature' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-badsig-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $exe = Join-Path $dir 'app.exe'
            [System.IO.File]::WriteAllText($exe, 'MZ')
            $ctx = New-AuditSignatureContext -BudgetSeconds 4.0 -Signer { 'HashMismatch' } -FakeClock { 0.0 }
            $e = [pscustomobject]@{ Source = 'Run'; Name = 'x'; Command = $exe; Executable = $exe; Account = ''; EntryFile = '' }
            $tags = @(Get-AuditEntryTags -Entry $e -Context $ctx)
            $ids = @($tags | ForEach-Object { $_.Id })
            $ids | Should -Contain 'BadSignature'
            $dt = @($tags | Where-Object { $_.Id -eq 'BadSignature' })[0].Detail
            $dt | Should -Be 'HashMismatch'
            (Get-AuditTagLabel -Id 'BadSignature' -L @{ AuditTagBadSignature = 'X' }) | Should -Be 'X'
            (Get-AuditTagLabel -Id 'NoSuchTag' -L @{}) | Should -Be 'NoSuchTag'
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Invoke-StartupAudit -Entries: chi doc, tong hop dung, khong them finding' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-audit-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $exe = Join-Path $dir 'tool.exe'
            [System.IO.File]::WriteAllText($exe, 'MZ')
            $sysExe = Join-Path $env:SystemRoot 'System32\cmd.exe'
            $e1 = [pscustomobject]@{ Source = 'Run'; Name = 'bad'; Command = $exe; Executable = $exe; Account = ''; EntryFile = '' }
            $e2 = [pscustomobject]@{ Source = 'Run'; Name = 'sys'; Command = $sysExe; Executable = $sysExe; Account = ''; EntryFile = '' }
            $before = $script:findings.Count
            $r = Invoke-StartupAudit -BudgetSeconds 4.0 -Entries @($e1, $e2) -Signer { 'Valid' }
            $r.Total | Should -Be 2
            $r.Tagged | Should -Be 1
            @($r.Results).Count | Should -Be 1
            @($r.Results)[0].Source | Should -Be 'Run'
            @($r.Results)[0].Name | Should -Be 'bad'
            @(@($r.Results)[0].Tags).Count | Should -BeGreaterThan 0
            $r.SignatureChecked | Should -Be 1
            $script:findings.Count | Should -Be $before
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'GUI: nut kiem tra an toan + panel + runspace + su kien audit-done' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'x:Name="BtnHealthAudit"'
        $src | Should -Match 'x:Name="AuditList"'
        $src | Should -Match 'function Start-GuiAuditJob'
        $src | Should -Match 'function Update-GuiAuditPanel'
        $src | Should -Match 'GuiAuditRunspaceScript'
        $src | Should -Match 'audit-done'
        $src | Should -Match 'Show-StartupAuditReport'
        ([regex]::Matches($src, 'AuditCliTitle = ')).Count | Should -Be 7
        ([regex]::Matches($src, 'AuditTagUserWritable = ')).Count | Should -Be 7
        ([regex]::Matches($src, 'AuditIdle = ')).Count | Should -Be 7
    }
}

Describe 'v1.9.1 M8: quan tri backup (luu giu / nen zip / goi di chuyen)' {
    It 'Get-BackupPolicy: mac dinh 5/30, doc BackupKeep/BackupDays' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-pol-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $p0 = Get-BackupPolicy -PrefsFile (Join-Path $dir 'nope.json')
            $p0.Keep | Should -Be 5
            $p0.Days | Should -Be 30
            $f1 = Join-Path $dir 'g1.json'
            [System.IO.File]::WriteAllText($f1, '{"Width":1000,"BackupKeep":3,"BackupDays":14}', (New-Object System.Text.UTF8Encoding($true)))
            $p1 = Get-BackupPolicy -PrefsFile $f1
            $p1.Keep | Should -Be 3
            $p1.Days | Should -Be 14
            $f2 = Join-Path $dir 'g2.json'
            [System.IO.File]::WriteAllText($f2, '{"BackupKeep":0,"BackupDays":"abc"}', (New-Object System.Text.UTF8Encoding($true)))
            $p2 = Get-BackupPolicy -PrefsFile $f2
            $p2.Keep | Should -Be 5
            $p2.Days | Should -Be 30
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-BackupRetention: giu khi trong top Keep HOAC con trong Days' {
        $now = [datetime]::ParseExact('20260121_120000', 'yyyyMMdd_HHmmss', [System.Globalization.CultureInfo]::InvariantCulture)
        $batches = @(
            @{ Name = '20260101_010101' }, @{ Name = '20260110_010101' }, @{ Name = '20260120_010101' }, @{ Name = '20260105_010101' }
        )
        $r = Get-BackupRetention -Batches $batches -Keep 1 -Days 15 -Now $now
        @($r.Suggested) | Should -Be @('20260101_010101', '20260105_010101')
        @($r.Kept) | Should -Contain '20260120_010101'
        @($r.Kept) | Should -Contain '20260110_010101'
        @($r.Kept) | Should -Not -Contain '20260101_010101'
        $r2 = Get-BackupRetention -Batches $batches -Keep 2 -Days 1 -Now $now
        @($r2.Kept) | Should -Contain '20260120_010101'
        @($r2.Kept) | Should -Contain '20260110_010101'
        @($r2.Suggested) | Should -Contain '20260105_010101'
    }
    It 'Get-BackupGovernance: danh dau de xuat/giu lai + thong ke, khong xoa gi' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-gov-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $root -Force)
        try {
            foreach ($n in '20260101_010101', '20260105_010101', '20260120_010101') {
                $d = Join-Path $root $n
                [void](New-Item -ItemType Directory -Path $d -Force)
                [System.IO.File]::WriteAllText((Join-Path $d 'f.txt'), 'hello')
            }
            [System.IO.File]::WriteAllText((Join-Path $root '20260101_010101.zip'), 'zipdata')
            $pf = Join-Path $root 'prefs.json'
            [System.IO.File]::WriteAllText($pf, '{"BackupKeep":1,"BackupDays":1}', (New-Object System.Text.UTF8Encoding($true)))
            $now = [datetime]::ParseExact('20260121_120000', 'yyyyMMdd_HHmmss', [System.Globalization.CultureInfo]::InvariantCulture)
            $g = Get-BackupGovernance -Root $root -PrefsFile $pf -Now $now
            $g.BatchCount | Should -Be 3
            $g.ZipCount | Should -Be 1
            $g.Policy.Keep | Should -Be 1
            $b1 = @($g.Batches | Where-Object { $_.Name -eq '20260120_010101' })[0]
            $b1.KeepFlag | Should -BeTrue
            $b1.Suggested | Should -BeFalse
            $b2 = @($g.Batches | Where-Object { $_.Name -eq '20260101_010101' })[0]
            $b2.Suggested | Should -BeTrue
            $b2.HasZip | Should -BeTrue
            $b2.Bytes | Should -BeGreaterThan 0
            $g.TotalMB | Should -BeGreaterOrEqual 0
            (Test-Path -LiteralPath (Join-Path $root '20260101_010101')) | Should -BeTrue
            (Test-Path -LiteralPath (Join-Path $root '20260105_010101')) | Should -BeTrue
            ([regex]::Matches((Get-Content -LiteralPath (Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1') -Raw -Encoding UTF8), 'Get-BackupGovernance -Root')).Count | Should -BeGreaterOrEqual 1
        } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Invoke-BackupArchive: tao zip, kiem tra so muc == so file roi moi xoa thu muc goc' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-arc-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $root -Force)
        try {
            $bd = Join-Path $root '20260101_020202'
            [void](New-Item -ItemType Directory -Path (Join-Path $bd 'sub') -Force)
            [System.IO.File]::WriteAllText((Join-Path $bd 'a.txt'), 'aaa')
            [System.IO.File]::WriteAllText((Join-Path $bd 'sub\b.txt'), 'bbb')
            $zip = Join-Path $root '20260101_020202.zip'
            $r = Invoke-BackupArchive -BatchDir $bd -ZipPath $zip
            $r.Ok | Should -BeTrue
            $r.Files | Should -Be 2
            $r.Entries | Should -Be 2
            (Test-Path -LiteralPath $bd) | Should -BeFalse
            (Test-Path -LiteralPath $zip -PathType Leaf) | Should -BeTrue
            Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
            $z = [System.IO.Compression.ZipFile]::OpenRead($zip)
            try { @($z.Entries).Count | Should -Be 2 } finally { $z.Dispose() }
        } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Invoke-BackupArchive: zip da ton tai -> that bai, giu nguyen thu muc goc' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-arc2-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $root -Force)
        try {
            $bd = Join-Path $root '20260102_020202'
            [void](New-Item -ItemType Directory -Path $bd -Force)
            [System.IO.File]::WriteAllText((Join-Path $bd 'a.txt'), 'aaa')
            $zip = Join-Path $root '20260102_020202.zip'
            [System.IO.File]::WriteAllText($zip, 'old')
            $r = Invoke-BackupArchive -BatchDir $bd -ZipPath $zip
            $r.Ok | Should -BeFalse
            (Test-Path -LiteralPath $bd) | Should -BeTrue
            (Test-Path -LiteralPath $zip -PathType Leaf) | Should -BeTrue
            (Get-Content -LiteralPath $zip -Raw) | Should -Be 'old'
        } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Remove-BackupBatch / Remove-BackupZip: xoa sau xac nhan, tra Ok + Bytes' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-rmbk-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $root -Force)
        try {
            $bd = Join-Path $root '20260102_030303'
            [void](New-Item -ItemType Directory -Path $bd -Force)
            [System.IO.File]::WriteAllText((Join-Path $bd 'f.txt'), 'hello')
            $rb = Remove-BackupBatch -Dir $bd
            $rb.Ok | Should -BeTrue
            (Test-Path -LiteralPath $bd) | Should -BeFalse
            $zf = Join-Path $root 'x.zip'
            [System.IO.File]::WriteAllText($zf, 'zz')
            $rz = Remove-BackupZip -Path $zf
            $rz.Ok | Should -BeTrue
            (Test-Path -LiteralPath $zf) | Should -BeFalse
            (Remove-BackupBatch -Dir $bd).Ok | Should -BeFalse
            (Remove-BackupZip -Path $zf).Ok | Should -BeFalse
        } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'New-MigrationPackage: gom snapshots + cau hinh, tuy chon kem WinTrashBackups' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-mig-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path (Join-Path $root 'WinTrashSnapshots\s1') -Force)
        [void](New-Item -ItemType Directory -Path (Join-Path $root 'WinTrashBackups\20260101_010101') -Force)
        try {
            [System.IO.File]::WriteAllText((Join-Path $root 'WinTrashSnapshots\s1\a.json'), '{}')
            [System.IO.File]::WriteAllText((Join-Path $root 'WinTrashBackups\20260101_010101\b.txt'), 'x')
            [System.IO.File]::WriteAllText((Join-Path $root 'wintrash.cn-rules.json'), '{}')
            Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
            $out1 = Join-Path $root 'mig1.zip'
            $r1 = New-MigrationPackage -Root $root -Dest $out1
            $r1.Ok | Should -BeTrue
            $r1.Files | Should -Be 2
            $z1 = [System.IO.Compression.ZipFile]::OpenRead($out1)
            try { $n1 = @($z1.Entries | ForEach-Object { $_.FullName }) } finally { $z1.Dispose() }
            $n1 | Should -Contain 'WinTrashSnapshots/s1/a.json'
            $n1 | Should -Contain 'wintrash.cn-rules.json'
            ($n1 -join '|') | Should -Not -Match 'WinTrashBackups/'
            $out2 = Join-Path $root 'mig2.zip'
            $r2 = New-MigrationPackage -Root $root -Dest $out2 -IncludeBackups
            $r2.Ok | Should -BeTrue
            $z2 = [System.IO.Compression.ZipFile]::OpenRead($out2)
            try { $n2 = @($z2.Entries | ForEach-Object { $_.FullName }) } finally { $z2.Dispose() }
            $n2 | Should -Contain 'WinTrashBackups/20260101_010101/b.txt'
        } finally { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'GUI: governance + runspace archive/migrate/delete + khong tu dong xoa' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'function Update-GuiBackupList'
        $src | Should -Match 'function Start-GuiBackupJob'
        $src | Should -Match 'GuiBackupRunspaceScript'
        $src | Should -Match 'backup-op-done'
        $src | Should -Match 'ChkMigrateBackups'
        $src | Should -Match 'New-MigrationPackage'
        $src | Should -Match 'function Invoke-BackupArchive'
        ([regex]::Matches($src, 'BackupGovSummary = ')).Count | Should -Be 7
        ([regex]::Matches($src, 'BackupSuggested = ')).Count | Should -Be 7
        ([regex]::Matches($src, 'BackupRetained = ')).Count | Should -Be 7
        ([regex]::Matches($src, 'BackupCli|BackupKeep|BackupDays')).Count | Should -BeGreaterOrEqual 1
    }
}

Describe 'v1.9.1: phien ban va GuiText' {
    It 'VERSION = 1.9.4.2 va WinTrashVersion = 1.9.4.2' {
        $root = Split-Path -Parent $PSScriptRoot
        (Get-Content -LiteralPath (Join-Path $root 'VERSION') -Raw).Trim() | Should -Be '1.9.4.2'
        $script:WinTrashVersion.ToString() | Should -Be '1.9.4.2'
    }
    It '7 ngon ngu GuiText cung tap khoa (gom khoa moi rules/audit/backup) = 257' {
        $zhKeys = (@($script:GuiText['zh'].Keys) | Sort-Object) -join ','
        foreach ($lang in 'en', 'ja', 'ko', 'zh-TW', 'vi', 'ru') {
            (@($script:GuiText[$lang].Keys) | Sort-Object) -join ',' | Should -Be $zhKeys -Because "GuiText '$lang' phai du khoa nhu 'zh'"
        }
        @($script:GuiText['zh'].Keys).Count | Should -Be 362
        $t = $script:GuiText['zh']
        foreach ($k in 'NavRules', 'RuleSave', 'RuleTest', 'RuleConvert', 'RuleReload', 'AuditIdle', 'BackupGovSummary', 'BackupBtnMigrate', 'BackupIncludeBackups', 'VendorAll', 'RuleRestoreVendor', 'RuleRestored', 'RuleRestoreRemoveAsk', 'RuleRestoreRemoved', 'RuleReloadAsk', 'RuleRowNeedSelect', 'RuleCloned', 'RuleBuiltinLocked', 'RuleTestHint', 'RuleTestHitMark', 'RuleTestMissMark', 'RuleTestNoRules') {
            ($t.ContainsKey($k)) | Should -BeTrue
        }
    }
}

Describe 'v1.9.1-fix: trinh sua quy tac (builtin readonly / chon dong / khoi phuc 1 vendor / goi y de hieu / footer)' {
    It 'nut AddRow/DelRow bi vo hieu khi vendor builtin hoac legacy (co visual)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'function Set-GuiRuleButtons'
        $src | Should -Match "\[\x27BtnRuleAddRow\x27\]\.IsEnabled = \`$canEdit"
        $src | Should -Match "\[\x27BtnRuleDelRow\x27\]\.IsEnabled = \(\`$canEdit -and \`$rowSel\)"
        $src | Should -Match 'RuleBuiltinLocked'
        $src | Should -Match "Show-GuiRuleVendorDetail -Item \`$script:GuiRuleSelItem"
        $src | Should -Match "BtnRuleRestore'\]\.Content = "
        $src | Should -Match 'RuleTestHint'
        $src | Should -Match 'WrapPanel Grid.Row="1"'
    }
    It 'RuleGrid co style dong duoc chon (IsSelected trigger)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'x:Key="RuleGridRowStyle"'
        $src | Should -Match 'RowStyle="\{StaticResource RuleGridRowStyle\}"'
        $src | Should -Match '(?s)RuleGridRowStyle.*?Property="IsSelected" Value="True".*?Background'
        $src | Should -Match '(?s)Property="IsSelected" Value="True">\s*<Setter Property="Background" Value="#BFE6E9"/>\s*<Setter Property="Foreground"'
        $src | Should -Match "\[\x27RuleGrid\x27\]\.Add_SelectionChanged"
        $src | Should -Match "\[\x27RuleGrid\x27\]\.Add_CellEditEnding"
    }
    It 'khoi phuc 1 vendor (khong mat vendor khac) + reload hoi xac nhan khi co thay doi' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'function Invoke-GuiRuleRestore'
        $src | Should -Match "\[\x27BtnRuleRestore\x27\]\.Add_Click\(\{ Invoke-GuiRuleRestore \}\)"
        $src | Should -Match 'RuleReloadAsk'
        $src | Should -Match 'RuleRestoreRemoveAsk'
        $src | Should -Match 'New-CnRuleEditorState -File \(Get-CnVendorRulesFile\)'
        $src | Should -Match 'Show-GuiToast \(\[string\]\$T\.RuleCloned\)'
    }
    It 'footer khong con backtick-n nghia den (7 ngon ngu)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Not -Match 'SideFoot2 = \x27[^\x27]*`n'
        ([regex]::Matches($src, 'SideFoot2 = "')).Count | Should -Be 7
    }
    It 'van ban huong dan moi de hieu: khong con thuat ngu schema/merge trong mo ta dau trang' {
        $t = $script:GuiText['zh']
        $t['RulesSub'] | Should -Not -Match 'schema'
        $t['RuleNotice'] | Should -Not -Match 'schema'
        $t['RuleFieldPatterns'] | Should -Not -Match 'namePatterns'
        $t['RuleFieldRegKeys'] | Should -Not -Match 'registryKeys'
        foreach ($lang in $script:LangOrder) {
            $x = $script:GuiText[$lang]
            ($x.ContainsKey('RuleBuiltinLocked')) | Should -BeTrue -Because "thieu RuleBuiltinLocked o $lang"
            ($x.ContainsKey('RuleReloadAsk')) | Should -BeTrue -Because "thieu RuleReloadAsk o $lang"
            ($x.ContainsKey('RuleRestoreVendor')) | Should -BeTrue -Because "thieu RuleRestoreVendor o $lang"
        }
    }
}

Describe 'v1.9.1-fix2: thu chay tung dong (hit/miss) + toast khong rong' {
    It 'Invoke-CnVendorRuleTest tra ve RuleResults tung dong (hit/miss) va RuleCount' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-testrule2-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $missing = Join-Path $dir 'not-there-zzz'
            $v = [pscustomobject]@{
                vendor = 'TestOnlyVendor2'; display = 'Test Only 2'
                presence = [pscustomobject]@{ namePatterns = @('^WinTrash_NoSuch_Installed_ZZZ$'); folders = @(); registryKeys = @() }
                rules = @(
                    [pscustomobject]@{ type = 'folder'; path = $dir; severity = 'High'; note = 'n' },
                    [pscustomobject]@{ type = 'folder'; path = $missing; severity = 'Medium'; note = '' }
                )
            }
            $r = Invoke-CnVendorRuleTest -Vendor $v
            $r.RuleCount | Should -Be 2
            @($r.RuleResults).Count | Should -Be 2
            @($r.RuleResults)[0].Hit | Should -BeTrue
            @($r.RuleResults)[0].Type | Should -Be 'folder'
            @($r.RuleResults)[0].Target | Should -Be $dir
            @($r.RuleResults)[1].Hit | Should -BeFalse
            @($r.RuleResults)[1].Target | Should -Be $missing
            @($r.Hits).Count | Should -Be 1
            $vPresent = [pscustomobject]@{
                vendor = 'TestPresentVendor2'; display = 'P2'
                presence = [pscustomobject]@{ namePatterns = @(); folders = @($dir); registryKeys = @() }
                rules = @(
                    [pscustomobject]@{ type = 'folder'; path = $dir; severity = 'High'; note = '' },
                    [pscustomobject]@{ type = 'folder'; path = $missing; severity = 'Medium'; note = '' }
                )
            }
            $r2 = Invoke-CnVendorRuleTest -Vendor $vPresent
            $r2.Present | Should -BeTrue
            @($r2.Hits).Count | Should -Be 0
            $r2.RuleCount | Should -Be 2
            @($r2.RuleResults)[0].Hit | Should -BeTrue
            @($r2.RuleResults)[1].Hit | Should -BeFalse
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-CnVendorRuleTargetText mo ta duoc cac loai rule' {
        (Get-CnVendorRuleTargetText -Rule ([pscustomobject]@{ type = 'folder'; path = 'C://a' })) | Should -Be 'C://a'
        (Get-CnVendorRuleTargetText -Rule ([pscustomobject]@{ type = 'registryKey'; hive = 'HKCU'; path = 'Software\X' })) | Should -Be 'HKCU\Software\X'
        (Get-CnVendorRuleTargetText -Rule ([pscustomobject]@{ type = 'service'; name = 'SvcX' })) | Should -Be 'SvcX'
        (Get-CnVendorRuleTargetText -Rule ([pscustomobject]@{ type = 'task'; path = '\My'; name = 'T1' })) | Should -Be '\My\T1'
        (Get-CnVendorRuleTargetText -Rule ([pscustomobject]@{ type = 'envVar'; hive = 'HKCU'; name = 'MYVAR' })) | Should -Be 'HKCU :: MYVAR'
    }
    It 'GUI: Invoke-GuiRuleTest khong con bien $t de len $T, co nhan hit/miss va toast khong rong' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\$res = Invoke-CnVendorRuleTest'
        $src | Should -Not -Match '\$t = Invoke-CnVendorRuleTest'
        $src | Should -Match 'RuleTestHitMark'
        $src | Should -Match 'RuleTestMissMark'
        $src | Should -Match 'RuleResults'
        $src | Should -Match 'x:Name="TxtToast" Foreground="#FFFFFF" FontSize="12.5" TextWrapping="Wrap"'

        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-testgui-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        $oldTextCur = $script:GuiTextCur
        $oldSel = $script:GuiRuleSelItem
        $oldRefs = $script:GuiRefs
        $origToast = ${function:Show-GuiToast}
        $script:TestToastText = ''
        function Show-GuiToast { param([string]$Text, [double]$Seconds = 2.8) $script:TestToastText = [string]$Text }
        try {
            $raw = [pscustomobject]@{
                vendor = 'GuiTestVendor'; display = 'Gui Test'
                presence = [pscustomobject]@{ namePatterns = @('^WinTrash_NoSuch_Installed_ZZZ$'); folders = @(); registryKeys = @() }
                rules = @(
                    [pscustomobject]@{ type = 'folder'; path = $dir; severity = 'High'; note = '' },
                    [pscustomobject]@{ type = 'folder'; path = (Join-Path $dir 'nope-zzz'); severity = 'Medium'; note = '' }
                )
            }
            $item = ConvertTo-CnEditorVendor -Vendor $raw -Origin 'custom'
            $script:GuiTextCur = $script:GuiText['zh']
            $script:GuiRuleSelItem = $item
            $script:GuiRefs = @{ TxtRuleTestOut = [pscustomobject]@{ Text = '' }; RuleGrid = $null }
            Invoke-GuiRuleTest
            $out = [string]$script:GuiRefs['TxtRuleTestOut'].Text
            $out | Should -Match '命中 1 / 2'
            $out | Should -Match '命中'
            $out | Should -Match '未命中'
            $script:TestToastText | Should -Not -BeNullOrEmpty
            $script:TestToastText | Should -Match '试跑'
        } finally {
            ${function:Show-GuiToast} = $origToast
            $script:GuiTextCur = $oldTextCur
            $script:GuiRuleSelItem = $oldSel
            $script:GuiRefs = $oldRefs
            Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Describe 'v1.9.2 M1: phan tich dung luong (read-only + don co chon)' {
    It 'Get-SpaceCategories co dung 9 nhom, 3 nhom co the chon, 1 nhom chi goi y' {
        $c = @(Get-SpaceCategories)
        $c.Count | Should -Be 9
        @($c | Where-Object { [bool]$_.Cleanable }).Count | Should -Be 3
        @($c | Where-Object { [bool]$_.HintOnly }).Count | Should -Be 1
        @($c | Where-Object { $_.Id -eq 'UserTemp' }).Count | Should -Be 1
        @($c | Where-Object { $_.Id -eq 'WindowsTemp' }).Count | Should -Be 1
        @($c | Where-Object { $_.Id -eq 'CrashDumps' }).Count | Should -Be 1
        (@(Get-SpaceCleanableCategoryIds) -join ',') | Should -Be 'UserTemp,WindowsTemp,CrashDumps'
    }
    It 'Get-SpaceDirStats dem dung so file / bytes va thu thap Top' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-space-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            [System.IO.File]::WriteAllBytes((Join-Path $dir 'a.bin'), (New-Object byte[] 2048))
            [System.IO.File]::WriteAllBytes((Join-Path $dir 'b.bin'), (New-Object byte[] 1024))
            $sink = [System.Collections.Generic.List[object]]::new()
            $st = Get-SpaceDirStats -Path $dir -BudgetSeconds 5 -TopN 5 -TopSink $sink -Category 'Test'
            $st.Files | Should -Be 2
            $st.Bytes | Should -Be 3072
            $sink.Count | Should -Be 2
            $sink[0].Bytes | Should -Be 2048
            $sink[0].Cleanable | Should -BeFalse
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-SpaceDirStats danh dau Truncated khi vuot ngan sach' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-space-b-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            [System.IO.File]::WriteAllText((Join-Path $dir 'x.txt'), 'x')
            $st = Get-SpaceDirStats -Path $dir -Deadline 0 -MaxFiles 8000
            [bool]$st.Truncated | Should -BeTrue
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-SpaceDirStats duong dan khong ton tai -> 0, khong nem' {
        $st = Get-SpaceDirStats -Path (Join-Path ([System.IO.Path]::GetTempPath()) ('wt-missing-' + [guid]::NewGuid().ToString('N')))
        $st.Files | Should -Be 0
        $st.SizeMB | Should -Be 0
    }
    It 'Add-SpaceTopFile giu dung TopN giam dan va loai bo nho nhat' {
        $sink = [System.Collections.Generic.List[object]]::new()
        foreach ($n in 1, 9, 3, 7, 2) { [void](Add-SpaceTopFile -Sink $sink -Path "f$n" -Length ([double]$n) -Category 'C' -Cleanable $false -TopN 3) }
        $sink.Count | Should -Be 3
        (@($sink | ForEach-Object { [int]$_.Bytes }) -join ',') | Should -Be '9,7,3'
    }
    It 'Get-SpaceCleanableFindings chi lay file cu hon 24h va KHONG xoa file' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-space-old-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $old = Join-Path $dir 'old.tmp'
            $new = Join-Path $dir 'new.tmp'
            [System.IO.File]::WriteAllBytes($old, (New-Object byte[] 4096))
            [System.IO.File]::WriteAllBytes($new, (New-Object byte[] 4096))
            (Get-Item $old).LastWriteTime = (Get-Date).AddHours(-30)
            (Get-Item $new).LastWriteTime = (Get-Date).AddHours(-2)
            $r = Get-SpaceCleanableFindings -Paths @($dir) -CleanHours 24
            @($r.Findings).Count | Should -Be 1
            [string]$r.Findings[0].Target | Should -Be $old
            (Test-Path -LiteralPath $old) | Should -BeTrue
            (Test-Path -LiteralPath $new) | Should -BeTrue
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-SpaceCleanableFindings tao finding RecycleFile cho pipeline cu' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-space-rec-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $old = Join-Path $dir 'old.tmp'
            [System.IO.File]::WriteAllBytes($old, (New-Object byte[] 2048))
            (Get-Item $old).LastWriteTime = (Get-Date).AddDays(-2)
            $r = Get-SpaceCleanableFindings -Paths @($dir) -Label 'User Temp'
            $f = $r.Findings[0]
            $f.Category | Should -Be 'Space'
            $f.RemoveKind | Should -Be 'RecycleFile'
            $f.Source | Should -Be 'Space'
            $f.RemoveData.Path | Should -Be $old
            $f.Name | Should -Match 'User Temp'
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-SpaceCleanableFindings gioi han MaxFiles va danh dau Truncated' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-space-cap-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            for ($i = 0; $i -lt 4; $i++) {
                $f = Join-Path $dir ("f$i.tmp")
                [System.IO.File]::WriteAllBytes($f, (New-Object byte[] 64))
                (Get-Item $f).LastWriteTime = (Get-Date).AddDays(-2)
            }
            $r = Get-SpaceCleanableFindings -Paths @($dir) -MaxFiles 2
            @($r.Findings).Count | Should -Be 2
            [bool]$r.Truncated | Should -BeTrue
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'CLI co -Action space, khong them module vao quet mac dinh (22 module)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match "'space', 'appx'"
        $src | Should -Match 'Invoke-FlowSpace'
        $scanModules.Count | Should -Be 22
        @($scanModules | Where-Object { $_.Name -eq 'Appx' }).Count | Should -Be 0
    }
    It 'GUI co view thu 11 Space + the card + runspace + su kien' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'x:Name="NavSpace" Tag="space"'
        $src | Should -Match 'x:Name="ViewSpace"'
        foreach ($id in 'BtnSpaceSelectAll', 'BtnSpaceSelectNone', 'TxtSpaceChkHint', 'SpaceCatList', 'SpaceTopList', 'BtnSpaceRun', 'BtnSpaceClean') {
            $src | Should -Match ('x:Name="' + $id + '"')
        }
        $src | Should -Not -Match 'x:Name="ChkSpace'
        $src | Should -Match 'GuiSpaceRunspaceScript'
        $src | Should -Match "Type = 'space-done'"
        $src | Should -Match "\['BtnSpaceClean'\]\.Add_Click\(\{ Invoke-GuiSpaceClean \}\)"
        $src | Should -Match 'Add_MouseLeftButtonDown'
    }
    It 'M1 van ban huong dan de hieu: khong con Temp / CrashDumps / Top 20 / 10 giay' {
        $t = $script:GuiText['zh']
        foreach ($k in 'SpaceChkUserTemp', 'SpaceChkWinTemp', 'SpaceChkCrash') {
            ($t.ContainsKey($k)) | Should -BeFalse
        }
        foreach ($k in 'SpaceIntro', 'SpaceIdle', 'SpaceBusy', 'SpaceSummary', 'SpaceCatTitle', 'SpaceTopTitle', 'SpaceTruncated', 'SpaceDisclaimer', 'SpaceCleanAsk', 'SpaceCleanSelectOne', 'SpaceCleanNothing', 'SpaceCleanToast', 'SpaceSelectAllBtn', 'SpaceSelectNoneBtn', 'SpaceNoOldFiles', 'SpaceImpactEmpty', 'SpaceImpactNone', 'SpaceImpactRecycle', 'SpaceImpactHint') {
            $t[$k] | Should -Not -Match 'Temp|CrashDumps|Top 20|10 秒|只读统计|一键全清'
        }
        $t['SpaceChkHint'] | Should -Match '24 小时'
        $t['SpaceRunBtn'] | Should -Match '开始分析'
        $t['SpaceRunBtnAgain'] | Should -Match '重新分析'
        $L = $script:i18n['zh']
        foreach ($k in 'SpaceTitle', 'SpaceSummary', 'SpaceDisclaimer', 'MenuSpace') {
            $L[$k] | Should -Not -Match 'Temp|CrashDumps|Top 20|10 秒|只读统计'
        }
        foreach ($cat in @(Get-SpaceCategories)) {
            $cat.Label | Should -Not -Match 'Temp|CrashDumps|CBS|Prefetch|WER|Hibernation|Delivery|Cache|Logs'
        }
    }
    It 'Get-SpaceCategoryLabel / Get-SpaceAnalysis tra ve ten danh cho nguoi dung theo ngon ngu' {
        $Lzh = $script:i18n['zh']
        $Len = $script:i18n['en']
        Get-SpaceCategoryLabel -Id 'UserTemp' -L $Lzh | Should -Be '我的软件临时文件'
        Get-SpaceCategoryLabel -Id 'CrashDumps' -L $Lzh | Should -Be '程序崩溃记录'
        Get-SpaceCategoryLabel -Id 'UserTemp' -L $Len | Should -Be 'Temporary files from my apps'
        Get-SpaceCategoryLabel -Id 'UnknownId' -L $Lzh | Should -Be 'UnknownId'
        $a = Get-SpaceAnalysis -BudgetSeconds 0.5 -TopN 1 -L $Lzh
        @($a.Categories | Where-Object { $_.Id -eq 'UserTemp' })[0].Label | Should -Be '我的软件临时文件'
    }
    It 'GUI don space di qua hop thoai xac nhan / backup / recycle bin co san' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'function Show-GuiConfirm \{\s*param\(\[object\[\]\]\$Items = \$null\)'
        $src | Should -Match 'Show-GuiConfirm -Items \$items'
        $src | Should -Match '\$script:GuiConfirmItems'
        $src | Should -Not -Match '\$script:GuiSpacePending'
        $src | Should -Match 'Remove-SelectedFindings -Selected \$items'
    }
}

Describe 'v1.9.2 M3: Appx / UWP orphan audit (chi doc)' {
    It 'Test-AppxSystemPackage nhan dung whitelist Microsoft.* / Windows.*' {
        Test-AppxSystemPackage -Name 'Microsoft.WindowsCalculator' | Should -BeTrue
        Test-AppxSystemPackage -Name 'Windows.Client.WebExperience' | Should -BeTrue
        Test-AppxSystemPackage -Name 'MicrosoftWindows.Client.CBS' | Should -BeTrue
        Test-AppxSystemPackage -Name 'Contoso.MyApp' | Should -BeFalse
        Test-AppxSystemPackage -Name '' | Should -BeFalse
    }
    It 'Get-AppxVhdxHints tim thay .vhdx o tang 1' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-appx-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $vh = Join-Path $dir 'ext4.vhdx'
            [System.IO.File]::WriteAllText($vh, 'x')
            $hits = @(Get-AppxVhdxHints -InstallLocation $dir -PackageFamilyName '')
            $hits.Count | Should -Be 1
            $hits[0] | Should -Be $vh
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-AppxPackages -Entries loc system package va dem third-party / whitelist' {
        $entries = @(
            [pscustomobject]@{ Name = 'Microsoft.Edge'; PackageFamilyName = 'Microsoft.Edge_8wekyb3d8bbwe'; PackageFullName = 'Microsoft.Edge_1.0'; Publisher = 'CN=Microsoft'; InstallLocation = '' },
            [pscustomobject]@{ Name = 'Contoso.CoolApp'; PackageFamilyName = 'Contoso.CoolApp_abc123'; PackageFullName = 'Contoso.CoolApp_1.0'; Publisher = 'CN=Contoso'; InstallLocation = '' }
        )
        $r = Get-AppxPackages -Entries $entries -PackagesRoot (Join-Path ([System.IO.Path]::GetTempPath()) 'wt-no-such-root') -OrphanNames @()
        $r.Total | Should -Be 2
        $r.Whitelisted | Should -Be 1
        $r.ThirdParty | Should -Be 1
        @($r.Packages)[0].Name | Should -Be 'Contoso.CoolApp'
    }
    It 'Get-AppxPackages doi chieu orphan dirs, khong bao da cai dat la orphan' {
        $entries = @([pscustomobject]@{ Name = 'Contoso.CoolApp'; PackageFamilyName = 'Contoso.CoolApp_abc123'; PackageFullName = 'Contoso.CoolApp_1.0'; Publisher = 'CN=Contoso'; InstallLocation = '' })
        $r = Get-AppxPackages -Entries $entries -PackagesRoot 'C:\FakePackages' -OrphanNames @('Contoso.CoolApp_abc123', 'Old.Orphan_xyz')
        $r.Orphans | Should -Be 1
        @($r.OrphanDirs)[0].Name | Should -Be 'Old.Orphan_xyz'
    }
    It 'Get-AppxPackages hoan toan chi doc (khong xoa gi)' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-appx-ro-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        $sub = Join-Path $dir 'Orphan_xyz'
        [void](New-Item -ItemType Directory -Path $sub -Force)
        try {
            [System.IO.File]::WriteAllText((Join-Path $sub 'keep.txt'), 'keep')
            $r = Get-AppxPackages -Entries @() -PackagesRoot $dir
            $r.Orphans | Should -Be 1
            (Test-Path -LiteralPath (Join-Path $sub 'keep.txt')) | Should -BeTrue
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-AppxPackages co nhan dien /降级 AllUsers va khong nem loi' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'Get-AppxPackage -AllUsers'
        $src | Should -Match 'Degraded = \$true'
        $src | Should -Match "reason = 'NotAdministrator'"
        $src | Should -Match "reason = 'AllUsersFailed'"
    }
    It 'CLI co -Action appx va GUI co nut / panel / mo thu muc (khong xoa)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'Invoke-FlowAppx'
        $src | Should -Match 'x:Name="BtnHealthAppx"'
        $src | Should -Match 'x:Name="AppxList"'
        $src | Should -Match 'Start-Process explorer.exe'
        $src | Should -Not -Match 'Remove-AppxPackage'
    }
    It '7 ngon ngu i18n co du khoa M1/M3/M9' {
        foreach ($lang in $script:LangOrder) {
            $L = $script:i18n[$lang]
            foreach ($k in 'SpaceTitle', 'SpaceSummary', 'SpaceBusy', 'SpaceCatUserTemp', 'SpaceCatWindowsTemp', 'SpaceCatCrashDumps', 'SpaceCatWinUpdate', 'SpaceCatDeliveryOpt', 'SpaceCatThumbCache', 'SpaceCatCbsLogs', 'SpaceCatPrefetch', 'SpaceCatSysHints', 'SpaceCatFiles', 'SpaceCatOldFiles', 'SpaceTopLine', 'AppxTitle', 'AppxSummary', 'AppxDisclaimer', 'HealthScoreTitle', 'HealthScoreLine', 'HealthTrendTitle', 'HealthBattleLine', 'MenuSpace', 'MenuAppx') {
                ($L.ContainsKey($k)) | Should -BeTrue -Because "i18n $lang thieu $k"
            }
        }
    }
    It '7 ngon ngu GuiText co du khoa M1/M3' {
        foreach ($lang in $script:LangOrder) {
            $t = $script:GuiText[$lang]
            foreach ($k in 'NavSpace', 'SpaceTitle', 'SpaceIntro', 'SpaceRunBtn', 'SpaceRunBtnAgain', 'SpaceCleanBtn', 'SpaceChkHint', 'SpaceSelectAllBtn', 'SpaceSelectNoneBtn', 'SpaceNoOldFiles', 'SpaceImpactEmpty', 'SpaceImpactNone', 'SpaceImpactRecycle', 'SpaceImpactHint', 'SpaceIdle', 'SpaceSummary', 'SpaceCatTitle', 'SpaceTopTitle', 'SpaceDisclaimer', 'SpaceCleanSelectOne', 'AppxBtn', 'AppxTitle', 'AppxOpenDir') {
                ($t.ContainsKey($k)) | Should -BeTrue -Because "GuiText $lang thieu $k"
            }
        }
    }
}

Describe 'v1.9.2 M9: diem suc khoe, xu huong va chien bao' {
    It 'Get-HealthScore khong co finding -> 100 diem, hang A' {
        $s = Get-HealthScore -Items @()
        $s.Score | Should -Be 100
        $s.Grade | Should -Be 'A'
        @($s.Details).Count | Should -Be 0
    }
    It 'Get-HealthScore tru 2 / high, gioi han 30' {
        $items = @(1..20 | ForEach-Object { [pscustomobject]@{ Category = 'Folders'; Severity = 'High'; SizeMB = 0; RemoveKind = 'RecycleDir' } })
        $s = Get-HealthScore -Items $items
        $s.Details | Where-Object { $_.Id -eq 'HighItems' } | ForEach-Object { $_.Points | Should -Be 30 }
        $s.Score | Should -Be 70
    }
    It 'Get-HealthScore tru 1 / medium, gioi han 15' {
        $items = @(1..20 | ForEach-Object { [pscustomobject]@{ Category = 'Folders'; Severity = 'Medium'; SizeMB = 0; RemoveKind = 'None' } })
        $s = Get-HealthScore -Items $items
        $s.Details | Where-Object { $_.Id -eq 'MediumItems' } | ForEach-Object { $_.Points | Should -Be 15 }
        $s.Score | Should -Be 85
    }
    It 'Get-HealthScore loai kiem tra bao mat (-3 / item, max 25), khong cong them high' {
        $items = @(1..10 | ForEach-Object { [pscustomobject]@{ Category = 'IFEO'; Severity = 'High'; SizeMB = 0; RemoveKind = 'None' } })
        $s = Get-HealthScore -Items $items
        $s.Details | Where-Object { $_.Id -eq 'AuditItems' } | ForEach-Object { $_.Points | Should -Be 25 }
        (@($s.Details | Where-Object { $_.Id -eq 'HighItems' })).Count | Should -Be 0
        $s.Score | Should -Be 75
    }
    It 'Get-HealthScore tru theo the tich >500MB, gioi han 10' {
        $items = @([pscustomobject]@{ Category = 'Folders'; Severity = 'Info'; SizeMB = 3000; RemoveKind = 'None' })
        $s = Get-HealthScore -Items $items
        $s.Details | Where-Object { $_.Id -eq 'LargeSize' } | ForEach-Object { $_.Points | Should -Be 10 }
        $s.Score | Should -Be 90
    }
    It 'Get-HealthScore tru theo so muc co the don (>20), gioi han 10' {
        $items = @(1..70 | ForEach-Object { [pscustomobject]@{ Category = 'Folders'; Severity = 'Info'; SizeMB = 0; RemoveKind = 'RecycleDir' } })
        $s = Get-HealthScore -Items $items
        $s.Details | Where-Object { $_.Id -eq 'ManyRemovable' } | ForEach-Object { $_.Points | Should -Be 10 }
        $s.Score | Should -Be 90
    }
    It 'Get-HealthScore tong diem khong am va bang 100 - tong tru' {
        $items = @(1..30 | ForEach-Object { [pscustomobject]@{ Category = 'Tasks'; Severity = 'High'; SizeMB = 100; RemoveKind = 'RecycleDir' } })
        $s = Get-HealthScore -Items $items
        $s.Score | Should -BeGreaterOrEqual 0
        ($s.Score -le 100) | Should -BeTrue
        ($s.Penalty + $s.Score) | Should -Be 100
    }
    It 'Get-HealthScoreDetailLabel lay nhan theo ngon ngu' {
        (Get-HealthScoreDetailLabel -Id 'AuditItems' -L $script:i18n['zh']) | Should -Match '安全审计'
        (Get-HealthScoreDetailLabel -Id 'LargeSize' -L $script:i18n['en']) | Should -Match '500 MB'
    }
    It 'Get-ScanHistoryTrend tuong thich file cu (chi Ids) va file moi (Count/SizeMB/High/Score)' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-hist-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            @{ Date = '2026-12-20 10:00'; Ids = @('A|B|C', 'D|E|F', 'G|H|I') } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'scan_20261220_100000.json') -Encoding UTF8
            @{ Date = '2026-12-21 10:00'; Ids = @('A|B', 'C|D'); Count = 2; SizeMB = 12.5; High = 1; Score = 88 } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'scan_20261221_100000.json') -Encoding UTF8
            $t = @(Get-ScanHistoryTrend -Root $dir -Max 12)
            $t.Count | Should -Be 2
            $t[0].Legacy | Should -BeTrue
            $t[0].Score | Should -BeNullOrEmpty
            $t[0].Count | Should -Be 3
            $t[1].Legacy | Should -BeFalse
            $t[1].Score | Should -Be 88
            $t[1].SizeMB | Should -Be 12.5
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Get-ScanHistoryTrend gioi han 12 ban gan nhat' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-hist12-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            for ($i = 1; $i -le 15; $i++) {
                $name = ('scan_202612{0:D2}_100000.json' -f $i)
                @{ Date = "2026-12-$i"; Ids = @(); Count = 0; SizeMB = 0; High = 0; Score = 100 } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir $name) -Encoding UTF8
            }
            @(Get-ScanHistoryTrend -Root $dir -Max 12).Count | Should -Be 12
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'Save-ScanHistoryAndDiff -Silent ghi Count/SizeMB/High/Score va khong in diff' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-histsave-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        $oldFindings = @($script:findings.ToArray())
        try {
            $script:findings.Clear()
            Add-Finding -Category 'Folders' -Name 'N' -Target 'T' -Severity 'High' -SizeMB 3.5 -RemoveKind 'RecycleDir'
            Save-ScanHistoryAndDiff -L $script:i18n['zh'] -Silent -Root $dir
            $f = Get-ChildItem -LiteralPath $dir -Filter 'scan_*.json' | Select-Object -First 1
            $raw = Get-Content -LiteralPath $f.FullName -Raw | ConvertFrom-Json
            $raw.Count | Should -Be 1
            $raw.SizeMB | Should -Be 3.5
            $raw.High | Should -Be 1
            $raw.Score | Should -Be 98
        } finally {
            $script:findings.Clear()
            foreach ($f in $oldFindings) { $script:findings.Add($f) }
            Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    It 'Get-CleanBattleReport chi dem so item / batch, khong tao truong the tich' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-battle-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            $b1 = Join-Path $dir '20261220_100000'; [void](New-Item -ItemType Directory -Path $b1 -Force)
            $b2 = Join-Path $dir '20261221_100000'; [void](New-Item -ItemType Directory -Path $b2 -Force)
            Set-Content -LiteralPath (Join-Path $b1 'cleanup.log') -Value @('OK   [Folders] A -> C:\A', 'FAIL [Path] B - err') -Encoding UTF8
            Set-Content -LiteralPath (Join-Path $b2 'cleanup.log') -Value @('OK   [CnVendor] C -> C:\C') -Encoding UTF8
            $r = Get-CleanBattleReport -Root $dir
            $r.Batches | Should -Be 2
            $r.Ok | Should -Be 2
            $r.Fail | Should -Be 1
            @($r.PSObject.Properties.Name | Where-Object { $_ -match 'Freed|Bytes|SizeMB' }).Count | Should -Be 0
        } finally { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'CLI health末尾 them diem / xu huong / chien bao' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'function Show-HealthScoreReport'
        $src | Should -Match 'Show-HealthScoreReport -L \$L'
        $src | Should -Match 'Get-ScanHistoryTrend -Max 12'
    }
    It 'GUI co the score card / ham cap nhat / xu huong / chien bao' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'x:Name="HealthScoreCard"'
        $src | Should -Match 'function Update-GuiHealthScore'
        $src | Should -Match 'Update-GuiHealthScore\r?\n'
        $src | Should -Match 'Get-HealthScore -Items \$script:GuiItems'
        $src | Should -Match 'Get-CleanBattleReport'
    }
    It 'GUI quet cung ghi ScanHistory (ganh nang khong anh huong quet mac dinh)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'Save-ScanHistoryAndDiff -Silent'
        $src | Should -Match '-not \$AdminSupplement'
        $manifest = Get-Content -LiteralPath (Join-Path (Split-Path -Parent $PSScriptRoot) 'build/manifest.json') -Raw | ConvertFrom-Json
        @($manifest | Where-Object { $_ -eq 'src/40-scan/Appx.ps1' }).Count | Should -Be 1
        @($manifest | Where-Object { $_ -eq 'src/70-extras/space.ps1' }).Count | Should -Be 1
    }
}

Describe 'v1.9.2 交互修正: 影响面随视图与卡片选择联动' {
    It 'Get-SpaceSelectionSummary chi tinh nhom Cleanable + OldFiles>0 + da chon' {
        $cats = @(
            [pscustomobject]@{ Id = 'UserTemp'; Cleanable = $true; OldFiles = 100; OldSizeMB = 40.5 }
            [pscustomobject]@{ Id = 'WindowsTemp'; Cleanable = $true; OldFiles = 0; OldSizeMB = 0.0 }
            [pscustomobject]@{ Id = 'CrashDumps'; Cleanable = $true; OldFiles = 7; OldSizeMB = 3.2 }
            [pscustomobject]@{ Id = 'WinUpdate'; Cleanable = $false; OldFiles = 50; OldSizeMB = 99.0 }
        )
        $sel = @{ UserTemp = $true; WindowsTemp = $true; CrashDumps = $false; WinUpdate = $true }
        $s = Get-SpaceSelectionSummary -Categories $cats -Selected $sel
        $s.Files | Should -Be 100
        $s.SizeMB | Should -Be 40.5
        $s.Count | Should -Be 1
        [bool]$s.HasSelection | Should -BeTrue
        @($s.Categories)[0].Id | Should -Be 'UserTemp'
        $s2 = Get-SpaceSelectionSummary -Categories $cats -Selected @{}
        $s2.Files | Should -Be 0
        [bool]$s2.HasSelection | Should -BeFalse
        $s3 = Get-SpaceSelectionSummary -Categories @() -Selected $null
        [bool]$s3.HasSelection | Should -BeFalse
    }
    It 'GUI bo ScrollViewer ngang ngoai cung va cat duong dan dai + ToolTip' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Not -Match '<ScrollViewer Grid\.Row="2" HorizontalScrollBarVisibility="Auto"'
        $src | Should -Not -Match '<Grid MinWidth="1160">'
        $src | Should -Match 'TextTrimming\]::CharacterEllipsis'
        $src | Should -Match '\.ToolTip = \[string\]\$f\.Path'
        $src | Should -Match '\.ToolTip = \[string\]\$c\.Path'
    }
    It 'GUI chi hien impact panel o scan / space, an o 9 view con lai' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\$showImpact = \(\$v -eq ''scan'' -or \$v -eq ''space''\)'
        $src | Should -Match 'Set-GuiVisible \$refs\[''ImpactPanel''\] \$showImpact'
        $src | Should -Match 'x:Name="ImpactCol"'
        $src | Should -Match 'x:Name="ImpactPanel"'
        $src | Should -Match '\$refs\[''ImpactCol''\]\.Width'
    }
    It 'GUI card click chon / bo chon va impact panel doc lua chon card' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'function Invoke-GuiSpaceCardClick'
        $src | Should -Match 'function Set-GuiSpaceSelectionAll'
        $src | Should -Match 'function Clear-GuiSpaceSelection'
        $src | Should -Match 'function Update-GuiSpaceImpactBody'
        $src | Should -Match 'if \(\[string\]\$script:GuiView -eq ''space''\) \{'
        $src | Should -Match 'Get-SpaceSelectionSummary -Categories @\(\$res\.Categories\) -Selected \$script:GuiSpaceSelected'
    }
    It 'GUI card 0 old files bi disable va hien nhan khong co file cu' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\$selectable = \(\[bool\]\$c\.Cleanable -and \[int\]\$c\.OldFiles -gt 0\)'
        $src | Should -Match 'SpaceNoOldFiles'
        $src | Should -Match '\$chk\.IsHitTestVisible = \$false'
        $src | Should -Match 'Add_MouseLeftButtonDown\(\{ param\(\$s, \$e\) Invoke-GuiSpaceCardClick'
    }
    It 'GuiConfirmItems duoc dat khi co Items va xoa khi huy / xac nhan' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\$script:GuiConfirmItems = \$sel'
        $src | Should -Match '\$pending = \$script:GuiConfirmItems'
        $src | Should -Match '\$script:GuiConfirmItems = \$null'
        $src | Should -Not -Match 'GuiSpacePending'
        $cancel = [regex]::Match($src, "\['BtnCancelClean'\]\.Add_Click\(\{[\s\S]*?\}\)").Value
        $cancel | Should -Match '\$script:GuiConfirmItems = \$null'
    }
    It 'Invoke-GuiHealthClean (v1.9.4.2) gan IsSelected va nhay view scan, khong mo hop thoai xac nhan' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $block = [regex]::Match($src, 'function Invoke-GuiHealthClean \{[\s\S]*?\r?\n\}').Value
        $block.Length | Should -BeGreaterThan 0
        $block | Should -Not -Match 'Show-GuiConfirm'
        $block | Should -Match 'IsSelected'
        $block | Should -Match '\$script:GuiView = ''scan'''
    }
    It 'Invoke-GuiSpaceClean doc lua chon card, khong doc checkbox' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $block = [regex]::Match($src, 'function Invoke-GuiSpaceClean \{[\s\S]*?\r?\n\}').Value
        $block.Length | Should -BeGreaterThan 0
        $block | Should -Match 'Get-SpaceSelectionSummary'
        $block | Should -Not -Match 'ChkSpace'
        $block | Should -Not -Match 'GuiSpacePending'
    }
    It 'Impact panel button phan nhanh theo view (space => clean/clear cua space)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match 'if \(\[string\]\$script:GuiView -eq ''space''\) \{ Invoke-GuiSpaceClean \} else \{ Show-GuiConfirm \}'
        $src | Should -Match 'if \(\[string\]\$script:GuiView -eq ''space''\) \{ Clear-GuiSpaceSelection \} else \{ Set-GuiSelectionAll -Select \$false \}'
    }
}

Describe 'v1.9.3 E7: -DataDir portable data root' {
    It 'Get-WtDataDir uu tien -DataDir ro rang va tao thu muc' {
        $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-dd-' + [guid]::NewGuid().ToString('N'))
        try {
            $script:DataDir = $null
            $script:DataDirOverride = $tmp
            (Get-WtDataDir) | Should -Be $tmp.TrimEnd('\')
            (Test-Path -LiteralPath $tmp) | Should -BeTrue
            $script:DataDir | Should -Be $tmp.TrimEnd('\')
        } finally {
            $script:DataDir = $null
            $script:DataDirOverride = ''
            if (Test-Path -LiteralPath $tmp) { [System.IO.Directory]::Delete($tmp, $true) }
        }
    }
    It 'Khong co -DataDir: dung thu muc script neu ghi duoc' {
        $script:DataDir = $null
        $script:DataDirOverride = ''
        $d = Get-WtDataDir
        $d | Should -Be $PSScriptRoot.Substring(0, $PSScriptRoot.LastIndexOf('\tests'))
    }
    It 'Header / main / build co wiring -DataDir va truyen khi elevate' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\[string\]\$DataDir'
        $src | Should -Match 'function Get-WtDataDir'
        $src | Should -Match "'-DataDir'"
        $src | Should -Match '-Action clean-resume -DataDir'
        $src | Should -Match '\$script:GuiRoot = Get-WtDataDir'
        $needle = 'Join-Path \$PS' + 'criptRoot'
        ([regex]::Matches($src, $needle)).Count | Should -Be 0
    }
}

Describe 'v1.9.3 E5: diagnose bundle (redacted, read-only)' {
    It 'Hide-WtSensitiveText an username, computer name va duong dan Users' {
        $t = 'C:/Users/alice/AppData/Local/Temp/a.txt on PC-TEST-01 (alice)'
        $r = Hide-WtSensitiveText -Text $t -UserName 'alice' -ComputerName 'PC-TEST-01'
        $r | Should -Not -Match 'alice'
        $r | Should -Not -Match 'PC-TEST-01'
        $r | Should -Match '<user>'
        $r | Should -Match '<computer>'
        $r2 = Hide-WtSensitiveText -Text 'D:/Users/bob/file.log' -UserName 'none' -ComputerName 'none'
        $r2 | Should -Match 'D:/Users/<user>/file.log'
    }
    It 'Get-WtDiagnoseInfo va Format-WtDiagnoseText khong lo thong tin nhay cam' {
        $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-diag-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $tmp -Force)
        try {
            $info = Get-WtDiagnoseInfo -Root $tmp -UserName 'secretuser' -ComputerName 'secretpc'
            $info.Version | Should -Be '1.9.4.2'
            $info.IsAdmin | Should -BeOfType [bool]
            $txt = Format-WtDiagnoseText -Info $info
            $txt | Should -Match 'WinTrash-CN Diagnostics'
            $txt | Should -Not -Match 'secretuser'
            $txt | Should -Not -Match 'secretpc'
        } finally { [System.IO.Directory]::Delete($tmp, $true) }
    }
    It 'New-WtDiagnosePackage tao zip hop le, khong chua username that' {
        $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-diagz-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $tmp -Force)
        try {
            $pkg = New-WtDiagnosePackage -Root $tmp -OutputDir $tmp -UserName 'zzz_hidden_user'
            (Test-Path -LiteralPath $pkg.ZipPath) | Should -BeTrue
            $pkg.SizeKB | Should -BeGreaterThan 0
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $zip = [System.IO.Compression.ZipFile]::OpenRead($pkg.ZipPath)
            try {
                @($zip.Entries | ForEach-Object { $_.FullName }) | Should -Contain 'diagnose.txt'
                @($zip.Entries | ForEach-Object { $_.FullName }) | Should -Contain 'system.json'
            } finally { $zip.Dispose() }
        } finally { [System.IO.Directory]::Delete($tmp, $true) }
    }
    It 'CLI / GUI wiring diagnose' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match "'diagnose'"
        $src | Should -Match 'Invoke-FlowDiagnose'
        $src | Should -Match 'BtnExportDiag'
        $src | Should -Match 'New-WtDiagnosePackage'
    }
}

Describe 'v1.9.3 E8: vendor rules >= 80 va -Action rules self-check' {
    It 'Builtin co >= 80 nha cung cap, khong trung ID' {
        $cfg = Get-CnVendorBuiltinConfig
        @($cfg.vendors).Count | Should -BeGreaterOrEqual 80
        $ids = @($cfg.vendors | ForEach-Object { [string]$_.vendor })
        @($ids | Select-Object -Unique).Count | Should -Be $ids.Count
    }
    It 'Get-CnVendorRulesCheck tra ve thong ke doc khong' {
        $res = Get-CnVendorRulesCheck -IncludeHits
        $res.Total | Should -BeGreaterOrEqual 80
        $res.PresentCount | Should -BeGreaterOrEqual 0
        $res.Mode | Should -Be 'builtin'
        @($res.Rows).Count | Should -Be $res.Total
        foreach ($r in @($res.Rows) | Select-Object -First 5) {
            $r.PSObject.Properties.Name | Should -Contain 'Present'
            $r.PSObject.Properties.Name | Should -Contain 'Hits'
        }
    }
    It '菜单与分发已接 -Action rules' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match "'rules'\s*\{ \[void\]\(Invoke-FlowVendorRules"
        $src | Should -Match "Key = 'rules';"
        $src | Should -Match 'function Get-CnVendorRulesCheck'
    }
}

Describe 'v1.9.3 M5: fonts & file associations read-only audit' {
    It 'Get-AssocAuditEntries phan loai dung cac truong hop' {
        $r = Get-AssocAuditEntries `
            -FontRegistrations @(@{ Hive = 'HKLM'; Key = 'Fonts'; Name = 'Arial'; File = 'arial.ttf' }, @{ Hive = 'HKCU'; Key = 'Fonts'; Name = 'Bad'; File = 'missing.ttf, 0' }) `
            -FontFileNames @('arial.ttf') `
            -FontOrphans @(@{ Name = 'orphan.ttf'; Path = 'C:/x/orphan.ttf' }) `
            -ProgIdBindings @(@{ Ext = '.zz1'; ProgId = 'NoSuchProgId'; ProgIdExists = $false }, @{ Ext = '.zz2'; ProgId = 'Good.Prog'; ProgIdExists = $true; Command = 'C:/gone.exe'; CommandExists = $false }) `
            -ApplicationEntries @(@{ Name = 'gone.exe'; Path = 'C:/gone.exe'; Exists = $false }) `
            -OpenWithBindings @(@{ Ext = '.zz3'; ProgId = 'Old.Prog'; ProgIdExists = $false })
        $r.Count | Should -Be 6
        @($r.Entries | Where-Object { $_.Kind -eq 'MissingFont' }).Count | Should -Be 1
        @($r.Entries | Where-Object { $_.Kind -eq 'OrphanFont' }).Count | Should -Be 1
        @($r.Entries | Where-Object { $_.Kind -eq 'MissingProgId' }).Count | Should -Be 1
        @($r.Entries | Where-Object { $_.Kind -eq 'MissingCommand' }).Count | Should -Be 1
        @($r.Entries | Where-Object { $_.Kind -eq 'MissingApplication' }).Count | Should -Be 1
        @($r.Entries | Where-Object { $_.Kind -eq 'MissingOpenWith' }).Count | Should -Be 1
    }
    It 'Get-AssocAuditEntries ton trong MaxEntries' {
        $bindings = @()
        for ($i = 0; $i -lt 12; $i++) { $bindings += @{ Ext = ('.t' + $i); ProgId = 'None'; ProgIdExists = $false } }
        $r = Get-AssocAuditEntries -ProgIdBindings $bindings -MaxEntries 5
        $r.Count | Should -Be 5
        $r.Truncated | Should -BeTrue
    }
    It 'Get-AssocAudit chi doc va co thong ke' {
        $r = Get-AssocAudit -MaxEntries 40 -BudgetSec 4.0
        $r.PSObject.Properties.Name | Should -Contain 'Scanned'
        $r.Elapsed | Should -BeGreaterOrEqual 0
        $r.Scanned.PSObject.Properties.Name | Should -Contain 'FontRegistrations'
    }
    It 'Chi doc: khong co lenh ghi/delete UserChoice trong assoc.ps1' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/70-extras/assoc.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Not -Match 'Remove-Item|Set-ItemProperty|New-ItemProperty|SetValue|RemoveKey'
        $src | Should -Match 'UserChoice'
    }
    It 'CLI / GUI wiring assoc' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match "'assoc'\s*\{ \[void\]\(Invoke-FlowAssoc"
        $src | Should -Match "Key = 'assoc';"
        $src | Should -Match 'BtnHealthAssoc'
        $src | Should -Match 'Start-GuiAssocJob'
        $src | Should -Match 'assoc-done'
    }
}

Describe 'v1.9.4 E6: -FailOn / -Threshold exit code' {
    It 'Test-QuietFailArgs chan cac to hop hop le' {
        (Test-QuietFailArgs -FailOn high -Threshold 1).Valid | Should -BeTrue
        (Test-QuietFailArgs -FailOn medium -Threshold 5).Valid | Should -BeTrue
        (Test-QuietFailArgs -FailOn any).Valid | Should -BeTrue
        (Test-QuietFailArgs -FailOn score -Threshold 90).Valid | Should -BeTrue
        (Test-QuietFailArgs -FailOn score -Threshold 0).Valid | Should -BeFalse
        (Test-QuietFailArgs -FailOn score -Threshold 101).Valid | Should -BeFalse
        (Test-QuietFailArgs -FailOn high -Threshold 0).Valid | Should -BeFalse
        (Test-QuietFailArgs -FailOn high -Threshold 'abc').Valid | Should -BeFalse
        (Test-QuietFailArgs -FailOn unknown).Valid | Should -BeFalse
    }
    It 'Get-QuietThreshold mac dinh: 1 (count) / 90 (score)' {
        Get-QuietThreshold -FailOn high | Should -Be 1
        Get-QuietThreshold -FailOn medium | Should -Be 1
        Get-QuietThreshold -FailOn any | Should -Be 1
        Get-QuietThreshold -FailOn score | Should -Be 90
        Get-QuietThreshold -FailOn score -Threshold 75 | Should -Be 75
    }
    It 'Get-QuietFailCode tra 0/1/2 dung cac che do' {
        $items = @(
            [pscustomobject]@{ Severity = 'High';   Category = 'X'; Name = 'a'; SizeMB = 0; RemoveKind = 'None' }
            [pscustomobject]@{ Severity = 'Medium'; Category = 'X'; Name = 'b'; SizeMB = 0; RemoveKind = 'None' }
            [pscustomobject]@{ Severity = 'Info';   Category = 'X'; Name = 'c'; SizeMB = 0; RemoveKind = 'None' }
        )
        Get-QuietFailCode -Findings $items -FailOn high -Threshold 1 | Should -Be 1
        Get-QuietFailCode -Findings $items -FailOn high -Threshold 2 | Should -Be 0
        Get-QuietFailCode -Findings $items -FailOn medium -Threshold 2 | Should -Be 1
        Get-QuietFailCode -Findings $items -FailOn medium -Threshold 3 | Should -Be 0
        Get-QuietFailCode -Findings $items -FailOn any -Threshold 3 | Should -Be 1
        Get-QuietFailCode -Findings $items -FailOn any -Threshold 4 | Should -Be 0
        Get-QuietFailCode -Findings $items -FailOn score -Threshold 100 | Should -Be 1
        Get-QuietFailCode -Findings $items -FailOn score -Threshold 50 | Should -Be 0
        Get-QuietFailCode -Findings $items -FailOn high -ScanErrorCount 1 | Should -Be 2
        Get-QuietFailCode -Findings $items -FailOn bogus | Should -Be 2
    }
    It 'Header / main / quiet wiring (-FailOn -Threshold exit 2)' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\[string\]\$FailOn = ''high'''
        $src | Should -Match 'Test-QuietFailArgs -FailOn'
        $src | Should -Match 'exit 2'
        $src | Should -Match 'Get-QuietFailCode -Findings'
    }
}

Describe 'v1.9.4 M11: bounded parallel scan' {
    It 'Get-WtScanModuleGroups phan 22 module thanh 2 nhom, khong trung' {
        $g = Get-WtScanModuleGroups
        $par = @($g.Parallel)
        $ser = @($g.Serial)
        ($par.Count + $ser.Count) | Should -Be 22
        ($par.Count + $ser.Count) | Should -Be @($scanModules).Count
        $names = @($par | ForEach-Object { [string]$_.Name }) + @($ser | ForEach-Object { [string]$_.Name })
        @($names | Select-Object -Unique).Count | Should -Be 22
        foreach ($n in @('Services', 'Tasks', 'Firewall', 'Defender', 'Docker', 'WSL', 'CnVendor')) {
            $ser.Name | Should -Contain $n
        }
    }
    It 'Get-WtParallelWorkerCount gioi han 2-4 va -NoParallel ve 1' {
        Get-WtParallelWorkerCount -ParallelModules 15 | Should -BeGreaterOrEqual 2
        ((Get-WtParallelWorkerCount -ParallelModules 15) -le 4) | Should -BeTrue
        Get-WtParallelWorkerCount -ParallelModules 15 -NoParallel $true | Should -Be 1
        Get-WtParallelWorkerCount -ParallelModules 15 -MaxWorkers 1 | Should -Be 1
        Get-WtParallelWorkerCount -ParallelModules 1 | Should -Be 1
    }
    It 'Worker runspace co findings rieng va main thread merge' {
        $p = Join-Path (Split-Path -Parent $PSScriptRoot) 'WinTrash.ps1'
        $src = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
        $src | Should -Match '\[switch\]\$NoParallel'
        $src | Should -Match 'System\.Collections\.Concurrent\.ConcurrentQueue'
        $src | Should -Match 'CreateRunspacePool'
        $src | Should -Match 'Findings = @\(\$script:findings'
        $src | Should -Match 'Where-Object \{ \$null -ne \$_ \}'
        $src | Should -Match 'Invoke-SerialScanModule'
    }
}

Describe 'v1.9.4 M6: rollback loop closure' {
    It 'Get-WtServiceStartArg anh xa StartMode sang sc.exe' {
        Get-WtServiceStartArg -StartMode 'Auto' | Should -Be 'auto'
        Get-WtServiceStartArg -StartMode 'Manual' | Should -Be 'demand'
        Get-WtServiceStartArg -StartMode 'Disabled' | Should -Be 'disabled'
        Get-WtServiceStartArg -StartMode 'Boot' | Should -Be 'boot'
        Get-WtServiceStartArg -StartMode 'System' | Should -Be 'system'
    }
    It 'Get-WtFirewallRebuildParams bo qua wildcard va Program/Service xung dot' {
        $p = Get-WtFirewallRebuildParams -Rule ([pscustomobject]@{
            Name = 'TestRule'; Direction = 'Inbound'; Action = 'Allow'; Enabled = 'True'
            Protocol = 'Any'; LocalPort = '*'; RemotePort = '8080'
            Profile = 'Domain,Private,Public'; Program = 'C:\gone.exe'; ServiceName = ''
        })
        $p.Name | Should -Be 'TestRule'
        $p.Enabled | Should -Be 'True'
        $p.RemotePort | Should -Be '8080'
        $p.ContainsKey('Protocol') | Should -BeFalse
        $p.ContainsKey('LocalPort') | Should -BeFalse
        $p.Program | Should -Be 'C:\gone.exe'
        $p.Profile.Count | Should -Be 3
        $p2 = Get-WtFirewallRebuildParams -Rule ([pscustomobject]@{
            Name = 'SvcRule'; Program = 'C:\gone.exe'; ServiceName = 'MySvc'
        })
        $p2.ContainsKey('Program') | Should -BeFalse
        $p2.Service | Should -Be 'MySvc'
    }
    It 'Get-WtEnvVarRestorePlan loc Path, trung va scope sai' {
        $plan = @(Get-WtEnvVarRestorePlan -Entries @(
            [pscustomobject]@{ Scope = 'Machine'; Name = 'Path'; Value = 'C:\Windows'; Kind = 'ExpandString' }
            [pscustomobject]@{ Scope = 'User'; Name = 'WT_TEST_VAR'; Value = 'C:\gone'; Kind = 'ExpandString' }
            [pscustomobject]@{ Scope = 'User'; Name = 'wt_test_var'; Value = 'D:\dup'; Kind = 'ExpandString' }
            [pscustomobject]@{ Scope = 'Other'; Name = 'WT_BAD'; Value = 'X'; Kind = 'String' }
        ))
        $plan.Count | Should -Be 1
        $plan[0].Scope | Should -Be 'User'
        $plan[0].Name | Should -Be 'WT_TEST_VAR'
        $plan[0].Kind | Should -Be 'ExpandString'
    }
    It 'Write/Get-WtBackupManifest doc chinh xac' {
        $dir = Join-Path ([System.IO.Path]::GetTempPath()) ('wt-m6-' + [Guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $dir -Force)
        try {
            Write-WtBackupManifest -Dir $dir -Name 'env_manifest.json' -Items @(
                @{ Scope = 'User'; Name = 'WT_DEMO'; Value = 'C:\gone'; Kind = 'ExpandString' }
            ) | Should -BeTrue
            $rows = @(Get-WtBackupManifest -Dir $dir -Name 'env_manifest.json')
            $rows.Count | Should -Be 1
            $rows[0].Name | Should -Be 'WT_DEMO'
            @(Get-WtBackupManifest -Dir $dir -Name 'missing.json').Count | Should -Be 0
        } finally {
            try { [System.IO.Directory]::Delete($dir, $true) } catch { }
        }
    }
    It 'CLI / GUI / removal deu dung rollback core' {
        $root = Split-Path -Parent $PSScriptRoot
        foreach ($rel in @('src/70-extras/snapshot.ps1', 'src/60-flows/flows.ps1', 'src/70-extras/gui.ps1')) {
            $s = [System.IO.File]::ReadAllText((Join-Path $root $rel), [System.Text.Encoding]::UTF8)
            $s | Should -Match 'Invoke-WtBackupRollbackCore'
        }
        $rem = [System.IO.File]::ReadAllText((Join-Path $root 'src/50-remove/removal.ps1'), [System.Text.Encoding]::UTF8)
        $rem | Should -Match 'services_manifest\.json'
        $rem | Should -Match 'firewall_rules\.json'
        $rem | Should -Match 'env_manifest\.json'
        $rb = [System.IO.File]::ReadAllText((Join-Path $root 'src/70-extras/rollback.ps1'), [System.Text.Encoding]::UTF8)
        $rb | Should -Match 'New-NetFirewallRule'
        $rb | Should -Match 'sc\.exe create'
        $rb | Should -Not -Match 'Start-Service\s+'
    }
}

Describe 'v1.9.4.2 E4: optional update check - pure offline functions' {
    It 'Test-UpdatePrompt never auto-checks and returns false silently' {
        $out = @(Test-UpdatePrompt -L @{})
        $out.Count | Should -Be 1
        $out[0] | Should -BeFalse
    }
    It 'ConvertFrom-WtReleaseTag parses 4-part and 3-part tags and rejects junk' {
        (ConvertFrom-WtReleaseTag -Tag 'v1.9.4.2').ToString() | Should -Be '1.9.4.2'
        (ConvertFrom-WtReleaseTag -Tag 'V1.9.4').ToString() | Should -Be '1.9.4'
        (ConvertFrom-WtReleaseTag -Tag '1.9.3').ToString() | Should -Be '1.9.3'
        (ConvertFrom-WtReleaseTag -Tag '') | Should -BeNullOrEmpty
        (ConvertFrom-WtReleaseTag -Tag 'latest') | Should -BeNullOrEmpty
        (ConvertFrom-WtReleaseTag -Tag 'v1.9.4.2-beta.1') | Should -BeNullOrEmpty
    }
    It 'Get-WtUpdateComparison compares padded versions without downgrade' {
        $cur = [version]'1.9.4.2'
        (Get-WtUpdateComparison -Current $cur -Release ([pscustomobject]@{ Tag = 'v1.9.4.2'; Version = [version]'1.9.4.2' })) | Should -Be 'UpToDate'
        (Get-WtUpdateComparison -Current $cur -Release ([pscustomobject]@{ Tag = 'v1.9.3'; Version = [version]'1.9.3' })) | Should -Be 'UpToDate'
        (Get-WtUpdateComparison -Current $cur -Release ([pscustomobject]@{ Tag = 'v1.9.4'; Version = [version]'1.9.4' })) | Should -Be 'UpToDate'
        (Get-WtUpdateComparison -Current ([version]'1.9.4') -Release ([pscustomobject]@{ Tag = 'v1.9.4.2'; Version = [version]'1.9.4.2' })) | Should -Be 'UpdateAvailable'
        (Get-WtUpdateComparison -Current $cur -Release $null) | Should -Be 'NoRelease'
    }
    It 'URL allowlists only allow this repo on https github.com' {
        (Test-WtAllowedRepoUrl -Url 'https://github.com/YukoZ1227/WinTrash-CN') | Should -BeTrue
        (Test-WtAllowedRepoUrl -Url 'https://github.com/YukoZ1227/WinTrash-CN/releases/latest') | Should -BeTrue
        (Test-WtAllowedRepoUrl -Url 'https://github.com/YukoZ1227/WinTrash-CN/releases/tag/v1.9.4.2') | Should -BeTrue
        (Test-WtAllowedRepoUrl -Url 'http://github.com/YukoZ1227/WinTrash-CN') | Should -BeFalse
        (Test-WtAllowedRepoUrl -Url 'https://github.com.evil.com/YukoZ1227/WinTrash-CN') | Should -BeFalse
        (Test-WtAllowedRepoUrl -Url 'https://github.com/YukoZ1227/WinTrash') | Should -BeFalse
        (Test-WtAllowedAssetUrl -Url 'https://github.com/YukoZ1227/WinTrash-CN/releases/download/v1.9.4.2/WinTrash-CN-1.9.4.2.zip') | Should -BeTrue
        (Test-WtAllowedAssetUrl -Url 'https://evil.example.com/WinTrash-CN-1.9.4.2.zip') | Should -BeFalse
    }
    It 'ConvertFrom-WtGithubRelease normalizes payload and falls back untrusted html_url' {
        $obj = [pscustomobject]@{
            tag_name = 'v1.9.4.2'
            html_url = 'https://evil.example.com/fake'
            body     = '## Added' + [Environment]::NewLine + '- new check'
            assets   = @(
                [pscustomobject]@{ name = 'WinTrash-CN-1.9.4.2.zip'; browser_download_url = 'https://github.com/YukoZ1227/WinTrash-CN/releases/download/v1.9.4.2/WinTrash-CN-1.9.4.2.zip'; size = 12345; digest = ('sha256:' + ('a' * 64)) },
                [pscustomobject]@{ name = 'WinTrash.exe'; browser_download_url = 'https://github.com/YukoZ1227/WinTrash-CN/releases/download/v1.9.4.2/WinTrash.exe'; size = 14848; digest = '' }
            )
        }
        $json = $obj | ConvertTo-Json -Depth 5
        $rel = ConvertFrom-WtGithubRelease -Payload $json
        $null -ne $rel | Should -BeTrue
        $rel.Tag | Should -Be 'v1.9.4.2'
        $rel.Version.ToString() | Should -Be '1.9.4.2'
        $rel.HtmlUrl | Should -Be 'https://github.com/YukoZ1227/WinTrash-CN/releases/latest'
        @($rel.Assets).Count | Should -Be 2
        (ConvertFrom-WtGithubRelease -Payload 'not-json') | Should -BeNullOrEmpty
        (ConvertFrom-WtGithubRelease -Payload '{"tag_name":"latest"}') | Should -BeNullOrEmpty
    }
    It 'Select-WtUpdateZipAsset only accepts exact matching zip on allowed URL' {
        $rel = [pscustomobject]@{
            Version = [version]'1.9.4.2'
            Tag = 'v1.9.4.2'
            Assets = @(
                [pscustomobject]@{ Name = 'WinTrash.exe'; Url = 'https://github.com/YukoZ1227/WinTrash-CN/releases/download/v1.9.4.2/WinTrash.exe'; Digest = '' },
                [pscustomobject]@{ Name = 'WinTrash-CN-1.9.4.2.zip'; Url = 'https://github.com/YukoZ1227/WinTrash-CN/releases/download/v1.9.4.2/WinTrash-CN-1.9.4.2.zip'; Digest = '' }
            )
        }
        $a = Select-WtUpdateZipAsset -Release $rel
        $a.Name | Should -Be 'WinTrash-CN-1.9.4.2.zip'
        $noZip = [pscustomobject]@{ Version = [version]'1.9.4'; Assets = @($rel.Assets[0]) }
        (Select-WtUpdateZipAsset -Release $noZip) | Should -BeNullOrEmpty
    }
    It 'Get-WtAssetSha256 prefers API digest and falls back to SHA256SUMS.txt by file name' {
        $hex = ('b' * 64).ToUpperInvariant()
        $a1 = [pscustomobject]@{ Name = 'WinTrash-CN-1.9.4.2.zip'; Digest = ('sha256:' + $hex.ToLowerInvariant()) }
        (Get-WtAssetSha256 -Asset $a1 -SumsText 'deadbeef') | Should -Be $hex
        $a2 = [pscustomobject]@{ Name = 'WinTrash-CN-1.9.4.2.zip'; Digest = 'sha256:bad' }
        $sums = ($hex.ToLowerInvariant() + '  WinTrash-CN-1.9.4.2.zip' + [Environment]::NewLine + 'cc' + ('0' * 62) + ' *other.zip')
        (Get-WtAssetSha256 -Asset $a2 -SumsText $sums) | Should -Be $hex
        $sums2 = ($hex.ToLowerInvariant() + '  ./dist/WinTrash-CN-1.9.4.2.zip')
        (Get-WtAssetSha256 -Asset $a2 -SumsText $sums2) | Should -Be $hex
        (Get-WtAssetSha256 -Asset $a2 -SumsText '') | Should -BeNullOrEmpty
        (Get-WtAssetSha256 -Asset $null) | Should -BeNullOrEmpty
    }
    It 'Format-WtReleaseNotes strips markdown noise and respects budgets' {
        $body = "<!-- secret -->" + [Environment]::NewLine + '# Highlights' + [Environment]::NewLine + '- **Faster** scans' + [Environment]::NewLine + '[![badge](https://img.shields.io/x.svg)](https://x)' + [Environment]::NewLine + '[ref]: https://example.com' + [Environment]::NewLine + '- Second item'
        $txt = Format-WtReleaseNotes -Body $body -MaxLines 8 -MaxChars 420
        ($txt -notmatch 'secret') | Should -BeTrue
        ($txt -notmatch 'img\.shields\.io') | Should -BeTrue
        ($txt -notmatch '\*\*') | Should -BeTrue
        ($txt -match 'Faster scans') | Should -BeTrue
        $multi = 'line1' + [Environment]::NewLine + 'line2' + [Environment]::NewLine + 'line3'
        (Format-WtReleaseNotes -Body $multi -MaxLines 1 -MaxChars 500) | Should -Not -Match 'line2'
        (Format-WtReleaseNotes -Body '') | Should -BeNullOrEmpty
    }
    It 'Get-WtUpdateStagingDir builds version-scoped folder under WinTrashUpdates' {
        $d = Get-WtUpdateStagingDir -Version ([version]'1.9.4.2') -BaseDir 'C:\TempDemo'
        $d | Should -Be (Join-Path 'C:\TempDemo' (Join-Path 'WinTrashUpdates' '1.9.4.2'))
    }
    It 'Save-WtReleaseZipUpdate refuses NoZip / NoSha256 offline without creating staging dir' {
        $tmpBase = Join-Path ([System.IO.Path]::GetTempPath()) ('WinTrashUpdTest_' + [guid]::NewGuid().ToString('N'))
        try {
            $relNoZip = [pscustomobject]@{ Version = [version]'1.9.4.2'; Assets = @([pscustomobject]@{ Name = 'WinTrash.exe'; Url = 'https://github.com/YukoZ1227/WinTrash-CN/releases/download/v1.9.4.2/WinTrash.exe'; Digest = '' }) }
            $r1 = Save-WtReleaseZipUpdate -Release $relNoZip -DestBase $tmpBase
            $r1.Ok | Should -BeFalse
            $r1.Code | Should -Be 'NoZip'
            $relNoSha = [pscustomobject]@{ Version = [version]'1.9.4.2'; Assets = @([pscustomobject]@{ Name = 'WinTrash-CN-1.9.4.2.zip'; Url = 'https://github.com/YukoZ1227/WinTrash-CN/releases/download/v1.9.4.2/WinTrash-CN-1.9.4.2.zip'; Digest = '' }) }
            $r2 = Save-WtReleaseZipUpdate -Release $relNoSha -DestBase $tmpBase
            $r2.Ok | Should -BeFalse
            $r2.Code | Should -Be 'NoSha256'
            (Test-Path -LiteralPath (Join-Path $tmpBase 'WinTrashUpdates')) | Should -BeFalse
        } finally {
            if (Test-Path -LiteralPath $tmpBase) { [System.IO.Directory]::Delete($tmpBase, $true) }
        }
    }
}

Describe 'v1.9.4.2 E4: safe zip extraction & network guard structure' {
    It 'Expand-WtSafeZip extracts flat zip and blocks Zip Slip traversal' {
        try { Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop } catch { }
        $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('WinTrashZipTest_' + [guid]::NewGuid().ToString('N'))
        [void][System.IO.Directory]::CreateDirectory($tmp)
        try {
            $okZip = Join-Path $tmp 'ok.zip'
            $fs = [System.IO.File]::Open($okZip, [System.IO.FileMode]::CreateNew)
            try {
                $za = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
                try {
                    $e = $za.CreateEntry('WinTrash.ps1')
                    $es = $e.Open()
                    $bytes = [System.Text.Encoding]::UTF8.GetBytes('# payload ok')
                    $es.Write($bytes, 0, $bytes.Length)
                    $es.Close()
                } finally { $za.Dispose() }
            } finally { $fs.Dispose() }
            $outDir = Join-Path $tmp 'out'
            (Expand-WtSafeZip -ZipPath $okZip -DestDir $outDir) | Should -Be 1
            (Get-Content -LiteralPath (Join-Path $outDir 'WinTrash.ps1') -Raw -Encoding UTF8) | Should -Be '# payload ok'

            $badZip = Join-Path $tmp 'bad.zip'
            $fs2 = [System.IO.File]::Open($badZip, [System.IO.FileMode]::CreateNew)
            try {
                $za2 = New-Object System.IO.Compression.ZipArchive($fs2, [System.IO.Compression.ZipArchiveMode]::Create)
                try {
                    $e2 = $za2.CreateEntry('../evil.txt')
                    $es2 = $e2.Open()
                    $b2 = [System.Text.Encoding]::UTF8.GetBytes('bad')
                    $es2.Write($b2, 0, $b2.Length)
                    $es2.Close()
                } finally { $za2.Dispose() }
            } finally { $fs2.Dispose() }
            $outBad = Join-Path $tmp 'outbad'
            { Expand-WtSafeZip -ZipPath $badZip -DestDir $outBad } | Should -Throw
            (Test-Path -LiteralPath (Join-Path $tmp 'evil.txt')) | Should -BeFalse
        } finally {
            if (Test-Path -LiteralPath $tmp) { [System.IO.Directory]::Delete($tmp, $true) }
        }
    }
    It 'HTTP helper forces KeepAlive=false and closes response in finally; no legacy overwrite self-update' {
        $root = Split-Path -Parent $PSScriptRoot
        $su = [System.IO.File]::ReadAllText((Join-Path $root 'src/70-extras/selfupdate.ps1'), [System.Text.Encoding]::UTF8)
        $su | Should -Match 'KeepAlive = \$false'
        $su | Should -Match '\$resp\.Close\(\)'
        $su | Should -Not -Match 'function Invoke-SelfUpdate'
        $su | Should -Not -Match 'raw\.githubusercontent\.com'
        $tp = [regex]::Match($su, '(?s)function Test-UpdatePrompt\s*\{.*?\n\}').Value
        $tp | Should -Not -Match 'Invoke-WebRequest|HttpWebRequest'
        $gui = [System.IO.File]::ReadAllText((Join-Path $root 'src/70-extras/gui.ps1'), [System.Text.Encoding]::UTF8)
        $gui | Should -Match 'BtnStarRepo'
        $gui | Should -Match 'BtnCheckUpdate'
        $gui | Should -Match 'UpdateOverlay'
        $gui | Should -Not -Match "TxtDisabled"
        $gui | Should -Not -Match 'BtnOpenRepo'
        $gui | Should -Not -Match 'Show-GuiOpenRepoConfirm'
        foreach ($lang in @('zh', 'en', 'ja', 'ko', 'zh-TW', 'vi', 'ru')) {
            $script:GuiText[$lang].Keys.Count | Should -Be $script:GuiText['zh'].Keys.Count
            $script:GuiText[$lang].NavStar | Should -Not -BeNullOrEmpty
            $script:GuiText[$lang].UpdBtnOpenRel | Should -Not -BeNullOrEmpty
            $script:GuiText[$lang].UpdCheckBody | Should -Match 'api\.github\.com'
        }
        $script:GuiText['zh'].UpdBtnOpenRel | Should -Match '手动跳转更新'
    }
    It 'package-release script exists, parses cleanly and produces flat zip naming + SHA256SUMS' {
        $root = Split-Path -Parent $PSScriptRoot
        $pkg = Join-Path $root 'build/package-release.ps1'
        (Test-Path -LiteralPath $pkg) | Should -BeTrue
        $errs = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($pkg, [ref]$null, [ref]$errs)
        @($errs).Count | Should -Be 0
        $txt = [System.IO.File]::ReadAllText($pkg, [System.Text.Encoding]::UTF8)
        $txt | Should -Match 'WinTrash-CN-'
        $txt | Should -Match 'SHA256SUMS\.txt'
    }
}

Describe 'GUI cleanup JSON array round-trip (PS 5.1 ConvertFrom-Json)' {
    It 'ConvertFrom-Json | ForEach-Object unpacks top-level JSON arrays into individual items' {
        $items = @(1..3 | ForEach-Object { [pscustomobject]@{ Category = 'Folders'; Name = "n$_"; RemoveKind = 'None' } })
        $json = ConvertTo-Json -InputObject @($items) -Depth 8 -Compress
        $unpacked = @(ConvertFrom-Json -InputObject $json | ForEach-Object { $_ })
        @($unpacked).Count | Should -Be 3
        $unpacked[0].GetType().FullName | Should -Be 'System.Management.Automation.PSCustomObject'
        $unpacked[0].Name | Should -Be 'n1'
        $unpacked[2].Name | Should -Be 'n3'

        $one = ConvertTo-Json -InputObject @($items[0]) -Depth 8 -Compress
        $oneUnpacked = @(ConvertFrom-Json -InputObject $one | ForEach-Object { $_ })
        @($oneUnpacked).Count | Should -Be 1
        $oneUnpacked[0].GetType().FullName | Should -Be 'System.Management.Automation.PSCustomObject'

        $idsJson = ConvertTo-Json -InputObject @('a', 'b', 'c') -Compress
        $ids = @(ConvertFrom-Json -InputObject $idsJson | ForEach-Object { $_ })
        @($ids).Count | Should -Be 3
        $ids -join ',' | Should -Be 'a,b,c'
    }
    It 'Remove-SelectedFindings flattens nested arrays instead of treating all items as one finding' {
        $tmp = Join-Path $env:TEMP ('wt-flatten-' + [guid]::NewGuid().ToString('N'))
        $oldDataDir = $script:DataDir
        try {
            $script:DataDir = $tmp
            $items = @(1..3 | ForEach-Object {
                [pscustomobject]@{
                    Category = 'Folders'; Name = "nonexistent-item-$_"
                    RemoveKind = 'RegValue'
                    RemoveData = @{ PSPath = 'HKCU:\Software\WinTrashTest\NoSuchKey'; Value = 'NoSuchValue' }
                }
            })
            # 模拟未展开的 PS 5.1 ConvertFrom-Json 结果：1 个包含 3 项的 Object[]
            $events = New-Object 'System.Collections.Generic.List[object]'
            $progress = { param($ev) [void]$events.Add($ev) }
            Remove-SelectedFindings -Selected @(,$items) -L (Get-LangTable -Code 'zh') -Progress $progress
            $okEvents = @($events | Where-Object { $_.Type -eq 'clean-ok' })
            @($okEvents).Count | Should -Be 3
            $done = @($events | Where-Object { $_.Type -eq 'clean-done' })[0]
            [int]$done.Ok | Should -Be 3
            [int]$done.Fail | Should -Be 0
            @($okEvents | ForEach-Object { $_.Name }) -join ',' | Should -Be 'nonexistent-item-1,nonexistent-item-2,nonexistent-item-3'
        } finally {
            $script:DataDir = $oldDataDir
            if (Test-Path -LiteralPath $tmp) { [System.IO.Directory]::Delete($tmp, $true) }
        }
    }
    It 'all JSON array readers unpack via ForEach-Object' {
        $root = Split-Path -Parent $PSScriptRoot
        $gui = [System.IO.File]::ReadAllText((Join-Path $root 'src/70-extras/gui.ps1'), [System.Text.Encoding]::UTF8)
        $gui | Should -Match 'ConvertFrom-Json -InputObject \$FindingsJson \| ForEach-Object \{ \$_ \}'
        $gui | Should -Match 'Get-Content -LiteralPath \$pending -Raw \| ConvertFrom-Json \| ForEach-Object \{ \$_ \}'
        $flows = [System.IO.File]::ReadAllText((Join-Path $root 'src/60-flows/flows.ps1'), [System.Text.Encoding]::UTF8)
        $flows | Should -Match 'Get-Content -LiteralPath \$pendingFile -Raw \| ConvertFrom-Json \| ForEach-Object \{ \$_ \}'
        $findings = [System.IO.File]::ReadAllText((Join-Path $root 'src/30-core/findings.ps1'), [System.Text.Encoding]::UTF8)
        $findings | Should -Match 'return @\(\$raw \| ForEach-Object \{ \$_ \}\)'
        $removal = [System.IO.File]::ReadAllText((Join-Path $root 'src/50-remove/removal.ps1'), [System.Text.Encoding]::UTF8)
        $removal | Should -Match 'defensive|防御|flatSelected'
    }
}

Describe 'v1.9.4.2: health step review flow and admin elevation notice' {
    It 'Invoke-GuiHealthClean selects step items and jumps to scan view without confirm dialog' {
        $root = Split-Path -Parent $PSScriptRoot
        $gui = [System.IO.File]::ReadAllText((Join-Path $root 'src/70-extras/gui.ps1'), [System.Text.Encoding]::UTF8)
        $fn = [regex]::Match($gui, '(?s)function Invoke-GuiHealthClean\s*\{.*?\n\}').Value
        $fn | Should -Not -BeNullOrEmpty
        $fn | Should -Not -Match 'Show-GuiConfirm'
        $fn | Should -Match "\`$script:GuiView = 'scan'"
        $fn | Should -Match 'Update-GuiSelection'
        $fn | Should -Match '\$it\.IsSelected = \$true'
        $fn | Should -Match '\$it\.IsSelected = \$false'
        foreach ($lang in @('zh', 'en', 'ja', 'ko', 'zh-TW', 'vi', 'ru')) {
            $script:GuiText[$lang].HealthCleanSelected | Should -Not -BeNullOrEmpty
            $script:GuiText[$lang].ElevateNoticeTitle | Should -Not -BeNullOrEmpty
            $script:GuiText[$lang].ElevateAsk | Should -Match '\{0\}'
        }
        $script:GuiText['zh'].HealthCleanSelected | Should -Match '复查筛选'
        $script:GuiText['zh'].ElevateNoticeTitle | Should -Match '即将进入管理员模式'
        $script:GuiText['zh'].ElevateAsk | Should -Match '部分清理需要管理员权限'
    }
    It 'Admin elevation shows notice-only overlay before launching and keeps full reviewed selection' {
        $root = Split-Path -Parent $PSScriptRoot
        $gui = [System.IO.File]::ReadAllText((Join-Path $root 'src/70-extras/gui.ps1'), [System.Text.Encoding]::UTF8)
        $gui | Should -Match 'x:Name="ElevateOverlay"'
        $gui | Should -Match 'x:Name="TxtElevateTitle"'
        $gui | Should -Match 'x:Name="TxtElevateBody"'
        $gui | Should -Match "'ElevateOverlay', 'TxtElevateTitle', 'TxtElevateBody'"
        $gui | Should -Match 'function Show-GuiElevateNotice'
        $gui | Should -Match 'function Invoke-GuiElevateLaunch'
        $show = [regex]::Match($gui, '(?s)function Show-GuiElevateNotice\s*\{.*?\n\}').Value
        $show | Should -Not -Match 'MessageBox|Btn|Cancel'
        $show | Should -Match 'DispatcherTimer'
        $confirm = [regex]::Match($gui, '(?s)function Confirm-GuiClean\s*\{.*?\n\}').Value
        $confirm | Should -Match 'Show-GuiElevateNotice'
        $confirm | Should -Match 'foreach \(\$it in \$sel\) \{ \$ids \+= \[string\]\$it\.Id \}'
        $confirm | Should -Not -Match 'foreach \(\$it in \$adminSel\) \{ \$ids \+='
    }
}

Describe 'v1.9.4.2: cancellable clean + incremental logging + firewall batch query' {
    It 'Test-WtCleanCancelled respects CancellationTokenSource and null' {
        Test-WtCleanCancelled -CancelToken $null | Should -BeFalse
        $tok = New-Object System.Threading.CancellationTokenSource
        try {
            Test-WtCleanCancelled -CancelToken $tok | Should -BeFalse
            $tok.Cancel()
            Test-WtCleanCancelled -CancelToken $tok | Should -BeTrue
        } finally { $tok.Dispose() }
    }
    It 'Remove-SelectedFindings stops at item boundary, appends cleanup.log and reports remaining' {
        $tmp = Join-Path $env:TEMP ('wt-cancel-' + [guid]::NewGuid().ToString('N'))
        $targets = Join-Path $tmp 'targets'
        [void](New-Item -ItemType Directory -Path $targets -Force)
        $oldDataDir = $script:DataDir
        try {
            $script:DataDir = $tmp
            $files = @(1..3 | ForEach-Object {
                $p = Join-Path $targets "f$_.txt"
                [System.IO.File]::WriteAllText($p, 'test', [System.Text.Encoding]::UTF8)
                $p
            })
            $items = @(1..3 | ForEach-Object {
                [pscustomobject]@{
                    Category = 'Folders'; Name = "item-$_"; Target = $files[$_ - 1]
                    RemoveKind = 'RecycleFile'; RemoveData = @{ Path = $files[$_ - 1] }
                }
            })
            $tok = New-Object System.Threading.CancellationTokenSource
            $events = New-Object 'System.Collections.Generic.List[object]'
            $progress = { param($ev) [void]$events.Add($ev); if ($ev.Type -eq 'clean-ok') { $tok.Cancel() } }
            try {
                Remove-SelectedFindings -Selected $items -L (Get-LangTable -Code 'zh') -Progress $progress -CancelToken $tok
            } finally { $tok.Dispose() }
            $done = @($events | Where-Object { $_.Type -eq 'clean-done' })[0]
            [bool]$done.Cancelled | Should -BeTrue
            [int]$done.Ok | Should -Be 1
            [int]$done.Fail | Should -Be 0
            [int]$done.Remaining | Should -Be 2
            $log = @(Get-ChildItem -Path (Join-Path $tmp 'WinTrashBackups') -Filter 'cleanup.log' -Recurse)[0]
            $log | Should -Not -BeNullOrEmpty
            $txt = [System.IO.File]::ReadAllText($log.FullName, [System.Text.Encoding]::UTF8)
            @([regex]::Matches($txt, '(?m)^OK\s')).Count | Should -Be 1
            $txt | Should -Match 'STOPPED by user'
            (Test-Path -LiteralPath $files[1]) | Should -BeTrue
            (Test-Path -LiteralPath $files[2]) | Should -BeTrue
            @(Get-ChildItem -Path (Join-Path $tmp 'WinTrashSnapshots') -Filter 'snap_*.json').Count | Should -Be 2
        } finally {
            $script:DataDir = $oldDataDir
            if (Test-Path -LiteralPath $tmp) { [System.IO.Directory]::Delete($tmp, $true) }
        }
    }
    It 'Add-WtBackupManifestLine and Get-WtBackupManifest fall back to .jsonl when summary is missing' {
        $tmp = Join-Path $env:TEMP ('wt-jsonl-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $tmp -Force)
        try {
            [void](Add-WtBackupManifestLine -Dir $tmp -Name 'firewall_rules.jsonl' -Item @{ Name = 'Rule-A'; Protocol = 'TCP' })
            [void](Add-WtBackupManifestLine -Dir $tmp -Name 'firewall_rules.jsonl' -Item @{ Name = 'Rule-B'; Protocol = 'UDP' })
            $items = @(Get-WtBackupManifest -Dir $tmp -Name 'firewall_rules.json')
            @($items).Count | Should -Be 2
            [string]$items[0].Name | Should -Be 'Rule-A'
            [string]$items[1].Name | Should -Be 'Rule-B'
        } finally {
            if (Test-Path -LiteralPath $tmp) { [System.IO.Directory]::Delete($tmp, $true) }
        }
    }
    It 'Firewall uses bulk rule/filter queries but keeps per-rule deletion and cancel checkpoints' {
        $root = Split-Path -Parent $PSScriptRoot
        $src = [System.IO.File]::ReadAllText((Join-Path $root 'src/50-remove/removal.ps1'), [System.Text.Encoding]::UTF8)
        $src | Should -Match 'Get-NetFirewallRule -ErrorAction Stop'
        $src | Should -Match 'Get-NetFirewallApplicationFilter -ErrorAction Stop'
        $src | Should -Match 'Remove-NetFirewallRule -Name \$ruleName -ErrorAction Stop'
        $src | Should -Match 'if \(Test-WtCleanCancelled -CancelToken \$CancelToken\)'
        $src | Should -Match 'if \(-not \$cancelled\) \{\s*\n\s*foreach \(\$scope in \$pathChanges\.Keys\)'
        $src | Should -Match 'Cancelled = \$cancelled'
        $src | Should -Match 'Remaining = \$remaining'
    }
    It 'GUI exposes stop button, safe-stop feedback and independent stopped dialog in all languages' {
        $root = Split-Path -Parent $PSScriptRoot
        $gui = [System.IO.File]::ReadAllText((Join-Path $root 'src/70-extras/gui.ps1'), [System.Text.Encoding]::UTF8)
        $gui | Should -Match 'x:Name="BtnBusyCancel"'
        $gui | Should -Match "'BtnBusyCancel'"
        $gui | Should -Match 'function Request-GuiCleanStop'
        $gui | Should -Match 'ShowCancel \$true'
        $gui | Should -Match 'CancellationTokenSource'
        $gui | Should -Match 'CleanStopMsg -f \$ok, \$rem, \$bdir'
        $gui | Should -Match 'CleanStopTitle'
        foreach ($lang in @('zh', 'en', 'ja', 'ko', 'zh-TW', 'vi', 'ru')) {
            $script:GuiText[$lang].CleanStopBtn | Should -Not -BeNullOrEmpty
            $script:GuiText[$lang].CleanStopping | Should -Not -BeNullOrEmpty
            $script:GuiText[$lang].CleanStopTitle | Should -Not -BeNullOrEmpty
            $script:GuiText[$lang].CleanStopMsg | Should -Match '\{0\}.*\{1\}.*\{2\}'
            $script:GuiText[$lang].ConfirmNote | Should -Not -BeNullOrEmpty
        }
        $script:GuiText['zh'].ConfirmNote | Should -Match '清空回收站后无法从快照或一键恢复取回'
        $script:GuiText['zh'].ConfirmNote | Should -Match '超过 4 GB'
    }
}

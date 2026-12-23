# Pester 5 tests cho các hàm thuần túy của WinTrash.ps1
# Chạy: Invoke-Pester -Path tests\
# Cơ chế: đặt WINTRASH_TEST=1 rồi dot-source script -> chỉ nạp hàm, không chạy main.

BeforeAll {
    $env:WINTRASH_TEST = '1'
    . (Join-Path $PSScriptRoot '..\WinTrash.ps1')
}

AfterAll {
    Remove-Item Env:\WINTRASH_TEST -ErrorAction SilentlyContinue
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
    It 'Bộ luật CnVendor có >= 45 hãng và vendor không trùng' {
        $cfg = $script:CnVendorRulesJson | ConvertFrom-Json
        @($cfg.vendors).Count | Should -BeGreaterOrEqual 45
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
        $list = @(Get-Content -LiteralPath $mf -Raw -Encoding UTF8 | ConvertFrom-Json)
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
            Remove-Item Env:WINTRASH_GUI_CACHE -ErrorAction SilentlyContinue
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

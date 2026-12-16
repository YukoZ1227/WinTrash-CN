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
    It 'có đúng 20 module, gồm Docker / WSL / BrowserExt / CnVendor' {
        @($scanModules).Count | Should -Be 20
        @($scanModules | ForEach-Object { $_.Name }) | Should -Contain 'Docker'
        @($scanModules | ForEach-Object { $_.Name }) | Should -Contain 'WSL'
        @($scanModules | ForEach-Object { $_.Name }) | Should -Contain 'BrowserExt'
        @($scanModules | ForEach-Object { $_.Name }) | Should -Contain 'CnVendor'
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

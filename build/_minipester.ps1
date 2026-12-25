# Minimal Pester-5-compatible harness for WinTrash-CN local verification.
# Why: this machine has only Pester 3.4.0 and PowerShell Gallery is unreachable,
# so the repo's Pester-5 test file cannot run with the installed module.
# Implements only the constructs/assertions the repo test file uses, with
# Pester-5-faithful semantics:
#   - Should collects ALL pipeline input before asserting
#   - BeforeAll variables/functions must be visible to the It blocks of the block
$ErrorActionPreference = 'Stop'
$script:HarnessResults = @()
$script:HarnessContext = '(root)'

function Compare-Values {
    param($Actual, $Expected)
    $aArr = ($Actual -is [System.Array])
    $eArr = ($Expected -is [System.Array])
    if ($aArr -and $eArr) {
        if ($Actual.Count -ne $Expected.Count) { return $false }
        for ($i = 0; $i -lt $Actual.Count; $i++) {
            if (-not (Compare-Values -Actual $Actual[$i] -Expected $Expected[$i])) { return $false }
        }
        return $true
    }
    if ($aArr -and -not $eArr) { return [bool]($Actual -contains $Expected) }
    if (-not $aArr -and $eArr) { return [bool]($Expected -contains $Actual) }
    if ($null -eq $Actual -and $null -eq $Expected) { return $true }
    if ($null -eq $Actual -or $null -eq $Expected) { return $false }
    return [bool]($Actual -eq $Expected)
}

function Get-CountOf {
    param($Value)
    if ($null -eq $Value) { return 0 }
    if ($Value -is [System.Array]) { return $Value.Count }
    if ($Value -is [System.Collections.ICollection]) { return $Value.Count }
    return 1
}

function Should {
    [CmdletBinding()]
    param(
        [Parameter(ValueFromPipeline = $true)] [object]$ActualValue,
        [switch]$Not,
        [switch]$BeTrue,
        [switch]$BeFalse,
        [switch]$BeNullOrEmpty,
        [switch]$Throw,
        [object]$Be,
        [object]$Contain,
        [object]$Match,
        [object]$HaveCount,
        [object]$BeOfType,
        [object]$BeGreaterOrEqual,
        [object]$BeGreaterThan,
        [string]$Because
    )
    begin { $collected = @() }
    process { $collected += , $ActualValue }
    end {
        $suffix = ''
        if ($Because) { $suffix = " Because: $Because" }
        $neg = ''
        if ($Not) { $neg = 'not ' }
        $actual = if ($collected.Count -eq 1) { $collected[0] } else { $collected }
        if ($PSBoundParameters.ContainsKey('Throw')) {
            $threw = $false
            try { & $actual | Out-Null } catch { $threw = $true }
            if ($Not -and $threw) { throw "Expected scriptblock NOT to throw$suffix" }
            if (-not $Not -and -not $threw) { throw "Expected scriptblock to throw$suffix" }
            return
        }
        if ($PSBoundParameters.ContainsKey('Be')) {
            $ok = Compare-Values -Actual $actual -Expected $Be
            if ($Not) { $ok = -not $ok }
            if (-not $ok) { throw "Expected <$actual> $neg to be <$Be>$suffix" }
            return
        }
        if ($PSBoundParameters.ContainsKey('Contain')) {
            $ok = $false
            if ($null -ne $actual) { $ok = [bool]($actual -contains $Contain) }
            if ($Not) { $ok = -not $ok }
            if (-not $ok) { throw "Expected <$actual> $neg to contain <$Contain>$suffix" }
            return
        }
        if ($PSBoundParameters.ContainsKey('Match')) {
            $ok = $false
            if ($null -ne $actual) {
                if ($actual -is [System.Array]) {
                    $ok = @($actual | Where-Object { $_ -match $Match }).Count -gt 0
                } else {
                    $ok = [bool]($actual -match $Match)
                }
            }
            if ($Not) { $ok = -not $ok }
            if (-not $ok) { throw "Expected <$actual> $neg to match <$Match>$suffix" }
            return
        }
        if ($PSBoundParameters.ContainsKey('HaveCount')) {
            $count = Get-CountOf -Value $actual
            $ok = ($count -eq [int]$HaveCount)
            if ($Not) { $ok = -not $ok }
            if (-not $ok) { throw "Expected count $count $neg to be $HaveCount$suffix" }
            return
        }
        if ($PSBoundParameters.ContainsKey('BeOfType')) {
            $type = $BeOfType
            if ($type -is [string]) {
                $tn = $type.Trim()
                if ($tn.StartsWith('[') -and $tn.EndsWith(']')) { $tn = $tn.Substring(1, $tn.Length - 2) }
                $type = [type]($tn -replace '^System\.', '')
            }
            $ok = ($null -ne $actual -and $actual -is $type)
            if ($Not) { $ok = -not $ok }
            if (-not $ok) { throw "Expected <$actual> $neg to be of type $type$suffix" }
            return
        }
        if ($PSBoundParameters.ContainsKey('BeGreaterThan')) {
            $ok = ([double]$actual -gt [double]$BeGreaterThan)
            if ($Not) { $ok = -not $ok }
            if (-not $ok) { throw "Expected <$actual> $neg to be greater than $BeGreaterThan$suffix" }
            return
        }
        if ($PSBoundParameters.ContainsKey('BeGreaterOrEqual')) {
            $ok = ([double]$actual -ge [double]$BeGreaterOrEqual)
            if ($Not) { $ok = -not $ok }
            if (-not $ok) { throw "Expected <$actual> $neg to be greater or equal to $BeGreaterOrEqual$suffix" }
            return
        }
        if ($PSBoundParameters.ContainsKey('BeNullOrEmpty')) {
            $isEmpty = $false
            if ($collected.Count -eq 0) {
                $isEmpty = $true
            } elseif ($collected.Count -eq 1) {
                $v = $collected[0]
                if ($null -eq $v) { $isEmpty = $true }
                elseif ($v -is [string] -and $v.Length -eq 0) { $isEmpty = $true }
                elseif ($v -is [System.Array] -and $v.Count -eq 0) { $isEmpty = $true }
            }
            $ok = $isEmpty
            if ($Not) { $ok = -not $ok }
            if (-not $ok) { throw "Expected <$actual> $neg to be null or empty$suffix" }
            return
        }
        if ($PSBoundParameters.ContainsKey('BeTrue')) {
            $ok = [bool]$actual
            if ($Not) { $ok = -not $ok }
            if (-not $ok) { throw "Expected <$actual> $neg to be true$suffix" }
            return
        }
        if ($PSBoundParameters.ContainsKey('BeFalse')) {
            $ok = (-not [bool]$actual)
            if ($Not) { $ok = -not $ok }
            if (-not $ok) { throw "Expected <$actual> $neg to be false$suffix" }
            return
        }
        throw 'Should: no assertion operator supplied'
    }
}

function Describe {
    param([Parameter(Position = 0)][string]$Name, [Parameter(Position = 1)][scriptblock]$Body)
    $script:HarnessContext = $Name
    Write-Host ''
    Write-Host ("=== {0} ===" -f $Name)
    . $Body
}

function Context {
    param([Parameter(Position = 0)][string]$Name, [Parameter(Position = 1)][scriptblock]$Body)
    $prev = $script:HarnessContext
    $script:HarnessContext = "$prev > $Name"
    Write-Host ("--- {0} ---" -f $Name)
    . $Body
    $script:HarnessContext = $prev
}

function It {
    param([Parameter(Position = 0)][string]$Name, [Parameter(Position = 1)][scriptblock]$Body)
    try {
        & $Body | Out-Null
        $script:HarnessResults += [PSCustomObject]@{ Context = $script:HarnessContext; Name = $Name; Ok = $true; Error = '' }
        Write-Host ("  [PASS] {0}" -f $Name)
    } catch {
        $msg = $_.Exception.Message
        $script:HarnessResults += [PSCustomObject]@{ Context = $script:HarnessContext; Name = $Name; Ok = $false; Error = $msg }
        Write-Host ("  [FAIL] {0}" -f $Name)
        Write-Host ("         {0}" -f $msg)
    }
}

# Promote everything a BeforeAll/AfterAll block defines into the calling block scope,
# so It blocks can see it (Pester 5 behaviour).
function BeforeAll {
    param([Parameter(Position = 0)][scriptblock]$Body)
    $varsBefore = @(Get-Variable -Scope 0 | ForEach-Object { $_.Name })
    $fnsBefore = @(Get-ChildItem -Path Function: | ForEach-Object { $_.Name })
    . $Body
    foreach ($v in @(Get-Variable -Scope 0)) {
        if ($varsBefore -notcontains $v.Name) {
            try {
                New-Item -Path Variable: -Name $v.Name -Value $v.Value -Scope 1 -Force -ErrorAction Stop | Out-Null
            } catch {
                try { Set-Variable -Name $v.Name -Value $v.Value -Scope 1 -ErrorAction Stop } catch { }
            }
        }
    }
    foreach ($f in @(Get-ChildItem -Path Function:)) {
        if ($fnsBefore -notcontains $f.Name) {
            $sb = $f.ScriptBlock
            if ($null -ne $sb) { try { Set-Item -Path ("Function:global:" + $f.Name) -Value $sb -ErrorAction Stop } catch { } }
        }
    }
}
function AfterAll {
    param([Parameter(Position = 0)][scriptblock]$Body)
    $varsBefore = @(Get-Variable -Scope 0 | ForEach-Object { $_.Name })
    . $Body
    foreach ($v in @(Get-Variable -Scope 0)) {
        if ($varsBefore -notcontains $v.Name) {
            try { New-Item -Path Variable: -Name $v.Name -Value $v.Value -Scope 1 -Force -ErrorAction Stop | Out-Null } catch { }
        }
    }
}
function BeforeEach { param([Parameter(Position = 0)][scriptblock]$Body) }
function AfterEach  { param([Parameter(Position = 0)][scriptblock]$Body) }

$repoRoot = Split-Path -Parent $PSScriptRoot
$env:WINTRASH_TEST = '1'
. (Join-Path $repoRoot 'WinTrash.ps1')

# The repo test file is UTF-8 without BOM; Windows PowerShell 5.1 would decode it as
# ANSI, and mojibake turns U+2019 into a quote char -> bogus parse errors. Load an
# explicit UTF-8 (BOM) copy in TEMP and rewrite $PSScriptRoot to the tests folder.
$testFile = Join-Path $repoRoot 'tests/WinTrash.Tests.ps1'
$testsDir = (Join-Path $repoRoot 'tests')
$text = [System.IO.File]::ReadAllText($testFile, [System.Text.Encoding]::UTF8)
$text = $text.Replace('$PSScriptRoot', "'" + $testsDir.Replace("'", "''") + "'")
$tmp = Join-Path $env:TEMP ('wintrash-tests-' + [guid]::NewGuid().ToString('N') + '.ps1')
[System.IO.File]::WriteAllText($tmp, $text, (New-Object System.Text.UTF8Encoding($true)))
Write-Host ("Running: {0}" -f $testFile)
try {
    . $tmp
} finally {
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    [System.Environment]::SetEnvironmentVariable('WINTRASH_TEST', $null)
}

$total = $script:HarnessResults.Count
$passed = @($script:HarnessResults | Where-Object { $_.Ok }).Count
$failed = @($script:HarnessResults | Where-Object { -not $_.Ok }).Count
Write-Host ''
Write-Host ("SUMMARY: total={0} passed={1} failed={2}" -f $total, $passed, $failed)
if ($failed -gt 0) {
    Write-Host 'FAILURES:'
    foreach ($f in ($script:HarnessResults | Where-Object { -not $_.Ok })) {
        Write-Host ("  - [{0}] {1}: {2}" -f $f.Context, $f.Name, $f.Error)
    }
    exit 1
}
exit 0
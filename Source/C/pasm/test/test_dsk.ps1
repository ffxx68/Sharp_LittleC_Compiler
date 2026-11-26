param(
    [string]$Pasm = (Join-Path $PSScriptRoot "..\pasm.exe")
)

$ErrorActionPreference = "Stop"
$Pasm = (Resolve-Path $Pasm).Path
$dir = Join-Path ([System.IO.Path]::GetTempPath()) ("pasm-dsk-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $dir | Out-Null
Push-Location $dir
try {
    function Invoke-Pasm([string[]]$Arguments, [bool]$ExpectSuccess = $true) {
        & $Pasm @Arguments 2>&1 | Out-Null
        if (($LASTEXITCODE -eq 0) -ne $ExpectSuccess) {
            throw "Unexpected exit code $LASTEXITCODE for: $Arguments"
        }
    }

    function Assert-Bytes([byte[]]$Actual, [byte[]]$Expected, [string]$Name) {
        if ([Convert]::ToBase64String($Actual) -ne [Convert]::ToBase64String($Expected)) {
            throw "$Name does not match expected bytes"
        }
    }

    $lines = @(".ORG 40000", "start:", "LIA 1") + (@(".DB 42") * 298)
    [System.IO.File]::WriteAllLines((Join-Path $dir "input.asm"), $lines)
    Invoke-Pasm @("input.asm", "raw.bin")
    Invoke-Pasm @("--dsk", "--debug", "input.asm", "default.dsk")
    Invoke-Pasm @("--autostart", "0x123456", "--dsk", "input.asm", "custom.dsk")
    $raw = [System.IO.File]::ReadAllBytes((Join-Path $dir "raw.bin"))
    if ($raw.Length -ne 300) { throw "Expected a 300-byte payload" }
    $header = [byte[]](0xFF, 0x20, 0, 0, 0x10, 0x2C, 0x01, 0, 0x40, 0x9C, 0, 0x40, 0x9C, 0, 0, 0x0F)
    $customHeader = [byte[]](0xFF, 0x20, 0, 0, 0x10, 0x2C, 0x01, 0, 0x40, 0x9C, 0, 0x56, 0x34, 0x12, 0, 0x0F)
    Assert-Bytes ([System.IO.File]::ReadAllBytes((Join-Path $dir "default.dsk"))) ([byte[]]($header + $raw)) "Default DSK"
    Assert-Bytes ([System.IO.File]::ReadAllBytes((Join-Path $dir "custom.dsk"))) ([byte[]]($customHeader + $raw)) "Custom DSK"
    if (-not (Test-Path "debug.txt")) { throw "Debug output was not generated" }

    [System.IO.File]::WriteAllText((Join-Path $dir "empty.asm"), ".ORG 16777215`n")
    Invoke-Pasm @("--dsk", "empty.asm", "empty.dsk")
    Assert-Bytes ([System.IO.File]::ReadAllBytes((Join-Path $dir "empty.dsk"))) ([byte[]](0xFF, 0x20, 0, 0, 0x10, 0, 0, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0, 0x0F)) "Empty DSK"

    [System.IO.File]::WriteAllText((Join-Path $dir "no-org.asm"), "; empty`n")
    Invoke-Pasm @("--dsk", "--autostart", "16777215", "no-org.asm", "no-org.dsk")
    Assert-Bytes ([System.IO.File]::ReadAllBytes((Join-Path $dir "no-org.dsk"))) ([byte[]](0xFF, 0x20, 0, 0, 0x10, 0, 0, 0, 0, 0, 0, 0xFF, 0xFF, 0xFF, 0, 0x0F)) "Decimal auto-start"

    $forwardFixture = Join-Path $PSScriptRoot "test_case.asm"
    Invoke-Pasm @($forwardFixture, "forward.bin")
    Invoke-Pasm @("--dsk", $forwardFixture, "forward.dsk")
    $forwardRaw = [System.IO.File]::ReadAllBytes((Join-Path $dir "forward.bin"))
    $forwardDsk = [System.IO.File]::ReadAllBytes((Join-Path $dir "forward.dsk"))
    if ($forwardDsk.Length -ne $forwardRaw.Length + 16) { throw "Forward-reference DSK has incorrect length" }
    Assert-Bytes ([byte[]]$forwardDsk[16..($forwardDsk.Length - 1)]) $forwardRaw "Forward-reference payload"

    [System.IO.File]::WriteAllText((Join-Path $dir "invalid.asm"), ".ORG 16777216`n")
    Invoke-Pasm @("--dsk", "invalid.asm", "invalid.dsk") $false
    foreach ($value in @("-1", "0x1000000", "0x", "12x", "999999999999999999999")) {
        Invoke-Pasm @("--dsk", "--autostart", $value, "input.asm", "invalid.dsk") $false
    }
    Invoke-Pasm @("--autostart") $false
    Invoke-Pasm @("--autostart", "123", "input.asm", "invalid.dsk") $false
    Invoke-Pasm @("--dsk", "input.asm", "missing\output.dsk") $false
    Write-Host "DSK tests passed"
}
finally {
    Pop-Location
    Get-ChildItem -LiteralPath $dir -File | Remove-Item
    Remove-Item -LiteralPath $dir
}

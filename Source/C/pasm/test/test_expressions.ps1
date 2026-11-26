param(
    [string]$Pasm = (Join-Path $PSScriptRoot "..\pasm.exe")
)

$ErrorActionPreference = "Stop"
$Pasm = (Resolve-Path $Pasm).Path
$dir = Join-Path ([IO.Path]::GetTempPath()) ("pasm-expressions-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $dir | Out-Null
try {
    function Assert-Assembly([string]$Source, [byte[]]$Expected) {
        $inputFile = Join-Path $dir "input.asm"
        $outputFile = Join-Path $dir "output.bin"
        [IO.File]::WriteAllText($inputFile, $Source)
        & $Pasm $inputFile $outputFile 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Assembly failed: $Source" }
        $actual = [IO.File]::ReadAllBytes($outputFile)
        if ([Convert]::ToBase64String($actual) -ne [Convert]::ToBase64String($Expected)) {
            throw "Unexpected bytes: $([BitConverter]::ToString($actual))"
        }
    }

    Assert-Assembly @"
.ORG 0xE030
LIA LB(table)
LIA HB(table)
LIA LB(table+1)
LIDP table
.DB LB(table),HB(table)
.DW table
table:
.DB 42
"@ ([byte[]](2,0x3D,2,0xE0,2,0x3E,0x10,0xE0,0x3D,0x3D,0xE0,0xE0,0x3D,42))

    Assert-Assembly @"
.ORG 0
LIA LB(table)
LIA HB(table)
table:
.DB 0
LIA HB(table)
"@ ([byte[]](2,4,2,0,0,2,0))

    Assert-Assembly @"
.ORG 0xE030
LIA LB(first+second)
first:
.DB 0
second:
.DB 0
"@ ([byte[]](2,0x65,0,0))

    $missingInput = Join-Path $dir "missing.asm"
    $missingOutput = Join-Path $dir "missing.bin"
    [IO.File]::WriteAllText($missingInput, "LIA LB(missing)`n")
    $diagnostic = & $Pasm $missingInput $missingOutput 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0 -or (Test-Path $missingOutput) -or $diagnostic -notmatch "Undefined symbol 'MISSING'") {
        throw "Missing expression symbol did not fail explicitly: $diagnostic"
    }
    Write-Host "Expression fixup tests passed"
}
finally {
    Get-ChildItem -LiteralPath $dir -File | Remove-Item
    Remove-Item -LiteralPath $dir
}

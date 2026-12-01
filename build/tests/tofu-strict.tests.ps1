#!/usr/bin/env pwsh
#requires -version 7
# Tests build/tofu-strict.ps1: a warning from init, validate or test fails it and is reported, a clean run passes, and
# an error still fails it without a warning being reported. Needs tofu on PATH; the fixtures use no providers, so
# nothing is downloaded.
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
# tofu's failure and the gate's are read from the exit code, never thrown.
$PSNativeCommandUseErrorActionPreference = $false

$strict = Join-Path (Split-Path -Parent $PSScriptRoot) 'tofu-strict.ps1'
$root = Join-Path ([System.IO.Path]::GetTempPath()) "tofu-strict-$([guid]::NewGuid().ToString('N'))"
$failures = 0

function Write-Fixture([string]$Path, [string]$Text) {
    $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Path)
    Set-Content -LiteralPath $Path -Value $Text -NoNewline
}

# name, expected exit code, warning reported, fixture folder, tofu subcommand and its arguments
function Test-Strict([string]$Name, [int]$Expected, [bool]$Warned, [string]$Dir, [string[]]$TofuArgs) {
    $actual = 0
    $problem = ''
    $out = ''
    $setupFailed = $false
    # Setup runs plain tofu, because the warns fixture warns on init too.
    if ($TofuArgs[0] -ne 'init') {
        $out = & tofu "-chdir=$Dir" init -backend=false 2>&1 | Out-String
        $setupFailed = $LASTEXITCODE -ne 0
    }
    if ($setupFailed) {
        $problem = 'tofu init failed before the command under test'
    }
    else {
        $out = & $strict "-chdir=$Dir" @TofuArgs *>&1 | Out-String
        $actual = $LASTEXITCODE
        if ($actual -ne $Expected) {
            $problem = "exit $actual, expected $Expected"
        }
        elseif ($Warned -and -not $out.Contains('printed a warning')) {
            $problem = 'the gate did not report a warning'
        }
        elseif (-not $Warned -and $out.Contains('printed a warning')) {
            $problem = 'the gate reported a warning'
        }
    }
    if ($problem -eq '') {
        Write-Host "PASS  $Name"
    }
    else {
        Write-Host "FAIL  ${Name}: $problem"
        Write-Host $out
        $script:failures++
    }
}

try {
    # A child module with a backend block: tofu warns that the backend is ignored, on init, validate and test, and exits 0.
    $warns = Join-Path $root 'warns'
    Write-Fixture (Join-Path $warns 'child/main.tf') "terraform {`n  backend `"local`" {}`n}`n"
    Write-Fixture (Join-Path $warns 'main.tf') "module `"child`" {`n  source = `"./child`"`n}`n"
    Write-Fixture (Join-Path $warns 'tests/a.tftest.hcl') "run `"plan`" {`n  command = plan`n}`n"
    Test-Strict 'a warning fails init' 1 $true $warns @('init', '-backend=false')
    Test-Strict 'a warning fails validate' 1 $true $warns @('validate')
    Test-Strict 'a warning fails test' 1 $true $warns @('test')

    $clean = Join-Path $root 'clean'
    Write-Fixture (Join-Path $clean 'main.tf') "output `"answer`" {`n  value = 42`n}`n"
    Test-Strict 'a clean configuration passes validate' 0 $false $clean @('validate')

    $broken = Join-Path $root 'broken'
    Write-Fixture (Join-Path $broken 'main.tf') "output `"answer`" {`n  value = var.missing`n}`n"
    Test-Strict 'an error still fails validate' 1 $false $broken @('validate')
}
finally {
    if (Test-Path -LiteralPath $root) {
        Remove-Item -LiteralPath $root -Recurse -Force
    }
}

if ($failures -ne 0) {
    Write-Host "tofu-strict: $failures test(s) FAILED"
    exit 1
}
Write-Host 'tofu-strict: all tests passed'
exit 0

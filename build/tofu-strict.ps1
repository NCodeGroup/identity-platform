#!/usr/bin/env pwsh
#requires -version 7
<#
.SYNOPSIS
    Runs `tofu <arguments>` and fails when it prints a warning, not only on an error.
.DESCRIPTION
    OpenTofu exits 0 on a warning, so a lock file that no longer matches the components' constraints, a deprecated
    argument or an ignored block would otherwise pass validation. Prints tofu's output as it runs, without color so
    the warnings can be found. Exits with tofu's exit code when tofu fails, 1 when it printed a warning, and 0
    otherwise. Every argument goes to tofu as it is, so the script has no parameters of its own; quote one that holds
    a colon, such as "-chdir=C:\repo\modules\tags", or PowerShell splits it.
.EXAMPLE
    ./build/tofu-strict.ps1 -chdir=live/global validate
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
# tofu's failure is read from its exit code, never thrown.
$PSNativeCommandUseErrorActionPreference = $false

$tofuArgs = @($args)
$lines = $null
& tofu @tofuArgs -no-color 2>&1 | ForEach-Object { "$_" } | Tee-Object -Variable lines
$code = $LASTEXITCODE

if ($code -ne 0) {
    exit $code
}

if (@($lines) -match '^(\u2502 )?Warning: ') {
    Write-Output "::error::tofu $($tofuArgs -join ' ') printed a warning; warnings fail validation like errors"
    exit 1
}

exit 0

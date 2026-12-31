#!/usr/bin/env pwsh
#requires -version 7
# Tests build/Get-ToolPinUpdate.ps1's functions: which pins it reads, which release counts as the newest past the
# cooldown, and how a pin compares with it. The script is dot-sourced, which reads no release, and no case uses the
# network.
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$buildDirectory = Split-Path -Parent $PSScriptRoot
$repositoryRoot = Split-Path -Parent $buildDirectory
. (Join-Path $buildDirectory 'Get-ToolPinUpdate.ps1')

$failures = 0

function Test-Case([string]$Name, [scriptblock]$Body) {
    try {
        & $Body
        Write-Host "PASS  $Name"
    }
    catch {
        $script:failures++
        Write-Host "FAIL  $Name"
        Write-Host "      $($_.Exception.Message)"
    }
}

function Assert-Equal($Actual, $Expected, [string]$What) {
    if ($Actual -ne $Expected) {
        throw "$What is '$Actual', expected '$Expected'"
    }
}

$now = [datetimeoffset]::Parse('2026-12-30T00:00:00Z')

function New-Release([string]$Tag, [string]$Published, [bool]$Prerelease = $false, [bool]$Draft = $false) {
    [pscustomobject]@{ tag_name = $Tag; published_at = $Published; prerelease = $Prerelease; draft = $Draft }
}

Test-Case "the repository's pins are each read" {
    $pins = @(Get-ToolPin $repositoryRoot)
    Assert-Equal (($pins | ForEach-Object Name) -join ',') 'OpenTofu,terraform-docs,Trivy,tenv,uv,pre-commit' 'the tools'
    foreach ($pin in $pins) {
        if ($null -eq (ConvertTo-StableVersion $pin.Pinned)) {
            throw "$($pin.Name)'s pin '$($pin.Pinned)' is not a stable version"
        }
    }
}

Test-Case 'a release inside the cooldown is skipped' {
    $releases = @(
        (New-Release 'v1.3.0' '2026-12-28T00:00:00Z'),
        (New-Release 'v1.2.0' '2026-12-01T00:00:00Z')
    )
    Assert-Equal (Select-NewestRelease $releases $now 7).Tag 'v1.2.0' 'the newest release'
}

Test-Case 'prereleases, drafts and suffixed tags are skipped' {
    $releases = @(
        (New-Release 'v2.0.0' '2026-12-01T00:00:00Z' $true),
        (New-Release 'v1.9.0' '2026-12-01T00:00:00Z' $false $true),
        (New-Release 'v1.8.0-rc1' '2026-12-01T00:00:00Z'),
        (New-Release 'v1.7.0' '2026-11-01T00:00:00Z')
    )
    Assert-Equal (Select-NewestRelease $releases $now 7).Tag 'v1.7.0' 'the newest release'
}

Test-Case 'the newest is chosen by version, not by list order' {
    $releases = @(
        (New-Release 'v1.10.0' '2026-11-01T00:00:00Z'),
        (New-Release 'v1.9.5' '2026-11-20T00:00:00Z')
    )
    Assert-Equal (Select-NewestRelease $releases $now 7).Tag 'v1.10.0' 'the newest release'
}

Test-Case 'no release past the cooldown gives none' {
    $releases = @((New-Release '0.2.0' '2026-12-29T00:00:00Z'))
    Assert-Equal ($null -eq (Select-NewestRelease $releases $now 7)) $true 'no release'
}

Test-Case 'a pin behind the newest release is Behind, with or without a leading v' {
    $pin = [pscustomobject]@{ Name = 'uv'; Pinned = '0.13.9'; Source = 'build/Install-Tools.ps1' }
    $newest = [pscustomobject]@{ Tag = '0.14.0'; Version = [version]'0.14.0' }
    Assert-Equal (Compare-ToolPin $pin $newest).State 'Behind' 'the state'
    $pin = [pscustomobject]@{ Name = 'OpenTofu'; Pinned = '1.13.10'; Source = '.opentofu-version' }
    $newest = [pscustomobject]@{ Tag = 'v1.13.10'; Version = [version]'1.13.10' }
    Assert-Equal (Compare-ToolPin $pin $newest).State 'Current' 'the state'
}

Test-Case 'a pin newer than the newest release past the cooldown is Current' {
    $pin = [pscustomobject]@{ Name = 'Trivy'; Pinned = 'v0.78.0'; Source = '.trivy-version' }
    $newest = [pscustomobject]@{ Tag = 'v0.77.0'; Version = [version]'0.77.0' }
    Assert-Equal (Compare-ToolPin $pin $newest).State 'Current' 'the state'
}

Test-Case 'a release list that could not be read is Unknown' {
    $pin = [pscustomobject]@{ Name = 'tenv'; Pinned = 'v4.16.9'; Source = 'build/Install-Tools.ps1' }
    $result = Compare-ToolPin $pin $null
    Assert-Equal $result.State 'Unknown' 'the state'
    Assert-Equal $result.Newest '' 'the newest release'
}

if ($failures -ne 0) {
    Write-Host "tool-pins: $failures test(s) FAILED"
    exit 1
}
Write-Host 'tool-pins: all tests passed'
exit 0

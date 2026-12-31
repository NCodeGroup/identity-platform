#!/usr/bin/env pwsh
#requires -version 7
# Tests build/Install-Tools.ps1's functions: where each tool version comes from, the download names for both Linux
# architectures, and the published SHA-256 checks. The script is dot-sourced, which installs nothing, and no case
# uses the network.
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$buildDirectory = Split-Path -Parent $PSScriptRoot
$repositoryRoot = Split-Path -Parent $buildDirectory
. (Join-Path $buildDirectory 'Install-Tools.ps1')

$versions = [ordered]@{
    OpenTofu      = '1.2.3'
    TerraformDocs = 'v0.1.0'
    Gitleaks      = 'v8.0.0'
    Trivy         = 'v0.2.0'
    Tenv          = 'v4.0.0'
    Uv            = '0.1.0'
    PreCommit     = '4.0.0'
}

$root = Join-Path ([System.IO.Path]::GetTempPath()) "install-tools-$([guid]::NewGuid().ToString('N'))"
$failures = 0

function Write-Fixture([string]$Path, [string]$Text) {
    $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Path)
    Set-Content -LiteralPath $Path -Value $Text -NoNewline
}

function Test-Case([string]$Name, [scriptblock]$Body) {
    try {
        & $Body
        Write-Host "PASS  $Name"
    }
    catch {
        Write-Host "FAIL  ${Name}: $($_.Exception.Message)"
        $script:failures++
    }
}

function Assert-Equal($Actual, $Expected, [string]$What) {
    if ($Actual -cne $Expected) {
        throw "$What is '$Actual', expected '$Expected'"
    }
}

function Assert-Match($Actual, [string]$Pattern, [string]$What) {
    if ($Actual -cnotmatch $Pattern) {
        throw "$What is '$Actual', expected a match for $Pattern"
    }
}

function Assert-Throws([scriptblock]$Action, [string]$Contains) {
    $message = $null
    try {
        & $Action
    }
    catch {
        $message = $_.Exception.Message
    }
    if ($null -eq $message) {
        throw 'nothing was thrown'
    }
    if (-not $message.Contains($Contains)) {
        throw "the message '$message' does not contain '$Contains'"
    }
}

function Assert-Downloads([string]$Architecture, [object[]]$Expected) {
    $downloads = @(Get-ToolDownload $versions $Architecture)
    Assert-Equal $downloads.Count $Expected.Count 'the number of downloads'
    for ($i = 0; $i -lt $Expected.Count; $i++) {
        $name = $Expected[$i].Name
        Assert-Equal $downloads[$i].Name $name "download $i name"
        Assert-Equal $downloads[$i].Url $Expected[$i].Url "$name Url"
        Assert-Equal $downloads[$i].ChecksumUrl $Expected[$i].ChecksumUrl "$name ChecksumUrl"
        Assert-Equal ($downloads[$i].Files -join ',') ($Expected[$i].Files -join ',') "$name Files"
    }
}

try {
    $fixture = Join-Path $root 'fixture'
    $hooks = @'
repos:
  - repo: https://github.com/example/other
    rev: v9.9.9
    hooks:
      - id: other
  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.0.0
    hooks:
      - id: gitleaks-system

'@
    $withoutGitleaks = @'
repos:
  - repo: https://github.com/example/other
    rev: v9.9.9
    hooks:
      - id: other

'@
    Write-Fixture (Join-Path $fixture '.opentofu-version') "1.2.3`n"
    Write-Fixture (Join-Path $fixture '.terraform-docs-version') "v0.1.0`n"
    Write-Fixture (Join-Path $fixture '.trivy-version') "v0.2.0`n"
    Write-Fixture (Join-Path $fixture '.pre-commit-config.yaml') $hooks

    $withoutRoot = Join-Path $root 'without-gitleaks'
    Write-Fixture (Join-Path $withoutRoot '.opentofu-version') "1.2.3`n"
    Write-Fixture (Join-Path $withoutRoot '.terraform-docs-version') "v0.1.0`n"
    Write-Fixture (Join-Path $withoutRoot '.trivy-version') "v0.2.0`n"
    Write-Fixture (Join-Path $withoutRoot '.pre-commit-config.yaml') $withoutGitleaks

    Test-Case 'versions come from the version files and the gitleaks hook' {
        $version = Get-ToolVersion $fixture
        Assert-Equal $version.OpenTofu '1.2.3' 'OpenTofu'
        Assert-Equal $version.TerraformDocs 'v0.1.0' 'TerraformDocs'
        Assert-Equal $version.Gitleaks 'v8.0.0' 'Gitleaks'
        Assert-Equal $version.Trivy 'v0.2.0' 'Trivy'
    }

    Test-Case 'a pre-commit config without the gitleaks repository fails' {
        Assert-Throws { Get-ToolVersion $withoutRoot } 'gitleaks'
    }

    Test-Case "the repository's own version sources resolve" {
        $version = Get-ToolVersion $repositoryRoot
        Assert-Match $version.OpenTofu '^[0-9]+\.[0-9]+\.[0-9]+\z' 'OpenTofu'
        Assert-Match $version.TerraformDocs '^v[0-9]+\.[0-9]+\.[0-9]+\z' 'TerraformDocs'
        Assert-Match $version.Gitleaks '^v[0-9]+\.[0-9]+\.[0-9]+\z' 'Gitleaks'
        Assert-Match $version.Trivy '^v[0-9]+\.[0-9]+\.[0-9]+\z' 'Trivy'
    }

    Test-Case 'versions come from CRLF version files and a CRLF pre-commit config' {
        $crlfRoot = Join-Path $root 'crlf'
        Write-Fixture (Join-Path $crlfRoot '.opentofu-version') "1.2.3`r`n"
        Write-Fixture (Join-Path $crlfRoot '.terraform-docs-version') "v0.1.0`r`n"
        Write-Fixture (Join-Path $crlfRoot '.trivy-version') "v0.2.0`r`n"
        Write-Fixture (Join-Path $crlfRoot '.pre-commit-config.yaml') ($hooks -replace "`n", "`r`n")
        $version = Get-ToolVersion $crlfRoot
        Assert-Equal $version.OpenTofu '1.2.3' 'OpenTofu'
        Assert-Equal $version.TerraformDocs 'v0.1.0' 'TerraformDocs'
        Assert-Equal $version.Gitleaks 'v8.0.0' 'Gitleaks'
        Assert-Equal $version.Trivy 'v0.2.0' 'Trivy'
    }

    Test-Case 'an empty version file fails naming the file' {
        $emptyRoot = Join-Path $root 'empty-version'
        Write-Fixture (Join-Path $emptyRoot '.opentofu-version') ''
        Write-Fixture (Join-Path $emptyRoot '.terraform-docs-version') "v0.1.0`n"
        Write-Fixture (Join-Path $emptyRoot '.trivy-version') "v0.2.0`n"
        Write-Fixture (Join-Path $emptyRoot '.pre-commit-config.yaml') $hooks
        Assert-Equal (Get-Item -Force -LiteralPath (Join-Path $emptyRoot '.opentofu-version')).Length 0 'the size of .opentofu-version'
        $message = $null
        try {
            Get-ToolVersion $emptyRoot
        }
        catch {
            $message = $_.Exception.Message
        }
        if ($null -eq $message) {
            throw 'nothing was thrown'
        }
        if (-not $message.Contains('.opentofu-version') -or -not $message.Contains('is empty')) {
            throw "the message '$message' does not name .opentofu-version and say it is empty"
        }
    }

    Test-Case ".terraform-docs-version meets .terraform-docs.yml's version floor" {
        $config = Get-Content -Raw -LiteralPath (Join-Path $repositoryRoot '.terraform-docs.yml')
        $floorMatch = [regex]::Match($config, '(?m)^version:\s*"?>=\s*([0-9]+\.[0-9]+\.[0-9]+)')
        if (-not $floorMatch.Success) {
            throw '.terraform-docs.yml has no version: ">= X.Y.Z, < ..." line'
        }
        $floor = [version]$floorMatch.Groups[1].Value
        $pinned = (Get-Content -Raw -LiteralPath (Join-Path $repositoryRoot '.terraform-docs-version')).Trim()
        Assert-Match $pinned '^v[0-9]+\.[0-9]+\.[0-9]+\z' '.terraform-docs-version'
        if ([version]$pinned.TrimStart('v') -lt $floor) {
            throw ".terraform-docs-version $pinned is below the floor $floor in .terraform-docs.yml"
        }
    }

    Test-Case 'x64 downloads name the x64 assets' {
        Assert-Downloads 'X64' @(
            [pscustomobject]@{
                Name        = 'tenv'
                Url         = 'https://github.com/tofuutils/tenv/releases/download/v4.0.0/tenv_v4.0.0_Linux_x86_64.tar.gz'
                ChecksumUrl = 'https://github.com/tofuutils/tenv/releases/download/v4.0.0/tenv_v4.0.0_checksums.txt'
                Files       = @('tenv', 'tofu')
            }
            [pscustomobject]@{
                Name        = 'terraform-docs'
                Url         = 'https://github.com/terraform-docs/terraform-docs/releases/download/v0.1.0/terraform-docs-v0.1.0-linux-amd64.tar.gz'
                ChecksumUrl = 'https://github.com/terraform-docs/terraform-docs/releases/download/v0.1.0/terraform-docs-v0.1.0.sha256sum'
                Files       = @('terraform-docs')
            }
            [pscustomobject]@{
                Name        = 'gitleaks'
                Url         = 'https://github.com/gitleaks/gitleaks/releases/download/v8.0.0/gitleaks_8.0.0_linux_x64.tar.gz'
                ChecksumUrl = 'https://github.com/gitleaks/gitleaks/releases/download/v8.0.0/gitleaks_8.0.0_checksums.txt'
                Files       = @('gitleaks')
            }
            [pscustomobject]@{
                Name        = 'uv'
                Url         = 'https://github.com/astral-sh/uv/releases/download/0.1.0/uv-x86_64-unknown-linux-gnu.tar.gz'
                ChecksumUrl = 'https://github.com/astral-sh/uv/releases/download/0.1.0/uv-x86_64-unknown-linux-gnu.tar.gz.sha256'
                Files       = @('uv-x86_64-unknown-linux-gnu/uv', 'uv-x86_64-unknown-linux-gnu/uvx')
            }
            [pscustomobject]@{
                Name        = 'trivy'
                Url         = 'https://github.com/aquasecurity/trivy/releases/download/v0.2.0/trivy_0.2.0_Linux-64bit.tar.gz'
                ChecksumUrl = 'https://github.com/aquasecurity/trivy/releases/download/v0.2.0/trivy_0.2.0_checksums.txt'
                Files       = @('trivy')
            }
        )
    }

    Test-Case 'Arm64 downloads name the Arm64 assets' {
        Assert-Downloads 'Arm64' @(
            [pscustomobject]@{
                Name        = 'tenv'
                Url         = 'https://github.com/tofuutils/tenv/releases/download/v4.0.0/tenv_v4.0.0_Linux_arm64.tar.gz'
                ChecksumUrl = 'https://github.com/tofuutils/tenv/releases/download/v4.0.0/tenv_v4.0.0_checksums.txt'
                Files       = @('tenv', 'tofu')
            }
            [pscustomobject]@{
                Name        = 'terraform-docs'
                Url         = 'https://github.com/terraform-docs/terraform-docs/releases/download/v0.1.0/terraform-docs-v0.1.0-linux-arm64.tar.gz'
                ChecksumUrl = 'https://github.com/terraform-docs/terraform-docs/releases/download/v0.1.0/terraform-docs-v0.1.0.sha256sum'
                Files       = @('terraform-docs')
            }
            [pscustomobject]@{
                Name        = 'gitleaks'
                Url         = 'https://github.com/gitleaks/gitleaks/releases/download/v8.0.0/gitleaks_8.0.0_linux_arm64.tar.gz'
                ChecksumUrl = 'https://github.com/gitleaks/gitleaks/releases/download/v8.0.0/gitleaks_8.0.0_checksums.txt'
                Files       = @('gitleaks')
            }
            [pscustomobject]@{
                Name        = 'uv'
                Url         = 'https://github.com/astral-sh/uv/releases/download/0.1.0/uv-aarch64-unknown-linux-gnu.tar.gz'
                ChecksumUrl = 'https://github.com/astral-sh/uv/releases/download/0.1.0/uv-aarch64-unknown-linux-gnu.tar.gz.sha256'
                Files       = @('uv-aarch64-unknown-linux-gnu/uv', 'uv-aarch64-unknown-linux-gnu/uvx')
            }
            [pscustomobject]@{
                Name        = 'trivy'
                Url         = 'https://github.com/aquasecurity/trivy/releases/download/v0.2.0/trivy_0.2.0_Linux-ARM64.tar.gz'
                ChecksumUrl = 'https://github.com/aquasecurity/trivy/releases/download/v0.2.0/trivy_0.2.0_checksums.txt'
                Files       = @('trivy')
            }
        )
    }

    Test-Case 'another architecture fails' {
        Assert-Throws { Get-ToolDownload $versions 'X86' } 'X86'
    }

    Test-Case 'the published SHA-256 is read in both checksum formats' {
        $text = ('a' * 64) + '  a.tar.gz' + "`n" + ('B' * 64) + ' *b.tar.gz' + "`n"
        Assert-Equal (Get-PublishedSha256 $text 'a.tar.gz') ('a' * 64) 'the hash of a.tar.gz'
        Assert-Equal (Get-PublishedSha256 $text 'b.tar.gz') ('b' * 64) 'the hash of b.tar.gz'
        Assert-Throws { Get-PublishedSha256 $text 'c.tar.gz' } 'c.tar.gz'
    }

    Test-Case 'the published SHA-256 is read from CRLF checksum text' {
        $text = ('a' * 64) + '  a.tar.gz' + "`r`n" + ('B' * 64) + ' *b.tar.gz' + "`r`n"
        Assert-Equal (Get-PublishedSha256 $text 'a.tar.gz') ('a' * 64) 'the hash of a.tar.gz'
        Assert-Equal (Get-PublishedSha256 $text 'b.tar.gz') ('b' * 64) 'the hash of b.tar.gz'
        Assert-Throws { Get-PublishedSha256 $text 'c.tar.gz' } 'c.tar.gz'
    }

    Test-Case 'a file passes only with its own SHA-256' {
        $file = Join-Path $root 'abc.txt'
        Write-Fixture $file 'abc'
        $expected = 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'
        Assert-FileSha256 $file $expected
        Assert-FileSha256 $file $expected.ToUpperInvariant()
        Assert-Throws { Assert-FileSha256 $file ('0' * 64) } 'SHA-256'
    }

    Test-Case 'a retried action that succeeds on its third attempt passes' {
        $script:attempts = 0
        Invoke-WithRetry -DelaySeconds 0 -Action {
            $script:attempts++
            if ($script:attempts -lt 3) {
                throw "attempt $script:attempts failed"
            }
        } 3>$null
        Assert-Equal $script:attempts 3 'the number of attempts'
    }

    Test-Case 'an action that fails every attempt throws after the last one' {
        $script:attempts = 0
        Assert-Throws {
            Invoke-WithRetry -Attempts 3 -DelaySeconds 0 -Action {
                $script:attempts++
                throw "attempt $script:attempts failed"
            } 3>$null
        } 'attempt 3 failed'
        Assert-Equal $script:attempts 3 'the number of attempts'
    }

    Test-Case "git's dubious ownership message is recognized" {
        $dubious = "fatal: detected dubious ownership in repository at '/workspaces/x'"
        $missing = 'fatal: not a git repository (or any of the parent directories): .git'
        Assert-Equal (Test-GitDubiousOwnership $dubious) $true 'the dubious ownership message'
        Assert-Equal (Test-GitDubiousOwnership $missing) $false 'the missing repository message'
    }

    # The fake git and pre-commit below are functions, which shadow the native commands for Confirm-GitWorkspace and
    # Install-PreCommitHook. Each case defines them in its own scope and removes them in finally. They record each
    # call's arguments in $script:calls and set $global:LASTEXITCODE, as a native command does.
    Test-Case "a readable workspace isn't marked safe" {
        $script:calls = [System.Collections.Generic.List[string]]::new()
        function git {
            $script:calls.Add($args -join ' ')
            $global:LASTEXITCODE = 0
            Write-Output '/w'
        }
        try {
            Confirm-GitWorkspace '/w'
        }
        finally {
            Remove-Item -LiteralPath Function:git
        }
        Assert-Equal $script:calls.Count 1 'the number of git calls'
        Assert-Equal $script:calls[0] '-C /w rev-parse --show-toplevel' 'the git call'
        Assert-Equal @($script:calls | Where-Object { $_ -like 'config --global --add safe.directory*' }).Count 0 'the safe.directory calls'
    }

    Test-Case 'a workspace git calls dubious is marked safe' {
        $script:calls = [System.Collections.Generic.List[string]]::new()
        function git {
            $script:calls.Add($args -join ' ')
            if ($args -contains 'rev-parse') {
                Write-Output "fatal: detected dubious ownership in repository at '/w'"
                $global:LASTEXITCODE = 128
            }
            else {
                $global:LASTEXITCODE = 0
            }
        }
        try {
            Confirm-GitWorkspace '/w' 6>$null
        }
        finally {
            Remove-Item -LiteralPath Function:git
        }
        $safe = @($script:calls | Where-Object { $_ -like 'config --global --add safe.directory*' })
        Assert-Equal $safe.Count 1 'the safe.directory calls'
        Assert-Equal $safe[0] 'config --global --add safe.directory /w' 'the safe.directory call'
    }

    Test-Case 'another git failure throws' {
        $script:calls = [System.Collections.Generic.List[string]]::new()
        function git {
            $script:calls.Add($args -join ' ')
            Write-Output 'fatal: not a git repository'
            $global:LASTEXITCODE = 128
        }
        try {
            Assert-Throws { Confirm-GitWorkspace '/w' } 'not a git repository'
        }
        finally {
            Remove-Item -LiteralPath Function:git
        }
        Assert-Equal @($script:calls | Where-Object { $_ -like 'config*' }).Count 0 'the config calls'
    }

    Test-Case 'a failed safe.directory write throws' {
        $script:calls = [System.Collections.Generic.List[string]]::new()
        function git {
            $script:calls.Add($args -join ' ')
            if ($args -contains 'rev-parse') {
                Write-Output "fatal: detected dubious ownership in repository at '/w'"
                $global:LASTEXITCODE = 128
            }
            else {
                $global:LASTEXITCODE = 1
            }
        }
        try {
            Assert-Throws { Confirm-GitWorkspace '/w' 6>$null } 'safe.directory'
        }
        finally {
            Remove-Item -LiteralPath Function:git
        }
        Assert-Equal @($script:calls | Where-Object { $_ -like 'config --global --add safe.directory*' }).Count 1 'the safe.directory calls'
    }

    Test-Case 'the hooks are installed when core.hooksPath is unset' {
        $script:calls = [System.Collections.Generic.List[string]]::new()
        function git {
            $script:calls.Add("git $($args -join ' ')")
            $global:LASTEXITCODE = 0
            Write-Output ''
        }
        function pre-commit {
            $script:calls.Add("pre-commit $($args -join ' ')")
            $global:LASTEXITCODE = 0
        }
        try {
            Install-PreCommitHook 3>$null
        }
        finally {
            Remove-Item -LiteralPath Function:git
            Remove-Item -LiteralPath Function:pre-commit
        }
        $installs = @($script:calls | Where-Object { $_ -like 'pre-commit*' })
        Assert-Equal $installs.Count 1 'the pre-commit calls'
        Assert-Equal $installs[0] 'pre-commit install' 'the pre-commit call'
    }

    Test-Case 'the hooks are skipped with a warning when core.hooksPath is set' {
        $script:calls = [System.Collections.Generic.List[string]]::new()
        function git {
            $script:calls.Add("git $($args -join ' ')")
            $global:LASTEXITCODE = 0
            Write-Output '.githooks'
        }
        function pre-commit {
            $script:calls.Add("pre-commit $($args -join ' ')")
            $global:LASTEXITCODE = 0
        }
        try {
            $output = @(Install-PreCommitHook 3>&1)
        }
        finally {
            Remove-Item -LiteralPath Function:git
            Remove-Item -LiteralPath Function:pre-commit
        }
        Assert-Equal @($script:calls | Where-Object { $_ -like 'pre-commit*' }).Count 0 'the pre-commit calls'
        $warnings = @($output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] })
        Assert-Equal $warnings.Count 1 'the number of warnings'
        Assert-Match $warnings[0].Message 'core\.hooksPath is \.githooks' 'the warning'
    }
}
finally {
    if (Test-Path -LiteralPath $root) {
        Remove-Item -LiteralPath $root -Recurse -Force
    }
}

if ($failures -ne 0) {
    Write-Host "install-tools: $failures test(s) FAILED"
    exit 1
}
Write-Host 'install-tools: all tests passed'
exit 0

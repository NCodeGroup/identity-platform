#!/usr/bin/env pwsh
#requires -version 7
<#
.SYNOPSIS
    Installs the tools the local checks run into the dev container: tenv and the OpenTofu version `.opentofu-version`
    names, terraform-docs, gitleaks, Trivy, uv and pre-commit.
.DESCRIPTION
    `.devcontainer/devcontainer.json`'s `postCreateCommand` runs it once, after `.template/Initialize-DevContainer.ps1`,
    when a Codespace or VS Code's Dev Containers creates the container. It runs on Linux, x64 or Arm64, as the `vscode`
    user, and puts every tool in `~/.local/bin`, which `devcontainer.json` puts on `PATH`. Each version has one source:
    `.opentofu-version`; `.terraform-docs-version`, which `validate.yml` and `copilot-setup-steps.yml` read too;
    `.trivy-version`, which `validate.yml` and `copilot-setup-steps.yml` read too; the gitleaks `rev` in
    `.pre-commit-config.yaml`, which Dependabot moves; and the pins below for tenv, uv and pre-commit. Each archive is
    checked against the SHA-256 its release publishes before it is unpacked; tenv checks OpenTofu's signature, and uv
    the Python it installs. tenv reads OpenTofu's releases through GitHub's API with the GITHUB_TOKEN a Codespace sets,
    when there is one. When core.hooksPath is set, it warns and leaves the pre-commit hooks uninstalled, since
    pre-commit refuses to install then. Dot-sourced, as `build/tests/install-tools.tests.ps1` does, it only defines its
    functions.
.EXAMPLE
    pwsh -NoProfile -File build/Install-Tools.ps1
#>

[CmdletBinding()]
param([string]$BinDirectory = (Join-Path $HOME '.local/bin'))

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$ProgressPreference = 'SilentlyContinue'

# The versions only the dev container uses. To move one, take upstream's newest release past the
# seven-day cooldown .github/dependabot.yml waits.
$TenvVersion = 'v4.16.9'
$UvVersion = '0.13.9'
$PreCommitVersion = '4.7.0'
$PythonVersion = '3.14'

function Get-ToolVersion([string]$Root) {
    $openTofuPath = Join-Path $Root '.opentofu-version'
    $openTofu = "$(Get-Content -Raw -LiteralPath $openTofuPath)".Trim()
    if (-not $openTofu) {
        throw "$openTofuPath is empty"
    }

    $terraformDocsPath = Join-Path $Root '.terraform-docs-version'
    $terraformDocs = "$(Get-Content -Raw -LiteralPath $terraformDocsPath)".Trim()
    if (-not $terraformDocs) {
        throw "$terraformDocsPath is empty"
    }

    $trivyPath = Join-Path $Root '.trivy-version'
    $trivy = "$(Get-Content -Raw -LiteralPath $trivyPath)".Trim()
    if (-not $trivy) {
        throw "$trivyPath is empty"
    }

    $preCommitPath = Join-Path $Root '.pre-commit-config.yaml'
    $preCommitConfig = Get-Content -Raw -LiteralPath $preCommitPath
    $match = [regex]::Match(
        $preCommitConfig,
        '(?m)^\s*-\s+repo:\s+https://github\.com/gitleaks/gitleaks\s+rev:\s+[''"]?(v[^\s''"]+)')
    if (-not $match.Success) {
        throw "$preCommitPath has no rev for the gitleaks repository"
    }

    [ordered]@{
        OpenTofu      = $openTofu
        TerraformDocs = $terraformDocs
        Gitleaks      = $match.Groups[1].Value
        Trivy         = $trivy
        Tenv          = $TenvVersion
        Uv            = $UvVersion
        PreCommit     = $PreCommitVersion
    }
}

function Get-ToolDownload([System.Collections.IDictionary]$Version, [string]$Architecture) {
    if ($Architecture -ceq 'X64') {
        $tenvArchitecture = 'x86_64'
        $terraformDocsArchitecture = 'amd64'
        $gitleaksArchitecture = 'x64'
        $trivyArchitecture = '64bit'
        $uvArchitecture = 'x86_64'
    }
    elseif ($Architecture -ceq 'Arm64') {
        $tenvArchitecture = 'arm64'
        $terraformDocsArchitecture = 'arm64'
        $gitleaksArchitecture = 'arm64'
        $trivyArchitecture = 'ARM64'
        $uvArchitecture = 'aarch64'
    }
    else {
        throw "No dev container tools for the $Architecture architecture"
    }

    $tenv = $Version.Tenv
    $terraformDocs = $Version.TerraformDocs
    $gitleaks = $Version.Gitleaks
    $gitleaksNumber = $gitleaks.TrimStart('v')
    $trivy = $Version.Trivy
    $trivyNumber = $trivy.TrimStart('v')
    $uv = $Version.Uv
    $uvTriple = "uv-$uvArchitecture-unknown-linux-gnu"

    $tenvBase = "https://github.com/tofuutils/tenv/releases/download/$tenv"
    $terraformDocsBase = "https://github.com/terraform-docs/terraform-docs/releases/download/$terraformDocs"
    $gitleaksBase = "https://github.com/gitleaks/gitleaks/releases/download/$gitleaks"
    $uvBase = "https://github.com/astral-sh/uv/releases/download/$uv"
    $trivyBase = "https://github.com/aquasecurity/trivy/releases/download/$trivy"

    $tenvAsset = "tenv_${tenv}_Linux_$tenvArchitecture.tar.gz"
    $terraformDocsAsset = "terraform-docs-$terraformDocs-linux-$terraformDocsArchitecture.tar.gz"
    $gitleaksAsset = "gitleaks_${gitleaksNumber}_linux_$gitleaksArchitecture.tar.gz"
    $uvAsset = "$uvTriple.tar.gz"
    $trivyAsset = "trivy_${trivyNumber}_Linux-$trivyArchitecture.tar.gz"

    [pscustomobject]@{
        Name        = 'tenv'
        Version     = $tenv
        Asset       = $tenvAsset
        Url         = "$tenvBase/$tenvAsset"
        ChecksumUrl = "$tenvBase/tenv_${tenv}_checksums.txt"
        Files       = @('tenv', 'tofu')
    }
    [pscustomobject]@{
        Name        = 'terraform-docs'
        Version     = $terraformDocs
        Asset       = $terraformDocsAsset
        Url         = "$terraformDocsBase/$terraformDocsAsset"
        ChecksumUrl = "$terraformDocsBase/terraform-docs-$terraformDocs.sha256sum"
        Files       = @('terraform-docs')
    }
    [pscustomobject]@{
        Name        = 'gitleaks'
        Version     = $gitleaks
        Asset       = $gitleaksAsset
        Url         = "$gitleaksBase/$gitleaksAsset"
        ChecksumUrl = "$gitleaksBase/gitleaks_${gitleaksNumber}_checksums.txt"
        Files       = @('gitleaks')
    }
    [pscustomobject]@{
        Name        = 'uv'
        Version     = $uv
        Asset       = $uvAsset
        Url         = "$uvBase/$uvAsset"
        ChecksumUrl = "$uvBase/$uvAsset.sha256"
        Files       = @("$uvTriple/uv", "$uvTriple/uvx")
    }
    [pscustomobject]@{
        Name        = 'trivy'
        Version     = $trivy
        Asset       = $trivyAsset
        Url         = "$trivyBase/$trivyAsset"
        ChecksumUrl = "$trivyBase/trivy_${trivyNumber}_checksums.txt"
        Files       = @('trivy')
    }
}

function Get-PublishedSha256([string]$ChecksumText, [string]$Asset) {
    foreach ($line in ($ChecksumText -split '\r?\n')) {
        $match = [regex]::Match($line, '^([0-9a-fA-F]{64})\s+\*?(\S+)\s*\z')
        if ($match.Success -and $match.Groups[2].Value -ceq $Asset) {
            return $match.Groups[1].Value.ToLowerInvariant()
        }
    }

    throw "The checksums list no $Asset"
}

function Assert-FileSha256([string]$Path, [string]$Expected) {
    $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    if ($actual -ine $Expected) {
        throw "The SHA-256 of $Path is $actual, but its release publishes $Expected"
    }
}

# Runs an action, trying again after a transient failure such as a download that didn't finish.
function Invoke-WithRetry([scriptblock]$Action, [int]$Attempts = 3, [int]$DelaySeconds = 5) {
    for ($attempt = 1; $attempt -le $Attempts; $attempt++) {
        try {
            & $Action
            return
        }
        catch {
            if ($attempt -ge $Attempts) {
                throw
            }

            $delay = $DelaySeconds * $attempt
            Write-Warning "Attempt $attempt of $Attempts failed: $($_.Exception.Message); retrying in $delay seconds."
            Start-Sleep -Seconds $delay
        }
    }
}

# Tells whether a git error message is the ownership check refusing a repository another user owns.
function Test-GitDubiousOwnership([string]$Message) {
    return $Message -match 'detected dubious ownership'
}

# Makes git read the workspace: a bind mount can show its files as another user's, which git refuses to read.
function Confirm-GitWorkspace([string]$Root) {
    $PSNativeCommandUseErrorActionPreference = $false
    $output = git -C $Root rev-parse --show-toplevel 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0) {
        return
    }

    if (-not (Test-GitDubiousOwnership $output)) {
        throw "git can't read the repository at ${Root}: $output"
    }

    git config --global --add safe.directory $Root
    if ($LASTEXITCODE -ne 0) {
        throw "git config --global --add safe.directory $Root failed"
    }

    Write-Host "Marked $Root as a git safe.directory: its files belong to another user, as a bind mount from Docker Desktop shows them."
}

# Installs the pre-commit hooks, unless core.hooksPath is set: pre-commit refuses to install then, and
# CONTRIBUTING.md says to leave it unset, so the container is still created and the warning says why.
function Install-PreCommitHook {
    $hooksPath = git config --get --default '' core.hooksPath
    if (-not $hooksPath) {
        pre-commit install
    }
    else {
        Write-Warning "core.hooksPath is $hooksPath, so the pre-commit hooks aren't installed: pre-commit refuses to install while it is set."
    }
}

function Install-ReleaseArchive([pscustomobject]$Download, [string]$BinDirectory, [string]$WorkDirectory) {
    $dir = Join-Path $WorkDirectory $Download.Name
    New-Item -ItemType Directory -Force -Path $dir | Out-Null

    $archive = Join-Path $dir $Download.Asset
    $checksums = Join-Path $dir 'checksums'
    Invoke-WebRequest -Uri $Download.Url -OutFile $archive -TimeoutSec 300 -MaximumRetryCount 3 -RetryIntervalSec 5
    Invoke-WebRequest -Uri $Download.ChecksumUrl -OutFile $checksums -TimeoutSec 300 -MaximumRetryCount 3 -RetryIntervalSec 5

    $text = Get-Content -Raw -LiteralPath $checksums
    $expected = Get-PublishedSha256 $text $Download.Asset
    Assert-FileSha256 $archive $expected

    tar -xzf $archive -C $dir
    foreach ($file in $Download.Files) {
        $target = Join-Path $BinDirectory (Split-Path -Leaf $file)
        Copy-Item -LiteralPath (Join-Path $dir $file) -Destination $target -Force
        chmod 755 $target
    }

    Write-Host "Installed $($Download.Name) $($Download.Version)"
}

function Install-ToolSet([string]$Root, [string]$BinDirectory) {
    if (-not $IsLinux) {
        throw 'build/Install-Tools.ps1 installs the dev container''s Linux tools; elsewhere, install them as README.md''s Working locally section says.'
    }

    $architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
    $version = Get-ToolVersion $Root
    New-Item -ItemType Directory -Force -Path $BinDirectory | Out-Null
    $work = Join-Path ([System.IO.Path]::GetTempPath()) "install-tools-$([guid]::NewGuid().ToString('N'))"

    $env:PATH = $BinDirectory + [System.IO.Path]::PathSeparator + $env:PATH
    $env:UV_TOOL_BIN_DIR = $BinDirectory
    # tenv reads OpenTofu's releases from api.github.com, which rate-limits a caller without a token; a Codespace and
    # the devcontainer workflow set GITHUB_TOKEN.
    if (-not $env:TENV_GITHUB_TOKEN -and $env:GITHUB_TOKEN) {
        $env:TENV_GITHUB_TOKEN = $env:GITHUB_TOKEN
    }

    Push-Location -LiteralPath $Root
    try {
        foreach ($download in (Get-ToolDownload $version $architecture)) {
            Install-ReleaseArchive $download $BinDirectory $work
        }

        Invoke-WithRetry { timeout 300 tenv tofu install $version.OpenTofu }
        tenv tofu use $version.OpenTofu
        Invoke-WithRetry { timeout 600 uv tool install "pre-commit==$($version.PreCommit)" --python $PythonVersion }

        Confirm-GitWorkspace $Root
        Install-PreCommitHook

        tofu version
        terraform-docs --version
        gitleaks version
        trivy --version
        pre-commit --version
    }
    finally {
        Pop-Location
        if (Test-Path -LiteralPath $work) {
            Remove-Item -LiteralPath $work -Recurse -Force
        }
    }
}

if ($MyInvocation.InvocationName -eq '.') { return }

Install-ToolSet -Root (Split-Path -Parent $PSScriptRoot) -BinDirectory $BinDirectory

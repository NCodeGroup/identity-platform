#!/usr/bin/env pwsh
#requires -version 7
<#
.SYNOPSIS
    Installs the tools the local checks run into the dev container: tenv and the OpenTofu version `.opentofu-version`
    names, terraform-docs, gitleaks, uv and pre-commit.
.DESCRIPTION
    `.devcontainer/devcontainer.json`'s `postCreateCommand` runs it once, after `.template/Initialize-DevContainer.ps1`,
    when a Codespace or VS Code's Dev Containers creates the container. It runs on Linux, x64 or Arm64, as the
    `vscode` user, and puts every tool in `~/.local/bin`, which `devcontainer.json` puts on `PATH`. Each version has
    one source: `.opentofu-version`; `.terraform-docs-version`, which `validate.yml` and `copilot-setup-steps.yml`
    read too; the gitleaks `rev` in `.pre-commit-config.yaml`, which Dependabot moves; and the pins below for tenv,
    uv and pre-commit. Each archive is checked against the SHA-256 its release publishes before it is unpacked; tenv
    checks OpenTofu's signature, and uv the Python it installs. Dot-sourced, as `build/tests/install-tools.tests.ps1`
    does, it only defines its functions.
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
    $openTofu = (Get-Content -Raw -LiteralPath $openTofuPath).Trim()
    if (-not $openTofu) {
        throw "$openTofuPath is empty"
    }

    $terraformDocsPath = Join-Path $Root '.terraform-docs-version'
    $terraformDocs = (Get-Content -Raw -LiteralPath $terraformDocsPath).Trim()
    if (-not $terraformDocs) {
        throw "$terraformDocsPath is empty"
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
        $uvArchitecture = 'x86_64'
    }
    elseif ($Architecture -ceq 'Arm64') {
        $tenvArchitecture = 'arm64'
        $terraformDocsArchitecture = 'arm64'
        $gitleaksArchitecture = 'arm64'
        $uvArchitecture = 'aarch64'
    }
    else {
        throw "No dev container tools for the $Architecture architecture"
    }

    $tenv = $Version.Tenv
    $terraformDocs = $Version.TerraformDocs
    $gitleaks = $Version.Gitleaks
    $gitleaksNumber = $gitleaks.TrimStart('v')
    $uv = $Version.Uv
    $uvTriple = "uv-$uvArchitecture-unknown-linux-gnu"

    $tenvBase = "https://github.com/tofuutils/tenv/releases/download/$tenv"
    $terraformDocsBase = "https://github.com/terraform-docs/terraform-docs/releases/download/$terraformDocs"
    $gitleaksBase = "https://github.com/gitleaks/gitleaks/releases/download/$gitleaks"
    $uvBase = "https://github.com/astral-sh/uv/releases/download/$uv"

    $tenvAsset = "tenv_${tenv}_Linux_$tenvArchitecture.tar.gz"
    $terraformDocsAsset = "terraform-docs-$terraformDocs-linux-$terraformDocsArchitecture.tar.gz"
    $gitleaksAsset = "gitleaks_${gitleaksNumber}_linux_$gitleaksArchitecture.tar.gz"
    $uvAsset = "$uvTriple.tar.gz"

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
}

function Get-PublishedSha256([string]$ChecksumText, [string]$Asset) {
    foreach ($line in ($ChecksumText -split '\r?\n')) {
        $match = [regex]::Match($line, '^([0-9a-fA-F]{64})\s+\*?(\S+)\s*$')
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

if ($MyInvocation.InvocationName -eq '.') { return }

#!/usr/bin/env pwsh
#requires -version 7
<#
.SYNOPSIS
    Reports each tool pin that no Dependabot ecosystem reads and that is behind its upstream release.
.DESCRIPTION
    Reads the pins of OpenTofu (`.opentofu-version`), terraform-docs (`.terraform-docs-version`), Trivy
    (`.trivy-version`), tenv, uv and pre-commit (`build/Install-Tools.ps1`) and cosign, Grype and crane
    (`.github/workflows/mirror-images.yml`), and each tool's GitHub releases through
    `gh api`, or without a token when an IP allow list refuses the job's token, as aquasecurity's does from a
    GitHub-hosted runner. A pin is behind when upstream has a newer stable release that is at least seven days old,
    the cooldown `.github/dependabot.yml` waits. Gitleaks is left out: Dependabot's pre-commit ecosystem moves its pin.

    It prints one line per tool, writes a table to the job summary when `GITHUB_STEP_SUMMARY` is set, and writes a
    workflow warning for each pin that is behind and each release list it can't read. It exits 0 either way, so the
    weekly `tool-pins` workflow never marks `main` broken when upstream releases. Dot-sourced, as
    `build/tests/tool-pins.tests.ps1` does, it only defines its functions.
.EXAMPLE
    pwsh -NoProfile -File build/Get-ToolPinUpdate.ps1
#>

[CmdletBinding()]
param([int]$CooldownDays = 7)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'Install-Tools.ps1')

# The pins Dependabot can't read, each with the GitHub repository that releases the tool.
function Get-ToolPin([string]$Root) {
    $version = Get-ToolVersion $Root
    [pscustomobject]@{ Name = 'OpenTofu'; Repository = 'opentofu/opentofu'; Pinned = $version.OpenTofu; Source = '.opentofu-version' }
    [pscustomobject]@{ Name = 'terraform-docs'; Repository = 'terraform-docs/terraform-docs'; Pinned = $version.TerraformDocs; Source = '.terraform-docs-version' }
    [pscustomobject]@{ Name = 'Trivy'; Repository = 'aquasecurity/trivy'; Pinned = $version.Trivy; Source = '.trivy-version' }
    [pscustomobject]@{ Name = 'tenv'; Repository = 'tofuutils/tenv'; Pinned = $version.Tenv; Source = 'build/Install-Tools.ps1' }
    [pscustomobject]@{ Name = 'uv'; Repository = 'astral-sh/uv'; Pinned = $version.Uv; Source = 'build/Install-Tools.ps1' }
    [pscustomobject]@{ Name = 'pre-commit'; Repository = 'pre-commit/pre-commit'; Pinned = $version.PreCommit; Source = 'build/Install-Tools.ps1' }
    $mirror = '.github/workflows/mirror-images.yml'
    [pscustomobject]@{ Name = 'cosign'; Repository = 'sigstore/cosign'; Pinned = (Get-WorkflowPin $Root $mirror 'cosign-release: (v[0-9.]+)'); Source = $mirror }
    [pscustomobject]@{ Name = 'Grype'; Repository = 'anchore/grype'; Pinned = (Get-WorkflowPin $Root $mirror 'anchore/grype/releases/download/(v[0-9.]+)/'); Source = $mirror }
    [pscustomobject]@{ Name = 'crane'; Repository = 'google/go-containerregistry'; Pinned = (Get-WorkflowPin $Root $mirror 'go-containerregistry/releases/download/(v[0-9.]+)/'); Source = $mirror }
}

# The one version a workflow pins where the pattern's first group matches it; it throws unless every match names the
# same version, so a workflow that installs a tool twice can't hide a second pin from the check.
function Get-WorkflowPin([string]$Root, [string]$Workflow, [string]$Pattern) {
    $text = Get-Content -Raw -LiteralPath (Join-Path $Root $Workflow)
    $versions = @([regex]::Matches($text, $Pattern) | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
    if ($versions.Count -ne 1) {
        throw "$Workflow names $($versions.Count) versions where '$Pattern' matches, not one: $($versions -join ', ')"
    }

    $versions[0]
}

# A stable version, with or without a leading v, or null for anything else, such as a prerelease.
function ConvertTo-StableVersion([string]$Tag) {
    $match = [regex]::Match($Tag, '^v?([0-9]+)\.([0-9]+)\.([0-9]+)\z')
    if (-not $match.Success) {
        return $null
    }

    [version]::new([int]$match.Groups[1].Value, [int]$match.Groups[2].Value, [int]$match.Groups[3].Value)
}

# The newest stable release published at least CooldownDays before Now, or null when there is none.
function Select-NewestRelease([object[]]$Releases, [datetimeoffset]$Now, [int]$CooldownDays) {
    $cutoff = $Now.AddDays(-$CooldownDays)
    $newest = $null
    foreach ($release in $Releases) {
        if ($release.draft -or $release.prerelease -or -not $release.published_at) {
            continue
        }

        $version = ConvertTo-StableVersion $release.tag_name
        if ($null -eq $version -or [datetimeoffset]$release.published_at -gt $cutoff) {
            continue
        }

        if ($null -eq $newest -or $version -gt $newest.Version) {
            $newest = [pscustomobject]@{ Tag = $release.tag_name; Version = $version }
        }
    }

    $newest
}

# Compares one pin with its newest release: Current, Behind, or Unknown when either can't be read as a version.
function Compare-ToolPin([pscustomobject]$Pin, [object]$Newest) {
    $pinned = ConvertTo-StableVersion $Pin.Pinned
    $state = if ($null -eq $Newest -or $null -eq $pinned) { 'Unknown' } elseif ($Newest.Version -gt $pinned) { 'Behind' } else { 'Current' }
    [pscustomobject]@{
        Name   = $Pin.Name
        Pinned = $Pin.Pinned
        Newest = if ($null -eq $Newest) { '' } else { $Newest.Tag }
        Source = $Pin.Source
        State  = $state
    }
}

# Reads a repository's newest releases through gh api, with the job's token. An organization whose IP allow list
# refuses that token, as aquasecurity's refuses a GitHub-hosted runner's, answers 403, so a list gh api can't read is
# read again without a token, as anyone may read a public repository's, under the lower unauthenticated rate limit.
# ConvertFrom-Json reads each published_at as a UTC DateTime, which Select-NewestRelease casts to a DateTimeOffset, so
# the script runs on every PowerShell 7: its -DateKind parameter, which would keep the date a string, needs 7.5.
function Get-GitHubRelease([string]$Repository) {
    $PSNativeCommandUseErrorActionPreference = $false
    $json = gh api "repos/$Repository/releases?per_page=50"
    if ($LASTEXITCODE -eq 0) {
        return @($json | ConvertFrom-Json)
    }

    $exitCode = $LASTEXITCODE
    Write-Host "gh api repos/$Repository/releases failed with exit code $exitCode; reading them without a token."
    $headers = @{ Accept = 'application/vnd.github+json'; 'X-GitHub-Api-Version' = '2022-11-28' }
    try {
        $response = Invoke-WebRequest -Uri "https://api.github.com/repos/$Repository/releases?per_page=50" -Headers $headers -TimeoutSec 60
    }
    catch {
        throw "gh api repos/$Repository/releases failed with exit code $exitCode, and reading them without a token failed: $($_.Exception.Message)"
    }

    @($response.Content | ConvertFrom-Json)
}

function Invoke-ToolPinCheck([string]$Root, [int]$CooldownDays) {
    $now = [datetimeoffset]::UtcNow
    $results = foreach ($pin in (Get-ToolPin $Root)) {
        try {
            $newest = Select-NewestRelease (Get-GitHubRelease $pin.Repository) $now $CooldownDays
            Compare-ToolPin $pin $newest
        }
        catch {
            Write-Host "::warning title=Tool pin not checked::$($pin.Name): $($_.Exception.Message)"
            Compare-ToolPin $pin $null
        }
    }

    foreach ($result in $results) {
        Write-Host "$($result.Name): pinned $($result.Pinned), newest $($result.Newest), $($result.State)"
        if ($result.State -eq 'Behind') {
            Write-Host "::warning title=Tool pin behind::$($result.Name) is pinned at $($result.Pinned) in $($result.Source); upstream released $($result.Newest) at least $CooldownDays days ago."
        }
    }

    if ($env:GITHUB_STEP_SUMMARY) {
        $lines = @('| Tool | Pinned | Newest past the cooldown | Pinned in | State |', '| --- | --- | --- | --- | --- |')
        $lines += foreach ($result in $results) {
            "| $($result.Name) | $($result.Pinned) | $($result.Newest) | ``$($result.Source)`` | $($result.State) |"
        }
        Add-Content -LiteralPath $env:GITHUB_STEP_SUMMARY -Value $lines
    }
}

if ($MyInvocation.InvocationName -eq '.') { return }

Invoke-ToolPinCheck -Root (Split-Path -Parent $PSScriptRoot) -CooldownDays $CooldownDays
exit 0

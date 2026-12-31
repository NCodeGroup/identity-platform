#!/usr/bin/env pwsh
#requires -version 7
<#
.SYNOPSIS
    Reads the mirror's list of third-party images, checks each entry, and names where the mirror copies it.
.DESCRIPTION
    `.github/mirror-images.json` names each third-party image the platform's clusters run, by its registry, repository,
    tag and its publisher's digest, with the identity its publisher signs it with, keyless, or why the mirror verifies
    no signature of it, and the fixed vulnerabilities a review accepted in it. The `mirror-images` workflow copies each
    image with its digest to `ghcr.io/ncodegroup/mirror/<registry>/<repository>` and signs the copy
    ([ADR-1569](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1569-each-cluster-admits-only-signed-images-from-the-platforms-registry.md)).

    Run as a script, it prints the entries as one line of JSON, which the workflow takes as its matrix, and writes it to
    `GITHUB_OUTPUT` as `matrix=<json>` when that is set. It throws on the first entry that fails a check, so a list the
    workflow can't trust copies nothing. Dot-sourced, as `build/tests/mirror-images.tests.ps1` does, it only defines its
    functions.
.EXAMPLE
    pwsh -NoProfile -File build/Get-MirrorImage.ps1
#>

[CmdletBinding()]
param([string]$Path = (Join-Path (Split-Path -Parent $PSScriptRoot) '.github/mirror-images.json'))

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$MirrorPrefix = 'ghcr.io/ncodegroup/mirror'

# <registry>/<repository>:<tag>@sha256:<digest>, with a registry host that holds a dot, so a Docker Hub short name
# such as alpine:3 is refused: write docker.io/library/alpine instead.
$ImagePattern = '^(?<registry>[a-z0-9]+(?:[.-][a-z0-9]+)*\.[a-z]+)/(?<repository>[a-z0-9]+(?:[._-][a-z0-9]+)*(?:/[a-z0-9]+(?:[._-][a-z0-9]+)*)*):(?<tag>[A-Za-z0-9_][A-Za-z0-9_.-]{0,127})@(?<digest>sha256:[0-9a-f]{64})\z'

# The value of one key of a JSON object, or null when the object lacks it.
function Get-JsonValue([object]$Object, [string]$Name) {
    if ($null -eq $Object -or $Object -isnot [pscustomobject]) {
        return $null
    }

    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property) {
        return $null
    }

    $property.Value
}

# Throws when a JSON object holds a key that the names given don't list.
function Assert-JsonKey([object]$Object, [string[]]$Allowed, [string]$Where) {
    if ($Object -isnot [pscustomobject]) {
        throw "$Where isn't a JSON object."
    }

    $unknown = @($Object.PSObject.Properties.Name | Where-Object { $_ -cnotin $Allowed })
    if ($unknown.Count) {
        throw "$Where has keys this script doesn't read: $($unknown -join ', ')."
    }
}

# One entry of the list as the workflow reads it, or a throw that names the entry and the check it fails.
function ConvertTo-MirrorImage([object]$Entry, [int]$Index) {
    $where = "Entry $Index of the mirror list"
    Assert-JsonKey $Entry @('image', 'signer', 'unverified', 'accepted') $where

    $image = "$(Get-JsonValue $Entry 'image')"
    $match = [regex]::Match($image, $ImagePattern)
    if (-not $match.Success) {
        throw "$where names '$image', not <registry>/<repository>:<tag>@sha256:<digest> in lower case."
    }

    $registry = $match.Groups['registry'].Value
    $repository = $match.Groups['repository'].Value
    if ("$registry/$repository/".StartsWith('ghcr.io/ncodegroup/', [StringComparison]::Ordinal)) {
        throw "$where names $registry/$repository, an image of the platform's own registry, which the mirror never copies."
    }

    $signer = Get-JsonValue $Entry 'signer'
    $unverified = Get-JsonValue $Entry 'unverified'
    if (($null -eq $signer) -eq ($null -eq $unverified)) {
        throw "$where needs exactly one of signer, the identity its publisher signs it with, and unverified, why the mirror verifies no signature of it."
    }

    $identity = ''
    $issuer = ''
    $reason = ''
    if ($null -ne $signer) {
        Assert-JsonKey $signer @('identity', 'issuer') "$where's signer"
        $identity = "$(Get-JsonValue $signer 'identity')"
        $issuer = "$(Get-JsonValue $signer 'issuer')"
        if ($identity -cnotmatch '^\^https://\S+\$\z') {
            throw "$where's signer.identity is '$identity', not a regular expression anchored at both ends for an https:// identity, such as ^https://github\.com/<owner>/.+$."
        }

        try {
            $null = [regex]::new($identity)
        }
        catch {
            throw "$where's signer.identity isn't a regular expression: $($_.Exception.Message)"
        }

        if ($issuer -cnotmatch '^https://\S+\z') {
            throw "$where's signer.issuer is '$issuer', not an https:// URL."
        }
    }
    else {
        $reason = "$unverified".Trim()
        if (-not $reason) {
            throw "$where's unverified must say why the mirror verifies no signature of it."
        }
    }

    $vulnerabilities = @()
    $accepted = Get-JsonValue $Entry 'accepted'
    if ($null -ne $accepted) {
        Assert-JsonKey $accepted @('reason', 'vulnerabilities') "$where's accepted"
        if (-not "$(Get-JsonValue $accepted 'reason')".Trim()) {
            throw "$where's accepted must give the reason the review accepted its vulnerabilities."
        }

        $vulnerabilities = @(Get-JsonValue $accepted 'vulnerabilities' | ForEach-Object { "$_" })
        if (-not $vulnerabilities.Count) {
            throw "$where's accepted lists no vulnerability."
        }

        foreach ($id in $vulnerabilities) {
            if ($id -cnotmatch '^[A-Z][A-Z0-9]*(?:-[A-Za-z0-9]+)+\z') {
                throw "$where's accepted names '$id', not a vulnerability ID such as CVE-2026-1234 or GHSA-xxxx-xxxx-xxxx."
            }
        }

        if (@($vulnerabilities | Sort-Object -Unique -CaseSensitive).Count -ne $vulnerabilities.Count) {
            throw "$where's accepted names a vulnerability more than once."
        }
    }

    [pscustomobject]@{
        Source     = "$registry/$repository@$($match.Groups['digest'].Value)"
        Target     = "$MirrorPrefix/$registry/$repository"
        Tag        = $match.Groups['tag'].Value
        Digest     = $match.Groups['digest'].Value
        Identity   = $identity
        Issuer     = $issuer
        Unverified = $reason
        Accepted   = [string[]]$vulnerabilities
    }
}

# Every entry of the list at Path, in its order, or a throw that names the first one that fails a check.
function Read-MirrorImage([string]$Path) {
    try {
        $list = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
    }
    catch {
        throw "$Path can't be read as JSON: $($_.Exception.Message)"
    }

    Assert-JsonKey $list @('images') $Path
    $entries = @(Get-JsonValue $list 'images')
    if (-not $entries.Count) {
        throw "$Path lists no image."
    }

    $seen = @{}
    for ($index = 0; $index -lt $entries.Count; $index++) {
        $image = ConvertTo-MirrorImage $entries[$index] ($index + 1)
        $key = "$($image.Target):$($image.Tag)"
        if ($seen.ContainsKey($key)) {
            throw "Entry $($index + 1) of the mirror list names $key again, which entry $($seen[$key]) names."
        }

        $seen[$key] = $index + 1
        $image
    }
}

if ($MyInvocation.InvocationName -eq '.') { return }

$json = ConvertTo-Json -InputObject @(Read-MirrorImage $Path) -Depth 3 -Compress
if ($env:GITHUB_OUTPUT) {
    Add-Content -LiteralPath $env:GITHUB_OUTPUT -Value "matrix=$json"
}

$json
exit 0

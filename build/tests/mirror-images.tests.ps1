#!/usr/bin/env pwsh
#requires -version 7
# Tests build/Get-MirrorImage.ps1, which reads the mirror's list of third-party images, and the list itself: that the
# repository's list reads, that each check refuses the entry it guards, that Renovate's pattern reads every image of the
# list, and that the list holds the Flux Operator flux-bootstrap installs. No case uses the network.
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$buildDirectory = Split-Path -Parent $PSScriptRoot
$repositoryRoot = Split-Path -Parent $buildDirectory
. (Join-Path $buildDirectory 'Get-MirrorImage.ps1')

$listPath = Join-Path $repositoryRoot '.github/mirror-images.json'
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
    if ($Actual -cne $Expected) {
        throw "$What is '$Actual', expected '$Expected'"
    }
}

$digest = 'sha256:' + ('ab' * 32)
$identity = '^https://github\.com/example/.+$'
$issuer = 'https://token.actions.githubusercontent.com'

# Deletes a file or folder a case made, and warns with its path when it is still there, so none is left unseen.
function Remove-TestPath([string]$Path) {
    Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $Path) {
        Write-Warning "The test couldn't delete $Path."
    }
}

# The list written from these entries to a new file, read, and the file deleted.
function Read-Fixture([object[]]$Entries) {
    $file = Join-Path ([IO.Path]::GetTempPath()) "mirror-images-$([guid]::NewGuid().ToString('N')).json"
    try {
        Set-Content -LiteralPath $file -Value (ConvertTo-Json -InputObject @{ images = $Entries } -Depth 5)
        @(Read-MirrorImage $file)
    }
    finally {
        Remove-TestPath $file
    }
}

# Throws unless reading the list from these entries throws an error that holds the text given.
function Assert-Refused([object[]]$Entries, [string]$Text) {
    $message = ''
    try {
        Read-Fixture $Entries | Out-Null
    }
    catch {
        $message = $_.Exception.Message
    }

    if (-not $message.Contains($Text)) {
        throw "the list was not refused with '$Text'; the error is '$message'"
    }
}

function New-Entry([string]$Image = "ghcr.io/example/app:v1.2.3@$digest") {
    [ordered]@{ image = $Image; signer = [ordered]@{ identity = $identity; issuer = $issuer } }
}

Test-Case 'an entry is copied under the mirror by its registry and repository' {
    $image = (Read-Fixture @(New-Entry "public.ecr.aws/example/tool:1.0-2026.12.11@$digest"))[0]
    Assert-Equal $image.Source "public.ecr.aws/example/tool@$digest" 'the source'
    Assert-Equal $image.Target 'ghcr.io/ncodegroup/mirror/public.ecr.aws/example/tool' 'the target'
    Assert-Equal $image.Tag '1.0-2026.12.11' 'the tag'
    Assert-Equal $image.Digest $digest 'the digest'
    Assert-Equal $image.Identity $identity 'the identity'
    Assert-Equal $image.Accepted.Count 0 'the number of accepted vulnerabilities'
}

Test-Case 'an image without a digest is refused' {
    Assert-Refused @(New-Entry 'ghcr.io/example/app:v1.2.3') 'not <registry>/<repository>:<tag>@sha256:<digest>'
}

Test-Case 'an image without a registry is refused' {
    Assert-Refused @(New-Entry "alpine:3.21@$digest") 'not <registry>/<repository>:<tag>@sha256:<digest>'
}

Test-Case "an image of the platform's own registry is refused" {
    Assert-Refused @(New-Entry "ghcr.io/ncodegroup/mirror/ghcr.io/example/app:v1@$digest") "the platform's own registry"
}

Test-Case 'an entry with both signer and unverified is refused' {
    $entry = New-Entry
    $entry.unverified = 'its publisher signs nothing'
    Assert-Refused @($entry) 'needs exactly one of signer'
}

Test-Case 'an entry with neither signer nor unverified is refused' {
    Assert-Refused @([ordered]@{ image = "ghcr.io/example/app:v1@$digest" }) 'needs exactly one of signer'
}

Test-Case 'a signer identity that is not anchored is refused' {
    $entry = New-Entry
    $entry.signer.identity = 'https://github\.com/example/.+'
    Assert-Refused @($entry) 'anchored at both ends'
}

Test-Case 'an unverified entry without a reason is refused' {
    Assert-Refused @([ordered]@{ image = "ghcr.io/example/app:v1@$digest"; unverified = ' ' }) 'must say why'
}

Test-Case 'an accepted vulnerability that is not an ID is refused' {
    $entry = New-Entry
    $entry.accepted = [ordered]@{ reason = 'reviewed'; vulnerabilities = @('CVE-2026-1', 'any high') }
    Assert-Refused @($entry) "names 'any high'"
}

Test-Case 'accepted vulnerabilities without a reason are refused' {
    $entry = New-Entry
    $entry.accepted = [ordered]@{ reason = ''; vulnerabilities = @('CVE-2026-1') }
    Assert-Refused @($entry) 'must give the reason'
}

Test-Case 'an image the list names twice is refused' {
    Assert-Refused @((New-Entry), (New-Entry)) 'which entry 1 names'
}

Test-Case 'a key the script does not read is refused' {
    $entry = New-Entry
    $entry.platforms = @('linux/amd64')
    Assert-Refused @($entry) "keys this script doesn't read: platforms"
}

Test-Case "the repository's list reads" {
    $images = @(Read-MirrorImage $listPath)
    if ($images.Count -lt 1) {
        throw 'the list holds no image'
    }

    foreach ($image in $images) {
        if (-not $image.Target.StartsWith('ghcr.io/ncodegroup/mirror/', [StringComparison]::Ordinal)) {
            throw "$($image.Source) is copied to $($image.Target), outside the mirror"
        }
    }
}

Test-Case "Renovate's pattern reads every image of the list" {
    $renovate = Get-Content -Raw -LiteralPath (Join-Path $repositoryRoot '.github/renovate.json') | ConvertFrom-Json
    $managers = @($renovate.customManagers)
    Assert-Equal $managers.Count 1 'the number of custom managers'
    Assert-Equal $managers[0].managerFilePatterns[0] '/^\.github/mirror-images\.json$/' 'the file pattern'
    $found = [regex]::Matches((Get-Content -Raw -LiteralPath $listPath), $managers[0].matchStrings[0])
    $images = @(Read-MirrorImage $listPath)
    Assert-Equal $found.Count $images.Count 'the number of images the pattern reads'
    for ($index = 0; $index -lt $images.Count; $index++) {
        $match = $found[$index]
        $source = "$($match.Groups['depName'].Value)@$($match.Groups['currentDigest'].Value)"
        Assert-Equal $source $images[$index].Source "image $($index + 1) as Renovate reads it"
        Assert-Equal $match.Groups['currentValue'].Value $images[$index].Tag "image $($index + 1)'s tag as Renovate reads it"
    }
}

Test-Case 'the list holds the Flux Operator flux-bootstrap installs' {
    $variables = Get-Content -Raw -LiteralPath (Join-Path $repositoryRoot 'modules/flux-bootstrap/variables.tf')
    $match = [regex]::Match($variables, 'variable "operator_version" \{[^}]*?default\s*=\s*"([0-9.]+)"')
    if (-not $match.Success) {
        throw "modules/flux-bootstrap/variables.tf has no default operator_version"
    }

    $operator = @(Read-MirrorImage $listPath | Where-Object { $_.Target -ceq 'ghcr.io/ncodegroup/mirror/ghcr.io/controlplaneio-fluxcd/flux-operator' })
    Assert-Equal (($operator | ForEach-Object Tag) -join ',') "v$($match.Groups[1].Value)" "the operator's tags in the list"
}

# Each image a component's YAML names, as an image: value or as a repository: line with a tag: line below it at the same
# indent, in either line ending.
function Get-ImageReference([string]$Text) {
    foreach ($match in [regex]::Matches($Text, '(?m)^[ ]*(?:-[ ]+)?image:[ ]*(?<reference>[^\s#]+)')) {
        $match.Groups['reference'].Value
    }

    foreach ($match in [regex]::Matches($Text, '(?m)^(?<indent>[ ]*)repository:[ ]*(?<repository>\S+)[ ]*\r?\n\k<indent>tag:[ ]*(?<tag>\S+)')) {
        "$($match.Groups['repository'].Value):$($match.Groups['tag'].Value)"
    }
}

Test-Case 'every image a Kubernetes component names comes from the list' {
    $images = @(Read-MirrorImage $listPath)
    $references = foreach ($file in Get-ChildItem -LiteralPath (Join-Path $repositoryRoot 'kubernetes/components') -Recurse -File -Filter '*.yaml') {
        foreach ($reference in Get-ImageReference (Get-Content -Raw -LiteralPath $file.FullName)) {
            [pscustomobject]@{ File = $file.Name; Reference = $reference }
        }
    }

    if (@($references).Count -lt 4) {
        throw "the components name $(@($references).Count) images, fewer than external-secrets' four"
    }

    foreach ($reference in $references) {
        $match = [regex]::Match($reference.Reference, '^(?<target>ghcr\.io/ncodegroup/mirror/[^:@]+):(?<tag>[^:@]+)@(?<digest>sha256:[0-9a-f]{64})\z')
        if (-not $match.Success) {
            throw "$($reference.File) names $($reference.Reference), not a mirror image as <target>:<tag>@<digest>"
        }

        $listed = @($images | Where-Object { $_.Target -ceq $match.Groups['target'].Value -and $_.Tag -ceq $match.Groups['tag'].Value -and $_.Digest -ceq $match.Groups['digest'].Value })
        if ($listed.Count -ne 1) {
            throw "$($reference.File) names $($reference.Reference), which the mirror list doesn't hold"
        }
    }
}

Test-Case 'a signer issuer that is not https is refused' {
    $entry = New-Entry
    $entry.signer.issuer = 'http://token.actions.githubusercontent.com'
    Assert-Refused @($entry) 'not an https:// URL'
}

Test-Case 'a signer identity that is not a regular expression is refused' {
    $entry = New-Entry
    $entry.signer.identity = '^https://github\.com/(example/.+$'
    Assert-Refused @($entry) "isn't a regular expression"
}

Test-Case 'an empty accepted list is refused' {
    $entry = New-Entry
    $entry.accepted = [ordered]@{ reason = 'reviewed'; vulnerabilities = @() }
    Assert-Refused @($entry) 'lists no vulnerability'
}

Test-Case 'an accepted vulnerability named twice is refused' {
    $entry = New-Entry
    $entry.accepted = [ordered]@{ reason = 'reviewed'; vulnerabilities = @('CVE-2026-1', 'CVE-2026-1') }
    Assert-Refused @($entry) 'names a vulnerability more than once'
}

Test-Case 'a list that is not JSON is refused' {
    $notJson = Join-Path ([IO.Path]::GetTempPath()) "mirror-images-$([guid]::NewGuid().ToString('N')).json"
    $message = ''
    try {
        Set-Content -LiteralPath $notJson -Value '{ "images": ['
        try {
            Read-MirrorImage $notJson | Out-Null
        }
        catch {
            $message = $_.Exception.Message
        }
    }
    finally {
        Remove-TestPath $notJson
    }

    if (-not $message.Contains("can't be read as JSON")) {
        throw "the list was not refused as JSON it can't read; the error is '$message'"
    }
}

Test-Case 'a list with no image is refused' {
    Assert-Refused @() 'lists no image'
}

# Runs build/Get-MirrorImage.ps1 as the workflow does, in a child pwsh whose GITHUB_OUTPUT names a new file, and returns
# its exit code, the lines it printed and the lines it wrote to that file.
function Invoke-MirrorScript([string]$Path) {
    $output = Join-Path ([IO.Path]::GetTempPath()) "mirror-output-$([guid]::NewGuid().ToString('N'))"
    $saved = $env:GITHUB_OUTPUT
    try {
        $env:GITHUB_OUTPUT = $output
        $printed = @(pwsh -NoProfile -NonInteractive -File (Join-Path $buildDirectory 'Get-MirrorImage.ps1') -Path $Path 2>$null)
        $code = $LASTEXITCODE
        $written = @(if (Test-Path -LiteralPath $output) { Get-Content -LiteralPath $output })
        [pscustomobject]@{ ExitCode = $code; Printed = $printed; Written = $written }
    }
    finally {
        $env:GITHUB_OUTPUT = $saved
        Remove-TestPath $output
    }
}

Test-Case "the script writes the repository's list to GITHUB_OUTPUT as its matrix and exits 0" {
    $run = Invoke-MirrorScript $listPath
    Assert-Equal $run.ExitCode 0 'the exit code'
    Assert-Equal $run.Written.Count 1 'the number of lines written to GITHUB_OUTPUT'
    if (-not $run.Written[0].StartsWith('matrix=', [StringComparison]::Ordinal)) {
        throw "the line written to GITHUB_OUTPUT is '$($run.Written[0])', not matrix=<json>"
    }

    $json = $run.Written[0].Substring('matrix='.Length)
    $sources = @($json | ConvertFrom-Json | ForEach-Object Source)
    Assert-Equal ($sources -join ',') ((@(Read-MirrorImage $listPath) | ForEach-Object Source) -join ',') 'the sources in the matrix'
    Assert-Equal ($run.Printed -join "`n") $json 'the matrix the script printed'
}

Test-Case 'the script exits non-zero and writes no matrix for a list it refuses' {
    $fixture = Join-Path ([IO.Path]::GetTempPath()) "mirror-images-$([guid]::NewGuid().ToString('N')).json"
    try {
        Set-Content -LiteralPath $fixture -Value (ConvertTo-Json -InputObject @{ images = @(New-Entry 'ghcr.io/example/app:v1.2.3') } -Depth 5)
        $run = Invoke-MirrorScript $fixture
    }
    finally {
        Remove-TestPath $fixture
    }

    if ($run.ExitCode -eq 0) {
        throw 'the script exited 0 for a list it refuses'
    }

    Assert-Equal $run.Written.Count 0 'the number of lines written to GITHUB_OUTPUT'
}

Test-Case 'a repository and tag pair is read across CRLF line endings' {
    $text = "image:`r`n  repository: ghcr.io/example/app`r`n  tag: v1.2.3@$digest`r`ncontainers:`r`n  - image: ghcr.io/example/tool:v2@$digest`r`n"
    Assert-Equal ((Get-ImageReference $text) -join ',') "ghcr.io/example/tool:v2@$digest,ghcr.io/example/app:v1.2.3@$digest" 'the images read'
}

if ($failures -ne 0) {
    Write-Host "mirror-images: $failures test(s) FAILED"
    exit 1
}
Write-Host 'mirror-images: all tests passed'
exit 0

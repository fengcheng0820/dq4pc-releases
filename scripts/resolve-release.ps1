<#
.SYNOPSIS
    Resolve tag, version and release notes for a GitHub release run.

.DESCRIPTION
    The version is always x.y.z (latest stable channel); the tag is v<x.y.z>.
    Tag runs derive both from github.ref_name and fail if a manual version
    input disagrees. workflow_dispatch runs require -Version (or -Tag) and
    create/target the v<version> tag in the publish step.

    Notes precedence:
      1. -NotesFile (explicit input file)
      2. -Notes (inline input)
      3. release-notes/<version>.md in the repository
      4. annotated tag message
      5. generated English fallback

    Writes the final notes as UTF-8 (no BOM) to -NotesOutFile and, when
    -GithubOutput is supplied, appends tag/version/notes_source to it.

.EXAMPLE
    .\scripts\resolve-release.ps1 -Version 1.2.3 -NotesFile notes.md `
        -NotesOutFile "$env:RUNNER_TEMP\release-notes.md" `
        -GithubOutput $env:GITHUB_OUTPUT
#>
[CmdletBinding()]
param(
    [string]$Version = '',
    [string]$Tag = '',
    [string]$Notes = '',
    [string]$NotesFile = '',
    [string]$NotesOutFile = '',
    [string]$GithubOutput = $env:GITHUB_OUTPUT,
    [string]$RefType = $env:GITHUB_REF_TYPE,
    [string]$RefName = $env:GITHUB_REF_NAME,
    [string]$RepoRoot = ''
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\ReleaseLayout.ps1')

if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $RepoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
}
else {
    $RepoRoot = (Resolve-Path -LiteralPath $RepoRoot).Path
}

function Get-DQ4TagAnnotation {
    param([Parameter(Mandatory = $true)][string]$TagName)
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return '' }
    $oldEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $typeRaw = & git -C $RepoRoot for-each-ref "refs/tags/$TagName" --format='%(objecttype)' 2>$null
        if ($LASTEXITCODE -ne 0) { return '' }
        $objectType = ((@($typeRaw) | ForEach-Object { [string]$_ }) -join '').Trim()
        if ($objectType -ne 'tag') { return '' }
        $contentRaw = & git -C $RepoRoot for-each-ref "refs/tags/$TagName" --format='%(contents)' 2>$null
        if ($LASTEXITCODE -ne 0) { return '' }
        return (((@($contentRaw) | ForEach-Object { [string]$_ }) -join "`n").Trim())
    }
    finally {
        $ErrorActionPreference = $oldEap
    }
}

$providedVersion = ''
if (-not [string]::IsNullOrWhiteSpace($Version)) {
    $providedVersion = ConvertTo-DQ4Version -Value $Version
}
$providedTag = ''
if (-not [string]::IsNullOrWhiteSpace($Tag)) {
    $providedTag = $Tag.Trim()
    $tagVersion = ConvertTo-DQ4Version -Value $providedTag
    if ($providedTag -ne ('v' + $tagVersion)) {
        throw ("tag '{0}' must be v<version>, for example v1.2.3" -f $Tag)
    }
}

$eventVersion = ''
$eventTag = ''
if ($RefType -eq 'tag') {
    if ([string]::IsNullOrWhiteSpace($RefName)) {
        throw 'tag run but GitHub ref name is empty'
    }
    $eventTag = $RefName.Trim()
    $eventVersion = ConvertTo-DQ4Version -Value $eventTag
    if ($eventTag -ne ('v' + $eventVersion)) {
        throw ("tag '{0}' is not SemVer v<version> (expected v1.2.3)" -f $eventTag)
    }
}

$candidateVersions = New-Object System.Collections.Generic.List[string]
if ($providedVersion) { $candidateVersions.Add($providedVersion) }
if ($providedTag) { $candidateVersions.Add($providedTag.Substring(1)) }
if ($eventVersion) { $candidateVersions.Add($eventVersion) }
$distinctVersions = @($candidateVersions | Sort-Object -Unique)
if ($distinctVersions.Count -gt 1) {
    throw ("version mismatch across inputs/ref: {0}" -f ($distinctVersions -join ', '))
}
if ($distinctVersions.Count -eq 0) {
    throw 'cannot determine release version: tag refs derive it from the tag; workflow_dispatch requires the version input'
}

$version = $distinctVersions[0]
$tag = 'v' + $version
if ($providedTag -and $providedTag -ne $tag) {
    throw ("input tag '{0}' does not match resolved tag {1}" -f $providedTag, $tag)
}
if ($eventTag -and $eventTag -ne $tag) {
    throw ("ref tag '{0}' does not match resolved tag {1}" -f $eventTag, $tag)
}

# ---- notes ----------------------------------------------------------------
$notesText = ''
$notesSource = ''
if (-not [string]::IsNullOrWhiteSpace($NotesFile)) {
    $notesPath = $NotesFile
    if (-not [System.IO.Path]::IsPathRooted($notesPath)) {
        $notesPath = Join-Path (Get-Location).Path $notesPath
    }
    if (-not (Test-Path -LiteralPath $notesPath -PathType Leaf)) {
        throw ("notes file not found: {0}" -f $notesPath)
    }
    $notesText = Read-DQ4Utf8File -Path $notesPath
    $notesSource = 'input file'
}
elseif (-not [string]::IsNullOrWhiteSpace($Notes)) {
    $notesText = $Notes
    $notesSource = 'workflow_dispatch input'
}
else {
    $releaseNotesPath = Join-Path (Join-Path $RepoRoot 'release-notes') ($version + '.md')
    if (Test-Path -LiteralPath $releaseNotesPath -PathType Leaf) {
        $notesText = Read-DQ4Utf8File -Path $releaseNotesPath
        $notesSource = 'release-notes/' + $version + '.md'
    }
    else {
        $annotation = Get-DQ4TagAnnotation -TagName $tag
        if (-not [string]::IsNullOrWhiteSpace($annotation)) {
            $notesText = $annotation
            $notesSource = 'annotated tag message'
        }
    }
}
if ([string]::IsNullOrWhiteSpace($notesText)) {
    $notesText = @"
DQ4 PC v$version

- Runtime package: DQ4PC_runtime_$version.zip
- Launcher: DQ4Launcher.exe (+ DQ4Launcher.exe.config)
- Checksums/download metadata: latest.json and SHA256SUMS.txt
"@
    $notesSource = 'generated fallback'
}
$notesText = $notesText.Replace("`r`n", "`n").Replace("`r", "`n").Trim()
if ([string]::IsNullOrWhiteSpace($notesText)) {
    throw 'release notes are empty after normalization'
}
if ($notesText.Length -gt 120000) {
    throw ("release notes are too long ({0} chars; GitHub release body limit is 125000)" -f $notesText.Length)
}

if (-not [string]::IsNullOrWhiteSpace($NotesOutFile)) {
    $notesOutPath = $NotesOutFile
    if (-not [System.IO.Path]::IsPathRooted($notesOutPath)) {
        $notesOutPath = Join-Path (Get-Location).Path $notesOutPath
    }
    Write-DQ4Utf8File -Path $notesOutPath -Text ($notesText + "`n")
    Write-Host ("notes written: {0}" -f $notesOutPath)
}

if (-not [string]::IsNullOrWhiteSpace($GithubOutput)) {
    $outPath = $GithubOutput
    if (-not [System.IO.Path]::IsPathRooted($outPath)) {
        $outPath = Join-Path (Get-Location).Path $outPath
    }
    $enc = New-Object System.Text.UTF8Encoding($false)
    $lines = @(
        ('tag=' + $tag),
        ('version=' + $version),
        ('notes_source=' + $notesSource)
    )
    foreach ($line in $lines) {
        [System.IO.File]::AppendAllText($outPath, $line + "`n", $enc)
    }
}

Write-Host ("== release metadata: tag={0}, version={1}, notes_source={2}, notes_chars={3}" -f $tag, $version, $notesSource, $notesText.Length)

return [pscustomobject]@{
    Tag         = $tag
    Version     = $version
    Notes       = $notesText
    NotesSource = $notesSource
}

<#
.SYNOPSIS
    Package the DQ4 PC runtime zip + launcher assets, compute SHA256/size,
    generate latest.json, and write a release manifest for a GitHub Release.

.DESCRIPTION
    The source tree is read-only. This script stages an allow-listed runtime
    payload, creates DQ4PC_runtime_<version>.zip, copies DQ4Launcher.exe and
    DQ4Launcher.exe.config, writes latest.json exactly as consumed by
    releases/latest/download/latest.json, writes SHA256SUMS.txt and
    release-manifest.json, then verifies the result (unless -SkipVerify).

    Never packaged: game\, save\, launcher.ini, textures\, screenshots\,
    logs\, backup\, texts\, work\.  advanced\ ships release CMDs only.

.PARAMETER Source
    Runtime source root. Relative paths are resolved against the repo root.
    In CI this is runtime\, or a directory downloaded from a source release.

.PARAMETER OutDir
    Output directory for release assets (default: <repo>\dist). Relative
    paths are resolved against the repo root. Must not be inside Source.

.PARAMETER Version
    Release version in SemVer x.y.z form (no leading v). Tag is v<version>.

.PARAMETER Repository
    GitHub owner/repo, used for https://github.com/<repo>/releases/latest/download/.
    In GitHub Actions this defaults to GITHUB_REPOSITORY.

.PARAMETER Notes
    Release notes text. Ignored when -NotesFile is supplied.

.PARAMETER NotesFile
    UTF-8 release notes file. Takes precedence over -Notes.

.EXAMPLE
    .\scripts\package.ps1 -Source D:\DQ4_PC_CN -OutDir dist -Version 1.2.3 `
        -Repository example/dq4-pc-cn -NotesFile .\notes.md
#>
[CmdletBinding()]
param(
    [string]$Source = 'runtime',
    [string]$OutDir = 'dist',
    [Parameter(Mandatory = $true)][string]$Version,
    [string]$Tag = '',
    [string]$Repository = $env:GITHUB_REPOSITORY,
    [string]$Notes = '',
    [string]$NotesFile = '',
    [switch]$SkipVerify,
    [switch]$KeepStaging
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\ReleaseLayout.ps1')

function Get-DQ4AssetInfo {
    param([Parameter(Mandatory = $true)][string]$Path)
    $fi = Get-Item -LiteralPath $Path
    return [pscustomobject]@{
        Name   = $fi.Name
        Size   = [int64]$fi.Length
        Sha256 = Get-DQ4Sha256 -Path $fi.FullName
    }
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$version = ConvertTo-DQ4Version -Value $Version
$expectedTag = 'v' + $version
if ([string]::IsNullOrWhiteSpace($Tag)) {
    $Tag = $expectedTag
}
else {
    $Tag = $Tag.Trim()
    if ($Tag -ne $expectedTag) {
        throw ("tag '{0}' does not match version {1} (expected {2})" -f $Tag, $version, $expectedTag)
    }
}

# ---- source -----------------------------------------------------------------
if ([System.IO.Path]::IsPathRooted($Source)) {
    $sourceCandidate = $Source
}
else {
    $sourceCandidate = Join-Path $repoRoot $Source
}
$plan = Get-DQ4ReleasePlan -Source $sourceCandidate
$src = $plan.Source
if (-not (Test-Path -LiteralPath (Join-Path $src 'DQ4Launcher.exe') -PathType Leaf)) {
    throw ("launcher exe missing in source: {0}" -f (Join-Path $src 'DQ4Launcher.exe'))
}
if (-not (Test-Path -LiteralPath (Join-Path $src 'DQ4Launcher.exe.config') -PathType Leaf)) {
    throw ("launcher config missing in source: {0}" -f (Join-Path $src 'DQ4Launcher.exe.config'))
}

# ---- output directory -------------------------------------------------------
if ([System.IO.Path]::IsPathRooted($OutDir)) {
    $outAbs = [System.IO.Path]::GetFullPath($OutDir)
}
else {
    $outAbs = [System.IO.Path]::GetFullPath((Join-Path $repoRoot $OutDir))
}
$srcNorm = $src.TrimEnd('\')
$outNorm = $outAbs.TrimEnd('\')
if ($outNorm.Equals($srcNorm, [System.StringComparison]::OrdinalIgnoreCase) -or
    $outNorm.StartsWith($srcNorm + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
    throw ("refusing to write output inside the source tree: {0}" -f $outAbs)
}
if (-not (Test-Path -LiteralPath $outAbs -PathType Container)) {
    New-Item -ItemType Directory -Force -Path $outAbs | Out-Null
}

# ---- notes ------------------------------------------------------------------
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
    $notesSource = 'file: ' + (Resolve-Path -LiteralPath $notesPath).Path
}
elseif (-not [string]::IsNullOrWhiteSpace($Notes)) {
    $notesText = $Notes
    $notesSource = 'inline'
}
if ([string]::IsNullOrWhiteSpace($notesText)) {
    $notesText = "DQ4 PC v$version"
    $notesSource = 'default'
}
$notesText = $notesText.Replace("`r`n", "`n").Replace("`r", "`n").Trim()
if ([string]::IsNullOrWhiteSpace($notesText)) {
    throw 'release notes are empty'
}
if ($notesText.Length -gt 120000) {
    throw ("release notes are too long ({0} chars; GitHub release body limit is 125000)" -f $notesText.Length)
}

# ---- URLs -------------------------------------------------------------------
$repo = ''
$base = ''
if ([string]::IsNullOrWhiteSpace($Repository)) {
    throw 'Repository is required to build latest.json URLs (owner/repo, or GITHUB_REPOSITORY in CI)'
}
$repo = $Repository.Trim()
if ($repo -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') {
    throw ("invalid repository '{0}': expected owner/repo" -f $Repository)
}
$base = "https://github.com/$repo/releases/latest/download/"

$runtimeZipName = 'DQ4PC_runtime_' + $version + '.zip'
$launcherName = 'DQ4Launcher.exe'
$launcherConfigName = 'DQ4Launcher.exe.config'
$latestName = 'latest.json'
$sumsName = 'SHA256SUMS.txt'
$manifestName = 'release-manifest.json'

$releaseAssetNames = @($runtimeZipName, $launcherName, $launcherConfigName, $latestName, $sumsName)
$allOutputNames = @($releaseAssetNames + $manifestName)
foreach ($name in $allOutputNames) {
    $existing = Join-Path $outAbs $name
    if (Test-Path -LiteralPath $existing) { Remove-Item -LiteralPath $existing -Force }
}

$stage = Join-Path $outAbs ('_staging_' + $version)
if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stage | Out-Null

$ok = $false
try {
    Write-Host ("== source: {0}" -f $src)
    Write-Host ("== plan: {0} files, {1:N0} bytes, advanced release CMDs: {2}" -f $plan.FileCount, $plan.TotalBytes, $plan.AdvancedReleaseCount)

    # ---- stage runtime payload ---------------------------------------------
    foreach ($entry in $plan.Files) {
        $relative = $entry.RelativePath.Replace('/', '\')
        $dest = Join-Path $stage $relative
        $destDir = Split-Path -Parent $dest
        if (-not (Test-Path -LiteralPath $destDir)) {
            New-Item -ItemType Directory -Force -Path $destDir | Out-Null
        }
        Copy-Item -LiteralPath $entry.SourcePath -Destination $dest -Force
        $staged = Get-Item -LiteralPath $dest
        if ([int64]$staged.Length -ne [int64]$entry.Size) {
            throw ("source changed while staging: {0}" -f $entry.RelativePath)
        }
    }
    $stagedFiles = @(Get-ChildItem -LiteralPath $stage -Recurse -Force -File)
    if ($stagedFiles.Count -ne $plan.FileCount) {
        throw ("staged file count mismatch: staged={0}, planned={1}" -f $stagedFiles.Count, $plan.FileCount)
    }

    # ---- zip runtime --------------------------------------------------------
    $zipPath = Join-Path $outAbs $runtimeZipName
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop | Out-Null
    Add-Type -AssemblyName System.IO.Compression -ErrorAction Stop | Out-Null
    $zipStream = $null
    $zipArchive = $null
    try {
        $zipStream = [System.IO.File]::Open($zipPath, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
        $zipArchive = New-Object System.IO.Compression.ZipArchive($zipStream, [System.IO.Compression.ZipArchiveMode]::Create, $false)
        foreach ($entry in $plan.Files) {
            $stagedPath = Join-Path $stage ($entry.RelativePath.Replace('/', '\'))
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $zipArchive,
                $stagedPath,
                $entry.RelativePath,
                [System.IO.Compression.CompressionLevel]::Optimal
            ) | Out-Null
        }
    }
    finally {
        if ($zipArchive) { $zipArchive.Dispose() }
        if ($zipStream) { $zipStream.Dispose() }
    }

    $zipPayload = @($plan.Files | ForEach-Object {
            [pscustomobject]@{ path = $_.RelativePath; size = $_.Size; sha256 = $_.Sha256 }
        })
    $zipCheck = Test-DQ4ZipPayload -ZipPath $zipPath -Payload $zipPayload -HashContent
    if ($zipCheck.Errors.Count -gt 0) {
        throw ("zip payload verification failed:`n - " + ($zipCheck.Errors -join "`n - "))
    }

    # ---- launcher assets ----------------------------------------------------
    Copy-Item -LiteralPath (Join-Path $src $launcherName) -Destination (Join-Path $outAbs $launcherName) -Force
    Copy-Item -LiteralPath (Join-Path $src $launcherConfigName) -Destination (Join-Path $outAbs $launcherConfigName) -Force

    # ---- compute SHA256 + size ---------------------------------------------
    $zipInfo = Get-DQ4AssetInfo -Path $zipPath
    $launcherInfo = Get-DQ4AssetInfo -Path (Join-Path $outAbs $launcherName)
    $launcherConfigInfo = Get-DQ4AssetInfo -Path (Join-Path $outAbs $launcherConfigName)

    # ---- latest.json (exact contract) --------------------------------------
    $launcherUrl = $base + $launcherName
    $gameUrl = $base + $runtimeZipName
    $latestObj = [ordered]@{
        version  = $version
        notes    = $notesText
        launcher = [ordered]@{
            url    = $launcherUrl
            sha256 = $launcherInfo.Sha256
            size   = $launcherInfo.Size
        }
        game     = [ordered]@{
            url    = $gameUrl
            sha256 = $zipInfo.Sha256
            size   = $zipInfo.Size
        }
    }
    $latestPath = Join-Path $outAbs $latestName
    $latestJson = ConvertTo-Json -InputObject $latestObj -Depth 6
    Write-DQ4Utf8File -Path $latestPath -Text ($latestJson + "`n")

    $latestReadBack = Read-DQ4Utf8File -Path $latestPath
    if ($latestReadBack -ne ($latestJson + "`n")) {
        throw 'latest.json read-back does not match the generated text'
    }
    $parsed = $latestReadBack | ConvertFrom-Json
    if ([string]$parsed.version -ne $version) { throw 'latest.json version round-trip mismatch' }
    if ([string]$parsed.notes -ne $notesText) { throw 'latest.json notes round-trip mismatch' }
    if ([string]$parsed.launcher.url -ne $launcherUrl) { throw 'latest.json launcher.url round-trip mismatch' }
    if ([string]$parsed.game.url -ne $gameUrl) { throw 'latest.json game.url round-trip mismatch' }
    if ([string]$parsed.launcher.sha256 -ne $launcherInfo.Sha256) { throw 'latest.json launcher.sha256 round-trip mismatch' }
    if ([string]$parsed.game.sha256 -ne $zipInfo.Sha256) { throw 'latest.json game.sha256 round-trip mismatch' }
    if ([int64]$parsed.launcher.size -ne [int64]$launcherInfo.Size) { throw 'latest.json launcher.size round-trip mismatch' }
    if ([int64]$parsed.game.size -ne [int64]$zipInfo.Size) { throw 'latest.json game.size round-trip mismatch' }
    $latestKeys = @($parsed.PSObject.Properties.Name)
    $expectedLatestKeys = @('version', 'notes', 'launcher', 'game')
    if (($latestKeys -join ',') -ne ($expectedLatestKeys -join ',')) {
        throw ("latest.json top-level keys are '{0}', expected '{1}'" -f ($latestKeys -join ','), ($expectedLatestKeys -join ','))
    }

    $latestInfo = Get-DQ4AssetInfo -Path $latestPath

    # ---- SHA256SUMS.txt -----------------------------------------------------
    $sumsLines = @(
        ($zipInfo.Sha256 + '  ' + $runtimeZipName),
        ($launcherInfo.Sha256 + '  ' + $launcherName),
        ($launcherConfigInfo.Sha256 + '  ' + $launcherConfigName),
        ($latestInfo.Sha256 + '  ' + $latestName)
    )
    $sumsPath = Join-Path $outAbs $sumsName
    Write-DQ4Utf8File -Path $sumsPath -Text (($sumsLines -join "`n") + "`n")
    $sumsInfo = Get-DQ4AssetInfo -Path $sumsPath

    # ---- release manifest (local artifact, not a release asset) ------------
    $manifestAssets = @(
        [ordered]@{ name = $runtimeZipName; role = 'game'; size = $zipInfo.Size; sha256 = $zipInfo.Sha256; url = $gameUrl },
        [ordered]@{ name = $launcherName; role = 'launcher'; size = $launcherInfo.Size; sha256 = $launcherInfo.Sha256; url = $launcherUrl },
        [ordered]@{ name = $launcherConfigName; role = 'launcher-config'; size = $launcherConfigInfo.Size; sha256 = $launcherConfigInfo.Sha256; url = ($base + $launcherConfigName) },
        [ordered]@{ name = $latestName; role = 'latest-json'; size = $latestInfo.Size; sha256 = $latestInfo.Sha256; url = ($base + $latestName) },
        [ordered]@{ name = $sumsName; role = 'checksums'; size = $sumsInfo.Size; sha256 = $sumsInfo.Sha256; url = ($base + $sumsName) }
    )
    $payloadManifest = @($plan.Files | ForEach-Object {
            [ordered]@{ path = $_.RelativePath; role = $_.Role; size = $_.Size; sha256 = $_.Sha256 }
        })
    $manifestObj = [ordered]@{
        schema          = 'dq4-pc-release-manifest/v1'
        version         = $version
        tag             = $Tag
        repository      = $repo
        generated_at_utc = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
        notes           = $notesText
        notes_source    = $notesSource
        source          = [ordered]@{
            path                     = $src
            file_count               = $plan.FileCount
            total_bytes              = $plan.TotalBytes
            advanced_release_cmd_count = $plan.AdvancedReleaseCount
        }
        policy          = [ordered]@{
            root_files        = @($script:DQ4RequiredRootFiles + $script:DQ4HelperRootFiles)
            dirs              = @($script:DQ4ReleaseDirs)
            advanced          = 'advanced/*.cmd (release commands only)'
            advanced_excluded = @($plan.AdvancedExcluded)
            excluded_paths    = @('game/', 'save/', 'launcher.ini', 'textures/', 'screenshots/', 'logs/', 'backup/', 'texts/', 'work/')
        }
        zip             = [ordered]@{
            name             = $runtimeZipName
            entry_count      = $zipCheck.EntryCount
            uncompressed_bytes = $zipCheck.UncompressedBytes
        }
        payload         = $payloadManifest
        assets          = $manifestAssets
    }
    $manifestPath = Join-Path $outAbs $manifestName
    $manifestJson = ConvertTo-Json -InputObject $manifestObj -Depth 10
    Write-DQ4Utf8File -Path $manifestPath -Text ($manifestJson + "`n")

    # ---- final local verification ------------------------------------------
    if (-not $SkipVerify) {
        $verifyScript = Join-Path $PSScriptRoot 'verify-release.ps1'
        & $verifyScript -PackageDir $outAbs -Repository $repo -Tag $Tag
    }

    Write-Host ''
    Write-Host '== release assets'
    Write-Host ("   {0,-28} {1,14:N0} B  {2}" -f $runtimeZipName, $zipInfo.Size, $zipInfo.Sha256)
    Write-Host ("   {0,-28} {1,14:N0} B  {2}" -f $launcherName, $launcherInfo.Size, $launcherInfo.Sha256)
    Write-Host ("   {0,-28} {1,14:N0} B  {2}" -f $launcherConfigName, $launcherConfigInfo.Size, $launcherConfigInfo.Sha256)
    Write-Host ("   {0,-28} {1,14:N0} B  {2}" -f $latestName, $latestInfo.Size, $latestInfo.Sha256)
    Write-Host ("   {0,-28} {1,14:N0} B  {2}" -f $sumsName, $sumsInfo.Size, $sumsInfo.Sha256)
    Write-Host ("   manifest: {0}" -f $manifestPath)
    Write-Host ("   output dir: {0}" -f $outAbs)

    $ok = $true
    return [pscustomobject]@{
        Version   = $version
        Tag       = $Tag
        OutDir    = $outAbs
        Zip       = $zipPath
        Launcher  = (Join-Path $outAbs $launcherName)
        Config    = (Join-Path $outAbs $launcherConfigName)
        Latest    = $latestPath
        Sums      = $sumsPath
        Manifest  = $manifestPath
        ZipSha256 = $zipInfo.Sha256
        ZipSize   = $zipInfo.Size
    }
}
finally {
    if ($ok -and -not $KeepStaging -and (Test-Path -LiteralPath $stage)) {
        Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
    }
}

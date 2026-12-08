<#
.SYNOPSIS
    Verify a generated DQ4 PC release package locally and/or against a GitHub Release.

.DESCRIPTION
    Local mode (default): proves that latest.json is in the exact 4-field
    contract, that every sha256/size matches the real assets on disk, that
    SHA256SUMS.txt and release-manifest.json agree, and that the runtime zip
    contains exactly the allow-listed payload (no save/, game/, launcher.ini,
    textures/, screenshots/, logs/).

    Remote mode (-Remote): reads the Release metadata through the GitHub CLI
    and compares every uploaded asset's size and sha256 digest with the local
    package. If GitHub does not return a digest for an asset, the asset is
    downloaded and hashed. With -RequirePublished it also proves the Release
    is published and is the repository's "latest" release, so
    releases/latest/download/latest.json points at this version.

    Any mismatch throws (non-zero exit in CI). This script never publishes or
    modifies anything.

.PARAMETER PackageDir
    Directory produced by scripts/package.ps1 (contains latest.json etc.).

.PARAMETER Repository
    GitHub owner/repo. Required for -Remote; used for URL shape checks locally.

.PARAMETER Tag
    Release tag (v1.2.3). Optional locally; required for -Remote.

.PARAMETER Remote
    Also verify the uploaded GitHub Release assets through gh.

.PARAMETER RequirePublished
    With -Remote, require a published (non-draft) release and confirm it is the
    repository's current latest release.

.PARAMETER SkipPayloadHash
    Skip hashing every decompressed zip entry (size-only payload check).
    Useful in the remote step where the local step already did the deep hash.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$PackageDir,
    [string]$Repository = $env:GITHUB_REPOSITORY,
    [string]$Tag = '',
    [switch]$Remote,
    [switch]$RequirePublished,
    [switch]$SkipPayloadHash
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\ReleaseLayout.ps1')

$script:failures = New-Object System.Collections.Generic.List[string]
$script:warnings = New-Object System.Collections.Generic.List[string]

function Add-DQ4Failure {
    param([Parameter(Mandatory = $true)][string]$Message)
    $script:failures.Add($Message) | Out-Null
}

function Add-DQ4Warning {
    param([Parameter(Mandatory = $true)][string]$Message)
    $script:warnings.Add($Message) | Out-Null
}

function Assert-DQ4 {
    param(
        [Parameter(Mandatory = $true)][bool]$Condition,
        [Parameter(Mandatory = $true)][string]$Message
    )
    if (-not $Condition) { Add-DQ4Failure -Message $Message }
}

function Get-DQ4UrlFileName {
    param([string]$Url)
    if ([string]::IsNullOrWhiteSpace($Url)) { return $null }
    $uri = $null
    if (-not [System.Uri]::TryCreate($Url, [System.UriKind]::Absolute, [ref]$uri)) { return $null }
    if ($uri.Scheme -ne 'https') { return $null }
    if ($uri.Host -ne 'github.com') { return $null }
    $path = $uri.AbsolutePath
    $idx = $path.LastIndexOf('/')
    if ($idx -lt 0 -or $idx -eq ($path.Length - 1)) { return $null }
    return [System.Uri]::UnescapeDataString($path.Substring($idx + 1))
}

function Get-DQ4FileFingerprint {
    param([Parameter(Mandatory = $true)][string]$Path)
    $fi = Get-Item -LiteralPath $Path
    return [pscustomobject]@{
        Size   = [int64]$fi.Length
        Sha256 = (Get-DQ4Sha256 -Path $fi.FullName)
    }
}

function Invoke-DQ4Gh {
    param([Parameter(Mandatory = $true)][string[]]$Arguments)
    $oldEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $raw = & gh @Arguments 2>&1
        $code = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $oldEap
    }
    $text = (@($raw) | ForEach-Object { [string]$_ }) -join "`n"
    return [pscustomobject]@{
        ExitCode = [int]$code
        Output   = $text.Trim()
    }
}

$pkg = (Resolve-Path -LiteralPath $PackageDir).Path
$latestPath = Join-Path $pkg 'latest.json'
if (-not (Test-Path -LiteralPath $latestPath -PathType Leaf)) {
    throw ("latest.json missing in package directory: {0}" -f $pkg)
}

$latestText = Read-DQ4Utf8File -Path $latestPath
$latestBytes = [System.IO.File]::ReadAllBytes($latestPath)
if ($latestBytes.Length -eq 0) {
    throw 'latest.json is empty'
}
if ($latestBytes.Length -ge 3 -and $latestBytes[0] -eq 0xEF -and $latestBytes[1] -eq 0xBB -and $latestBytes[2] -eq 0xBF) {
    Add-DQ4Failure -Message 'latest.json must be UTF-8 without BOM'
}
try {
    $latest = $latestText | ConvertFrom-Json
}
catch {
    throw ("latest.json is not valid JSON: {0}" -f $_.Exception.Message)
}
if ($null -eq $latest -or $latest -isnot [System.Management.Automation.PSCustomObject]) {
    throw 'latest.json root must be a JSON object'
}

Write-Host ("== verifying local package: {0}" -f $pkg)

# ---- latest.json strict schema ---------------------------------------------
$expectedTopKeys = @('version', 'notes', 'launcher', 'game')
$actualTopKeys = @($latest.PSObject.Properties.Name)
foreach ($key in $expectedTopKeys) {
    if (-not ($actualTopKeys -ccontains $key)) { Add-DQ4Failure -Message ("latest.json missing top-level key '{0}'" -f $key) }
}
foreach ($key in $actualTopKeys) {
    if (-not ($expectedTopKeys -ccontains $key)) { Add-DQ4Failure -Message ("latest.json has unexpected top-level key '{0}'" -f $key) }
}

$version = ''
if ($latest.PSObject.Properties['version']) { $version = [string]$latest.version }
if ([string]::IsNullOrWhiteSpace($version)) {
    Add-DQ4Failure -Message 'latest.json version is empty'
}
elseif ($version -notmatch $script:DQ4VersionPattern) {
    Add-DQ4Failure -Message ("latest.json version '{0}' is not SemVer x.y.z" -f $version)
}

if (-not $latest.PSObject.Properties['notes'] -or -not ($latest.notes -is [string])) {
    Add-DQ4Failure -Message 'latest.json notes must be a string'
}
elseif ([string]::IsNullOrWhiteSpace([string]$latest.notes)) {
    Add-DQ4Failure -Message 'latest.json notes is empty'
}

if (-not [string]::IsNullOrWhiteSpace($Tag)) {
    $expectedTag = 'v' + $version
    if ($Tag -ne $expectedTag) {
        Add-DQ4Failure -Message ("tag '{0}' does not match latest.json version {1} (expected {2})" -f $Tag, $version, $expectedTag)
    }
}

function Test-DQ4AssetObject {
    param(
        [Parameter(Mandatory = $true)][string]$Label,
        $Object
    )
    $result = [ordered]@{ Url = ''; Sha256 = ''; Size = [int64]0; FileName = $null }
    if ($null -eq $Object -or $Object -isnot [System.Management.Automation.PSCustomObject]) {
        Add-DQ4Failure -Message ("latest.json {0} must be an object" -f $Label)
        return [pscustomobject]$result
    }
    $expectedKeys = @('url', 'sha256', 'size')
    $keys = @($Object.PSObject.Properties.Name)
    foreach ($key in $expectedKeys) {
        if (-not ($keys -ccontains $key)) { Add-DQ4Failure -Message ("latest.json {0} missing key '{1}'" -f $Label, $key) }
    }
    foreach ($key in $keys) {
        if (-not ($expectedKeys -ccontains $key)) { Add-DQ4Failure -Message ("latest.json {0} has unexpected key '{1}'" -f $Label, $key) }
    }

    $url = ''
    if ($Object.PSObject.Properties['url']) { $url = [string]$Object.url }
    $sha = ''
    if ($Object.PSObject.Properties['sha256']) { $sha = [string]$Object.sha256 }
    $sizeOk = $false
    $size = [int64]0
    if ($Object.PSObject.Properties['size']) {
        $rawSize = $Object.size
        if (($rawSize -is [int]) -or ($rawSize -is [long]) -or ($rawSize -is [double])) {
            $sizeOk = $true
            $size = [int64]$rawSize
        }
    }

    if ([string]::IsNullOrWhiteSpace($url)) {
        Add-DQ4Failure -Message ("latest.json {0}.url is empty" -f $Label)
    }
    else {
        $uri = $null
        if (-not [System.Uri]::TryCreate($url, [System.UriKind]::Absolute, [ref]$uri)) {
            Add-DQ4Failure -Message ("latest.json {0}.url is not an absolute URL: {1}" -f $Label, $url)
        }
        else {
            if ($uri.Scheme -ne 'https') { Add-DQ4Failure -Message ("latest.json {0}.url must be https: {1}" -f $Label, $url) }
            if ($uri.Host -ne 'github.com') { Add-DQ4Failure -Message ("latest.json {0}.url must point at github.com: {1}" -f $Label, $url) }
            if (-not [string]::IsNullOrWhiteSpace($uri.Query) -or -not [string]::IsNullOrWhiteSpace($uri.Fragment)) {
                Add-DQ4Failure -Message ("latest.json {0}.url must not have query/fragment: {1}" -f $Label, $url)
            }
            $path = [System.Uri]::UnescapeDataString($uri.AbsolutePath)
            if ($path -notmatch '^/[^/]+/[^/]+/releases/latest/download/[^/]+$') {
                Add-DQ4Failure -Message ("latest.json {0}.url is not a releases/latest/download asset URL: {1}" -f $Label, $url)
            }
            elseif (-not [string]::IsNullOrWhiteSpace($Repository)) {
                $expectedPrefix = '/' + $Repository.Trim('/') + '/releases/latest/download/'
                if (-not $path.StartsWith($expectedPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                    Add-DQ4Failure -Message ("latest.json {0}.url does not point at repository {1}: {2}" -f $Label, $Repository, $url)
                }
            }
        }
        $result.FileName = Get-DQ4UrlFileName -Url $url
        if (-not $result.FileName) {
            Add-DQ4Failure -Message ("latest.json {0}.url has no usable asset file name: {1}" -f $Label, $url)
        }
    }

    if ($sha -notmatch '^[0-9a-f]{64}$') {
        Add-DQ4Failure -Message ("latest.json {0}.sha256 must be 64 lowercase hex chars: {1}" -f $Label, $sha)
    }
    if (-not $sizeOk -or $size -le 0) {
        Add-DQ4Failure -Message ("latest.json {0}.size must be a positive JSON number" -f $Label)
    }

    $result.Url = $url
    $result.Sha256 = $sha
    $result.Size = $size
    return [pscustomobject]$result
}

$launcherAsset = Test-DQ4AssetObject -Label 'launcher' -Object $latest.launcher
$gameAsset = Test-DQ4AssetObject -Label 'game' -Object $latest.game

$launcherName = 'DQ4Launcher.exe'
if ($launcherAsset.FileName) {
    if ($launcherAsset.FileName -ne $launcherName) {
        Add-DQ4Failure -Message ("latest.json launcher.url must end with {0} (got {1})" -f $launcherName, $launcherAsset.FileName)
    }
}
$gameName = 'DQ4PC_runtime_' + $version + '.zip'
if ($gameAsset.FileName) {
    if ($gameAsset.FileName -ne $gameName) {
        Add-DQ4Failure -Message ("latest.json game.url must end with {0} (got {1})" -f $gameName, $gameAsset.FileName)
    }
}

# ---- actual local assets ----------------------------------------------------
$launcherPath = Join-Path $pkg $launcherName
$launcherConfigName = 'DQ4Launcher.exe.config'
$launcherConfigPath = Join-Path $pkg $launcherConfigName
$gamePath = Join-Path $pkg $gameName
$sumsName = 'SHA256SUMS.txt'
$sumsPath = Join-Path $pkg $sumsName
$manifestName = 'release-manifest.json'
$manifestPath = Join-Path $pkg $manifestName

$localFingerprints = @{}

foreach ($item in @(
        @{ Name = $launcherName; Path = $launcherPath },
        @{ Name = $launcherConfigName; Path = $launcherConfigPath },
        @{ Name = $gameName; Path = $gamePath },
        @{ Name = $sumsName; Path = $sumsPath }
    )) {
    if (-not (Test-Path -LiteralPath $item.Path -PathType Leaf)) {
        Add-DQ4Failure -Message ("missing release file: {0}" -f $item.Path)
        continue
    }
    $localFingerprints[$item.Name] = Get-DQ4FileFingerprint -Path $item.Path
}

if ($localFingerprints.ContainsKey($launcherName)) {
    $fp = $localFingerprints[$launcherName]
    if ($fp.Sha256 -ne $launcherAsset.Sha256) {
        Add-DQ4Failure -Message ("launcher sha256 mismatch: actual={0}, latest.json={1}" -f $fp.Sha256, $launcherAsset.Sha256)
    }
    if ($fp.Size -ne $launcherAsset.Size) {
        Add-DQ4Failure -Message ("launcher size mismatch: actual={0}, latest.json={1}" -f $fp.Size, $launcherAsset.Size)
    }
}
if ($localFingerprints.ContainsKey($gameName)) {
    $fp = $localFingerprints[$gameName]
    if ($fp.Sha256 -ne $gameAsset.Sha256) {
        Add-DQ4Failure -Message ("game zip sha256 mismatch: actual={0}, latest.json={1}" -f $fp.Sha256, $gameAsset.Sha256)
    }
    if ($fp.Size -ne $gameAsset.Size) {
        Add-DQ4Failure -Message ("game zip size mismatch: actual={0}, latest.json={1}" -f $fp.Size, $gameAsset.Size)
    }
}

# ---- SHA256SUMS.txt ---------------------------------------------------------
if ($localFingerprints.ContainsKey($sumsName)) {
    $sumsText = Read-DQ4Utf8File -Path $sumsPath
    $sumsLines = @($sumsText -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
    $sumsSeen = @{}
    foreach ($line in $sumsLines) {
        if ($line -notmatch '^(?<hash>[0-9a-fA-F]{64})  (?<path>.+)$') {
            Add-DQ4Failure -Message ("invalid SHA256SUMS.txt line: {0}" -f $line)
            continue
        }
        $sumName = $Matches['path']
        $sumHash = $Matches['hash'].ToLowerInvariant()
        $sumSeenKey = $sumName.ToLowerInvariant()
        $sumsSeen[$sumSeenKey] = $sumHash
        $sumFilePath = Join-Path $pkg $sumName
        if (-not (Test-Path -LiteralPath $sumFilePath -PathType Leaf)) {
            Add-DQ4Failure -Message ("SHA256SUMS.txt references missing file: {0}" -f $sumName)
            continue
        }
        $actual = (Get-DQ4Sha256 -Path $sumFilePath)
        if ($actual -ne $sumHash) {
            Add-DQ4Failure -Message ("SHA256SUMS.txt hash mismatch for {0}: actual={1}, listed={2}" -f $sumName, $actual, $sumHash)
        }
    }
    foreach ($required in @($gameName, $launcherName, $launcherConfigName, 'latest.json')) {
        if (-not $sumsSeen.ContainsKey($required.ToLowerInvariant())) {
            Add-DQ4Failure -Message ("SHA256SUMS.txt does not list required asset: {0}" -f $required)
        }
    }
}

# ---- release manifest + zip payload ----------------------------------------
$manifest = $null
$manifestPayload = @()
if (Test-Path -LiteralPath $manifestPath -PathType Leaf) {
    try {
        $manifest = (Read-DQ4Utf8File -Path $manifestPath) | ConvertFrom-Json
    }
    catch {
        Add-DQ4Failure -Message ("release-manifest.json is not valid JSON: {0}" -f $_.Exception.Message)
    }
    if ($manifest) {
        if ([string]$manifest.schema -ne 'dq4-pc-release-manifest/v1') {
            Add-DQ4Failure -Message ("unexpected manifest schema: {0}" -f $manifest.schema)
        }
        if ([string]$manifest.version -ne $version) {
            Add-DQ4Failure -Message ("manifest version {0} != latest.json version {1}" -f $manifest.version, $version)
        }
        if ([string]$manifest.notes -ne [string]$latest.notes) {
            Add-DQ4Failure -Message 'manifest notes != latest.json notes'
        }
        if (-not [string]::IsNullOrWhiteSpace($Tag) -and [string]$manifest.tag -ne $Tag) {
            Add-DQ4Failure -Message ("manifest tag {0} != expected tag {1}" -f $manifest.tag, $Tag)
        }
        if (-not [string]::IsNullOrWhiteSpace($Repository) -and [string]$manifest.repository -and
            ([string]$manifest.repository).ToLowerInvariant() -ne $Repository.ToLowerInvariant()) {
            Add-DQ4Failure -Message ("manifest repository {0} != expected {1}" -f $manifest.repository, $Repository)
        }
        if ($manifest.PSObject.Properties['payload']) {
            $manifestPayload = @($manifest.payload)
        }
        else {
            Add-DQ4Failure -Message 'manifest is missing payload[]'
        }
        if ($manifest.PSObject.Properties['assets']) {
            foreach ($asset in @($manifest.assets)) {
                $assetName = [string]$asset.name
                if ([string]::IsNullOrWhiteSpace($assetName)) {
                    Add-DQ4Failure -Message 'manifest has an asset with empty name'
                    continue
                }
                if (-not $localFingerprints.ContainsKey($assetName) -and $assetName -ne 'latest.json') {
                    Add-DQ4Failure -Message ("manifest asset has no local file: {0}" -f $assetName)
                    continue
                }
                if ($assetName -eq 'latest.json') {
                    $latestFp = Get-DQ4FileFingerprint -Path $latestPath
                    if ([int64]$asset.size -ne $latestFp.Size) {
                        Add-DQ4Failure -Message ("manifest latest.json size mismatch: manifest={0}, actual={1}" -f $asset.size, $latestFp.Size)
                    }
                    if ([string]$asset.sha256 -ne $latestFp.Sha256) {
                        Add-DQ4Failure -Message ("manifest latest.json sha256 mismatch: manifest={0}, actual={1}" -f $asset.sha256, $latestFp.Sha256)
                    }
                }
                else {
                    $fp = $localFingerprints[$assetName]
                    if ([int64]$asset.size -ne $fp.Size) {
                        Add-DQ4Failure -Message ("manifest {0} size mismatch: manifest={1}, actual={2}" -f $assetName, $asset.size, $fp.Size)
                    }
                    if ([string]$asset.sha256 -ne $fp.Sha256) {
                        Add-DQ4Failure -Message ("manifest {0} sha256 mismatch: manifest={1}, actual={2}" -f $assetName, $asset.sha256, $fp.Sha256)
                    }
                }
            }
        }
        else {
            Add-DQ4Failure -Message 'manifest is missing assets[]'
        }
        if ($manifest.PSObject.Properties['zip']) {
            $zipEntryCheck = Get-DQ4ZipFileEntries -ZipPath $gamePath
            if ([int64]$manifest.zip.entry_count -ne $zipEntryCheck.Count) {
                Add-DQ4Failure -Message ("manifest zip.entry_count {0} != actual zip entries {1}" -f $manifest.zip.entry_count, $zipEntryCheck.Count)
            }
        }
    }
}

if (Test-Path -LiteralPath $gamePath -PathType Leaf) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop | Out-Null
    Add-Type -AssemblyName System.IO.Compression -ErrorAction Stop | Out-Null

    if ($manifestPayload.Count -gt 0) {
        $zipResult = Test-DQ4ZipPayload -ZipPath $gamePath -Payload $manifestPayload -HashContent:(-not $SkipPayloadHash)
        foreach ($err in @($zipResult.Errors)) { Add-DQ4Failure -Message $err }
        if ($null -ne $manifest -and $manifest.PSObject.Properties['zip']) {
            if ([int64]$manifest.zip.uncompressed_bytes -ne [int64]$zipResult.UncompressedBytes) {
                Add-DQ4Failure -Message ("manifest zip.uncompressed_bytes {0} != actual {1}" -f $manifest.zip.uncompressed_bytes, $zipResult.UncompressedBytes)
            }
        }
    }
    else {
        Add-DQ4Warning -Message 'no manifest payload available; zip contents were not byte-compared'
        $zipEntries = @(Get-DQ4ZipFileEntries -ZipPath $gamePath)
        foreach ($entry in $zipEntries) {
            if (Test-DQ4ForbiddenReleasePath -RelativePath $entry.Path) {
                Add-DQ4Failure -Message ("forbidden zip entry: {0}" -f $entry.Path)
            }
        }
    }

    $zipEntriesForRequired = @(Get-DQ4ZipFileEntries -ZipPath $gamePath)
    $zipPaths = @{}
    foreach ($entry in $zipEntriesForRequired) { $zipPaths[$entry.Path.ToLowerInvariant()] = $entry }
    $requiredZipEntries = @(
        'dq4pc.exe',
        'gpu_ds.dll',
        'spu_ds.dll',
        'System.Text.Encoding.CodePages.dll',
        'uitranslate.bin',
        '_dq4env.cmd',
        'data/cntext/cntext_inject.bin',
        'data/fontdb/fontdb_font2.bin',
        'data/fontdb/font1_8x14.bin'
    )
    foreach ($requiredEntry in $requiredZipEntries) {
        if (-not $zipPaths.ContainsKey($requiredEntry.ToLowerInvariant())) {
            Add-DQ4Failure -Message ("zip missing required entry: {0}" -f $requiredEntry)
        }
    }
    if (-not ($zipPaths.Keys | Where-Object { $_ -like 'docs/*' })) {
        Add-DQ4Failure -Message 'zip has no docs/ entries'
    }
    $advancedEntries = @($zipEntriesForRequired | Where-Object { $_.Path -like 'advanced/*.cmd' })
    if ($advancedEntries.Count -ne $script:DQ4ExpectedAdvancedCmdCount) {
        Add-DQ4Failure -Message ("zip advanced release CMD count {0} != expected {1}" -f $advancedEntries.Count, $script:DQ4ExpectedAdvancedCmdCount)
    }
    foreach ($entry in $advancedEntries) {
        if ($entry.Path -match 'play_cn_debug') {
            Add-DQ4Failure -Message ("dev-only advanced CMD was packaged: {0}" -f $entry.Path)
        }
    }
}

# ---- remote GitHub Release verification ------------------------------------
if ($Remote) {
    if ([string]::IsNullOrWhiteSpace($Repository)) {
        Add-DQ4Failure -Message 'Remote verification requires -Repository'
    }
    if ([string]::IsNullOrWhiteSpace($Tag)) {
        Add-DQ4Failure -Message 'Remote verification requires -Tag'
    }
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
        throw 'Remote verification requires the GitHub CLI (gh) on PATH'
    }

    if (-not [string]::IsNullOrWhiteSpace($Repository) -and -not [string]::IsNullOrWhiteSpace($Tag)) {
        $expectedAssetNames = @($gameName, $launcherName, $launcherConfigName, 'latest.json', $sumsName)
        # Draft releases are not returned by /releases/tags/<tag> (HTTP 404),
        # so look through the release list, which is where drafts are exposed.
        $releaseResponse = Invoke-DQ4Gh -Arguments @('api', ("repos/{0}/releases?per_page=100" -f $Repository))
        if ($releaseResponse.ExitCode -ne 0) {
            Add-DQ4Failure -Message ("gh api release list failed: {0}" -f $releaseResponse.Output)
        }
        else {
            try {
                $releaseList = $releaseResponse.Output | ConvertFrom-Json
                $release = @($releaseList) | Where-Object { [string]$_.tag_name -eq $Tag } | Select-Object -First 1
                if (-not $release) {
                    Add-DQ4Failure -Message ("release not found in release list: {0}" -f $Tag)
                }
            }
            catch {
                Add-DQ4Failure -Message ("could not parse gh release JSON: {0}" -f $_.Exception.Message)
                $release = $null
            }
            if ($release) {
                if ([string]$release.tag_name -ne $Tag) {
                    Add-DQ4Failure -Message ("release tag_name {0} != expected {1}" -f $release.tag_name, $Tag)
                }
                if ($RequirePublished) {
                    if ([bool]$release.draft) { Add-DQ4Failure -Message 'release is still a draft' }
                    if ([bool]$release.prerelease) { Add-DQ4Failure -Message 'release is marked prerelease' }
                }
                $remoteAssets = @($release.assets)
                $assetMap = @{}
                $duplicates = @()
                foreach ($asset in $remoteAssets) {
                    $assetName = [string]$asset.name
                    if ($assetMap.ContainsKey($assetName.ToLowerInvariant())) { $duplicates += $assetName; continue }
                    $assetMap[$assetName.ToLowerInvariant()] = $asset
                }
                foreach ($dup in $duplicates) { Add-DQ4Failure -Message ("duplicate remote asset name: {0}" -f $dup) }

                $tmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ('dq4-verify-' + [System.Guid]::NewGuid().ToString('N'))
                New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null
                try {
                    foreach ($expectedName in $expectedAssetNames) {
                        $key = $expectedName.ToLowerInvariant()
                        if (-not $assetMap.ContainsKey($key)) {
                            Add-DQ4Failure -Message ("remote release is missing asset: {0}" -f $expectedName)
                            continue
                        }
                        $remoteAsset = $assetMap[$key]
                        $localPath = Join-Path $pkg $expectedName
                        if (-not (Test-Path -LiteralPath $localPath -PathType Leaf)) {
                            Add-DQ4Failure -Message ("local file missing for remote comparison: {0}" -f $expectedName)
                            continue
                        }
                        $localFp = Get-DQ4FileFingerprint -Path $localPath
                        if ([int64]$remoteAsset.size -ne $localFp.Size) {
                            Add-DQ4Failure -Message ("remote asset size mismatch for {0}: remote={1}, local={2}" -f $expectedName, $remoteAsset.size, $localFp.Size)
                        }
                        if ($remoteAsset.PSObject.Properties['state'] -and [string]$remoteAsset.state -ne 'uploaded') {
                            Add-DQ4Failure -Message ("remote asset state is not uploaded: {0} (state={1})" -f $expectedName, $remoteAsset.state)
                        }
                        $digest = ''
                        if ($remoteAsset.PSObject.Properties['digest']) { $digest = [string]$remoteAsset.digest }
                        if ($digest -match '^sha256:(?<hash>[0-9a-fA-F]{64})$') {
                            $remoteHash = $Matches['hash'].ToLowerInvariant()
                            if ($remoteHash -ne $localFp.Sha256) {
                                Add-DQ4Failure -Message ("remote asset sha256 mismatch for {0}: remote={1}, local={2}" -f $expectedName, $remoteHash, $localFp.Sha256)
                            }
                        }
                        else {
                            Add-DQ4Warning -Message ("asset {0} has no sha256 digest in API response; downloading to hash" -f $expectedName)
                            $downloadResponse = Invoke-DQ4Gh -Arguments @('release', 'download', $Tag, '--repo', $Repository, '--pattern', $expectedName, '--dir', $tmpDir, '--clobber')
                            if ($downloadResponse.ExitCode -ne 0) {
                                Add-DQ4Failure -Message ("gh release download failed for {0}: {1}" -f $expectedName, $downloadResponse.Output)
                                continue
                            }
                            $downloadedPath = Join-Path $tmpDir $expectedName
                            if (-not (Test-Path -LiteralPath $downloadedPath -PathType Leaf)) {
                                Add-DQ4Failure -Message ("downloaded asset not found: {0}" -f $expectedName)
                                continue
                            }
                            $downloadedHash = Get-DQ4Sha256 -Path $downloadedPath
                            if ($downloadedHash -ne $localFp.Sha256) {
                                Add-DQ4Failure -Message ("downloaded asset sha256 mismatch for {0}: remote={1}, local={2}" -f $expectedName, $downloadedHash, $localFp.Sha256)
                            }
                        }
                    }

                    # latest.json content must be byte-identical to the local one.
                    $latestLocalFp = Get-DQ4FileFingerprint -Path $latestPath
                    $latestDownload = Invoke-DQ4Gh -Arguments @('release', 'download', $Tag, '--repo', $Repository, '--pattern', 'latest.json', '--dir', $tmpDir, '--clobber')
                    if ($latestDownload.ExitCode -ne 0) {
                        Add-DQ4Failure -Message ("could not download remote latest.json: {0}" -f $latestDownload.Output)
                    }
                    else {
                        $remoteLatestPath = Join-Path $tmpDir 'latest.json'
                        if (-not (Test-Path -LiteralPath $remoteLatestPath -PathType Leaf)) {
                            Add-DQ4Failure -Message 'remote latest.json download is missing'
                        }
                        else {
                            $remoteLatestHash = Get-DQ4Sha256 -Path $remoteLatestPath
                            if ($remoteLatestHash -ne $latestLocalFp.Sha256) {
                                Add-DQ4Failure -Message ("remote latest.json bytes differ from local: remote={0}, local={1}" -f $remoteLatestHash, $latestLocalFp.Sha256)
                            }
                            try {
                                $remoteLatest = (Read-DQ4Utf8File -Path $remoteLatestPath) | ConvertFrom-Json
                                if ([string]$remoteLatest.version -ne $version) {
                                    Add-DQ4Failure -Message ("remote latest.json version {0} != local {1}" -f $remoteLatest.version, $version)
                                }
                                if ([string]$remoteLatest.launcher.sha256 -ne $launcherAsset.Sha256 -or
                                    [int64]$remoteLatest.launcher.size -ne $launcherAsset.Size -or
                                    [string]$remoteLatest.launcher.url -ne $launcherAsset.Url) {
                                    Add-DQ4Failure -Message 'remote latest.json launcher block differs from local contract'
                                }
                                if ([string]$remoteLatest.game.sha256 -ne $gameAsset.Sha256 -or
                                    [int64]$remoteLatest.game.size -ne $gameAsset.Size -or
                                    [string]$remoteLatest.game.url -ne $gameAsset.Url) {
                                    Add-DQ4Failure -Message 'remote latest.json game block differs from local contract'
                                }
                            }
                            catch {
                                Add-DQ4Failure -Message ("remote latest.json is not valid JSON: {0}" -f $_.Exception.Message)
                            }
                        }
                    }

                    foreach ($name in $assetMap.Keys) {
                        $known = $false
                        foreach ($expectedName in $expectedAssetNames) {
                            if ($name -eq $expectedName.ToLowerInvariant()) { $known = $true; break }
                        }
                        if (-not $known) { Add-DQ4Warning -Message ("remote release has an extra asset not in the local contract: {0}" -f $name) }
                    }
                }
                finally {
                    if (Test-Path -LiteralPath $tmpDir) {
                        Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
                    }
                }

                if ($RequirePublished) {
                    $latestOk = $false
                    $lastLatestTag = ''
                    for ($attempt = 1; $attempt -le 6; $attempt++) {
                        $latestResponse = Invoke-DQ4Gh -Arguments @('api', ("repos/{0}/releases/latest" -f $Repository))
                        if ($latestResponse.ExitCode -eq 0) {
                            try {
                                $latestRelease = $latestResponse.Output | ConvertFrom-Json
                                $lastLatestTag = [string]$latestRelease.tag_name
                                if ($lastLatestTag -eq $Tag -and -not [bool]$latestRelease.draft -and -not [bool]$latestRelease.prerelease) {
                                    $latestOk = $true
                                    break
                                }
                            }
                            catch {
                                $lastLatestTag = '<unparsable>'
                            }
                        }
                        if ($attempt -lt 6) { Start-Sleep -Seconds 5 }
                    }
                    if (-not $latestOk) {
                        Add-DQ4Failure -Message ("published release is not the repository latest release (api latest tag: {0}, expected: {1}); releases/latest/download/latest.json would point elsewhere" -f $lastLatestTag, $Tag)
                    }
                }
            }
        }
    }
}

if ($script:warnings.Count -gt 0) {
    Write-Host ''
    foreach ($w in $script:warnings) { Write-Warning $w }
}
if ($script:failures.Count -gt 0) {
    Write-Host ''
    throw ("release verification FAILED ({0} issue(s)):`n - {1}" -f $script:failures.Count, ($script:failures -join "`n - "))
}

Write-Host ("== verification PASS ({0})" -f $(if ($Remote) { 'local + remote release assets' } else { 'local package' }))
$mode = 'local'
if ($Remote) { $mode = 'local+remote' }
return [pscustomobject]@{
    Mode     = $mode
    Version  = $version
    Package  = $pkg
    Tag      = $Tag
    Game     = $gameName
    Launcher = $launcherName
}

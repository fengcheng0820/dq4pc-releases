# ReleaseLayout.ps1 -- shared allow-list / exclusion policy for DQ4 PC releases.
#
# ASCII-only on purpose: this file must parse correctly under both Windows
# PowerShell 5.1 and PowerShell 7+ (UTF-8 without BOM is the default for .ps1
# in this repo). User-facing Chinese text lives in docs / notes files only.
#
# Dot-source from a script in scripts\:
#   . (Join-Path $PSScriptRoot 'lib\ReleaseLayout.ps1')
#
# Policy (single source of truth):
#   root files : dq4pc.exe, gpu_ds.dll, spu_ds.dll,
#                System.Text.Encoding.CodePages.dll, uitranslate.bin,
#                _dq4env.cmd (required by advanced\ release CMDs)
#   dirs       : data\, docs\ (recursive)
#   advanced\  : *.cmd only, release commands; dev-only play_cn_debug* excluded
#   never      : game\, save\, launcher.ini, textures\, screenshots\, logs\,
#                backup\, texts\, work\, launcher.ini.bak

$script:DQ4VersionPattern = '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'

$script:DQ4RequiredRootFiles = @(
    'dq4pc.exe',
    'gpu_ds.dll',
    'spu_ds.dll',
    'System.Text.Encoding.CodePages.dll',
    'uitranslate.bin'
)

# Not in the short artifact list, but advanced\*.cmd call ..\_dq4env.cmd.
$script:DQ4HelperRootFiles = @('_dq4env.cmd')

$script:DQ4ReleaseDirs = @('data', 'docs')
$script:DQ4AdvancedDir = 'advanced'
$script:DQ4AdvancedExcludePatterns = @('^play_cn_debug')
$script:DQ4ExpectedAdvancedCmdCount = 32

$script:DQ4ForbiddenDirNames = @(
    'game', 'save', 'textures', 'screenshots', 'logs',
    'backup', 'texts', 'work', '.git'
)
$script:DQ4ForbiddenFileNames = @('launcher.ini', 'launcher.ini.bak')

function Write-DQ4Utf8File {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][AllowEmptyString()][string]$Text
    )
    $dir = Split-Path -Parent $Path
    if ($dir -and -not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Text, $enc)
}

function Read-DQ4Utf8File {
    param([Parameter(Mandatory = $true)][string]$Path)
    $enc = New-Object System.Text.UTF8Encoding($false)
    return [System.IO.File]::ReadAllText($Path, $enc)
}

function Get-DQ4Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function ConvertTo-DQ4Version {
    param([Parameter(Mandatory = $true)][string]$Value)
    $v = $Value.Trim()
    if ($v -match '^[vV]') { $v = $v.Substring(1) }
    if ($v -notmatch $script:DQ4VersionPattern) {
        throw ("invalid version '{0}': expected SemVer x.y.z without a leading v (for example 1.2.3)" -f $Value)
    }
    return $v
}

function Test-DQ4ForbiddenReleasePath {
    param([Parameter(Mandatory = $true)][string]$RelativePath)
    $norm = $RelativePath.Replace('\', '/')
    $segments = @($norm -split '/')
    foreach ($seg in $segments) {
        if ($script:DQ4ForbiddenDirNames -contains $seg.ToLowerInvariant()) { return $true }
    }
    $leaf = $segments[$segments.Count - 1].ToLowerInvariant()
    if ($script:DQ4ForbiddenFileNames -contains $leaf) { return $true }
    return $false
}

function Get-DQ4RelativePath {
    param(
        [Parameter(Mandatory = $true)][string]$Base,
        [Parameter(Mandatory = $true)][string]$Path
    )
    $baseFull = [System.IO.Path]::GetFullPath($Base).TrimEnd('\')
    $pathFull = [System.IO.Path]::GetFullPath($Path)
    $basePrefix = $baseFull + '\'
    if (-not $pathFull.StartsWith($basePrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw ("path is outside the source tree: {0}" -f $Path)
    }
    return $pathFull.Substring($basePrefix.Length).Replace('\', '/')
}

function New-DQ4PayloadEntry {
    param(
        [Parameter(Mandatory = $true)][string]$SourceRoot,
        [Parameter(Mandatory = $true)][string]$SourcePath,
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][string]$Role
    )
    $rel = $RelativePath.Replace('\', '/')
    $fi = Get-Item -LiteralPath $SourcePath
    $sha = Get-DQ4Sha256 -Path $SourcePath
    $fiAfter = Get-Item -LiteralPath $SourcePath
    if ($fiAfter.Length -ne $fi.Length) {
        throw ("source file changed while it was being scanned: {0}" -f $rel)
    }
    return [pscustomobject]@{
        RelativePath = $rel
        SourcePath   = $fi.FullName
        Role         = $Role
        Size         = [int64]$fi.Length
        Sha256       = $sha
    }
}

function Get-DQ4ReleasePlan {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Source
    )

    if (-not (Test-Path -LiteralPath $Source)) {
        throw ("source directory not found: {0}" -f $Source)
    }
    $src = (Resolve-Path -LiteralPath $Source).Path
    if (-not (Test-Path -LiteralPath $src -PathType Container)) {
        throw ("source is not a directory: {0}" -f $src)
    }

    $files = New-Object System.Collections.Generic.List[object]
    $missing = New-Object System.Collections.Generic.List[string]
    $skipped = New-Object System.Collections.Generic.List[string]
    $advancedExcluded = New-Object System.Collections.Generic.List[string]

    foreach ($name in @($script:DQ4RequiredRootFiles + $script:DQ4HelperRootFiles)) {
        $p = Join-Path $src $name
        if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {
            $missing.Add($name)
            continue
        }
        $role = 'runtime'
        if ($name -eq '_dq4env.cmd') { $role = 'runtime-cmd' }
        $files.Add((New-DQ4PayloadEntry -SourceRoot $src -SourcePath $p -RelativePath $name -Role $role))
    }

    foreach ($dir in $script:DQ4ReleaseDirs) {
        $dirPath = Join-Path $src $dir
        if (-not (Test-Path -LiteralPath $dirPath -PathType Container)) {
            $missing.Add($dir + '/')
            continue
        }
        $dirFiles = @(Get-ChildItem -LiteralPath $dirPath -Recurse -Force -File | Sort-Object FullName)
        foreach ($f in $dirFiles) {
            $rel = Get-DQ4RelativePath -Base $src -Path $f.FullName
            if (Test-DQ4ForbiddenReleasePath -RelativePath $rel) {
                $skipped.Add($rel)
                continue
            }
            $files.Add((New-DQ4PayloadEntry -SourceRoot $src -SourcePath $f.FullName -RelativePath $rel -Role $dir))
        }
    }

    $advPath = Join-Path $src $script:DQ4AdvancedDir
    $advancedCount = 0
    if (-not (Test-Path -LiteralPath $advPath -PathType Container)) {
        $missing.Add($script:DQ4AdvancedDir + '/')
    }
    else {
        $advFiles = @(Get-ChildItem -LiteralPath $advPath -Force -File | Sort-Object Name)
        foreach ($f in $advFiles) {
            $rel = $script:DQ4AdvancedDir + '/' + $f.Name
            if ($f.Extension.ToLowerInvariant() -ne '.cmd') {
                $skipped.Add($rel)
                continue
            }
            $isDev = $false
            foreach ($pattern in $script:DQ4AdvancedExcludePatterns) {
                if ($f.Name -match $pattern) { $isDev = $true; break }
            }
            if ($isDev) {
                $advancedExcluded.Add($rel)
                continue
            }
            if (Test-DQ4ForbiddenReleasePath -RelativePath $rel) {
                $skipped.Add($rel)
                continue
            }
            $files.Add((New-DQ4PayloadEntry -SourceRoot $src -SourcePath $f.FullName -RelativePath $rel -Role 'advanced-cmd'))
            $advancedCount++
        }
    }

    if ($missing.Count -gt 0) {
        throw ("source is missing required release inputs: {0}" -f ($missing -join ', '))
    }
    if ($advancedCount -eq 0) {
        throw 'source has no advanced\*.cmd release launchers'
    }
    if ($advancedCount -ne $script:DQ4ExpectedAdvancedCmdCount) {
        Write-Warning ("advanced release CMD count is {0}, expected {1}; review scripts/lib/ReleaseLayout.ps1 if launchers were intentionally added/removed" -f $advancedCount, $script:DQ4ExpectedAdvancedCmdCount)
    }
    if ($files.Count -eq 0) {
        throw 'source release plan is empty'
    }

    $dup = @{}
    foreach ($e in $files) {
        $key = $e.RelativePath.ToLowerInvariant()
        if ($dup.ContainsKey($key)) {
            throw ("duplicate release payload path: {0}" -f $e.RelativePath)
        }
        $dup[$key] = $true
    }

    $sorted = @($files | Sort-Object -Property @{ Expression = { $_.RelativePath.ToLowerInvariant() } })
    $totalBytes = [int64]0
    foreach ($e in $sorted) { $totalBytes += [int64]$e.Size }

    return [pscustomobject]@{
        Source               = $src
        Files                = $sorted
        FileCount            = $sorted.Count
        TotalBytes           = $totalBytes
        AdvancedReleaseCount = $advancedCount
        AdvancedExcluded     = @($advancedExcluded)
        Skipped              = @($skipped)
    }
}

function Get-DQ4ZipFileEntries {
    param([Parameter(Mandatory = $true)][string]$ZipPath)

    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop | Out-Null
    Add-Type -AssemblyName System.IO.Compression -ErrorAction Stop | Out-Null

    $entries = New-Object System.Collections.Generic.List[object]
    $zip = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        foreach ($e in $zip.Entries) {
            if ($e.FullName.EndsWith('/')) { continue }
            $path = $e.FullName.Replace('\', '/')
            $entries.Add([pscustomobject]@{
                    Path             = $path
                    Length           = [int64]$e.Length
                    CompressedLength = [int64]$e.CompressedLength
                })
        }
    }
    finally {
        $zip.Dispose()
    }
    return @($entries | Sort-Object -Property @{ Expression = { $_.Path.ToLowerInvariant() } })
}

function Test-DQ4ZipPayload {
    param(
        [Parameter(Mandatory = $true)][string]$ZipPath,
        [object[]]$Payload = @(),
        [switch]$HashContent
    )

    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop | Out-Null
    Add-Type -AssemblyName System.IO.Compression -ErrorAction Stop | Out-Null

    $errors = New-Object System.Collections.Generic.List[string]
    $expected = @{}
    foreach ($p in @($Payload)) {
        $key = ([string]$p.path).ToLowerInvariant()
        $expected[$key] = $p
    }

    $seen = @{}
    $entryCount = 0
    $uncompressedBytes = [int64]0
    $zip = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
    try {
        foreach ($e in $zip.Entries) {
            if ($e.FullName.EndsWith('/')) { continue }
            $entryCount++
            $path = $e.FullName.Replace('\', '/')
            $key = $path.ToLowerInvariant()

            if ($path.StartsWith('/') -or $path -match '(^|/)\.\.(/|$)' -or $path -match '^[A-Za-z]:') {
                $errors.Add("unsafe zip entry path: $path")
                continue
            }
            if (Test-DQ4ForbiddenReleasePath -RelativePath $path) {
                $errors.Add("forbidden zip entry: $path")
            }
            if ($seen.ContainsKey($key)) {
                $errors.Add("duplicate zip entry: $path")
                continue
            }
            $seen[$key] = $true
            $uncompressedBytes += [int64]$e.Length

            if ($expected.Count -gt 0) {
                if (-not $expected.ContainsKey($key)) {
                    $errors.Add("unexpected zip entry: $path")
                    continue
                }
                $exp = $expected[$key]
                if ([int64]$e.Length -ne [int64]$exp.size) {
                    $errors.Add(("zip entry size mismatch: {0} (zip={1}, expected={2})" -f $path, $e.Length, $exp.size))
                    continue
                }
                if ($HashContent) {
                    $stream = $null
                    $hasher = $null
                    try {
                        $stream = $e.Open()
                        $hasher = [System.Security.Cryptography.SHA256]::Create()
                        $hashBytes = $hasher.ComputeHash($stream)
                        $hex = -join ($hashBytes | ForEach-Object { $_.ToString('x2') })
                        if ($hex -ne ([string]$exp.sha256).ToLowerInvariant()) {
                            $errors.Add(("zip entry sha256 mismatch: {0} (zip={1}, expected={2})" -f $path, $hex, $exp.sha256))
                        }
                    }
                    finally {
                        if ($hasher) { $hasher.Dispose() }
                        if ($stream) { $stream.Dispose() }
                    }
                }
            }
        }
    }
    finally {
        $zip.Dispose()
    }

    if ($expected.Count -gt 0) {
        foreach ($key in $expected.Keys) {
            if (-not $seen.ContainsKey($key)) {
                $errors.Add("missing zip entry: " + [string]$expected[$key].path)
            }
        }
        if ($entryCount -ne $expected.Count) {
            $errors.Add(("zip entry count mismatch: zip={0}, expected={1}" -f $entryCount, $expected.Count))
        }
    }

    return [pscustomobject]@{
        EntryCount        = $entryCount
        UncompressedBytes = $uncompressedBytes
        Errors            = @($errors)
    }
}

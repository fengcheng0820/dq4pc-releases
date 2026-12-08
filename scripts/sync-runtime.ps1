<#
.SYNOPSIS
    Copy the allow-listed DQ4 PC runtime payload from a live install into
    the repository's runtime\ directory (for a Git LFS commit), or show the
    plan without writing anything.

.DESCRIPTION
    Uses the same allow-list as scripts/package.ps1:
      root  dq4pc.exe, gpu_ds.dll, spu_ds.dll,
            System.Text.Encoding.CodePages.dll, uitranslate.bin, _dq4env.cmd
      dirs  data\, docs\
      adv   advanced\*.cmd (release launchers only; play_cn_debug* excluded)
    Never copies game\, save\, launcher.ini, textures\, screenshots\, logs\,
    backup\, texts\, work\.

    Default is dry-run. Use -Apply to replace runtime\ (refuses non-empty
    destination without -Force). The source tree is only read.

.EXAMPLE
    .\scripts\sync-runtime.ps1 -Source D:\DQ4_PC_CN
    .\scripts\sync-runtime.ps1 -Source D:\DQ4_PC_CN -Apply -Force
#>
[CmdletBinding()]
param(
    [string]$Source = 'D:\DQ4_PC_CN',
    [string]$Dest = 'runtime',
    [switch]$Apply,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\ReleaseLayout.ps1')

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if ([System.IO.Path]::IsPathRooted($Source)) {
    $sourceCandidate = $Source
}
else {
    $sourceCandidate = Join-Path $repoRoot $Source
}
$plan = Get-DQ4ReleasePlan -Source $sourceCandidate
$src = $plan.Source

# Launcher assets are separate release assets (not inside the runtime zip), but
# package.ps1 reads them from the runtime source root, so sync them too.
$launcherSourceFiles = @(
    @{ Name = 'DQ4Launcher.exe'; Role = 'launcher' },
    @{ Name = 'DQ4Launcher.exe.config'; Role = 'launcher-config' }
)
$launcherFiles = @()
$launcherBytes = [int64]0
foreach ($launcher in $launcherSourceFiles) {
    $launcherPath = Join-Path $src $launcher.Name
    if (-not (Test-Path -LiteralPath $launcherPath -PathType Leaf)) {
        throw ("launcher asset missing in source: {0}" -f $launcherPath)
    }
    $launcherFi = Get-Item -LiteralPath $launcherPath
    $launcherSha = Get-DQ4Sha256 -Path $launcherPath
    $launcherFiles += [pscustomobject]@{
        Name   = $launcher.Name
        Role   = $launcher.Role
        Source = $launcherPath
        Size   = [int64]$launcherFi.Length
        Sha256 = $launcherSha
    }
    $launcherBytes += [int64]$launcherFi.Length
}

if ([System.IO.Path]::IsPathRooted($Dest)) {
    $destAbs = [System.IO.Path]::GetFullPath($Dest)
}
else {
    $destAbs = [System.IO.Path]::GetFullPath((Join-Path $repoRoot $Dest))
}
$destNorm = $destAbs.TrimEnd('\')
$repoNorm = $repoRoot.TrimEnd('\')
$srcNorm = $src.TrimEnd('\')

if ($destNorm.Equals($repoNorm, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw 'refusing to use the repository root as runtime destination'
}
if (-not $destNorm.StartsWith($repoNorm + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
    throw ("refusing destination outside the repository: {0}" -f $destAbs)
}
if ($destNorm.Equals($srcNorm, [System.StringComparison]::OrdinalIgnoreCase) -or
    $destNorm.StartsWith($srcNorm + '\', [System.StringComparison]::OrdinalIgnoreCase) -or
    $srcNorm.StartsWith($destNorm + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
    throw ("source and destination must not overlap: source={0}, dest={1}" -f $src, $destAbs)
}

Write-Host ("== source: {0}" -f $src)
Write-Host ("== destination: {0}" -f $destAbs)
Write-Host ("== plan: {0} payload files, {1:N0} bytes, advanced release CMDs: {2}" -f $plan.FileCount, $plan.TotalBytes, $plan.AdvancedReleaseCount)
foreach ($launcher in $launcherFiles) {
    Write-Host ("   launcher: {0} ({1:N0} B, sha256={2})" -f $launcher.Name, $launcher.Size, $launcher.Sha256)
}
foreach ($entry in $plan.Files) {
    if ($entry.Role -eq 'advanced-cmd') {
        Write-Host ("   advanced: {0}" -f $entry.RelativePath)
    }
}
if ($plan.AdvancedExcluded.Count -gt 0) {
    Write-Host ("== excluded advanced dev CMDs: {0}" -f ($plan.AdvancedExcluded -join ', '))
}
if ($plan.Skipped.Count -gt 0) {
    Write-Host ("== skipped non-release files: {0}" -f ($plan.Skipped -join ', '))
}

if (-not $Apply) {
    Write-Host ''
    Write-Host 'DRY-RUN: nothing written. Re-run with -Apply to populate runtime\.'
    return [pscustomobject]@{
        Applied = $false
        Source  = $src
        Dest    = $destAbs
        Files   = ($plan.FileCount + $launcherFiles.Count)
        Bytes   = ($plan.TotalBytes + $launcherBytes)
    }
}

$existing = @()
if (Test-Path -LiteralPath $destAbs) {
    $existing = @(Get-ChildItem -LiteralPath $destAbs -Force)
}
if ($existing.Count -gt 0 -and -not $Force) {
    throw ("destination is not empty: {0}; pass -Force to replace it" -f $destAbs)
}
if (Test-Path -LiteralPath $destAbs) {
    Remove-Item -LiteralPath $destAbs -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $destAbs | Out-Null

foreach ($entry in $plan.Files) {
    $relative = $entry.RelativePath.Replace('/', '\')
    $dst = Join-Path $destAbs $relative
    $dstDir = Split-Path -Parent $dst
    if (-not (Test-Path -LiteralPath $dstDir)) {
        New-Item -ItemType Directory -Force -Path $dstDir | Out-Null
    }
    Copy-Item -LiteralPath $entry.SourcePath -Destination $dst -Force
    $fi = Get-Item -LiteralPath $dst
    if ([int64]$fi.Length -ne [int64]$entry.Size) {
        throw ("size mismatch after copy: {0}" -f $entry.RelativePath)
    }
    $sha = Get-DQ4Sha256 -Path $dst
    if ($sha -ne $entry.Sha256) {
        throw ("sha256 mismatch after copy: {0}" -f $entry.RelativePath)
    }
}
foreach ($launcher in $launcherFiles) {
    $dst = Join-Path $destAbs $launcher.Name
    Copy-Item -LiteralPath $launcher.Source -Destination $dst -Force
    $fi = Get-Item -LiteralPath $dst
    if ([int64]$fi.Length -ne [int64]$launcher.Size) {
        throw ("size mismatch after launcher copy: {0}" -f $launcher.Name)
    }
    if ((Get-DQ4Sha256 -Path $dst) -ne $launcher.Sha256) {
        throw ("sha256 mismatch after launcher copy: {0}" -f $launcher.Name)
    }
}
$copied = @(Get-ChildItem -LiteralPath $destAbs -Recurse -Force -File)
$expectedFileCount = $plan.FileCount + $launcherFiles.Count
$expectedBytes = $plan.TotalBytes + $launcherBytes
if ($copied.Count -ne $expectedFileCount) {
    throw ("copied file count mismatch: copied={0}, planned={1}" -f $copied.Count, $expectedFileCount)
}
$bytes = [int64]0
foreach ($f in $copied) { $bytes += [int64]$f.Length }
if ($bytes -ne [int64]$expectedBytes) {
    throw ("copied total bytes mismatch: copied={0}, planned={1}" -f $bytes, $expectedBytes)
}

Write-Host ''
Write-Host ("OK runtime populated: {0} files, {1:N0} bytes" -f $copied.Count, $bytes)
Write-Host 'Next: git lfs install; git add runtime; git commit; git tag v<version>; git push --follow-tags'
return [pscustomobject]@{
    Applied = $true
    Source  = $src
    Dest    = $destAbs
    Files   = $copied.Count
    Bytes   = $bytes
}

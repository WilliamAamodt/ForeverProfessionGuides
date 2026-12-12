<#
.SYNOPSIS
    Packages ForeverProfessionGuides into dist/ForeverProfessionGuides-v<version>.zip
    with ForeverProfessionGuides/ at the archive root for direct AddOns extraction.
#>
param(
    [string]$Version = ""
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$AddonDir = Join-Path $RepoRoot "ForeverProfessionGuides"
$TocPath  = Join-Path $AddonDir "ForeverProfessionGuides.toc"
$DistDir  = Join-Path $RepoRoot "dist"

if (-not (Test-Path $TocPath)) {
    Write-Error "TOC not found: $TocPath"
}

if ([string]::IsNullOrWhiteSpace($Version)) {
    $verLine = Get-Content $TocPath | Where-Object { $_ -match '^##\s*Version:\s*(.+)$' } | Select-Object -First 1
    if ($verLine -match '^##\s*Version:\s*(.+)$') {
        $Version = $Matches[1].Trim()
    } else {
        $Version = "0.1.0"
    }
}

$VersionTag = if ($Version.StartsWith("v")) { $Version } else { "v$Version" }

if (-not (Test-Path $DistDir)) {
    New-Item -ItemType Directory -Path $DistDir -Force | Out-Null
}

$ZipPath = Join-Path $DistDir "ForeverProfessionGuides-$VersionTag.zip"
if (Test-Path $ZipPath) {
    Remove-Item -Path $ZipPath -Force
}

Compress-Archive -Path $AddonDir -DestinationPath $ZipPath -CompressionLevel Optimal
Write-Host "Created release archive: $ZipPath" -ForegroundColor Green

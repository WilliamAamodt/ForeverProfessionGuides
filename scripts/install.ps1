<#
.SYNOPSIS
    Installs or links ForeverProfessionGuides into World of Warcraft: Forever (_forever_).
.PARAMETER WowForeverPath
    Path to the _forever_ client directory. Defaults to D:\Program Files (x86)\Battle.net\World of Warcraft\_forever_
.PARAMETER Mode
    Copy (default) or Junction (live link to repo folder for instant reload during development).
#>
param(
    [string]$WowForeverPath = "D:\Program Files (x86)\Battle.net\World of Warcraft\_forever_",
    [ValidateSet("Copy", "Junction")]
    [string]$Mode = "Copy"
)

$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$SourceAddon = Join-Path $RepoRoot "ForeverProfessionGuides"
$AddOnsDir = Join-Path $WowForeverPath "Interface\AddOns"
$TargetAddon = Join-Path $AddOnsDir "ForeverProfessionGuides"

if (-not (Test-Path $SourceAddon)) {
    Write-Error "Source AddOn directory not found: $SourceAddon"
}

if (-not (Test-Path $WowForeverPath)) {
    Write-Error "WoW: Forever path not found: $WowForeverPath"
}

if (-not (Test-Path $AddOnsDir)) {
    New-Item -ItemType Directory -Path $AddOnsDir -Force | Out-Null
}

if (Test-Path $TargetAddon) {
    $item = Get-Item $TargetAddon -Force
    if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
        cmd /c rmdir "`"$TargetAddon`"" | Out-Null
    } else {
        Remove-Item -Path $TargetAddon -Recurse -Force
    }
}

if ($Mode -eq "Junction") {
    New-Item -ItemType Junction -Path $TargetAddon -Target $SourceAddon | Out-Null
    Write-Host "Linked (Junction): $TargetAddon -> $SourceAddon" -ForegroundColor Green
} else {
    Copy-Item -Path $SourceAddon -Destination $TargetAddon -Recurse -Force
    Write-Host "Copied AddOn to: $TargetAddon" -ForegroundColor Green
}

Write-Host "Done! Launch WoW: Forever or run /reload in-game, then test with /fpg." -ForegroundColor Cyan

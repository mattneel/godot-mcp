param(
    [string]$Version = "4.6.1",
    [string]$Flavor = "stable",
    [switch]$Force,
    [switch]$Launch
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-RepoRoot {
    return (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
}

function Get-GodotDownloadUrl {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Version,
        [Parameter(Mandatory = $true)]
        [string]$Flavor
    )

    return "https://downloads.godotengine.org/?flavor=$Flavor&platform=windows.64&slug=win64.exe.zip&version=$Version"
}

function Get-GodotArchiveName {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Version,
        [Parameter(Mandatory = $true)]
        [string]$Flavor
    )

    return "Godot_v$Version-$Flavor" + "_win64.exe.zip"
}

function Find-GodotExecutable {
    param(
        [Parameter(Mandatory = $true)]
        [string]$InstallDir
    )

    $candidates = Get-ChildItem -Path $InstallDir -Filter "Godot_v*_win64.exe" -File -Recurse |
        Sort-Object FullName

    if (-not $candidates) {
        throw "Could not find a Godot editor executable under '$InstallDir'."
    }

    return $candidates[0].FullName
}

$repoRoot = Get-RepoRoot
$releaseTag = "$Version-$Flavor"
$archiveName = Get-GodotArchiveName -Version $Version -Flavor $Flavor
$downloadUrl = Get-GodotDownloadUrl -Version $Version -Flavor $Flavor

$downloadsDir = Join-Path $repoRoot "tools\downloads"
$installDir = Join-Path $repoRoot "tools\godot\$releaseTag"
$archivePath = Join-Path $downloadsDir $archiveName
$extractDir = "$installDir.extracting"

New-Item -ItemType Directory -Force -Path $downloadsDir | Out-Null
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $installDir) | Out-Null

if ($Force -and (Test-Path $installDir)) {
    Remove-Item -Path $installDir -Recurse -Force
}

$needsInstall = $Force -or -not (Test-Path $installDir)

if ($needsInstall) {
    Write-Host "Downloading Godot $releaseTag from $downloadUrl"
    Invoke-WebRequest -Uri $downloadUrl -OutFile $archivePath

    if (Test-Path $extractDir) {
        Remove-Item -Path $extractDir -Recurse -Force
    }

    New-Item -ItemType Directory -Force -Path $extractDir | Out-Null
    Expand-Archive -LiteralPath $archivePath -DestinationPath $extractDir -Force

    if (Test-Path $installDir) {
        Remove-Item -Path $installDir -Recurse -Force
    }

    Move-Item -Path $extractDir -Destination $installDir
}

$godotExe = Find-GodotExecutable -InstallDir $installDir
Write-Output $godotExe

if ($Launch) {
    & $godotExe
}

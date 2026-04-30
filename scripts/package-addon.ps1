param(
    [string]$OutputPath = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-RepoRoot {
    return (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
}

function Assert-ChildPath {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $true)]
        [string]$Parent
    )

    $resolvedPath = [System.IO.Path]::GetFullPath($Path)
    $resolvedParent = [System.IO.Path]::GetFullPath($Parent)
    if (-not $resolvedPath.StartsWith($resolvedParent, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to operate outside '$resolvedParent': $resolvedPath"
    }
}

$repoRoot = Get-RepoRoot
$addonSource = Join-Path (Join-Path $repoRoot "addons") "godot_mcp"
$distDir = Join-Path $repoRoot "dist"
$stagingRoot = Join-Path $distDir "godot_mcp_addon"
$stagingAddonParent = Join-Path $stagingRoot "addons"
$stagingAddon = Join-Path $stagingAddonParent "godot_mcp"

if (-not (Test-Path (Join-Path $addonSource "plugin.cfg"))) {
    throw "Could not find addon at '$addonSource'."
}

if (-not $OutputPath) {
    $OutputPath = Join-Path $distDir "godot_mcp_addon.zip"
}
elseif (-not [System.IO.Path]::IsPathRooted($OutputPath)) {
    $OutputPath = Join-Path $repoRoot $OutputPath
}

New-Item -ItemType Directory -Force -Path $distDir | Out-Null

if (Test-Path $stagingRoot) {
    Assert-ChildPath -Path $stagingRoot -Parent $distDir
    Remove-Item -LiteralPath $stagingRoot -Recurse -Force
}

New-Item -ItemType Directory -Force -Path $stagingAddonParent | Out-Null
Copy-Item -LiteralPath $addonSource -Destination $stagingAddon -Recurse

if (Test-Path $OutputPath) {
    Assert-ChildPath -Path $OutputPath -Parent $repoRoot
    Remove-Item -LiteralPath $OutputPath -Force
}

Compress-Archive -LiteralPath (Join-Path $stagingRoot "addons") -DestinationPath $OutputPath

Assert-ChildPath -Path $stagingRoot -Parent $distDir
Remove-Item -LiteralPath $stagingRoot -Recurse -Force

Write-Output $OutputPath

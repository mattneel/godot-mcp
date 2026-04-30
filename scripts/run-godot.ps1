param(
    [string]$GodotVersion = "4.6.1",
    [string]$GodotFlavor = "stable",
    [string]$ProjectPath = "",
    [switch]$ForceBootstrap,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$GodotArgs
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$bootstrapScript = Join-Path $PSScriptRoot "bootstrap-godot.ps1"
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$resolvedProjectPath = if ($ProjectPath) {
    if ([System.IO.Path]::IsPathRooted($ProjectPath)) {
        $ProjectPath
    }
    else {
        Join-Path $repoRoot $ProjectPath
    }
}
else {
    $repoRoot
}

$godotExe = & $bootstrapScript -Version $GodotVersion -Flavor $GodotFlavor -Force:$ForceBootstrap

if ($GodotArgs) {
    & $godotExe @GodotArgs
}
else {
    & $godotExe --editor --path $resolvedProjectPath
}

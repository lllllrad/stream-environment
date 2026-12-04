[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$WarudoDataDirectory,
    [string]$PrivateSourceDataDirectory
)

$ErrorActionPreference = 'Stop'
$destination = (Resolve-Path -LiteralPath $WarudoDataDirectory).ProviderPath
if (-not (Test-Path -LiteralPath (Join-Path $destination 'Scenes') -PathType Container) -or
    -not (Test-Path -LiteralPath (Join-Path $destination 'Playground') -PathType Container)) {
    throw 'Select the StreamingAssets directory shown by Warudo under Menu > Open data folder.'
}

$package = Join-Path $PSScriptRoot 'data'
$scenePath = 'Scenes/StreamEnvironment.json'
$files = [ordered]@{}
foreach ($relativePath in @(
    'Playground/MidiApiLeapMotionGate.cs',
    'Blueprints/Face Tracking - iFacialMocap.json',
    'Blueprints/Pose Tracking - Leap Motion.json',
    'PendulumPhysicsProfiles/PENDULUM_PHYSICS_FACE_TRACKING_LEGS_ADAPTIVE.json'
)) {
    $files[$relativePath] = [IO.File]::ReadAllBytes((Join-Path $package $relativePath))
}

if ($PrivateSourceDataDirectory) {
    $privateDirectory = (Resolve-Path -LiteralPath $PrivateSourceDataDirectory).ProviderPath
    $privateScene = [IO.File]::ReadAllText((Join-Path $privateDirectory 'Scenes/DefaultScene.json')) | ConvertFrom-Json
    $scene = [IO.File]::ReadAllText((Join-Path $package $scenePath)) | ConvertFrom-Json
    $character = $scene.assets | Where-Object typeId -eq '726ab674-a550-474e-8b92-66526a5ad55e'
    $originalCharacter = $privateScene.assets | Where-Object id -eq $character.id
    $face = $scene.graphs | Where-Object name -eq 'Face Tracking - iFacialMocap'
    $originalFace = $privateScene.graphs | Where-Object id -eq $face.id
    $profileNode = $face.nodes.PSObject.Properties | Where-Object { $_.Value.dataInputs.Profile }
    if (-not $originalCharacter -or -not $originalFace -or -not $profileNode) {
        throw 'The private scene must be the original DefaultScene.json for this snapshot.'
    }

    $modelValue = $originalCharacter.dataInputs.Source.value
    $profileValue = $originalFace.nodes.($profileNode.Name).dataInputs.Profile.value
    if (-not $modelValue -or -not $profileValue) {
        throw 'The private scene must contain the original model and lip-sync profile references.'
    }
    $modelUri = ConvertFrom-Json -InputObject $modelValue
    $profileUri = ConvertFrom-Json -InputObject $profileValue
    if ($modelUri -notmatch '^character://data/(Characters/[^/:\\]+\.(?:vrm|warudo))$') {
        throw 'Expected a local .vrm or .warudo file under Characters.'
    }
    $modelPath = $Matches[1]
    if ($profileUri -notmatch '^lip-sync-profile://data/(LipSyncProfiles/[^/:\\]+\.json)$') {
        throw 'Expected a local .json file under LipSyncProfiles.'
    }
    $profilePath = $Matches[1]
    $files[$modelPath] = [IO.File]::ReadAllBytes((Join-Path $privateDirectory $modelPath))
    $files[$profilePath] = [IO.File]::ReadAllBytes((Join-Path $privateDirectory $profilePath))
    $character.dataInputs.Source.value = $modelValue
    $character.dataInputs.Meshes.value = $originalCharacter.dataInputs.Meshes.value
    $profileNode.Value.dataInputs.Profile.value = $profileValue
    $scenePath = 'Scenes/StreamEnvironment.private.json'
    $files[$scenePath] = [Text.Encoding]::UTF8.GetBytes(($scene | ConvertTo-Json -Depth 100) + [Environment]::NewLine)
} else {
    $files[$scenePath] = [IO.File]::ReadAllBytes((Join-Path $package $scenePath))
}

# Check all conflicts before writing any files. Matching files make reruns safe.
$pending = foreach ($entry in $files.GetEnumerator()) {
    $target = Join-Path $destination $entry.Key
    if (Test-Path -LiteralPath $target) {
        $hash = [Security.Cryptography.SHA256]::Create()
        try {
            $expected = [BitConverter]::ToString($hash.ComputeHash([byte[]]$entry.Value)).Replace('-', '')
        } finally {
            $hash.Dispose()
        }
        if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $expected) {
            throw "A different file already exists at '$target'. Back it up and move it before retrying."
        }
    } else {
        $entry
    }
}

foreach ($entry in $pending) {
    $target = Join-Path $destination $entry.Key
    if ($PSCmdlet.ShouldProcess($target, 'Install Warudo file')) {
        $parent = Split-Path -Parent $target
        [IO.Directory]::CreateDirectory($parent) | Out-Null
        $temporary = Join-Path $parent ([IO.Path]::GetRandomFileName())
        try {
            [IO.File]::WriteAllBytes($temporary, $entry.Value)
            [IO.File]::Move($temporary, $target)
        } finally {
            [IO.File]::Delete($temporary)
        }
    }
}

if (-not $WhatIfPreference) {
    Write-Output "Open '$scenePath' from Warudo's Menu > Open Scene."
}

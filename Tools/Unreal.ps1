[CmdletBinding()]
param(
    [ValidateSet('Doctor','Build','MovementCheck','PlayMovementCheck','ImportTavern','PlayTavern','ImportCity','PlayCity')]
    [string]$Action = 'Doctor',
    [string]$EngineRoot
)

$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../OFilhoDePaimon.uproject')).Path
$descriptor = Get-Content -LiteralPath $project -Raw -Encoding UTF8 | ConvertFrom-Json
$association = $descriptor.EngineAssociation
if (-not $EngineRoot) {
    $manifest = Join-Path $env:ProgramData 'Epic/UnrealEngineLauncher/LauncherInstalled.dat'
    if (Test-Path -LiteralPath $manifest) {
        $installation = (Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json).InstallationList |
            Where-Object AppName -eq "UE_$association" | Select-Object -First 1
        if ($installation) { $EngineRoot = $installation.InstallLocation }
    }
    if (-not $EngineRoot) { $EngineRoot = Join-Path $env:ProgramFiles "Epic Games/UE_$association" }
}
$editor = Join-Path $EngineRoot 'Engine/Binaries/Win64/UnrealEditor.exe'
$build = Join-Path $EngineRoot 'Engine/Build/BatchFiles/Build.bat'
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
$sdkInclude = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits/10/Include'
$sdkVersions = @(Get-ChildItem -LiteralPath $sdkInclude -Directory -ErrorAction SilentlyContinue |
    Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'um/Windows.h') } |
    Select-Object -ExpandProperty Name)
$msvc = if (Test-Path -LiteralPath $vswhere) {
    & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
}
$paper = Join-Path $EngineRoot 'Engine/Plugins/2D/Paper2D/Paper2D.uplugin'
$editorInstalled = Test-Path -LiteralPath $editor
if ($Action -eq 'Doctor') {
    $drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($project))
    [pscustomobject]@{
        Project = $project
        Engine = $association
        EditorAvailable = $editorInstalled
        MSVC = if ($msvc) { $msvc } else { 'absent' }
        WindowsSDK = if ($sdkVersions) { $sdkVersions -join ', ' } else { 'absent' }
        Paper2DInstalled = Test-Path -LiteralPath $paper
        FreeGiB = [math]::Round($drive.AvailableFreeSpace / 1GB, 1)
    }
    return
}

if (-not $editorInstalled -or -not (Test-Path -LiteralPath $build)) {
    throw "Unreal Engine $association not found at $EngineRoot."
}
if (-not $msvc -or -not $sdkVersions) { throw 'MSVC x64 and a Windows SDK are required for the C++ target.' }
if ($Action -eq 'Build') {
    & $build OFilhoDePaimonEditor Win64 Development "-Project=$project" -WaitMutex
    exit $LASTEXITCODE
}

if ($Action -in @('MovementCheck','ImportTavern','ImportCity')) {
    $filename = if ($Action -in @('ImportTavern','ImportCity')) { 'import_tavern.py' } else { 'bootstrap_movement_check.py' }
    if ($Action -eq 'ImportCity') { $env:CAL_BUILD_CITY = '1' }
    $script = Join-Path $PSScriptRoot $filename
    $editorCmd = Join-Path $EngineRoot 'Engine/Binaries/Win64/UnrealEditor-Cmd.exe'
    & $editorCmd $project "-ExecutePythonScript=$script" -Unattended -NoSplash -stdout
    exit $LASTEXITCODE
}

$map = if ($Action -eq 'PlayCity') { '/Game/BecoDaCal/Maps/L_BecoDaCal' } elseif ($Action -eq 'PlayTavern') { '/Game/BecoDaCal/Maps/L_TavernReview' } else { '/Game/Development/L_MovementCheck' }
& $editor $project $map -game -log
exit $LASTEXITCODE

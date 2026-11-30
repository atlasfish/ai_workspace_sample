param(
    [string]$ConfigPath = (Join-Path $PSScriptRoot '..\config\emulator.config.json'),
    [switch]$Headless,
    [switch]$NoAudio
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'emulator-common.ps1')
$config = Read-EmulatorConfig $ConfigPath
$emulatorPath = Join-Path $config.local.sdkDirectory 'emulator\emulator.exe'
$imageDirectory = Join-Path $config.local.emulatorDirectory 'emulator-image'
foreach ($name in @('system.img', 'vendor.img', 'ramdisk.img', 'kernel-ranchu')) {
    if (-not (Test-Path -LiteralPath (Join-Path $imageDirectory $name))) {
        throw "Missing $name. Run update-emulator.cmd first."
    }
}
Initialize-EmulatorAvd $config
$logDirectory = New-EmulatorRunDirectory $config 'start'
$launchArgs = @('-avd', $config.avd.name, '-port', $config.avd.port,
    '-memory', $config.avd.memoryMb, '-cores', $config.avd.cores,
    '-gpu', $config.avd.gpu, '-no-snapshot')
if ($NoAudio -or $Headless) { $launchArgs += '-no-audio' }
if ($Headless) { $launchArgs += '-no-window' }
$windowStyle = if ($Headless) { 'Hidden' } else { 'Normal' }
$process = Start-Process -FilePath $emulatorPath -ArgumentList $launchArgs -WindowStyle $windowStyle `
    -RedirectStandardOutput (Join-Path $logDirectory 'stdout.log') `
    -RedirectStandardError (Join-Path $logDirectory 'stderr.log') -PassThru
$process.Id | Set-Content -LiteralPath (Join-Path $config.local.emulatorDirectory 'emulator.pid')
Write-Host "AVD: $($config.avd.name); ADB: emulator-$($config.avd.port); PID: $($process.Id)"
Write-Host "Images: $imageDirectory"
Write-Host "Logs: $logDirectory"

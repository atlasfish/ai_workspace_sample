param(
    [string]$ConfigPath = (Join-Path $PSScriptRoot '..\config\emulator.config.json'),
    [switch]$DryRun,
    [string]$RemoteProductDirectory
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'emulator-common.ps1')
$config = Read-EmulatorConfig $ConfigPath
$logDirectory = New-EmulatorRunDirectory $config 'update'
. (Join-Path $PSScriptRoot 'emulator-ssh.ps1')
$session = $null

Start-Transcript -LiteralPath (Join-Path $logDirectory 'sync.log') | Out-Null
try {
    $session = Open-EmulatorSsh $config
    if (-not $DryRun) { Stop-ConfiguredEmulator $config }
    $imageDirectory = Join-Path $config.local.emulatorDirectory 'emulator-image'
    New-Item -ItemType Directory -Path $imageDirectory -Force | Out-Null
    $remoteBase = if ($RemoteProductDirectory) { $RemoteProductDirectory.TrimEnd('/') } else { $config.server.buildDirectory.TrimEnd('/') }
    $index = 0
    foreach ($file in $config.files) {
        $index++
        $remotePath = $remoteBase + '/' + $file.remote
        $destination = Get-CygwinPath (Join-Path $imageDirectory $file.local)
        $source = '{0}@{1}:{2}' -f $config.server.user, $config.server.host, $remotePath
        Write-Host "`n[$index/$($config.files.Count)] $($file.local): content check / delta sync"
        Write-Progress -Activity 'Updating emulator images' -Status ($file.local + ': content check / delta sync') -PercentComplete (($index - 1) * 100 / $config.files.Count)
        $rsyncArgs = @('-rtz', '--checksum', '--partial-dir=.rsync-partial', '--no-whole-file', '--protect-args',
            '--info=progress2', '--stats', '--human-readable')
        if ($DryRun) { $rsyncArgs += '--dry-run' }
        $rsyncArgs += @('--', $source, $destination)
        Invoke-EmulatorRsync $session $rsyncArgs
    }
    if (-not $DryRun) {
        $properties = @('Pkg.Desc=ARC Android Automotive', 'Pkg.Revision=1',
            "AndroidVersion.ApiLevel=$($config.avd.apiLevel)", 'SystemImage.Abi=x86_64',
            'SystemImage.TagId=android-automotive', 'SystemImage.TagDisplay=ARC Automotive')
        [IO.File]::WriteAllLines((Join-Path $imageDirectory 'source.properties'), $properties, [Text.UTF8Encoding]::new($false))
        Initialize-EmulatorAvd $config
        if ($config.local.compressReadOnlyImages) {
            foreach ($name in @('system.img', 'vendor.img', 'kernel-ranchu')) {
                $path = Join-Path $imageDirectory $name
                if (Test-Path -LiteralPath $path) {
                    & compact.exe /C /I /EXE:LZX $path
                    if ($LASTEXITCODE -ne 0) { throw "Image compression failed: $name" }
                }
            }
        }
    }
    [pscustomobject]@{
        finishedAt = (Get-Date).ToString('o')
        dryRun = [bool]$DryRun
        runtimeDirectory = $config.runtime.directory
        server = $config.server.host
        buildDirectory = $remoteBase
        imageDirectory = $imageDirectory
        files = $config.files
    } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $logDirectory 'result.json') -Encoding UTF8
    Write-Host "`nCompleted. Logs: $logDirectory"
} finally {
    Write-Progress -Activity 'Updating emulator images' -Completed
    Close-EmulatorSsh $session
    Stop-Transcript | Out-Null
}

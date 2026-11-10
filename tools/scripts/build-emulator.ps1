param(
    [string]$ConfigPath = (Join-Path $PSScriptRoot '..\config\emulator.config.json'),
    [ValidateSet('Start', 'Status', 'Log')][string]$Action = 'Start'
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'emulator-common.ps1')
. (Join-Path $PSScriptRoot 'emulator-ssh.ps1')
$config = Read-EmulatorConfig $ConfigPath
$logDirectory = New-EmulatorRunDirectory $config ('build-' + $Action.ToLowerInvariant())
$session = $null
Start-Transcript -LiteralPath (Join-Path $logDirectory 'build-control.log') | Out-Null
try {
    $session = Open-EmulatorSsh $config
    $runner = $config.build.stateDirectory.TrimEnd('/') + '/remote-build.sh'
    $quotedRunner = Quote-SshArgument $runner
    $buildArgs = (@($config.build.sourceDirectory, $config.build.target, [string]$config.build.jobs,
        $config.build.stateDirectory) | ForEach-Object { Quote-SshArgument $_ }) -join ' '
    $statusCommand = "if test -f $quotedRunner; then bash $quotedRunner status $buildArgs; else echo state=idle; fi"
    if ($Action -eq 'Status') {
        Invoke-EmulatorSsh $session $statusCommand
    } elseif ($Action -eq 'Log') {
        Invoke-EmulatorSsh $session "if test -f $quotedRunner; then bash $quotedRunner log $buildArgs; else echo state=idle; fi"
    } else {
        $status = @(Invoke-EmulatorSsh $session $statusCommand)
        if ($status -contains 'state=running') {
            $status
        } else {
            Invoke-EmulatorSsh $session ('mkdir -p -- ' + (Quote-SshArgument $config.build.stateDirectory))
            $destination = '{0}@{1}:{2}' -f $config.server.user, $config.server.host, $runner
            Invoke-EmulatorRsync $session @('-tz', '--checksum', '--protect-args', '--',
                (Get-CygwinPath (Join-Path $PSScriptRoot 'remote-build.sh')), $destination)
            Invoke-EmulatorSsh $session "bash $quotedRunner start $buildArgs"
        }
    }
    Write-Host "Control log: $logDirectory"
} finally {
    Close-EmulatorSsh $session
    Stop-Transcript | Out-Null
}

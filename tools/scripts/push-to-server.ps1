param(
    [string]$ConfigPath = (Join-Path $PSScriptRoot '..\config\emulator.config.json'),
    [string]$IndexPath = (Join-Path $PSScriptRoot '..\..\repos\index.md'),
    [string]$Repo,
    [string]$LocalPath,
    [string]$RemotePath,
    [switch]$DryRun,
    [switch]$AllowDirty
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'emulator-common.ps1')
. (Join-Path $PSScriptRoot 'emulator-ssh.ps1')

$workspaceRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))

function Clean-TableCell {
    param([string]$Value)
    if ($null -eq $Value) { return '' }
    $trimmed = $Value.Trim()
    if ($trimmed.StartsWith('`') -and $trimmed.EndsWith('`') -and $trimmed.Length -ge 2) {
        $trimmed = $trimmed.Substring(1, $trimmed.Length - 2).Trim()
    }
    $trimmed
}

function Read-RepoMappings {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        return @()
    }
    $lines = [IO.File]::ReadAllLines($Path, [Text.UTF8Encoding]::new($false))
    $entries = @()
    $headerParsed = $false
    foreach ($line in $lines) {
        $trimmed = $line.Trim()
        if (-not $trimmed.StartsWith('|') -or -not $trimmed.EndsWith('|')) { continue }
        $cells = $trimmed.Substring(1, $trimmed.Length - 2).Split('|') | ForEach-Object { Clean-TableCell $_ }
        if ($cells.Count -lt 3) { continue }
        if ($cells[0] -match '^[-:\s]+$' -and $cells[1] -match '^[-:\s]+$') {
            $headerParsed = $true
            continue
        }
        if (-not $headerParsed) { continue }
        $localCell = $cells[1]
        $remoteCell = $cells[2]
        if (-not $localCell -or -not $remoteCell) { continue }
        $entries += [pscustomobject]@{
            role       = $cells[0]
            localPath  = $localCell
            remoteRepo = $remoteCell
            branch     = if ($cells.Count -ge 4) { $cells[3] } else { '' }
            note       = if ($cells.Count -ge 5) { $cells[4] } else { '' }
        }
    }
    return $entries
}

function Resolve-LocalRepoDirectory {
    param([string]$Value)
    $normalized = $Value.Replace('/', '\').TrimStart('\')
    if ([IO.Path]::IsPathRooted($Value)) {
        return [IO.Path]::GetFullPath($Value)
    }
    $fromWorkspace = [IO.Path]::GetFullPath((Join-Path $workspaceRoot $normalized))
    if (Test-Path -LiteralPath $fromWorkspace) { return $fromWorkspace }
    $fromRepos = [IO.Path]::GetFullPath((Join-Path (Join-Path $workspaceRoot 'repos') $normalized))
    return $fromRepos
}

function Resolve-RemoteTargetDirectory {
    param([string]$RemoteValue, [string]$SourceRoot)
    $clean = $RemoteValue.Trim()
    if ($clean -match '^[a-zA-Z]+://') {
        throw "Remote path '$clean' in repos/index.md is a URL rather than a server path. Provide -RemotePath or set the server-relative path in repos/index.md."
    }
    $clean = $clean.Replace('\', '/')
    if ($clean.StartsWith('/')) {
        return $clean.TrimEnd('/')
    }
    return ($SourceRoot.TrimEnd('/') + '/' + $clean.TrimStart('/')).TrimEnd('/')
}

$config = Read-EmulatorConfig $ConfigPath
$targets = @()

if ($LocalPath -or $RemotePath) {
    if (-not ($LocalPath -and $RemotePath)) {
        throw 'Specify both -LocalPath and -RemotePath when using explicit path mode.'
    }
    $targets += [pscustomobject]@{
        role       = 'explicit'
        localPath  = $LocalPath
        remoteRepo = $RemotePath
        branch     = ''
        note       = 'Explicit command-line target'
    }
} else {
    $mappings = @(Read-RepoMappings $IndexPath)
    if ($mappings.Count -eq 0) {
        throw "No repository mappings found in $IndexPath. Register the repository in repos/index.md or specify -LocalPath and -RemotePath."
    }
    if ($Repo) {
        $needle = $Repo.Replace('\', '/').Trim('/')
        $targets = @($mappings | Where-Object {
            $localNorm = $_.localPath.Replace('\', '/').Trim('/')
            $remoteNorm = $_.remoteRepo.Replace('\', '/').Trim('/')
            $_.role -eq $Repo -or
            $localNorm -eq $needle -or
            $localNorm -eq ("repos/$needle") -or
            $remoteNorm -eq $needle -or
            (Split-Path -Leaf $localNorm) -eq $needle
        })
        if ($targets.Count -eq 0) {
            throw "No repository matching '$Repo' found in $IndexPath."
        }
    } else {
        $targets = $mappings
    }
}

$runsRoot = Join-Path $workspaceRoot 'artifacts\runs'
New-Item -ItemType Directory -Path $runsRoot -Force | Out-Null
$logDirectory = Join-Path $runsRoot ((Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '-push-to-server')
New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null

$session = $null
Start-Transcript -LiteralPath (Join-Path $logDirectory 'push.log') | Out-Null
try {
    $prepared = @()
    foreach ($item in $targets) {
        $localFull = Resolve-LocalRepoDirectory $item.localPath
        if (-not (Test-Path -LiteralPath $localFull -PathType Container)) {
            throw "Local repository directory does not exist: $localFull"
        }
        $gitMarker = Join-Path $localFull '.git'
        $headCommit = $null
        if (Test-Path -LiteralPath $gitMarker) {
            $statusLines = @(git -C $localFull status --porcelain)
            if ($LASTEXITCODE -ne 0) {
                throw "Failed to inspect git status in $localFull"
            }
            if (-not $AllowDirty -and -not $DryRun -and $statusLines.Count -gt 0) {
                throw "Uncommitted changes detected in $localFull. Commit your changes first (per AGENTS.md workflow) or pass -AllowDirty / -DryRun."
            }
            $headCommit = (git -C $localFull rev-parse --short HEAD 2>$null | Out-String).Trim()
        }
        $remoteFull = Resolve-RemoteTargetDirectory $item.remoteRepo $config.build.sourceDirectory
        $prepared += [pscustomobject]@{
            role       = $item.role
            localPath  = $localFull
            remotePath = $remoteFull
            branch     = $item.branch
            headCommit = $headCommit
        }
    }

    $session = Open-EmulatorSsh $config
    $index = 0
    foreach ($entry in $prepared) {
        $index++
        Write-Host "`n[$index/$($prepared.Count)] Pushing $($entry.localPath) -> $($config.server.user)@$($config.server.host):$($entry.remotePath)"
        if ($entry.headCommit) {
            Write-Host "Local HEAD commit: $($entry.headCommit)"
        }
        $quotedRemote = Quote-SshArgument $entry.remotePath
        Invoke-EmulatorSsh $session "test -d $quotedRemote"
        $sourceCygwin = (Get-CygwinPath $entry.localPath).TrimEnd('/') + '/'
        $destSpec = '{0}@{1}:{2}/' -f $config.server.user, $config.server.host, $entry.remotePath.TrimEnd('/')
        $rsyncArgs = @(
            '-rltDzv',
            '--no-perms',
            '--chmod=Fugo-x',
            '--checksum',
            '--delete',
            '--exclude=.git',
            '--exclude=.git/',
            '--protect-args',
            '--stats',
            '--human-readable'
        )
        if ($DryRun) { $rsyncArgs += '--dry-run' }
        $rsyncArgs += @('--', $sourceCygwin, $destSpec)
        Invoke-EmulatorRsync $session $rsyncArgs
    }

    [pscustomobject]@{
        finishedAt      = (Get-Date).ToString('o')
        dryRun          = [bool]$DryRun
        allowDirty      = [bool]$AllowDirty
        server          = $config.server.host
        sourceDirectory = $config.build.sourceDirectory
        repositories    = $prepared
    } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $logDirectory 'result.json') -Encoding UTF8
    Write-Host "`nPush completed. Logs: $logDirectory"
} finally {
    Close-EmulatorSsh $session
    Stop-Transcript | Out-Null
}

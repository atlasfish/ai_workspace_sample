function Get-CygwinPath {
    param([string]$Path)
    $full = [IO.Path]::GetFullPath($Path)
    if ($full -match '^([A-Za-z]):[\\/](.*)$') {
        return '/cygdrive/' + $Matches[1].ToLowerInvariant() + '/' + $Matches[2].Replace('\', '/')
    }
    $full.Replace('\', '/')
}

function Quote-SshArgument {
    param([string]$Value)
    $quote = [string][char]39
    $quote + $Value.Replace($quote, $quote + '"' + $quote + '"' + $quote) + $quote
}

function Open-EmulatorSsh {
    param($Config)
    $rsyncPath = Join-Path $Config.runtime.directory 'bin/rsync.exe'
    $sshPath = Join-Path $Config.runtime.directory 'bin/ssh.exe'
    $keyAuthentication = $Config.ssh.authentication -eq 'sshkey'
    $previousEnvironment = @{}
    foreach ($name in @('ARC_EMULATOR_SSH_PASSWORD', 'SSH_ASKPASS', 'SSH_ASKPASS_REQUIRE', 'DISPLAY')) {
        $previousEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
    }
    $session = [pscustomobject]@{Config=$Config; RsyncPath=$rsyncPath; SshPath=$sshPath; SshArgs=@(); SshCommand=''; PreviousEnvironment=$previousEnvironment}
    try {
        foreach ($program in @($rsyncPath, $sshPath)) {
            if (-not (Test-Path -LiteralPath $program)) { throw "Missing Windows runtime: $program" }
        }
        $knownHostsDirectory = Split-Path -Parent $config.ssh.knownHostsFile
        New-Item -ItemType Directory -Path $knownHostsDirectory -Force | Out-Null
        $knownHostsPath = Get-CygwinPath $config.ssh.knownHostsFile
        $sshArgs = @('-p', [string]$config.server.port, '-o', 'LogLevel=ERROR',
            '-o', 'StrictHostKeyChecking=accept-new',
            '-o', ('UserKnownHostsFile=' + $knownHostsPath),
            '-o', 'ConnectTimeout=15')
        if ($config.ssh.authentication -eq 'password') {
            $password = $config.ssh.password
            if (-not $password) { $password = $previousEnvironment['ARC_EMULATOR_SSH_PASSWORD'] }
            if (-not $password) {
                $secure = Read-Host "SSH password for $($config.server.user)@$($config.server.host)" -AsSecureString
                $password = [Net.NetworkCredential]::new('', $secure).Password
            }
            $env:ARC_EMULATOR_SSH_PASSWORD = $password
            $password = $null
            $env:SSH_ASKPASS = Get-CygwinPath $config.runtime.askpassExecutable
            $env:SSH_ASKPASS_REQUIRE = 'force'
            $env:DISPLAY = 'arc-emulator'
            $sshArgs += @('-o', 'PreferredAuthentications=password,keyboard-interactive', '-o', 'PubkeyAuthentication=no',
                '-o', 'NumberOfPasswordPrompts=1')
        } else {
            $systemConfig = Join-Path $env:USERPROFILE '.ssh\config'
            if (Test-Path -LiteralPath $systemConfig) {
                $sshArgs += @('-F', (Get-CygwinPath $systemConfig))
            }
            $sshArgs += @('-o', 'PreferredAuthentications=publickey', '-o', 'PasswordAuthentication=no',
                '-o', 'KbdInteractiveAuthentication=no')
            $sshDirectory = Join-Path $env:USERPROFILE '.ssh'
            $keyPaths = @(
                foreach ($name in @('id_ed25519', 'id_ecdsa', 'id_rsa', 'id_ed25519_sk', 'id_ecdsa_sk')) {
                    Join-Path $sshDirectory $name
                }
                Get-ChildItem -LiteralPath $sshDirectory -Filter '*.pub' -File -ErrorAction SilentlyContinue |
                    ForEach-Object { $_.FullName.Substring(0, $_.FullName.Length - 4) }
            )
            foreach ($keyPath in ($keyPaths | Sort-Object -Unique)) {
                if (Test-Path -LiteralPath $keyPath -PathType Leaf) {
                    $sshArgs += @('-i', (Get-CygwinPath $keyPath))
                }
            }
        }
        $sshCommand = (@((Get-CygwinPath $sshPath)) + $sshArgs | ForEach-Object { Quote-SshArgument $_ }) -join ' '
        $session.SshArgs = $sshArgs
        $session.SshCommand = $sshCommand
        if ($keyAuthentication) {
            try { Invoke-EmulatorSsh $session 'true' } catch {
                throw "System SSH key connection check failed. Check your user SSH config and keys. $($_.Exception.Message)"
            }
        }
        return $session
    } catch {
        Close-EmulatorSsh $session
        throw
    }
}

function Close-EmulatorSsh {
    param($Session)
    if ($null -eq $Session) { return }
    foreach ($name in $Session.PreviousEnvironment.Keys) {
        if ($null -eq $Session.PreviousEnvironment[$name]) {
            Remove-Item -LiteralPath "Env:$name" -ErrorAction SilentlyContinue
        } else {
            [Environment]::SetEnvironmentVariable($name, $Session.PreviousEnvironment[$name], 'Process')
        }
    }
}

function Invoke-EmulatorSsh {
    param($Session, [string]$Command)
    $Command = $Command.Replace("`r`n", "`n")
    $nativeArgs = @($Session.SshArgs) + @(("{0}@{1}" -f $Session.Config.server.user, $Session.Config.server.host), $Command)
    $savedErrorAction = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $Session.SshPath @nativeArgs
        $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = $savedErrorAction }
    if ($code -ne 0) { throw "SSH failed, exit code $code." }
}

function Invoke-EmulatorRsync {
    param($Session, [string[]]$Arguments)
    $nativeArgs = @('-e', $Session.SshCommand) + $Arguments
    $savedErrorAction = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $Session.RsyncPath @nativeArgs
        $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = $savedErrorAction }
    if ($code -ne 0) { throw "rsync failed, exit code $code. Retry to continue." }
}

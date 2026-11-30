function Resolve-EmulatorPath {
    param([string]$Value, [string]$BaseDirectory)
    $expanded = [Environment]::ExpandEnvironmentVariables($Value)
    if (-not [IO.Path]::IsPathRooted($expanded)) { $expanded = Join-Path $BaseDirectory $expanded }
    [IO.Path]::GetFullPath($expanded)
}

function Read-EmulatorConfig {
    param([string]$Path)
    $fullPath = [IO.Path]::GetFullPath($Path)
    if (-not (Test-Path -LiteralPath $fullPath)) {
        throw "Create $fullPath from emulator.config.example.json and edit the settings."
    }
    $defaultsPath = Join-Path $PSScriptRoot '..\config\emulator.defaults.json'
    $config = Get-Content -LiteralPath $defaultsPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $settings = Get-Content -LiteralPath $fullPath -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($name in @('host', 'user', 'auth', 'buildDirectory')) {
        if (-not $settings.$name) { throw "Missing $name in $fullPath." }
    }
    if ($settings.auth -notin @('sshkey', 'password')) { throw 'auth must be sshkey or password.' }
    $config.server.host = $settings.host
    $config.server.user = $settings.user
    $config.ssh.authentication = $settings.auth
    if ($settings.auth -eq 'password' -and $settings.password) {
        $config.ssh | Add-Member -NotePropertyName 'password' -NotePropertyValue $settings.password
    }
    $config.build.sourceDirectory = $settings.buildDirectory.TrimEnd('/')
    $config.build.stateDirectory = $config.build.sourceDirectory + '/.arc-emulator-build'
    $product = $config.build.target -replace '-(userdebug|user|eng)$', ''
    $config.server.buildDirectory = $config.build.sourceDirectory + '/out/target/product/' + $product
    $baseDirectory = Split-Path -Parent $fullPath
    foreach ($name in @('emulatorDirectory', 'sdkDirectory', 'logDirectory')) {
        $config.local.$name = Resolve-EmulatorPath $config.local.$name $baseDirectory
    }
    $config.runtime.directory = Resolve-EmulatorPath $config.runtime.directory $baseDirectory
    $config.runtime.askpassExecutable = Resolve-EmulatorPath $config.runtime.askpassExecutable $baseDirectory
    $config.ssh.knownHostsFile = Resolve-EmulatorPath $config.ssh.knownHostsFile $baseDirectory
    $config
}

function New-EmulatorRunDirectory {
    param($Config, [string]$Operation)
    $path = Join-Path $Config.local.logDirectory ((Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '-' + $Operation)
    New-Item -ItemType Directory -Path $path -Force | Out-Null
    $path
}

function Set-EmulatorIni {
    param([string]$Path, [Collections.Specialized.OrderedDictionary]$Values)
    $lines = @()
    if (Test-Path -LiteralPath $Path) { $lines = [IO.File]::ReadAllLines($Path) }
    $result = @(
        foreach ($line in $lines) {
            if ($line -match '^\s*([^=;#]+?)\s*=') {
                $key = $Matches[1].Trim()
                if ($Values.Contains($key)) {
                    "$key = $($Values[$key])"
                    $Values.Remove($key)
                    continue
                }
            }
            $line
        }
        foreach ($key in @($Values.Keys)) { "$key = $($Values[$key])" }
    )
    [IO.File]::WriteAllLines($Path, [string[]]$result, [Text.UTF8Encoding]::new($false))
}

function Initialize-EmulatorAvd {
    param($Config)
    $avdDirectory = Join-Path $Config.local.emulatorDirectory ($Config.avd.name + '.avd')
    $imageDirectory = Join-Path $Config.local.emulatorDirectory 'emulator-image'
    New-Item -ItemType Directory -Path $avdDirectory -Force | Out-Null
    Set-EmulatorIni (Join-Path $avdDirectory 'config.ini') ([ordered]@{
        'AvdId' = $Config.avd.name
        'avd.ini.displayname' = $Config.avd.name
        'abi.type' = 'x86_64'
        'target' = "android-$($Config.avd.apiLevel)"
        'tag.id' = 'android-automotive'
        'tag.display' = 'ARC Automotive'
        'hw.cpu.arch' = 'x86_64'
        'hw.cpu.ncore' = $Config.avd.cores
        'hw.ramSize' = $Config.avd.memoryMb
        'hw.gpu.enabled' = 'yes'
        'hw.gpu.mode' = $Config.avd.gpu
        'hw.keyboard' = 'yes'
        'hw.mainKeys' = 'no'
        'hw.audioInput' = 'no'
        'hw.camera.back' = 'none'
        'hw.camera.front' = 'none'
        'hw.lcd.width' = $Config.avd.width
        'hw.lcd.height' = $Config.avd.height
        'hw.lcd.density' = $Config.avd.density
        'hw.multi_display_window' = 'yes'
        'showDeviceFrame' = 'no'
        'skin.dynamic' = 'yes'
        'disk.dataPartition.size' = $Config.avd.dataPartitionBytes
        'image.sysdir.1' = $imageDirectory + '\'
    })
    $avdHome = $env:ANDROID_AVD_HOME
    if (-not $avdHome) { $avdHome = Join-Path $env:USERPROFILE '.android\avd' }
    New-Item -ItemType Directory -Path $avdHome -Force | Out-Null
    $index = "avd.ini.encoding=UTF-8`npath=$avdDirectory`ntarget=android-$($Config.avd.apiLevel)`n"
    [IO.File]::WriteAllText((Join-Path $avdHome ($Config.avd.name + '.ini')), $index, [Text.UTF8Encoding]::new($false))
}

function Stop-ConfiguredEmulator {
    param($Config)
    $adb = Join-Path $Config.local.sdkDirectory 'platform-tools\adb.exe'
    $serial = 'emulator-' + $Config.avd.port
    $devices = & $adb devices
    if ($LASTEXITCODE -ne 0) { throw 'Unable to list ADB devices.' }
    if (-not ($devices -match ('^' + [regex]::Escape($serial) + '\s'))) { return }
    $name = & $adb -s $serial emu avd name
    if ($LASTEXITCODE -ne 0 -or $name -notcontains $Config.avd.name) {
        throw "Unable to identify $serial as $($Config.avd.name). Close that emulator before updating."
    }
    Write-Host "Stopping $($Config.avd.name)..."
    & $adb -s $serial emu kill
    if ($LASTEXITCODE -ne 0) { throw 'Unable to stop the configured emulator.' }
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        if (-not ((& $adb devices) -match ('^' + [regex]::Escape($serial) + '\s'))) { return }
        Start-Sleep -Seconds 1
    }
    throw 'The emulator is still stopping. Retry the update after it exits.'
}

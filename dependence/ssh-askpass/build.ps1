$ErrorActionPreference = 'Stop'
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
& $compiler /nologo /target:exe /platform:anycpu /optimize+ ("/out:" + (Join-Path $PSScriptRoot 'ssh-askpass.exe')) (Join-Path $PSScriptRoot 'Program.cs')
if ($LASTEXITCODE -ne 0) { throw 'SSH askpass build failed.' }
Get-FileHash -LiteralPath (Join-Path $PSScriptRoot 'ssh-askpass.exe') -Algorithm SHA256

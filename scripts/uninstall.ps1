<#
.SYNOPSIS
  Désactive/supprime le système (hook + scripts). -KeepConfig conserve le topic.
#>
param([switch]$KeepConfig)

$h = Join-Path $env:USERPROFILE '.copilot'
Remove-Item (Join-Path $h 'hooks\ntfy-notify.json*') -Force -ErrorAction SilentlyContinue
$bin = Join-Path $h 'ntfy\bin'
$p = [Environment]::GetEnvironmentVariable('Path', 'User')
[Environment]::SetEnvironmentVariable('Path', (($p -split ';' | Where-Object { $_ -and $_ -ne $bin }) -join ';'), 'User')
if ($KeepConfig) {
    Remove-Item (Join-Path $h 'ntfy\*.ps1') -Force -ErrorAction SilentlyContinue
} else {
    Remove-Item (Join-Path $h 'ntfy') -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host 'Désinstallé. Redémarrez Copilot CLI.'

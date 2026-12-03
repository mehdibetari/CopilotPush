param([ValidateSet('toggle', 'on', 'off', 'status')][string]$Action = 'toggle')

$hooks = Join-Path $env:USERPROFILE '.copilot\hooks'
$on = Join-Path $hooks 'ntfy-notify.json'
$off = "$on.off"

$isOn = Test-Path $on
if ($Action -eq 'status') { Write-Host ("Notifications : " + $(if ($isOn) { 'ON' } else { 'OFF' })); exit 0 }

$target = switch ($Action) { 'on' { $true } 'off' { $false } default { -not $isOn } }

if ($target -and -not $isOn) {
    if (-not (Test-Path $off)) { Write-Host 'Hook introuvable : lancez install.ps1.'; exit 1 }
    Rename-Item $off (Split-Path $on -Leaf)
} elseif (-not $target -and $isOn) {
    Rename-Item $on (Split-Path $off -Leaf) -Force
}
Write-Host ("Notifications : " + $(if ($target) { 'ON' } else { 'OFF' }) + ' (effectif au prochain démarrage de Copilot)')

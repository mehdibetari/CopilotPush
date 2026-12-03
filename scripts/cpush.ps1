param([ValidateSet('toggle', 'on', 'off', 'status')][string]$Action = 'toggle')

# Le hook reste chargé ; il lit ce drapeau à chaque événement (effet immédiat).
$dir = Join-Path $env:USERPROFILE '.copilot\ntfy'
$flag = Join-Path $dir 'disabled'
$hook = Join-Path $env:USERPROFILE '.copilot\hooks\ntfy-notify.json'

# Migration : ancien mode par renommage
if (-not (Test-Path $hook) -and (Test-Path "$hook.off")) { Rename-Item "$hook.off" (Split-Path $hook -Leaf) }
if (-not (Test-Path $hook)) { Write-Host 'Hook introuvable : lancez install.ps1.'; exit 1 }

$isOn = -not (Test-Path $flag)
$target = switch ($Action) { 'on' { $true } 'off' { $false } 'status' { $isOn } default { -not $isOn } }

if ($Action -ne 'status') {
    if ($target) { Remove-Item $flag -Force -ErrorAction SilentlyContinue }
    else { New-Item -ItemType File -Force $flag | Out-Null }
}
Write-Host ("Notifications : " + $(if ($target) { 'ON' } else { 'OFF' }) + ' (immédiat)')

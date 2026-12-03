<#
.SYNOPSIS
  Tests : envoi ntfy direct, hook simulé (permission/elicitation), validité du fichier de hook.
#>
$ErrorActionPreference = 'Stop'
$h = Join-Path $env:USERPROFILE '.copilot'
$ok = $true

Write-Host '1) Fichier de hook'
$hookFile = Join-Path $h 'hooks\ntfy-notify.json'
if (Test-Path $hookFile) {
    $j = Get-Content $hookFile -Raw | ConvertFrom-Json
    Write-Host "   OK - événements : $($j.hooks.PSObject.Properties.Name -join ', ')"
} else { Write-Host '   ECHEC - hook non installé'; $ok = $false }

Write-Host '2) Envoi ntfy direct'
& (Join-Path $h 'ntfy\ntfy-send.ps1') -Title 'Test ntfy' -Message 'Notification de test depuis Windows' -Tags 'tada'
if ($LASTEXITCODE -eq 0) { Write-Host '   OK' } else { Write-Host '   ECHEC'; $ok = $false }

Write-Host '3) Hook simulé (stdin JSON)'
foreach ($t in 'permission_prompt', 'elicitation_dialog') {
    $payload = @{ sessionId = 'test'; cwd = (Get-Location).Path; notification_type = $t; message = "Test $t" } | ConvertTo-Json -Compress
    $payload | powershell -NoProfile -File (Join-Path $h 'ntfy\copilot-notify-hook.ps1')
    Write-Host "   $t -> exit $LASTEXITCODE"
}
if (-not $ok) { exit 1 }

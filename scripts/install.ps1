<#
.SYNOPSIS
  Installe les scripts ntfy et le hook Copilot CLI dans le profil utilisateur.
.EXAMPLE
  .\install.ps1 -Topic "mon-topic-secret"
  .\install.ps1                      # réutilise le topic déjà configuré
  .\install.ps1 -EnableAgentStop     # notifie aussi quand Copilot a fini de répondre
#>
param(
    [string]$Topic,
    [switch]$EnableAgentStop,
    [switch]$Debug
)

$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot
$home_ = Join-Path $env:USERPROFILE '.copilot'
$ntfyDir = Join-Path $home_ 'ntfy'
$hooksDir = Join-Path $home_ 'hooks'
New-Item -ItemType Directory -Force $ntfyDir, $hooksDir | Out-Null

Copy-Item (Join-Path $src 'ntfy-send.ps1'), (Join-Path $src 'copilot-notify-hook.ps1'), (Join-Path $src 'cpush.ps1') $ntfyDir -Force

# Commande globale CPUSH (on/off) : dossier bin ajouté au PATH utilisateur
$binDir = Join-Path $ntfyDir 'bin'
New-Item -ItemType Directory -Force $binDir | Out-Null
Copy-Item (Join-Path $src 'cpush.cmd') $binDir -Force
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if (($userPath -split ';') -notcontains $binDir) {
    [Environment]::SetEnvironmentVariable('Path', ($userPath.TrimEnd(';') + ';' + $binDir), 'User')
}

# Config (hors dépôt) : topic conservé si déjà présent
$cfgPath = Join-Path $ntfyDir 'config.json'
$cfg = [ordered]@{ topic = $null; server = 'https://ntfy.sh'; debug = $false }
if (Test-Path $cfgPath) {
    $old = Get-Content $cfgPath -Raw | ConvertFrom-Json
    foreach ($k in 'topic', 'server', 'debug', 'types') { if ($old.PSObject.Properties[$k]) { $cfg[$k] = $old.$k } }
}
if ($Topic) { $cfg.topic = $Topic }
if ($Debug) { $cfg.debug = $true }
if (-not $cfg.topic) { throw 'Topic manquant : relancez avec -Topic <topic>.' }
$cfg | ConvertTo-Json | Set-Content -Path $cfgPath -Encoding UTF8
# Restreint la lecture du fichier à l'utilisateur courant
icacls $cfgPath /inheritance:r /grant:r "$($env:USERNAME):(R,W)" | Out-Null

# Fichier de hook dédié (n'écrase aucun hook ou réglage existant)
$cmd = '& (Join-Path $env:USERPROFILE ''.copilot\ntfy\copilot-notify-hook.ps1'')'
$entry = [ordered]@{ type = 'command'; powershell = $cmd; timeoutSec = 20 }
$hooks = [ordered]@{ notification = @($entry) }
# ask_user ne déclenche pas l'événement notification (vérifié) : hook preToolUse dédié
$ask = [ordered]@{ type = 'command'; powershell = $cmd + ' -Event askUser'; matcher = 'ask_user'; timeoutSec = 20 }
$hooks.preToolUse = @($ask)
if ($EnableAgentStop) {
    $stop = [ordered]@{ type = 'command'; powershell = $cmd + ' -Event agentStop'; timeoutSec = 20 }
    $hooks.agentStop = @($stop)
}
[ordered]@{ version = 1; hooks = $hooks } | ConvertTo-Json -Depth 6 |
    Set-Content -Path (Join-Path $hooksDir 'ntfy-notify.json') -Encoding UTF8

Write-Host "Installé : $ntfyDir et $hooksDir\ntfy-notify.json"
Write-Host 'Redémarrez Copilot CLI pour charger le hook (vérifiez avec /env).'

<#
.SYNOPSIS
  Envoie une notification push via ntfy.sh (HTTP POST JSON).
.DESCRIPTION
  Topic lu dans (par ordre) : -Topic, $env:NTFY_TOPIC, %USERPROFILE%\.copilot\ntfy\config.json.
  Le topic n'est jamais affiché ni journalisé.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Message,
    [string]$Title = 'Copilot CLI',
    [ValidateRange(1, 5)][int]$Priority = 4,
    [string[]]$Tags = @('robot'),
    [string]$Topic,
    [int]$TimeoutSec = 8
)

$ErrorActionPreference = 'Stop'
$configPath = Join-Path $env:USERPROFILE '.copilot\ntfy\config.json'
$server = 'https://ntfy.sh'

try {
    $cfg = $null
    if (Test-Path $configPath) { $cfg = Get-Content $configPath -Raw | ConvertFrom-Json }
    if (-not $Topic) { $Topic = $env:NTFY_TOPIC }
    if (-not $Topic -and $cfg) { $Topic = $cfg.topic }
    if ($cfg -and $cfg.server) { $server = $cfg.server.TrimEnd('/') }
    if (-not $Topic) { throw 'Aucun topic ntfy configuré (NTFY_TOPIC ou config.json).' }

    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    $body = @{
        topic    = $Topic
        title    = $Title
        message  = $Message
        priority = $Priority
        tags     = $Tags
    } | ConvertTo-Json -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($body)

    Invoke-RestMethod -Uri $server -Method Post -Body $bytes -ContentType 'application/json; charset=utf-8' `
        -TimeoutSec $TimeoutSec -UseBasicParsing | Out-Null
    exit 0
}
catch {
    # Message d'erreur sans le topic
    $msg = "$($_.Exception.Message)"
    if ($Topic) { $msg = $msg.Replace($Topic, '***') }
    [Console]::Error.WriteLine("ntfy-send: $msg")
    exit 1
}

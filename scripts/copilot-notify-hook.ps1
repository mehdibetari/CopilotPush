<#
.SYNOPSIS
  Hook Copilot CLI (événement "notification") : son Windows + push ntfy.
  Ne bloque jamais Copilot : toujours exit 0.
#>
param([string]$Event = 'notification')

$ErrorActionPreference = 'Continue'
$dir = Join-Path $env:USERPROFILE '.copilot\ntfy'
if (Test-Path (Join-Path $dir 'disabled')) { exit 0 }

try {
    $raw = [Console]::In.ReadToEnd()
    $p = $null
    if ($raw) { try { $p = $raw | ConvertFrom-Json } catch { } }

    $cfg = $null
    $cfgPath = Join-Path $dir 'config.json'
    if (Test-Path $cfgPath) { $cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json }

    # Journal de diagnostic optionnel (jamais le topic) : "debug": true dans config.json
    if ($cfg -and $cfg.debug) {
        Add-Content -Path (Join-Path $dir 'debug.log') -Value ("{0} [{1}] {2}" -f (Get-Date -Format s), $Event, $raw)
    }
    if ($Event -eq 'probe') { exit 0 }

    function Get-Field($obj, [string[]]$names) {
        foreach ($n in $names) {
            if ($obj -and $obj.PSObject.Properties[$n] -and $obj.$n) { return [string]$obj.$n }
        }
        return $null
    }

    $type = Get-Field $p @('notification_type', 'notificationType', 'type', 'kind', 'reason')
    if ($Event -eq 'agentStop') { $type = 'stop' }
    if ($Event -eq 'askUser') {
        $type = 'elicitation'
        Set-Content -Path (Join-Path $dir 'last-ask') -Value (Get-Date).Ticks
    }
    # Évite le doublon : l'événement notification suit de peu le hook askUser
    if ($Event -eq 'notification' -and $type -match 'elicitation') {
        $la = Join-Path $dir 'last-ask'
        if ((Test-Path $la) -and (((Get-Date).Ticks - [int64](Get-Content $la -Raw)) -lt 600000000)) { exit 0 }
    }
    if ($Event -eq 'askUser') {
        # ask_user ne déclenche pas l'événement notification : on lit la question dans toolArgs
        try {
            $ta = $p.toolArgs; if ($ta -is [string]) { $ta = $ta | ConvertFrom-Json }
            if ($ta.message) { $p | Add-Member -NotePropertyName message -NotePropertyValue ([string]$ta.message) -Force }
        } catch { }
    }
    $text = Get-Field $p @('message', 'text', 'body', 'title')
    if (-not $text -and $Event -eq 'agentStop') { $text = 'Copilot a terminé sa réponse.' }
    $cwd = Get-Field $p @('cwd')
    $project = if ($cwd) { Split-Path $cwd -Leaf } else { $null }

    # Filtre optionnel : "types": ["permission_prompt", ...] dans config.json
    if ($cfg -and $cfg.types -and $type -and ($cfg.types -notcontains $type)) { exit 0 }

    switch -Regex ($type) {
        'permission'  { $title = 'Copilot : autorisation requise'; $tags = @('warning', 'lock'); $prio = 4; $sound = 'Exclamation'; break }
        'elicitation' { $title = 'Copilot : réponse attendue'; $tags = @('speech_balloon'); $prio = 4; $sound = 'Question'; break }
        'idle|stop|complete|done' { $title = 'Copilot : terminé'; $tags = @('white_check_mark'); $prio = 3; $sound = 'Asterisk'; break }
        default       { $title = 'Copilot : attention requise'; $tags = @('bell'); $prio = 4; $sound = 'Exclamation' }
    }
    if (-not $text) { $text = 'Copilot CLI attend votre intervention.' }
    if ($project) { $text = "[$project] $text" }
    if ($text.Length -gt 500) { $text = $text.Substring(0, 500) + '…' }

    # Son local
    try { [System.Media.SystemSounds]::$sound.Play(); Start-Sleep -Milliseconds 600 } catch { }

    # Push ntfy (échec silencieux pour ne pas gêner Copilot)
    $send = Join-Path $dir 'ntfy-send.ps1'
    if (Test-Path $send) {
        & $send -Message $text -Title $title -Priority $prio -Tags $tags 2>$null
    }
}
catch { }
exit 0

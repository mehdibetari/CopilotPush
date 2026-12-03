# CopilotPush — notifications iPhone (ntfy.sh) pour GitHub Copilot CLI

Envoie une notification push sur iPhone + un son Windows quand Copilot CLI (Windows / PowerShell) attend une intervention.

## Vérifié sur Copilot CLI 1.0.119
- Hooks : fichiers `*.json` dans `~/.copilot/hooks/` (format `{"version":1,"hooks":{...}}`), ou clé `hooks` de `~/.copilot/settings.json`.
- Événement `notification` : asynchrone, ne bloque jamais la session. Le hook reçoit un JSON sur stdin.
- Commande Windows : champ `powershell`; `timeoutSec` par défaut 30 s.

## Limites
- La documentation de la version 1.0.119 ne détaille pas les champs du JSON de l'événement `notification` ni les valeurs `permission_prompt` / `elicitation_dialog`. Le script cherche donc le type dans `notification_type`, `notificationType`, `type`, `kind`, `reason` et adapte titre/contenu (permission → « autorisation requise », elicitation → « réponse attendue », sinon « attention requise »).
- Mettre `"debug": true` dans `~/.copilot/ntfy/config.json` journalise les payloads réels dans `~/.copilot/ntfy/debug.log` (sans le topic) pour affiner le mapping.
- Le topic ntfy est un secret de fait (topics publics sur ntfy.sh) : choisissez un nom long et aléatoire.
- Les hooks sont chargés au démarrage : redémarrez Copilot CLI après installation.

## Installation
```powershell
.\scripts\install.ps1 -Topic "votre-topic-secret"   # -EnableAgentStop pour être notifié aussi en fin de réponse
```
Installe dans `%USERPROFILE%\.copilot\` :
- `ntfy\ntfy-send.ps1`, `ntfy\copilot-notify-hook.ps1`, `ntfy\config.json` (topic, hors dépôt, droits restreints)
- `hooks\ntfy-notify.json` (fichier dédié : vos hooks/réglages existants ne sont pas touchés)

## iPhone
1. Installer l'app **ntfy** (App Store).
2. `+` → s'abonner au topic, serveur par défaut `ntfy.sh`.
3. Autoriser les notifications pour ntfy (Réglages iOS).

## Tests
```powershell
.\scripts\test.ps1
```
Test réel : redémarrer `copilot`, vérifier le hook avec `/env`, puis demander une action nécessitant autorisation (ex. « crée un fichier test.txt » sans allow-all) ou une question via ask_user.

## Commande rapide CPUSH
Installée par `install.ps1` (ajoute `~/.copilot/ntfy/bin` au PATH utilisateur ; ouvrir un nouveau terminal).
```
CPUSH          # bascule ON <-> OFF
CPUSH on|off|status
```
Elle crée/supprime le drapeau `~/.copilot/ntfy/disabled`, lu par le hook à chaque événement : l'effet est **immédiat**, sans redémarrer Copilot (utilisable aussi via `!CPUSH` dans Copilot). Si le hook a été chargé avant la mise à jour, redémarrer Copilot une fois.

## Désactiver
```powershell
.\scripts\uninstall.ps1             # supprime hook + scripts + topic
.\scripts\uninstall.ps1 -KeepConfig # conserve le topic
```
Désactivation temporaire : `"disableAllHooks": true` dans `settings.json`.

## Autres événements disponibles
`agentStop` (fin de réponse), `sessionEnd`, `permissionRequest` (avant le moteur de permissions; plus bruyant). Activer agentStop : `install.ps1 -EnableAgentStop`.

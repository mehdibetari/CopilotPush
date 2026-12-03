# CopilotPush — notifications iPhone (ntfy.sh) pour GitHub Copilot CLI

Envoie une notification push sur iPhone + un son Windows quand Copilot CLI (Windows / PowerShell) attend une intervention.

## Vérifié sur Copilot CLI 1.0.119
- Hooks : fichiers `*.json` dans `~/.copilot/hooks/` (format `{"version":1,"hooks":{...}}`), ou clé `hooks` de `~/.copilot/settings.json`.
- Événement `notification` : asynchrone, ne bloque jamais la session. Le hook reçoit un JSON sur stdin.
- Commande Windows : champ `powershell`; `timeoutSec` par défaut 30 s.

## Limites
- Événements réels observés (1.0.119) : `notification` avec `notification_type` = `permission_prompt` ou `elicitation_dialog` (champs `message`, `title`, `cwd`), `agentStop`, et `preToolUse` (`toolName`, `toolArgs`).
- `ask_user` : un hook `preToolUse` (matcher `ask_user`) notifie immédiatement avec la question ; l'événement `notification` `elicitation_dialog` qui suit est dédoublonné (60 s).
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

## Problème connu : messages reçus sans bannière ni son sur iPhone
Constaté le 2026-12-03. Les messages arrivent bien dans le topic de l'app ntfy (le serveur ntfy.sh les a reçus, côté Windows tout est OK), mais iOS n'affiche ni bannière ni son.
- Priorité 5 : alerte reçue (un test direct a fonctionné).
- Priorité 4 (utilisée pour « autorisation requise » / « réponse attendue ») et priorité 3 (« terminé ») : aucune alerte.
- Cause non élucidée (réglages iOS de ntfy, Concentration, ou livraison push iOS pour les priorités < 5).
- Pistes à reprendre : passer les notifications d'attention en priorité 5 (`-Priority 5` dans `copilot-notify-hook.ps1`), revérifier Réglages iOS → Notifications → ntfy (bannières, sons, résumé programmé), Concentration, désabonnement/réabonnement au topic.

## Désactiver
```powershell
.\scripts\uninstall.ps1             # supprime hook + scripts + topic
.\scripts\uninstall.ps1 -KeepConfig # conserve le topic
```
Désactivation temporaire : `"disableAllHooks": true` dans `settings.json`.

## Autres événements disponibles
`agentStop` (fin de réponse), `sessionEnd`, `permissionRequest` (avant le moteur de permissions; plus bruyant). Activer agentStop : `install.ps1 -EnableAgentStop`.

# Sujet 13 : Surveillance et détection des incidents de sécurité Cloud

Projet de Cloud Computing et Virtualisation, CI2.
Auteurs : [Nom 1] et [Nom 2].

## Ce que fait le projet

La plateforme collecte les journaux de machines Linux.
Elle détecte les événements suspects.
Elle génère des alertes.

Technologies : Linux, Wazuh 4.9.2, Grafana 11.3, Docker.

![Architecture](architecture.png)

Sept conteneurs :

- `wazuh-manager` reçoit les journaux et applique les règles.
- `wazuh-indexer` stocke les alertes.
- `wazuh-dashboard` est la console Wazuh.
- `grafana` affiche le tableau de bord, porte la règle d'alerte et envoie le courriel.
- `hote-1` est un hôte surveillé, cible SSH.
- `hote-2` est un hôte surveillé, avec une application de dossiers clients.
- `attaquant` lance les trois scénarios.

## Démarrer

1. Lancez Docker Desktop.
2. Double-cliquez sur `installer-et-demarrer.bat`.
3. Double-cliquez sur `lancer-les-tests.bat`.

Le guide complet est dans [INSTALLATION.md](INSTALLATION.md).

## Les trois scénarios

| # | Scénario | Résultat mesuré |
| --- | --- | --- |
| 1 | Force brute SSH sur `hote-1` | alerte 5763, niveau 10 |
| 2 | Énumération sur l'application de `hote-2` | sans nos règles : rien. Avec : alerte 100101, niveau 10 |
| 3 | Un administrateur se trompe 3 fois | aucune alerte grave |

Les preuves sont dans [preuves/](preuves/).

## Contenu du dépôt

| Fichier ou dossier | Contenu |
| --- | --- |
| `docker-compose.yml` | les 7 conteneurs et les 2 réseaux |
| `config/` | configuration de l'indexeur, du manager, de la console et de Grafana |
| `config/manager/decoders/`, `config/manager/rules/` | notre décodeur et nos deux règles |
| `config/courriel.env` | réglages du courriel des alertes (compte temporaire) |
| `sequence-detection.svg` | diagramme de séquence de la détection (scénario 2) |
| `hotes/` | image des hôtes : agent Wazuh, SSH, application |
| `scenarios/` | les trois attaques |
| `scripts/` | les scripts lancés par les fichiers `.bat` |
| `preuves/` | transcriptions et captures d'écran des tests |
| `rapport.docx`, `presentation.pptx` | le rapport et la présentation |
| `architecture.svg` | le schéma d'architecture (`architecture.png` en est l'export) |

Les fichiers secrets (`.env`, `certs/`, `internal_users.yml`) sont générés par le script d'installation.
Ils ne sont jamais publiés.

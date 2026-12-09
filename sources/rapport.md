---
title: "Sujet 13 : Surveillance et détection des incidents de sécurité Cloud"
subtitle: "Rapport technique, Cloud Computing et Virtualisation"
author: "[Nom 1] et [Nom 2], CI2"
lang: fr-FR
---

# 1. Étude et analyse

## Problématique

Une entreprise qui héberge des serveurs dans le Cloud reçoit des attaques tous les jours.
Les traces de ces attaques sont dans les journaux des machines.
Personne ne lit ces journaux à la main.
Une attaque peut donc passer inaperçue pendant des semaines.

Notre projet répond à une question simple.
Comment lire automatiquement ces journaux, repérer ce qui est suspect, et prévenir un humain ?

## Objectifs

1. Collecter les journaux de plusieurs machines Linux.
2. Détecter les événements suspects avec des règles.
3. Générer une alerte visible quand un incident est détecté.

## Besoins fonctionnels

- Recevoir les journaux système (SSH) et les journaux d'une application métier.
- Détecter une attaque connue : la force brute SSH.
- Détecter une attaque propre à notre application, qu'aucune règle livrée ne couvre.
- Ne pas alerter sur un comportement normal, par exemple un administrateur qui se trompe de mot de passe.
- Afficher les alertes dans une console et dans un tableau de bord.

## Besoins non fonctionnels

- **Sécurité** : chiffrement, mots de passe, isolation réseau.
- **Rapidité** : une alerte doit sortir en quelques secondes.
- **Portabilité** : la plateforme doit démarrer sur n'importe quel PC Windows avec Docker Desktop.
- **Simplicité** : une installation en un double-clic.

# 2. Architecture technique

![Architecture de la plateforme](architecture.png){width=16cm}

La plateforme compte sept conteneurs Docker, décrits dans un seul fichier `docker-compose.yml`.

| Conteneur | Rôle |
| --- | --- |
| wazuh-manager | reçoit les journaux, applique les règles |
| wazuh-indexer | stocke les alertes |
| wazuh-dashboard | console Wazuh |
| grafana | tableau de bord et règle d'alerte |
| hote-1 | hôte Linux surveillé, cible SSH |
| hote-2 | hôte Linux surveillé, porte l'application métier |
| attaquant | lance les trois scénarios |

Sur chaque hôte, un agent Wazuh lit les journaux et les envoie au manager.
Le manager décode chaque ligne et la compare aux règles.
Si une règle correspond, il écrit une alerte et l'envoie à l'indexeur.
La console Wazuh et Grafana lisent les alertes dans l'indexeur.

## Justification des choix

- **Linux (Debian 12)** : les serveurs Cloud tournent surtout sous Linux. SSH et rsyslog y sont standards.
- **Wazuh 4.9.2** : outil libre de détection d'intrusion. Il fournit déjà des milliers de règles. Il permet aussi d'écrire nos propres décodeurs et règles.
- **Grafana 11.3** : tableau de bord simple à lire. Il sait aussi déclencher une alerte sur un seuil.
- **Docker** : toute la plateforme tient dans un fichier. Elle démarre de la même façon sur nos deux PC.

# 3. Réalisation pratique

## Déploiement

Quatre scripts font tout le travail. Chacun a un fichier `.bat` à double-cliquer.

| Fichier | Rôle |
| --- | --- |
| installer-et-demarrer.bat | prérequis, mots de passe, certificats, images, démarrage, vérification |
| lancer-les-tests.bat | joue les trois scénarios et écrit les preuves |
| tout-reinitialiser.bat | supprime tout et revient à l'état d'un clone neuf |
| generer-les-documents.bat | produit ce rapport et la présentation |

Le script d'installation vérifie lui-même le réglage `vm.max_map_count` demandé par l'indexeur.
Il génère les certificats avec `openssl` et les mots de passe au hasard.
Il démarre l'indexeur en premier, puis les autres conteneurs.
À la fin, il attend que les trois agents soient actifs.

![Les trois agents actifs dans la console Wazuh](preuves/captures/1-agents-actifs.png){width=16cm}

## L'application métier et nos règles

`hote-2` porte une petite application Python de consultation de dossiers clients.
Le compte `employe` est légitime, mais il n'a le droit de lire que les dossiers 1, 2 et 3.
Chaque requête écrit une ligne dans `/var/log/dossiers.log` :

```
dossiers: {"date": "...", "ip": "...", "utilisateur": "employe", "dossier": "5", "statut": 403}
```

Wazuh ne connaît pas ce format. Nous avons écrit :

- un **décodeur** (`config/manager/decoders/dossiers.xml`) qui reconnaît le préfixe `dossiers:` et découpe le JSON en champs ;
- une **règle de base 100100** (niveau 3) : un accès refusé, statut 403 ;
- une **règle de corrélation 100101** (niveau 10) : 10 refus pour le même utilisateur en moins de 60 secondes.

Nous avons d'abord écrit des lignes en JSON pur.
Le décodeur JSON générique de Wazuh les prenait avant le nôtre.
Le préfixe `dossiers:` a réglé ce problème.

# 4. Sécurité

## Authentification

- La console Wazuh et Grafana demandent un identifiant et un mot de passe.
- Les mots de passe sont tirés au hasard à l'installation et rangés dans `.env`.
- Ce fichier n'est jamais publié : il est dans `.gitignore`.
- L'indexeur stocke seulement le hash bcrypt des mots de passe (`internal_users.yml`, généré).

## Contrôle d'accès

- Deux comptes sur l'indexeur : `admin` pour les personnes, `kibanaserver` pour la console seulement.
- Les ports sont publiés sur `127.0.0.1` : personne d'autre sur le réseau Wi-Fi ne peut les joindre.
- Deux réseaux Docker. Le réseau des hôtes est `internal: true`. Le manager est le seul conteneur sur les deux réseaux.

Mesure faite depuis le conteneur attaquant (`preuves/securite.txt`) :

```
wazuh-manager port 1514 : joignable
wazuh-indexer port 9200 : injoignable
Internet : injoignable
Indexeur, mauvais mot de passe    : code HTTP 401
```

Un hôte compromis peut donc seulement envoyer des journaux. Il ne peut ni lire ni effacer les alertes.

## Protection des données

- Les échanges entre l'indexeur, le manager et la console sont chiffrés en TLS.
- Les agents envoient leurs journaux chiffrés, avec une clé reçue à l'enregistrement.
- Les certificats viennent de notre propre autorité, créée par le script.
- Les clés privées ne sont jamais publiées.

# 5. Tests et validation

Le script `lancer-les-tests.bat` joue les scénarios depuis le conteneur `attaquant`.
Il repère les nouvelles alertes par leur position dans `alerts.json`.
Une alerte grave est une alerte de niveau 10 ou plus.

| Scénario | Attendu | Mesuré |
| --- | --- | --- |
| 1. Force brute SSH | alerte | 5763 et 5551, niveau 10 |
| 2a. Énumération, sans nos règles | rien | aucune alerte |
| 2b. Énumération, avec nos règles | alerte | 100101, niveau 10 |
| 3. Administrateur, 3 erreurs | pas d'alerte grave | niveau 5 au plus |

## Scénario 1 : force brute SSH

L'attaquant essaie 12 mots de passe pour `root` sur `hote-1`.

```
01:34:54  root / 123456  -> refusé
01:35:28  root / motdepasse  -> refusé
      1 règle 5763 (niveau 10) : sshd: brute force trying to get access to the system.
Résultat : alerte grave reçue 1 s après la fin de l'attaque
```

Wazuh écrit 11 alertes 5760 (échec SSH, niveau 5).
Quand le seuil de la règle 5763 est atteint, elle sort à la place d'une alerte 5760 : 11 + 1 = 12 essais.

![Scénario 1 : alerte 5763 dans la console Wazuh](preuves/captures/2-scenario-1-alerte.png){width=16cm}

## Scénario 2 : énumération sur l'application

Le compte `employe` demande les dossiers 1 à 30 : 3 accès autorisés, 27 refusés.
Le scénario est joué deux fois.

**Sans nos règles**, aucune alerte n'est écrite. L'attaque est invisible.

```
Résultat : aucune alerte grave en 30 s
```

![Scénario 2 sans nos règles : aucune alerte pour hote-2](preuves/captures/3-scenario-2-sans-nos-regles.png){width=16cm}

**Avec nos règles**, les 27 refus sont vus.

```
     25 règle 100100 (niveau 3) : Dossiers : accès refusé à un dossier pour employe
      2 règle 100101 (niveau 10) : Dossiers : énumération de dossiers par le compte employe
Résultat : alerte grave reçue 1 s après la fin de l'attaque
```

25 + 2 = 27 : chaque refus donne une alerte. La règle 100101 sort deux fois.

![Scénario 2 avec nos règles : alerte 100101](preuves/captures/4-scenario-2-avec-nos-regles.png){width=16cm}

## Scénario 3 : un administrateur se trompe

L'administrateur se trompe trois fois, puis se connecte.

```
01:38:13  admin / Admin2026  -> refusé
01:38:21  admin / Admin.2026  -> connexion réussie
Résultat : aucune alerte grave en 30 s
```

Wazuh note les 3 échecs (règle 5760, niveau 5) et la connexion réussie (5715, niveau 3).
Ce sont des informations, pas des incidents.
Trois échecs n'atteignent pas le seuil de la règle 5763 : aucune alerte grave ne sort.

## Génération d'alertes dans Grafana

Grafana interroge l'indexeur toutes les 30 secondes.
Sa règle passe en état « Firing » si une alerte de niveau 10 ou plus est arrivée dans les 5 dernières minutes.

![Tableau de bord Grafana](preuves/captures/5-grafana-tableau-de-bord.png){width=16cm}

![Règle d'alerte Grafana en état Firing](preuves/captures/6-grafana-alerte.png){width=16cm}

## Test de performance

Nous avons mesuré le délai entre la fin de l'attaque et l'écriture de l'alerte grave.
Il est de 1 seconde pour le scénario 1 et pour le scénario 2.
Le script regarde le fichier une fois par seconde : la précision est donc d'une seconde.

# Conclusion

La plateforme collecte les journaux, détecte les événements suspects et génère des alertes.
Elle détecte une attaque connue avec une règle livrée.
Elle détecte aussi une attaque propre à notre application, grâce à notre décodeur et nos deux règles.
Elle reste silencieuse face à une erreur normale.

Le code source et le guide d'installation sont sur GitHub : [lien du dépôt].

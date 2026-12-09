---
title: "Surveillance et détection des incidents de sécurité Cloud"
subtitle: "Sujet 13, Cloud Computing et Virtualisation"
author: "[Nom 1] et [Nom 2], CI2"
lang: fr-FR
---

# Le problème

- Un serveur Cloud reçoit des attaques tous les jours
- Les traces sont dans les journaux
- Personne ne lit les journaux à la main
- Une attaque peut passer inaperçue

::: notes
Bonjour. Notre sujet est la surveillance et la détection des incidents de sécurité dans le Cloud.
Partons d'un constat simple.
Un serveur exposé sur Internet reçoit des tentatives d'attaque tous les jours.
Chaque tentative laisse une trace dans les journaux de la machine.
Mais un serveur écrit des milliers de lignes par jour.
Personne ne les lit à la main.
Une attaque peut donc rester invisible pendant des semaines.
Notre projet automatise cette lecture.
:::

# Nos trois objectifs

1. Collecter les journaux
2. Détecter les événements suspects
3. Générer des alertes

::: notes
Le sujet tient en trois verbes, et nous les avons gardés comme objectifs.
Un : collecter les journaux de plusieurs machines Linux, au même endroit.
Deux : détecter ce qui est suspect, grâce à des règles.
Trois : générer une alerte visible, pour qu'un humain réagisse.
Tout ce que nous allons montrer sert l'un de ces trois objectifs.
:::

# Les besoins

- Fonctionnels : SSH, application métier, pas de fausse alerte
- Sécurité : mots de passe, chiffrement, isolation
- Rapidité : alerte en quelques secondes
- Portabilité : un PC Windows avec Docker Desktop

::: notes
Côté fonctionnel, nous voulons surveiller deux types de journaux.
Les connexions SSH, et les journaux d'une application métier.
Nous voulons aussi éviter les fausses alertes.
Une erreur de mot de passe isolée n'est pas un incident.
Côté non fonctionnel, la plateforme doit être sécurisée et rapide.
Elle doit aussi démarrer sur nos deux PC sans réglage à la main.
:::

# L'architecture

![](architecture.png)

::: notes
Voici l'architecture. Sept conteneurs Docker, dans un seul fichier docker-compose.
À droite, les machines surveillées : hote-1, hote-2 et l'attaquant.
Chacune a un agent Wazuh qui lit ses journaux.
Au centre, le manager Wazuh reçoit les journaux et applique les règles.
À gauche, l'indexeur stocke les alertes.
La console Wazuh et Grafana les affichent.
Notez que le manager est le seul conteneur relié aux deux réseaux.
:::

# Pourquoi ces outils

- **Linux** : le système des serveurs Cloud
- **Wazuh** : détection libre, des milliers de règles livrées
- **Grafana** : tableau de bord et alerte sur seuil
- **Docker** : la même plateforme sur nos deux PC

::: notes
Ces quatre technologies sont celles du sujet.
Linux, parce que la plupart des serveurs Cloud tournent sous Linux.
Wazuh, parce qu'il est libre et qu'il fournit déjà des milliers de règles.
Il nous laisse aussi écrire nos propres règles, et c'est le cœur du projet.
Grafana, pour un tableau de bord clair et une règle d'alerte.
Docker, pour que tout tienne dans un fichier et démarre partout pareil.
:::

# Installation en un double-clic

- `installer-et-demarrer.bat`
- Vérifie Docker et la mémoire de l'indexeur
- Génère mots de passe et certificats
- Démarre dans le bon ordre, puis vérifie

::: notes
Toute l'installation est automatisée.
Un double-clic sur installer-et-demarrer point bat.
Le script vérifie que Docker Desktop répond.
Il règle la mémoire demandée par l'indexeur.
Il génère des mots de passe au hasard et nos propres certificats.
Il démarre l'indexeur en premier, puis le reste.
À la fin, il attend que les trois agents soient actifs.
Rien n'est fait à la main.
:::

# Le chemin d'un journal

1. L'agent lit une ligne du journal
2. Le manager la décode
3. Le manager la compare aux règles
4. L'alerte part vers l'indexeur
5. Console et Grafana l'affichent

::: notes
Suivons une ligne de journal.
L'agent la lit sur la machine et l'envoie au manager, de façon chiffrée.
Le manager la décode : il la découpe en champs, comme l'utilisateur ou l'adresse IP.
Puis il la compare aux règles.
Si une règle correspond, il écrit une alerte avec un niveau de gravité.
L'alerte part vers l'indexeur.
La console et Grafana la lisent depuis l'indexeur.
:::

# Scénario 1 : force brute SSH

- L'attaquant essaie 12 mots de passe pour `root`
- Règle livrée avec Wazuh
- Alerte **5763**, niveau 10
- Délai mesuré : 1 seconde

::: notes
Premier scénario, une attaque classique.
L'attaquant essaie douze mots de passe courants sur le compte root de hote-1.
Chaque échec donne une alerte de niveau 5.
Quand le seuil est atteint, Wazuh sort la règle 5763, force brute, niveau 10.
Ce numéro vient de notre fichier d'alertes, pas de la documentation.
Ce scénario prouve que la chaîne marche de bout en bout.
:::

# Scénario 1 : l'alerte

![](preuves/captures/2-scenario-1-alerte.png)

::: notes
Voici l'alerte dans la console Wazuh.
On voit l'agent hote-1, la règle 5763 et le niveau 10.
On voit aussi la règle 5551, qui vient des journaux PAM du même hôte.
:::

# Scénario 2 : notre application

- Application de dossiers clients sur `hote-2`
- Le compte `employe` est légitime
- Il a droit aux dossiers 1, 2 et 3 seulement
- Il demande les dossiers 1 à 30

::: notes
Le deuxième scénario est le cœur du projet.
Sur hote-2 tourne une petite application de dossiers clients.
Le compte employe est un vrai compte, avec un vrai mot de passe.
Il n'a le droit de lire que trois dossiers.
Il demande pourtant les dossiers un à trente.
C'est une énumération : un compte légitime qui aspire des données.
Aucune règle livrée avec Wazuh ne connaît notre application.
:::

# Nos règles

- Un décodeur : lit les lignes `dossiers: {...}`
- Règle **100100**, niveau 3 : un accès refusé
- Règle **100101**, niveau 10 : 10 refus en 60 s, même utilisateur

::: notes
Nous avons donc écrit trois choses.
Un décodeur, qui reconnaît les lignes de l'application et découpe le JSON en champs.
Une règle de base, 100100, de niveau 3 : un accès refusé.
Seule, elle ne fait qu'informer.
Une règle de corrélation, 100101, de niveau 10.
Elle sort quand le même utilisateur cumule dix refus en moins de soixante secondes.
:::

# Scénario 2 : sans puis avec nos règles

![](preuves/captures/4-scenario-2-avec-nos-regles.png)

::: notes
Nous avons joué l'attaque deux fois.
Sans nos règles, la console reste vide : l'attaque est invisible.
Avec nos règles, les 27 refus donnent 25 alertes de base et 2 alertes de corrélation.
L'alerte 100101 de niveau 10 sort une seconde après la fin de l'attaque.
C'est la preuve que nos règles apportent la détection.
:::

# Scénario 3 : l'administrateur se trompe

- 3 mauvais mots de passe, puis le bon
- Échecs notés au niveau 5
- **Aucune alerte grave**
- Le seuil n'est pas trop bas

::: notes
Troisième scénario, un comportement normal.
L'administrateur se trompe trois fois de mot de passe, puis se connecte.
Wazuh note les trois échecs au niveau 5, comme information.
Mais aucune alerte grave ne sort.
Ce test compte autant que les deux autres.
Une plateforme qui alerte à chaque faute de frappe serait vite ignorée.
:::

# Grafana : tableau de bord et alerte

![](preuves/captures/5-grafana-tableau-de-bord.png)

::: notes
Grafana lit les alertes dans l'indexeur.
À gauche, toutes les alertes. À droite, seulement les alertes graves.
En bas, les règles déclenchées.
Une règle d'alerte Grafana passe en état Firing dès qu'une alerte de niveau 10 arrive.
C'est notre génération d'alertes.
:::

# Sécurité

- Mots de passe au hasard, jamais publiés
- Certificats TLS de notre propre autorité
- Ports ouverts seulement sur 127.0.0.1
- Réseau des hôtes isolé : seul le manager est joignable

::: notes
Côté sécurité, quatre points.
Les mots de passe sont tirés au hasard et restent hors de GitHub.
L'indexeur ne garde que leur hash.
Les échanges entre composants sont chiffrés avec nos propres certificats.
Les ports ne sont ouverts que sur la machine locale.
Enfin, le réseau des hôtes est fermé.
Nous l'avons mesuré depuis l'attaquant : l'indexeur et Internet sont injoignables.
Seul le manager répond.
:::

# Résultats

| Scénario | Attendu | Mesuré |
| --- | --- | --- |
| 1. Force brute SSH | alerte | 5763, 1 s |
| 2. Sans nos règles | rien | rien |
| 2. Avec nos règles | alerte | 100101, 1 s |
| 3. Erreur admin | rien de grave | niveau 5 au plus |

::: notes
Voici le bilan. Chaque ligne vient d'un fichier du dossier preuves.
Les deux attaques sont détectées, en une seconde environ.
Sans nos règles, l'attaque sur l'application passe inaperçue.
L'erreur de l'administrateur ne déclenche aucune alerte grave.
:::

# Conclusion

- Collecter, détecter, alerter : fait
- Une règle livrée et deux règles à nous
- Installation et tests automatisés
- Code et guide sur GitHub

::: notes
Pour conclure.
La plateforme collecte, détecte et alerte, comme demandé.
Elle s'appuie sur une règle livrée pour l'attaque classique.
Elle s'appuie sur nos propres règles pour l'attaque sur notre application.
Tout s'installe et se teste en un double-clic.
Le code et le guide d'installation sont sur GitHub.
:::

# Démonstration

- Les trois agents actifs
- Scénario 2 sans, puis avec nos règles
- L'alerte dans Wazuh et dans Grafana

::: notes
Passons à la démonstration.
Nous allons montrer les trois agents actifs.
Puis nous lançons les tests, et nous montrons l'alerte dans la console Wazuh et dans Grafana.
Merci pour votre attention.
:::

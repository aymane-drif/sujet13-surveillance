# Guide d'installation

Ce guide suppose un PC Windows 10 ou 11.
Suivez les étapes dans l'ordre.

## 1. Ce qu'il faut sur le PC

1. **Docker Desktop**, avec le moteur WSL 2.
   Vérifiez dans Docker Desktop : Paramètres > General > « Use the WSL 2 based engine » est coché.
2. **Git pour Windows** (il installe Git Bash) : https://git-scm.com
3. Environ **15 Go** libres sur le disque.
4. Environ **8 Go** de mémoire vive.

## 2. Récupérer le projet

1. Ouvrez Git Bash.
2. Tapez :

   ```
   git clone <adresse du dépôt GitHub>
   cd sujet13-surveillance
   ```

3. Ce que vous devez voir : un dossier `sujet13-surveillance` avec les fichiers `.bat`.

## 3. Installer et démarrer

1. Lancez Docker Desktop. Attendez qu'il affiche « Engine running ».
2. Dans l'explorateur Windows, double-cliquez sur `installer-et-demarrer.bat`.
3. Attendez. La première fois, le téléchargement prend de 10 à 30 minutes.
   Chaque étape s'affiche avec un numéro, de 1/8 à 8/8.
4. Ce que vous devez voir à la fin :

   ```
   Tout est prêt.
   Console Wazuh : https://localhost:8443
   Grafana       : http://localhost:3000
   ```

   Les identifiants sont affichés juste en dessous.
   Ils sont aussi dans le fichier `.env`.

5. Appuyez sur une touche pour fermer la fenêtre.

## 4. Ouvrir les interfaces

1. Ouvrez https://localhost:8443 dans le navigateur.
2. Le navigateur affiche un avertissement de certificat. C'est normal : le certificat est le nôtre.
   Cliquez sur « Paramètres avancés », puis « Continuer vers localhost ».
3. Connectez-vous avec `admin` et le mot de passe `INDEXER_PASSWORD` de `.env`.
4. Ouvrez le menu, puis « Endpoints Summary ». Ce que vous devez voir : 3 agents « active ».
5. Ouvrez http://localhost:3000. Connectez-vous avec `admin` et le mot de passe `GRAFANA_PASSWORD` de `.env`.
6. Menu > Dashboards > Sujet 13 > « Surveillance des incidents de sécurité ».

## 5. Lancer les tests

1. Double-cliquez sur `lancer-les-tests.bat`.
2. Attendez environ 6 minutes. Les quatre passages s'affichent l'un après l'autre.
3. Ce que vous devez voir à la fin :

   ```
   1 | force brute SSH sur hote-1 | attendu : alerte | alerte grave reçue ...
   2a | énumération sur hote-2, SANS nos règles | attendu : silence | aucune alerte grave en 30 s
   2b | énumération sur hote-2, AVEC nos règles | attendu : alerte | alerte grave reçue ...
   3 | un administrateur se trompe 3 fois de mot de passe | attendu : silence | aucune alerte grave en 30 s
   ```

4. Les preuves sont dans le dossier `preuves/`.
5. Dans les 5 minutes qui suivent, la règle d'alerte Grafana est en état « Firing » :
   Menu > Alerting > Alert rules.

## 6. Compléter le rapport et la présentation

1. Ouvrez `rapport.docx` dans Word.
2. Remplacez `[Nom 1]` et `[Nom 2]` par vos noms. Enregistrez.
3. Ouvrez `presentation.pptx` dans PowerPoint.
4. Remplacez `[Nom 1]` et `[Nom 2]` sur la première diapositive. Enregistrez.
5. Le texte à dire est dans les notes de chaque diapositive.
   Pour les voir pendant l'oral : Diaporama > Mode Présentateur.

## 7. Tout remettre à zéro

1. Double-cliquez sur `tout-reinitialiser.bat`.
2. Appuyez sur Entrée pour confirmer.
3. Les conteneurs, les données, les mots de passe et les certificats sont supprimés.
   Le dossier `preuves/` et les documents sont gardés.
4. Pour repartir : double-cliquez sur `installer-et-demarrer.bat`.

## 8. Publier sur GitHub

À faire une seule fois, par un des deux étudiants.

1. Sur https://github.com, créez un dépôt public vide nommé `sujet13-surveillance`.
2. Dans Git Bash, dans le dossier du projet, tapez :

   ```
   git remote add origin https://github.com/<votre-compte>/sujet13-surveillance.git
   git push -u origin main
   ```

3. Vérifiez sur GitHub que `.env` et le dossier `certs/` n'apparaissent pas.
4. Dans `rapport.docx`, remplacez `[lien du dépôt]` par l'adresse du dépôt. Enregistrez, puis envoyez le fichier sur GitHub.

## En cas de problème

**« Docker Desktop n'est pas démarré »**
Lancez Docker Desktop. Attendez « Engine running ». Relancez le script.

**vm.max_map_count**
L'indexeur a besoin de `vm.max_map_count = 262144`.
Le script le règle tout seul, mais ce réglage est perdu au redémarrage du PC.
Le script le refait à chaque lancement.
Pour le rendre définitif :

1. Ouvrez le fichier `%USERPROFILE%\.wslconfig` avec le Bloc-notes. Créez-le s'il n'existe pas.
2. Ajoutez ces deux lignes :

   ```
   [wsl2]
   kernelCommandLine = sysctl.vm.max_map_count=262144
   ```

3. Fermez Docker Desktop.
4. Dans PowerShell, tapez : `wsl --shutdown`
5. Relancez Docker Desktop.

Ce réglage définitif marche seulement si Docker Desktop utilise WSL 2.
Sinon, ce n'est pas grave : le script refait le réglage à chaque lancement.

**« Les agents ne sont pas tous actifs »**
Attendez une minute, puis relancez `installer-et-demarrer.bat`. Il garde ce qui existe déjà.

**Un script s'arrête avec une erreur**
Lisez la ligne « A FAIRE ». Elle dit quoi faire.

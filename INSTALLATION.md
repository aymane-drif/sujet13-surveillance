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
6. Si le courriel est réglé (section 6), un courriel « Sujet 13 : incident de sécurité détecté »
   arrive dans la boîte du destinataire.

## 6. Alertes par courriel

Grafana envoie un courriel quand sa règle d'alerte passe en « Firing ».
Les réglages sont dans `config/courriel.env`.

1. Ouvrez `config/courriel.env` avec le Bloc-notes.
2. Remplissez `GF_SMTP_USER`, `GF_SMTP_PASSWORD` et `GF_SMTP_FROM_ADDRESS`.
3. Remplacez l'adresse de `ALERTE_DESTINATAIRE` par la boîte qui reçoit les alertes.
4. Écrivez les valeurs sans guillemets et sans espace autour du signe `=`.
5. Enregistrez, puis relancez `installer-et-demarrer.bat`.
   Il doit afficher : `Courriel des alertes : réglé dans config/courriel.env.`

Si le fichier n'est pas rempli, tout le reste marche. Seul le courriel ne part pas.

**Attention :** ce fichier est publié sur GitHub avec le dépôt.
Utilisez un compte de courriel temporaire.
Après la soutenance : videz le fichier, poussez, puis changez le mot de passe du compte.

## 7. Compléter le rapport et la présentation

1. Après les tests, faites une capture du courriel reçu.
2. Ouvrez `rapport.docx` dans Word.
3. Remplacez la ligne rouge `[Insérer ici la capture du courriel reçu]` par cette capture. Enregistrez.
4. Le texte à dire est dans les notes de chaque diapositive de `presentation.pptx`.
   Pour les voir pendant l'oral : Diaporama > Mode Présentateur.

## 8. Tout remettre à zéro

1. Double-cliquez sur `tout-reinitialiser.bat`.
2. Appuyez sur Entrée pour confirmer.
3. Les conteneurs, les données, les mots de passe et les certificats sont supprimés.
   Le dossier `preuves/` et les documents sont gardés.
4. Pour repartir : double-cliquez sur `installer-et-demarrer.bat`.

## 9. Publier sur GitHub

À faire une seule fois, par un des deux étudiants.

1. Sur https://github.com, créez un dépôt public vide nommé `sujet13-surveillance`.
2. Dans Git Bash, dans le dossier du projet, tapez :

   ```
   git remote add origin https://github.com/<votre-compte>/sujet13-surveillance.git
   git push -u origin main
   ```

3. Vérifiez sur GitHub que `.env` et le dossier `certs/` n'apparaissent pas.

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

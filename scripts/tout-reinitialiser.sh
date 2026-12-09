#!/bin/bash
# Remet le projet dans l'état d'un clone neuf.
# Les preuves (dossier preuves/) et les documents sont gardés.
source "$(dirname "$0")/commun.sh"

echo "Ce script va supprimer :"
echo "  - les 7 conteneurs, les réseaux et les données (alertes stockées)"
echo "  - les images construites pour les hôtes"
echo "  - les mots de passe (.env), les certificats et internal_users.yml"
echo "Le dossier preuves/ et les documents sont gardés."
echo
read -r -p "Appuyez sur Entrée pour continuer, ou fermez la fenêtre pour annuler. "

etape "1/2 Arrêt et suppression des conteneurs, réseaux, volumes et images des hôtes"
verifier_docker
docker compose down --volumes --remove-orphans --rmi local
ok "Conteneurs supprimés."

etape "2/2 Suppression des fichiers générés"
rm -rf certs .env config/indexer/internal_users.yml
ok "Fichiers secrets supprimés."

echo
echo "Le projet est revenu à l'état d'un clone neuf."
echo "Pour tout réinstaller : double-cliquez sur installer-et-demarrer.bat"

# Fonctions partagées par les scripts du projet.
# Chargé au début de chaque script avec : source scripts/commun.sh

set -e
# Git Bash transforme "/C=MA/..." en chemin Windows. On le lui interdit.
export MSYS_NO_PATHCONV=1
# On travaille toujours depuis la racine du projet.
cd "$(dirname "$0")/.."

etape()  { echo; echo "==> $*"; }
ok()     { echo "    OK : $*"; }
info()   { echo "    $*"; }
erreur() {
  echo
  echo "ERREUR : $1"
  [ -n "$2" ] && echo "A FAIRE : $2"
  exit 1
}

# Vérifie que le moteur Docker répond (pas seulement WSL).
verifier_docker() {
  command -v docker >/dev/null || erreur "Docker n'est pas installé." "Installez Docker Desktop."
  docker info >/dev/null 2>&1 || erreur "Docker Desktop n'est pas démarré." \
    "Lancez Docker Desktop, attendez la baleine verte, puis relancez ce script."
}

# Répète une commande toutes les 5 secondes jusqu'à ce qu'elle réussisse.
# Usage : attendre "description" duree_max_en_secondes commande...
attendre() {
  local quoi=$1 max=$2 i
  shift 2
  printf "    Attente : %s " "$quoi"
  for ((i = 0; i < max; i += 5)); do
    if "$@" >/dev/null 2>&1; then
      echo " prêt."
      return 0
    fi
    printf "."
    sleep 5
  done
  echo " délai dépassé."
  return 1
}

# Charge les mots de passe de .env dans le script.
charger_env() {
  [ -f .env ] || erreur "Le fichier .env est absent." "Lancez d'abord installer-et-demarrer.bat."
  # Lecture ligne par ligne, sans "source" : un mot de passe peut contenir
  # des caractères spéciaux pour bash (; $ & ...).
  local cle valeur
  while IFS='=' read -r cle valeur || [ -n "$cle" ]; do
    case "$cle" in
      ''|\#*) continue ;;
    esac
    export "$cle=${valeur%$'\r'}"
  done < .env
}

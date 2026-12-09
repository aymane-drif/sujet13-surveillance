#!/bin/bash
# Joue les trois scénarios et écrit les preuves dans preuves/.
# Le scénario 2 est joué deux fois : sans nos règles, puis avec.
source "$(dirname "$0")/commun.sh"

ALERTES=/var/ossec/logs/alerts/alerts.json

manager() { docker compose exec -T wazuh-manager "$@"; }

# Nombre de lignes de alerts.json. On repère les nouvelles alertes par leur
# position dans le fichier, pas par l'heure : pas d'erreur de fenêtre de temps.
position() { manager bash -c "wc -l < $ALERTES" | tr -d '\r '; }

# Alertes écrites après la position $1, regroupées par règle.
nouvelles_alertes() {
  manager bash -c "tail -n +$(($1 + 1)) $ALERTES" \
    | grep -o '"rule":{"level":[0-9]*,"description":"[^"]*","id":"[0-9]*"' \
    | sed 's/"rule":{"level":\([0-9]*\),"description":"\([^"]*\)","id":"\([0-9]*\)"/règle \3 (niveau \1) : \2/' \
    | sort | uniq -c
}

# Attend une alerte grave (niveau 10 ou plus) après la position $1.
# Affiche le délai en secondes. Échoue après $2 secondes.
attendre_alerte_grave() {
  local debut=$SECONDS
  while ((SECONDS - debut < $2)); do
    if manager bash -c "tail -n +$(($1 + 1)) $ALERTES" | grep -q '"rule":{"level":1[0-9]'; then
      echo $((SECONDS - debut))
      return 0
    fi
    sleep 1
  done
  return 1
}

# Retire ou remet notre décodeur et nos règles, puis redémarre le manager.
nos_regles() {
  if [ "$1" = "retirer" ]; then
    manager rm -f /var/ossec/etc/decoders/dossiers.xml /var/ossec/etc/rules/dossiers.xml
  else
    manager cp /wazuh-config-mount/etc/decoders/dossiers.xml /var/ossec/etc/decoders/
    manager cp /wazuh-config-mount/etc/rules/dossiers.xml /var/ossec/etc/rules/
  fi
  info "Redémarrage du manager pour appliquer le changement (environ 40 secondes)..."
  manager /var/ossec/bin/wazuh-control restart >/dev/null
  # Les agents se reconnectent : on attend pour ne pas mélanger ces alertes au scénario.
  sleep 30
}

# Joue un scénario et écrit sa preuve.
# Usage : jouer numero "titre" script attendu(alerte|silence) fichier_preuve
jouer() {
  local num=$1 titre=$2 script=$3 attendu=$4 preuve=$5 depart delai resultat
  etape "Scénario $num : $titre"
  depart=$(position)
  {
    echo "Scénario $num : $titre"
    echo "Début : $(date '+%Y-%m-%d %H:%M:%S')"
    echo
    echo "--- Attaque, lancée depuis le conteneur attaquant ---"
    docker compose exec -T attaquant bash "/scenarios/$script"
    echo
    echo "Fin de l'attaque : $(date '+%Y-%m-%d %H:%M:%S')"
  } | tee "$preuve"

  if [ "$attendu" = "alerte" ]; then
    info "Attente de l'alerte (60 secondes au plus)..."
    if delai=$(attendre_alerte_grave "$depart" 60); then
      [ "$delai" = 0 ] && delai="moins de 1"
      resultat="alerte grave reçue $delai s après la fin de l'attaque"
    else
      resultat="AUCUNE alerte grave en 60 s"
    fi
  else
    info "Observation pendant 30 secondes : aucune alerte grave ne doit sortir..."
    sleep 30
    if manager bash -c "tail -n +$((depart + 1)) $ALERTES" | grep -q '"rule":{"level":1[0-9]'; then
      resultat="ALERTE GRAVE reçue"
    else
      resultat="aucune alerte grave en 30 s"
    fi
  fi

  # On laisse arriver les derniers journaux de l'attaque avant de faire la liste.
  sleep 10
  {
    echo
    echo "--- Alertes écrites par Wazuh pendant le scénario (alerts.json) ---"
    nouvelles_alertes "$depart"
    echo
    echo "Résultat : $resultat"
  } | tee -a "$preuve"
  echo "$num | $titre | attendu : $attendu | $resultat" >> preuves/resultats.txt
}

# ----------------------------------------------------------------------
echo "Lancement des trois scénarios de test"
verifier_docker
charger_env
manager true 2>/dev/null || erreur "La plateforme n'est pas démarrée." "Lancez d'abord installer-et-demarrer.bat."
mkdir -p preuves
echo "Scénario | Titre | Attendu | Mesuré" > preuves/resultats.txt

# Si un test précédent a été interrompu, nos règles sont peut-être absentes.
if ! manager test -f /var/ossec/etc/rules/dossiers.xml; then
  etape "Remise en place de nos règles (test précédent interrompu)"
  nos_regles remettre
fi

jouer 1 "force brute SSH sur hote-1" 1-force-brute-ssh.sh alerte preuves/scenario-1.txt

etape "Scénario 2, premier passage : on retire notre décodeur et nos règles"
nos_regles retirer
jouer 2a "énumération sur hote-2, SANS nos règles" 2-enumeration.sh silence preuves/scenario-2-sans-regles.txt

etape "Scénario 2, second passage : on remet notre décodeur et nos règles"
nos_regles remettre
jouer 2b "énumération sur hote-2, AVEC nos règles" 2-enumeration.sh alerte preuves/scenario-2-avec-regles.txt

jouer 3 "un administrateur se trompe 3 fois de mot de passe" 3-erreurs-admin.sh silence preuves/scenario-3.txt

etape "Vérification de la sécurité (preuves/securite.txt)"
{
  echo "Vérification de la sécurité : $(date '+%Y-%m-%d %H:%M:%S')"
  echo
  echo "Depuis le conteneur attaquant (réseau des hôtes) :"
  docker compose exec -T attaquant bash -c '
    teste() {
      if timeout 3 bash -c "</dev/tcp/$1/$2" 2>/dev/null; then echo "  $1 port $2 : joignable"
      else echo "  $1 port $2 : injoignable"; fi
    }
    teste wazuh-manager 1514
    teste wazuh-indexer 9200
    teste wazuh-dashboard 5601
    teste grafana 3000
    if timeout 5 curl -s -o /dev/null https://deb.debian.org; then echo "  Internet : joignable"
    else echo "  Internet : injoignable"; fi'
  echo
  echo "Indexeur, mauvais mot de passe    : code HTTP $(curl -sk -o /dev/null -w '%{http_code}' -u admin:mauvais https://localhost:9200)"
  echo "Indexeur, mot de passe de .env    : code HTTP $(curl -sk -o /dev/null -w '%{http_code}' -u "admin:$INDEXER_PASSWORD" https://localhost:9200)"
} | tee preuves/securite.txt

etape "Résumé (preuves/resultats.txt)"
cat preuves/resultats.txt
echo
echo "Les preuves sont dans le dossier preuves/."

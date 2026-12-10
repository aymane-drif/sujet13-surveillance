#!/bin/bash
# Installe et démarre la plateforme de surveillance.
# Peut être relancé sans risque : ce qui existe déjà est gardé.
source "$(dirname "$0")/commun.sh"

INDEXER_IMAGE=wazuh/wazuh-indexer:4.9.2

echo "Installation de la plateforme de surveillance (Sujet 13)"

# ---------------------------------------------------------------- 1
etape "1/8 Vérification des prérequis"
verifier_docker
ok "Docker Desktop répond."
docker compose version >/dev/null 2>&1 || erreur "docker compose est introuvable." "Mettez Docker Desktop à jour."
ok "docker compose est présent."
command -v openssl >/dev/null || erreur "openssl est introuvable." "Lancez ce script depuis Git Bash (installer-et-demarrer.bat le fait)."
ok "openssl est présent."
command -v curl >/dev/null || erreur "curl est introuvable." "Lancez ce script depuis Git Bash."
ok "curl est présent."

# ---------------------------------------------------------------- 2
etape "2/8 Réglage de vm.max_map_count (mémoire de l'indexeur)"
# On passe par un conteneur privilégié : il voit le noyau de la machine
# virtuelle de Docker, quel que soit le moteur (WSL 2 ou Hyper-V).
docker pull -q alpine:3.20 >/dev/null 2>&1 \
  || erreur "Impossible de télécharger l'image alpine:3.20." "Vérifiez la connexion Internet, puis relancez le script."
lire_max_map_count() {
  docker run --rm --privileged alpine:3.20 sysctl -n vm.max_map_count 2>/dev/null | tr -d '\r'
}
# Une valeur lue n'est utilisée que si c'est un nombre.
verifier_nombre() {
  case "$1" in
    ''|*[!0-9]*) erreur "Impossible de lire vm.max_map_count (valeur lue : « $1 »)." \
                   "Vérifiez que Docker Desktop est démarré, puis relancez le script." ;;
  esac
}
valeur=$(lire_max_map_count || true)
verifier_nombre "$valeur"
if [ "$valeur" -ge 262144 ]; then
  ok "vm.max_map_count = $valeur"
else
  info "Valeur actuelle : $valeur. Il faut 262144. Réglage en cours..."
  docker run --rm --privileged alpine:3.20 sysctl -w vm.max_map_count=262144 >/dev/null 2>&1 \
    || erreur "Impossible de régler vm.max_map_count." "Suivez la section vm.max_map_count de INSTALLATION.md."
  valeur=$(lire_max_map_count || true)
  verifier_nombre "$valeur"
  [ "$valeur" -ge 262144 ] || erreur "vm.max_map_count vaut encore $valeur après le réglage." \
    "Suivez la section vm.max_map_count de INSTALLATION.md."
  ok "vm.max_map_count = $valeur"
  info "ATTENTION : ce réglage est perdu au redémarrage du PC."
  info "Le script le refera à chaque lancement. Solution définitive : voir INSTALLATION.md."
fi

# ---------------------------------------------------------------- 3
etape "3/8 Mots de passe (.env)"
if [ -f .env ]; then
  ok ".env existe déjà, on le garde."
else
  # 16 caractères aléatoires + "Aa1." pour respecter la politique de l'API Wazuh
  mdp() { echo "$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 16)Aa1."; }
  {
    echo "# Généré par installer-et-demarrer.sh. Ne pas publier."
    echo "INDEXER_PASSWORD=$(mdp)"
    echo "DASHBOARD_PASSWORD=$(mdp)"
    echo "API_PASSWORD=$(mdp)"
    echo "GRAFANA_PASSWORD=$(mdp)"
  } > .env
  ok ".env créé avec 4 mots de passe aléatoires."
fi
charger_env
# Courriel des alertes : réglé dans config/courriel.env (lu par Grafana).
if grep -q '^GF_SMTP_PASSWORD=.' config/courriel.env && ! grep -q '@example.com' config/courriel.env; then
  ok "Courriel des alertes : réglé dans config/courriel.env."
else
  info "ATTENTION : config/courriel.env n'est pas rempli. Les alertes ne partiront pas par courriel."
  info "Le reste fonctionne. Pour le courriel : voir INSTALLATION.md, section « Alertes par courriel »."
fi

# ---------------------------------------------------------------- 4
etape "4/8 Certificats TLS (openssl)"
if [ -f certs/root-ca.pem ]; then
  ok "Les certificats existent déjà, on les garde."
else
  mkdir -p certs
  # genpkey produit des clés PKCS#8, le seul format lu par l'indexeur
  openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out certs/root-ca.key 2>/dev/null
  openssl req -x509 -new -key certs/root-ca.key -sha256 -days 3650 \
    -subj "/C=MA/O=Sujet13/CN=root-ca" -out certs/root-ca.pem
  ok "Autorité de certification créée."
  for nom in wazuh-indexer wazuh-manager wazuh-dashboard; do
    openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out certs/$nom.key 2>/dev/null
    openssl req -new -key certs/$nom.key -subj "/C=MA/O=Sujet13/CN=$nom" -out certs/$nom.csr
    echo "subjectAltName=DNS:$nom,DNS:localhost" > certs/$nom.ext
    openssl x509 -req -in certs/$nom.csr -CA certs/root-ca.pem -CAkey certs/root-ca.key \
      -CAcreateserial -days 3650 -sha256 -extfile certs/$nom.ext -out certs/$nom.pem 2>/dev/null
    rm certs/$nom.csr certs/$nom.ext
    ok "Certificat de $nom créé."
  done
fi

# ---------------------------------------------------------------- 5
etape "5/8 Téléchargement des images (plusieurs Go la première fois, soyez patients)"
docker compose pull wazuh-indexer wazuh-manager wazuh-dashboard grafana \
  || erreur "Le téléchargement a échoué." "Vérifiez la connexion Internet, puis relancez."
info "Construction de l'image des hôtes (Debian + agent Wazuh)..."
docker compose --progress plain build \
  || erreur "La construction de l'image des hôtes a échoué." "Vérifiez la connexion Internet, puis relancez."
ok "Images prêtes."

# ---------------------------------------------------------------- 6
etape "6/8 Comptes de l'indexeur (internal_users.yml)"
fichier=config/indexer/internal_users.yml
if [ -f "$fichier" ] && [ "$fichier" -nt .env ]; then
  ok "internal_users.yml est à jour, on le garde."
else
  # L'outil de hachage est dans l'image de l'indexeur : rien à installer sur le PC.
  hacher() {
    docker run --rm -e OPENSEARCH_JAVA_HOME=/usr/share/wazuh-indexer/jdk --entrypoint bash "$INDEXER_IMAGE" \
      /usr/share/wazuh-indexer/plugins/opensearch-security/tools/hash.sh -p "$1" 2>/dev/null | tail -1 | tr -d '\r'
  }
  info "Calcul du hash du compte admin (environ 10 secondes)..."
  hash_admin=$(hacher "$INDEXER_PASSWORD")
  info "Calcul du hash du compte kibanaserver (environ 10 secondes)..."
  hash_dashboard=$(hacher "$DASHBOARD_PASSWORD")
  case "$hash_admin$hash_dashboard" in
    *'$2y$'*'$2y$'*) ;;
    *) erreur "Le calcul des hash a échoué." "Relancez le script. Si cela recommence, supprimez .env puis relancez." ;;
  esac
  cat > "$fichier" <<EOF
# Généré par installer-et-demarrer.sh à partir de .env. Ne pas publier.
_meta:
  type: "internalusers"
  config_version: 2

# Administrateur : console Wazuh, Grafana, et envoi des alertes par le manager
admin:
  hash: "$hash_admin"
  reserved: true
  backend_roles:
    - "admin"

# Compte technique utilisé par la console Wazuh pour parler à l'indexeur
kibanaserver:
  hash: "$hash_dashboard"
  reserved: true
EOF
  ok "internal_users.yml créé."
fi

# ---------------------------------------------------------------- 7
etape "7/8 Démarrage des conteneurs"
info "Démarrage de l'indexeur en premier..."
docker compose up -d wazuh-indexer
attendre "l'indexeur accepte le mot de passe de .env (jusqu'à 5 min)" 300 \
  curl -skf -u "admin:$INDEXER_PASSWORD" https://localhost:9200 \
  || erreur "L'indexeur ne répond pas." "Regardez ses messages : docker compose logs wazuh-indexer"

info "Démarrage des autres conteneurs..."
docker compose up -d
# Le manager et Grafana lisent nos fichiers de config seulement à leur démarrage :
# on les redémarre pour qu'ils prennent toujours nos derniers fichiers.
docker compose restart wazuh-manager grafana
attendre "la console Wazuh (jusqu'à 5 min)" 300 curl -skf https://localhost:8443 \
  || erreur "La console Wazuh ne répond pas." "Regardez ses messages : docker compose logs wazuh-dashboard"
attendre "Grafana (jusqu'à 3 min)" 180 curl -sf http://localhost:3000/api/health \
  || erreur "Grafana ne répond pas." "Regardez ses messages : docker compose logs grafana"

# ---------------------------------------------------------------- 8
etape "8/8 Vérification finale"
# On demande à chaque agent s'il est connecté. La liste du manager ne suffit
# pas : elle montre encore « Active » un ancien agent pendant quelques minutes.
trois_agents_actifs() {
  for h in hote-1 hote-2 attaquant; do
    docker compose exec -T "$h" grep -q "^status='connected'" /var/ossec/var/run/wazuh-agentd.state || return 1
  done
}
attendre "les 3 agents sont actifs (jusqu'à 3 min)" 180 trois_agents_actifs \
  || erreur "Les agents ne sont pas tous actifs." "Regardez : docker compose logs hote-1 hote-2 attaquant"
docker compose exec -T wazuh-manager /var/ossec/bin/agent_control -l | grep ', Active$' | sed 's/^ */    /'

alertes_indexees() {
  curl -skf -u "admin:$INDEXER_PASSWORD" "https://localhost:9200/_cat/indices/wazuh-alerts-*" | grep -q wazuh-alerts
}
attendre "les premières alertes arrivent dans l'indexeur" 180 alertes_indexees \
  || erreur "Aucune alerte n'arrive dans l'indexeur." "Regardez : docker compose logs wazuh-manager"
ok "La chaîne agent -> manager -> indexeur fonctionne."

echo
echo "=================================================================="
echo " Tout est prêt."
echo
echo " Console Wazuh : https://localhost:8443"
echo "   utilisateur : admin"
echo "   mot de passe: $INDEXER_PASSWORD"
echo "   (le navigateur affiche un avertissement de certificat : c'est normal,"
echo "    le certificat est le nôtre. Cliquez sur Avancé puis Continuer.)"
echo
echo " Grafana       : http://localhost:3000"
echo "   utilisateur : admin"
echo "   mot de passe: $GRAFANA_PASSWORD"
echo
echo " Étape suivante : double-cliquez sur lancer-les-tests.bat"
echo "=================================================================="

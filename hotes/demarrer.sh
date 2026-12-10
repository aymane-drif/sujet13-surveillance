#!/bin/bash
# Démarre les services de l'hôte, puis l'agent Wazuh.

# Après un redémarrage de Docker, l'ancien fichier pid reste et bloque rsyslogd.
rm -f /run/rsyslogd.pid
rsyslogd
/usr/sbin/sshd
if [ "$APPLI" = "oui" ]; then
  python3 /opt/appli.py &
fi
/var/ossec/bin/wazuh-control start

# Garde le conteneur en vie et affiche le journal de l'agent (docker compose logs)
tail -F /var/ossec/logs/ossec.log

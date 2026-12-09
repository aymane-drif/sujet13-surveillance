#!/bin/bash
# Démarre les services de l'hôte, puis l'agent Wazuh.

rsyslogd
/usr/sbin/sshd
/var/ossec/bin/wazuh-control start

# Garde le conteneur en vie et affiche le journal de l'agent (docker compose logs)
tail -F /var/ossec/logs/ossec.log

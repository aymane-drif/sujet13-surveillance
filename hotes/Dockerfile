# Image commune aux trois machines : hote-1, hote-2 et attaquant.
# Debian + serveur SSH + rsyslog + agent Wazuh.
FROM debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl gnupg openssh-server rsyslog sshpass python3 procps lsb-release \
 && curl -s https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --dearmor -o /usr/share/keyrings/wazuh.gpg \
 && echo "deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main" \
      > /etc/apt/sources.list.d/wazuh.list \
 && apt-get update \
 && apt-get install -y wazuh-agent=4.9.2-1 \
 && rm -rf /var/lib/apt/lists/*

# rsyslog : format de date classique, et pas de lecture du noyau (impossible en conteneur)
RUN sed -i '1i $ActionFileDefaultTemplate RSYSLOG_TraditionalFileFormat' /etc/rsyslog.conf \
 && sed -i '/imklog/s/^/#/' /etc/rsyslog.conf \
 && mkdir -p /run/sshd

# Compte administrateur de démonstration (scénario 3)
RUN useradd -m -s /bin/bash admin && echo 'admin:Admin.2026' | chpasswd

COPY ossec.conf /var/ossec/etc/ossec.conf
COPY demarrer.sh /demarrer.sh
# Application métier (lancée seulement sur hote-2)
COPY appli.py /opt/appli.py
RUN touch /var/log/dossiers.log
CMD ["bash", "/demarrer.sh"]

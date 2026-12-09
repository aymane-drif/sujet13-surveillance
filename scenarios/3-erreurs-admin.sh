#!/bin/bash
# Scénario 3 : l'administrateur se trompe 3 fois de mot de passe, puis se connecte.
# Comportement normal : aucune alerte grave ne doit sortir.

for mdp in Admin2026 admin.2026 Admin.2025 Admin.2026; do
  if sshpass -p "$mdp" ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
       admin@hote-1 true 2>/dev/null; then
    echo "$(date +%T)  admin / $mdp  -> connexion réussie"
  else
    echo "$(date +%T)  admin / $mdp  -> refusé"
  fi
done

#!/bin/bash
# Scénario 2 : énumération sur l'application de hote-2.
# Le compte "employe" est légitime, mais il n'a droit qu'aux dossiers 1, 2 et 3.
# Il demande les dossiers 1 à 30, un par un.

for n in $(seq 1 30); do
  code=$(curl -s -o /dev/null -w '%{http_code}' -u employe:Employe.2026 http://hote-2:8080/dossiers/$n)
  echo "$(date +%T)  GET /dossiers/$n  -> $code"
done

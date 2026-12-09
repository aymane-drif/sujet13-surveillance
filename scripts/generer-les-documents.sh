#!/bin/bash
# Reconstruit rapport.docx et presentation.pptx depuis sources/*.md.
# pandoc tourne dans Docker : rien à installer sur le PC.
source "$(dirname "$0")/commun.sh"

PANDOC=pandoc/core:3.5

echo "Génération des documents"
verifier_docker

etape "1/3 Téléchargement de pandoc (une seule fois, environ 100 Mo)"
docker pull "$PANDOC" || erreur "Le téléchargement de pandoc a échoué." "Vérifiez la connexion Internet, puis relancez."

# Dossier du projet au format Windows, pour le montage Docker
dossier=$(pwd -W 2>/dev/null || pwd)

etape "2/3 Rapport : sources/rapport.md -> rapport.docx"
docker run --rm -v "$dossier:/data" "$PANDOC" sources/rapport.md -o rapport.docx \
  || erreur "La génération du rapport a échoué." "Lisez le message ci-dessus : souvent une image introuvable."
ok "rapport.docx créé."

etape "3/3 Présentation : sources/presentation.md -> presentation.pptx"
docker run --rm -v "$dossier:/data" "$PANDOC" sources/presentation.md -o presentation.pptx \
  || erreur "La génération de la présentation a échoué." "Lisez le message ci-dessus."
ok "presentation.pptx créé."

echo
echo "Les documents sont à la racine du projet."

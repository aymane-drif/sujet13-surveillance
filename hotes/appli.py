# Application métier de hote-2 : consultation de dossiers clients.
# Chaque requête écrit une ligne "dossiers: {...JSON...}" dans /var/log/dossiers.log.
# L'agent Wazuh lit ce fichier et l'envoie au manager.
import base64
import json
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

MOTS_DE_PASSE = {"employe": "Employe.2026"}
# Un employé n'a le droit de lire que ses propres dossiers
DOSSIERS_AUTORISES = {"employe": {1, 2, 3}}
JOURNAL = "/var/log/dossiers.log"


class Appli(BaseHTTPRequestHandler):
    def do_GET(self):
        utilisateur, mot_de_passe = self.identifiants()
        dossier = self.path.rsplit("/", 1)[-1]

        if MOTS_DE_PASSE.get(utilisateur) != mot_de_passe:
            statut = 401  # mauvais identifiants
        elif not self.path.startswith("/dossiers/") or not dossier.isdigit():
            statut = 404  # page inconnue
        elif int(dossier) in DOSSIERS_AUTORISES[utilisateur]:
            statut = 200  # accès autorisé
        else:
            statut = 403  # dossier d'un autre client : refusé

        self.send_response(statut)
        self.end_headers()
        self.wfile.write(f"{statut}\n".encode())

        ligne = {
            "date": time.strftime("%Y-%m-%dT%H:%M:%S"),
            "ip": self.client_address[0],
            "utilisateur": utilisateur,
            "dossier": dossier,
            "statut": statut,
        }
        with open(JOURNAL, "a") as f:
            f.write("dossiers: " + json.dumps(ligne) + "\n")

    def identifiants(self):
        entete = self.headers.get("Authorization", "")
        if not entete.startswith("Basic "):
            return "-", ""
        utilisateur, _, mot_de_passe = base64.b64decode(entete[6:]).decode().partition(":")
        return utilisateur, mot_de_passe

    def log_message(self, *args):
        pass  # pas de journal sur la console, seulement dans JOURNAL


HTTPServer(("0.0.0.0", 8080), Appli).serve_forever()

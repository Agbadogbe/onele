#!/usr/bin/env bash
# Installe Onélé sur un iPhone branché à ce Mac.
#
#   ./scripts/iphone.sh                  le Mac est désigné par son nom local
#   ./scripts/iphone.sh 192.168.1.42     ou par l'adresse donnée
#
# L'API et le temps réel doivent déjà tourner (./scripts/onele.sh).
set -euo pipefail

racine="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

bien()   { printf '   \033[32m%s\033[0m\n' "$1"; }
note()   { printf '   \033[90m%s\033[0m\n' "$1"; }
arreter() {
  printf '\n\033[33m  %s\033[0m\n' "$1"; shift
  for ligne in "$@"; do note "$ligne"; done
  printf '\n'
  exit 1
}

[ "$(uname)" = "Darwin" ] || arreter 'Installer sur un iPhone demande un Mac avec Xcode.'
command -v xcodebuild >/dev/null 2>&1 || arreter 'Xcode est introuvable.' 'Installez-le depuis l'"'"'App Store.'
command -v flutter >/dev/null 2>&1 || arreter 'Flutter est introuvable.' 'https://docs.flutter.dev/get-started'

# ------------------------------------------------------------- Le serveur
# Le nom local (« mon-mac.local ») plutôt que l'adresse IP : la box peut en
# changer d'un jour à l'autre, et l'application installée ne la trouverait plus.
hote="${1:-$(scutil --get LocalHostName).local}"

# On vérifie par l'adresse réseau : vu du Mac, son propre nom mène à la boucle
# locale, et une API fermée au réseau passerait pour joignable.
adresse="${1:-}"
for carte in en0 en1 en2; do
  [ -n "$adresse" ] || adresse="$(ipconfig getifaddr "$carte" 2>/dev/null || true)"
done
[ -n "$adresse" ] || arreter 'Ce Mac n'"'"'est relié à aucun réseau.' \
  'Connectez-le au même Wi-Fi que l'"'"'iPhone.'

curl -fsS -o /dev/null --max-time 5 "http://$adresse:8000" 2>/dev/null ||
  arreter "L'API ne répond pas sur http://$adresse:8000." \
          'Lancez ./scripts/onele.sh dans un autre terminal, puis recommencez.'
bien "API jointe, l'iPhone la cherchera sur $hote"

cle="$(sed -n 's/^REVERB_APP_KEY=//p' "$racine/backend/.env" 2>/dev/null | tr -d '"\r' | head -n 1)"
[ -n "$cle" ] || arreter 'REVERB_APP_KEY manque dans backend/.env.' 'Lancez ./scripts/setup.sh.'
nc -z -G 3 "$adresse" 8080 >/dev/null 2>&1 ||
  note 'Le temps réel ne répond pas sur le port 8080 : les alertes attendront son retour.'

# ------------------------------------------------------------- L'iPhone
iphone="$(flutter devices --machine 2>/dev/null | /usr/bin/python3 -c '
import json, sys
texte = sys.stdin.read()
debut = texte.find("[")
appareils = json.JSONDecoder().raw_decode(texte[debut:])[0] if debut >= 0 else []
for a in appareils:
    if a.get("targetPlatform") == "ios" and not a.get("emulator"):
        print(a["id"])
        break
')"
[ -n "$iphone" ] || arreter 'Aucun iPhone prêt.' \
  'Branchez-le en USB, déverrouillez-le et touchez « Se fier ».' \
  'Puis activez Réglages > Confidentialité et sécurité > Mode développeur.'
bien 'iPhone trouvé'

# ------------------------------------------------------------- La signature
security find-identity -v -p codesigning | grep -qE 'Apple Development|iPhone Developer' ||
  arreter 'Aucun certificat de développement sur ce Mac.' \
    'Dans Xcode > Settings > Accounts, ajoutez votre identifiant Apple,' \
    'puis Manage Certificates > + > Apple Development.'
bien 'Certificat trouvé'

# --release : une version de mise au point ne s'ouvre plus une fois le câble
# débranché.
cd "$racine/mobile"
exec flutter run --release -d "$iphone" \
  --dart-define=ONELE_HOTE="$hote" \
  --dart-define=REVERB_APP_KEY="$cle"

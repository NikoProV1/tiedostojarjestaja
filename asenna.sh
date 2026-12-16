#!/bin/bash
# Asentaa Tiedostojärjestäjän: kääntää ohjelman, pyytää kansioluvat ja käynnistää taustapalvelun.
set -euo pipefail
cd "$(dirname "$0")"
DIR="$(pwd)"
APP="$DIR/Tiedostojarjestaja.app"
BIN="$APP/Contents/MacOS/Jarjestaja"
ASETUKSET="$DIR/asetukset.txt"
LABEL="fi.tiedostojarjestaja"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOKI="$HOME/Library/Logs/tiedostojarjestaja.log"

echo "1/3  Käännetään ohjelma…"
# Käännetään vain jos lähdekoodi on muuttunut: uusi käännös vaatisi kansioluvat uudelleen.
if [ ! -x "$BIN" ] || [ jarjestaja.swift -nt "$BIN" ] || [ Info.plist -nt "$BIN" ]; then
  mkdir -p "$APP/Contents/MacOS"
  swiftc -O -o "$BIN" jarjestaja.swift
  cp Info.plist "$APP/Contents/Info.plist"
  codesign -s - --force "$APP" >/dev/null 2>&1
fi

echo "2/3  Pyydetään kansioluvat (paina 'Salli' jos macOS kysyy)…"
if ! open -W "$APP" --args --asetukset "$ASETUKSET" --pyyda-luvat; then
  echo "     Avaa tarvittaessa: Järjestelmäasetukset → Tietosuoja ja turvallisuus → Tiedostot ja kansiot"
fi

echo "3/3  Käynnistetään taustapalvelu…"
WATCH=""
while IFS= read -r k; do WATCH+="<string>$k</string>"; done < <("$BIN" --asetukset "$ASETUKSET" --seurattavat)
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$BIN</string><string>--asetukset</string><string>$ASETUKSET</string></array>
  <key>WatchPaths</key><array>$WATCH</array>
  <key>RunAtLoad</key><true/>
  <key>ThrottleInterval</key><integer>5</integer>
  <key>ProcessType</key><string>Background</string>
  <key>LowPriorityIO</key><true/>
  <key>Nice</key><integer>10</integer>
  <key>StandardOutPath</key><string>$LOKI</string>
  <key>StandardErrorPath</key><string>$LOKI</string>
</dict></plist>
EOF
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"

echo
echo "Valmis! Tiedostojärjestäjä on päällä ja käynnistyy automaattisesti."
echo "  Loki:      $LOKI"
echo "  Asetukset: $ASETUKSET"
echo "  Kumoa:     $DIR/kumoa.sh   (palauttaa viimeisimmän siirtoerän)"
echo "  Poista:    $DIR/poista.sh"

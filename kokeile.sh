#!/bin/bash
# Näyttää mitä Tiedostojärjestäjä siirtäisi – ei siirrä mitään.
set -euo pipefail
cd "$(dirname "$0")"
BIN="./Tiedostojarjestaja.app/Contents/MacOS/Jarjestaja"
if [ ! -x "$BIN" ] || [ jarjestaja.swift -nt "$BIN" ]; then
  mkdir -p Tiedostojarjestaja.app/Contents/MacOS
  swiftc -O -o "$BIN" jarjestaja.swift
  cp Info.plist Tiedostojarjestaja.app/Contents/Info.plist
  codesign -s - --force Tiedostojarjestaja.app >/dev/null 2>&1
fi
"$BIN" --asetukset asetukset.txt --kokeile

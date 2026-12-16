#!/bin/bash
# Pysäyttää ja poistaa Tiedostojärjestäjän taustapalvelun. Jo siirretyt tiedostot jäävät paikoilleen.
LABEL="fi.tiedostojarjestaja"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
echo "Tiedostojärjestäjä poistettu käytöstä."

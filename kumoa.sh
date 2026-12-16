#!/bin/bash
# Palauttaa viimeisimmän siirtoerän takaisin alkuperäisiin paikkoihin. Aja uudelleen kumotaksesi edellisen erän.
cd "$(dirname "$0")"
exec ./Tiedostojarjestaja.app/Contents/MacOS/Jarjestaja --kumoa

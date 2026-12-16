# Tiedostojärjestäjä

Kevyt macOS-ohjelma, joka siirtää Lataukset-kansioon tulevat tiedostot automaattisesti oikeisiin paikkoihin.

*A tiny macOS app that automatically sorts new files in Downloads into folders by type. Uses no resources while idle.*

| Tyyppi | Kohde |
|---|---|
| Kuvat (jpg, png, heic…) | ~/Pictures/Lataukset |
| Videot | ~/Movies/Lataukset |
| Musiikki | ~/Music/Lataukset |
| Dokumentit (pdf, docx, pptx, md…) | ~/Documents/Lataukset |
| Pelit (Roblox, Minecraft, emulaattorit) | ~/Pelit |
| Asennusohjelmat (dmg, pkg) | ~/Downloads/Asennusohjelmat |
| Pakatut (zip, rar…) | ~/Downloads/Pakatut |

- Tuntemattomat tiedostotyypit, kansiot, piilotiedostot ja keskeneräiset lataukset jäävät paikalleen.
- Mitään ei koskaan ylikirjoiteta eikä poisteta. Samanniminen tiedosto saa nimen `nimi (2).jpg`.
- Jokaisen siirtoerän voi kumota.

## Miksi kevyt
Ohjelma ei ole koko ajan käynnissä. macOS:n oma launchd herättää sen vain silloin, kun Lataukset-kansio muuttuu.
Ohjelma järjestää tiedostot noin 0,02 sekunnissa ja sulkeutuu. Levolla se ei käytä muistia eikä prosessoria.

## Asennus
Tarvitaan macOS 12 tai uudempi sekä Xcoden komentorivityökalut (`xcode-select --install`, jos ne puuttuvat).

```bash
git clone https://github.com/NikoProV1/tiedostojarjestaja.git
cd tiedostojarjestaja
./kokeile.sh     # näyttää mitä siirtyisi, ei siirrä mitään
./asenna.sh      # kääntää ja käynnistää, paina "Salli" kun macOS kysyy kansiolupia
```

**Huom:** asennuksen jälkeen ohjelma järjestää heti myös Lataukset-kansiossa jo olevat tiedostot. Aja ensin `./kokeile.sh`.

## Käyttö
| Komento | Mitä tekee |
|---|---|
| `./kokeile.sh` | Näyttää mitä siirtyisi, ei siirrä mitään |
| `./kumoa.sh` | Palauttaa viimeisimmän siirtoerän takaisin (aja uudelleen kumotaksesi edellisenkin) |
| `./poista.sh` | Poistaa ohjelman käytöstä (siirretyt tiedostot jäävät paikoilleen) |
| `~/Library/Logs/tiedostojarjestaja.log` | Loki kaikista siirroista |

## Säännöt
Säännöt ovat tiedostossa `asetukset.txt`:

```
seuraa: ~/Downloads
# seuraa: ~/Desktop
~/Pictures/Lataukset: jpg jpeg png heic ...
```

Muutokset sääntöihin toimivat heti. Jos lisäät tai poistat `seuraa:`-rivin (esim. Työpöytä), aja `./asenna.sh` uudelleen.

## Miksi .app eikä skripti?
macOS (Catalina ja uudemmat) estää taustalla ajettavia skriptejä lukemasta Lataukset-, Työpöytä- ja Dokumentit-kansioita.
Siksi ohjelma käännetään omaksi pieneksi sovelluksekseen, jolle macOS kysyy luvan kerran.
Ohjelma ei ota verkkoyhteyksiä eikä lähetä mitään minnekään. Koko lähdekoodi on tiedostossa `jarjestaja.swift`.

## Lisenssi
MIT

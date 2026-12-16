// Tiedostojärjestäjä – siirtää tiedostot päätteen mukaan oikeisiin kansioihin.
// launchd käynnistää ohjelman vain kun seurattu kansio muuttuu; muuten se ei ole käynnissä.
import Foundation

setvbuf(stdout, nil, _IOLBF, 0)
let fm = FileManager.default
let tukikansio = NSHomeDirectory() + "/Library/Application Support/Tiedostojarjestaja"
let historia = tukikansio + "/historia.tsv"

func laajenna(_ p: String) -> String { (p as NSString).expandingTildeInPath }

let aikaMuoto = DateFormatter()
aikaMuoto.dateFormat = "yyyy-MM-dd HH:mm:ss"
func loki(_ s: String) { print("\(aikaMuoto.string(from: Date()))  \(s)") }

// ---- Argumentit ----
var kokeile = false, kumoa = false, seurattavat = false, pyydaLuvat = false
var asetukset: String?
var argit = Array(CommandLine.arguments.dropFirst()).filter { !$0.hasPrefix("-psn") }
while !argit.isEmpty {
    let a = argit.removeFirst()
    switch a {
    case "--kokeile", "--dry-run": kokeile = true
    case "--kumoa": kumoa = true
    case "--seurattavat": seurattavat = true
    case "--pyyda-luvat": pyydaLuvat = true
    case "--asetukset": asetukset = argit.isEmpty ? nil : laajenna(argit.removeFirst())
    default: fputs("Tuntematon valinta: \(a)\n", stderr); exit(2)
    }
}

// ---- Kumoa viimeisin ajo ----
if kumoa {
    guard let teksti = try? String(contentsOfFile: historia, encoding: .utf8) else {
        print("Ei mitään kumottavaa."); exit(0)
    }
    let rivit = teksti.split(separator: "\n").map { $0.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) }
        .filter { $0.count == 3 }
    guard let viimeisin = rivit.last?[0] else { print("Ei mitään kumottavaa."); exit(0) }
    var virheita = 0
    for r in rivit.reversed() where r[0] == viimeisin {
        let (mista, minne) = (r[1], r[2])
        if fm.fileExists(atPath: mista) { loki("OHITETTU (paikalla on jo tiedosto): \(mista)"); virheita += 1; continue }
        do { try fm.moveItem(atPath: minne, toPath: mista); loki("PALAUTETTU  \(minne)  →  \(mista)") }
        catch { loki("VIRHE palautuksessa: \(minne): \(error.localizedDescription)"); virheita += 1 }
    }
    let jaljelle = rivit.filter { $0[0] != viimeisin }.map { $0.joined(separator: "\t") + "\n" }.joined()
    try? jaljelle.write(toFile: historia, atomically: true, encoding: .utf8)
    exit(virheita == 0 ? 0 : 1)
}

// ---- Asetukset ----
guard let asetusPolku = asetukset, let asetusTeksti = try? String(contentsOfFile: asetusPolku, encoding: .utf8) else {
    fputs("Asetustiedostoa ei löydy. Käytä: --asetukset /polku/asetukset.txt\n", stderr); exit(2)
}
var seuratut: [String] = []
var kohdeKansio: [String: String] = [:]   // pääte -> kohdekansio
for raaka in asetusTeksti.split(separator: "\n") {
    let rivi = raaka.trimmingCharacters(in: .whitespaces)
    if rivi.isEmpty || rivi.hasPrefix("#") { continue }
    guard let kp = rivi.firstIndex(of: ":") else { continue }
    let vasen = rivi[..<kp].trimmingCharacters(in: .whitespaces)
    let oikea = rivi[rivi.index(after: kp)...].trimmingCharacters(in: .whitespaces)
    if vasen.lowercased() == "seuraa" {
        seuratut.append(laajenna(oikea))
    } else {
        for p in oikea.split(whereSeparator: { $0 == " " || $0 == "," }) {
            let pt = p.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
            if let aiempi = kohdeKansio[pt], aiempi != laajenna(vasen) {
                fputs("Varoitus: pääte .\(pt) on asetuksissa kahdesti – käytetään \(vasen)\n", stderr)
            }
            kohdeKansio[pt] = laajenna(vasen)
        }
    }
}

if seurattavat { seuratut.forEach { print($0) }; exit(0) }

// Avaa jokainen kansio kerran, jotta macOS kysyy luvat heti asennuksessa.
if pyydaLuvat {
    var kansiot = seuratut
    for k in Set(kohdeKansio.values) {
        var p = k
        while !fm.fileExists(atPath: p) && p != "/" { p = (p as NSString).deletingLastPathComponent }
        kansiot.append(p)
    }
    var ok = true
    for k in Set(kansiot) {
        if (try? fm.contentsOfDirectory(atPath: k)) == nil { print("EI LUPAA: \(k)"); ok = false }
    }
    exit(ok ? 0 : 1)
}

// ---- Järjestäminen ----
// Keskeneräiset lataukset ja väliaikaistiedostot jätetään rauhaan.
let keskeneraiset: Set<String> = ["crdownload", "download", "part", "partial", "tmp", "opdownload", "icloud"]

func vapaaPolku(_ kansio: String, _ nimi: String) -> String {
    let runko = (nimi as NSString).deletingPathExtension
    let paate = (nimi as NSString).pathExtension
    var polku = kansio + "/" + nimi, n = 2
    while fm.fileExists(atPath: polku) {
        polku = kansio + "/" + runko + " (\(n))" + (paate.isEmpty ? "" : "." + paate); n += 1
    }
    return polku
}

let ajo = ISO8601DateFormatter().string(from: Date())
var siirretty = 0, virheita = 0
try? fm.createDirectory(atPath: tukikansio, withIntermediateDirectories: true)
if !fm.fileExists(atPath: historia) { fm.createFile(atPath: historia, contents: nil) }
let historiaKahva = FileHandle(forWritingAtPath: historia)
historiaKahva?.seekToEndOfFile()

kierros: for _ in 0..<24 {               // korkeintaan ~2 min odottelua kesken olevien latausten takia
    var odottaa = false
    for kansio in seuratut {
        let nimet: [String]
        do { nimet = try fm.contentsOfDirectory(atPath: kansio) }
        catch {
            loki("VIRHE: ei pääsyä kansioon \(kansio) – anna lupa: Järjestelmäasetukset → Tietosuoja ja turvallisuus → Tiedostot ja kansiot → Tiedostojärjestäjä")
            virheita += 1; continue
        }
        for nimi in nimet.sorted() where !nimi.hasPrefix(".") {
            let polku = kansio + "/" + nimi
            var onKansio: ObjCBool = false
            guard fm.fileExists(atPath: polku, isDirectory: &onKansio), !onKansio.boolValue else { continue }
            let paate = (nimi as NSString).pathExtension.lowercased()
            let attr = (try? fm.attributesOfItem(atPath: polku)) ?? [:]
            let ika = Date().timeIntervalSince((attr[.modificationDate] as? Date) ?? .distantPast)
            // Odotetaan vain käynnissä olevia latauksia; hylätyt vanhat jätetään huomiotta.
            if keskeneraiset.contains(paate) { if ika < 600 { odottaa = true }; continue }
            guard let kohde = kohdeKansio[paate], kohde != kansio else { continue }
            // Firefox luo tyhjän paikkamerkin + .part-tiedoston latauksen ajaksi.
            if fm.fileExists(atPath: polku + ".part") { odottaa = true; continue }
            if ika < 5 { odottaa = true; continue }
            if (attr[.size] as? NSNumber)?.intValue == 0 { continue }

            if kokeile { loki("SIIRTÄISI  \(polku)  →  \(kohde)/"); siirretty += 1; continue }
            do {
                try fm.createDirectory(atPath: kohde, withIntermediateDirectories: true)
                let uusi = vapaaPolku(kohde, nimi)
                try fm.moveItem(atPath: polku, toPath: uusi)
                loki("SIIRRETTY  \(polku)  →  \(uusi)")
                historiaKahva?.write("\(ajo)\t\(polku)\t\(uusi)\n".data(using: .utf8)!)
                siirretty += 1
            } catch {
                loki("VIRHE: \(nimi): \(error.localizedDescription)"); virheita += 1
            }
        }
    }
    if !odottaa || kokeile { break kierros }
    sleep(5)
}

if siirretty > 0 || virheita > 0 || kokeile {
    loki("Valmis: \(siirretty) \(kokeile ? "siirtyisi" : "siirretty"), \(virheita) virhettä")
}
exit(virheita == 0 ? 0 : 1)

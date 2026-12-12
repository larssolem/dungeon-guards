# Kontrolljournal for visuell utvikling

[Hovedplan og oppgave-ID-er](visuell-utviklingsplan.md) · [Kamp og evner](visuell-kamp.md) · [Utstyr og miljø](visuell-utstyr.md) · [Kamera og belønning](visuell-kamera.md)

**Status** · Fase 1–4 er klare for manuell gjennomgang. 0 av 4 faser godkjent. 0 av 12 gjennomganger godkjent. Kartlegging og måling av dagens versjon teller ikke som godkjenning av kommende funksjoner.

## Referansekontroll 12. desember 2026

**0.4 · Katalogene er kartlagt.** Tre GPT‑6.3-agenter gjennomgikk hvert sitt område. Hovedkontrollen avstemte listene og koblet dem til fasene. De 55 kampkontrollene omfatter 6 følgesvenner, 17 klasser, 20 prestisjeklasser og 12 bosser. De 150 grafikkontrollene omfatter 12 våpenpakker, 4 rustninger, 12 opphav fordelt på 5 kroppsvarianter, 101 lokasjoner og 21 dungeonetapper. Kameralista har 16 kontrollpunkter. Ved oppstart sto alle 221 detaljkontrollene åpne.

**0.1–0.3 · Delvis gjennomført av hovedagenten.** Referansen bruker Godot 4.7.2 og skriptavtrykk `dd214276c7f1bba4ddcd98af5c0857dd9e4224e6cc5834f28ef07cfabe845e0e`. Beregn avtrykket fra prosjektroten med `find game tests tools -name '*.gd' -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum`. Det dekker GDScript, ikke modeller og teksturer.

| Prøve på eksisterende spill | Resultat | Grunnlag |
|---|---|---|
| Isolerte tester | 20 av 20 bestått | Alle skript direkte under tests |
| Skriptkontroll | 86 av 86 uten feil og advarsler | Alle GDScript-filer i prosjektet |
| Hovedscene | Ren oppstart i 30 bilder | Godot uten grafikk |
| Bossprøver | Glødborgen 177/200, Stormspire 28/200, Gravklokke 48/200 | [Måleverktøy](../tools/plan_trials.gd) med argument 20, identisk utskrift med forrige måling |

### Første gjennomføring · 12. desember 2026

**0.1–0.2** · AMD Radeon RX 9070 XT, OpenGL Compatibility, 1200 × 800. [Opptaksverktøyet](../tools/visual_trials.gd) lagrer gruppe, oppsett og hendelser i JSON ved siden av de lokale opptakene i `build/visual-review/{before,after}`. Kjør med `godot --audio-driver Dummy --script tools/visual_trials.gd -- /absolutt/utmappe` og eksisterende målmappe. Uten ekstra argument tas S1–S4 opp. Bruk siste argument `fight` for arena, `side` for treff og `benchmark` for ytelse. Filmene er satt sammen av bildene ved 60 bilder/s.

Før endringer var 95-persentilene 7,238, 7,249 og 7,233 ms. Under utvikling var de 7,040, 7,016 og 7,032 ms. Etter 10 og 20 rundturer var minnebruken uendret innen hver serie, henholdsvis 59 010 650 og 59 409 764 byte før og under utvikling. Begge hadde 16 synlige mesh og 10 skjeletter, med 277 og 281 noder. Den andre serien brukte en virtuell Gamescope-skjerm. Gjenta med identisk skjermoppsett etter siste finpuss før ytelsen godkjennes.

**0.3 og 1.1–1.2** · S1–S4 er korte, kontrollerte utsnitt. Sniking og retur i S1 og hele utstyrsbyttet i S4 gjenstår. I 600 prøver per strekning var største målte fotavvik under 0,04 mm. Minste avstand var 0,812 m ved inngangen, 0,839 m mot direkteruten og 0,928 m mot bossen. Sluttutfallet nådde 0,983 m/s avrundet oppover. Sideopptaket (`build/visual-review/after/side.mp4`) viser 200 HP i bilde 20 og 188 HP med skadetall i bilde 21, telt fra null. Perspektivet skjuler deler av våpenet. Grensen på to bilder mellom fysisk kontakt og reaksjon må fortsatt bekreftes for alle startplasser. Kontroller også farten ved to raske målbytter.

**1A–1C** · Tre GPT‑6.3-agenter arbeidet parallelt med helt, fiende og følgesvenner. Hovedagenten integrerte visningen og gjennomgikk opptakene. Siste skriptavtrykk er `723020a9abb84b30e3d78abcf90085ec129f43533fa8b47aac5587118dc50681`. Filmene er fra før den siste justeringen av HP på direkteruten. Etter justeringen besto 24 av 24 isolerte tester, alle 96 skriptkontroller og 30 bilder av hovedscenen uten feil eller advarsler. Bossprøvene ga identisk utskrift med referansen. Full kamp med synlig logg, full variantkontroll og ny uavhengig sluttvurdering gjenstår.

## Fase 2–4 · Automatisk kontroll

12. desember 2026 · Godot 4.7.2 · GDScript-avtrykk `f8ba62b46ba885ce1d14ec668f96a52b4a884ad1311834b48967f6ab05ec6cf4`. Tre GPT‑6.3-agenter utviklet utstyr, evner og bosseffekter. Hovedagenten utviklet miljøer, kamera og belønningsvisning, integrerte endringene og kjørte felleskontrollen. Etter avtale gjenstår manuell vurdering. Tidligere opptak fra fase 1 viser eldre figurer og effekter.

- [x] **2.1–2.3** · [Utstyr](../tests/equipment_view.gd) prøvde 17 klasser, fem kroppsvarianter, 12 våpenpakker, fire rustninger, fjerning og bytte på samme modell. 40 GLB-filer ble eksportert fra Blender og importert i Godot. Modeller i 3D-portretter og i verdenen har utstyr. De små malte portrettene i gruppelista er statiske.
- [x] **2.4–2.6** · [Områder](../tests/area_view.gd) lastet 101 lokasjoner og 21 etapper. Testen kontrollerte miljøeffekter, markeringer, kamera og inntil seks aktive lokale lys, med to plasser igjen til kamp og mål. [Rutene](../tests/location_routes.gd) kontrollerte delte teksturer. Se også ytelsesprøven nedenfor.
- [x] **3.1–3.2** · [Evner](../tests/skill_signatures.gd) skilte 17 poseringer og 37 former uten bruk av farge. Testen omfatter også passive effekter og biklasse. Visningsdata følger hendelsene.
- [x] **3.3–3.6** · [Bosseffekter](../tests/boss_effects.gd) kontrollerte alle 12 bosser, åtte elementer, vern, avbrudd og kombinasjoner. Bossene bruker egne tredimensjonale effekter med de eksisterende animasjonene.
- [x] **4.1–4.5** · [Kamera og oppgjør](../tests/cinema.gd) prøvde grenser, bossutsnitt, musehjul, kino, gjenoppretting, avvist lagring, nytt forsøk, nivåhopp, automatisk salg og omstart. Grafikkprøven kontrollerte begge språk, størrelsen på knapperekka og et gjengitt kinobilde ved 1200 × 800 og 1920 × 1080 på virtuell skjerm.
- [ ] **Manuell kontroll** · Prøv S1–S6, særlig utstyr i fall, gjenkjennelighet uten tekst, flere samtidige evner, lesbarhet ved ytterste zoom, knapper og menyer, samt oppgjør mens kino er aktiv. La variantlistene og A–C stå åpne fram til gjennomgang.

**Felleskontroll** · 29 av 29 testskript, 107 av 107 skriptkontroller og 30 bilder av hovedscenen uten feil eller advarsler i isolerte Godot-kjøringer. Alle 600 bossprøvene ga identisk utskrift med referansen. Lokale bevis ligger i testloggen (`build/visual-review/phase234/checks.log`), bossprøvene (`build/visual-review/phase234/trials`) og ytelsesloggen (`build/visual-review/phase234/bench.log`). Gamescope ga egne driver- og tastaturmeldinger utenfor Godot.

**Ytelse** · Slaggkongen i 1200 × 800 på virtuell skjerm ved 144 Hz. Etter 30 sekunder oppvarming var 95-persentilene for tre perioder på 60 sekunder 7,028, 7,049 og 7,039 ms. Medianen var 7,039 ms mot 7,032 ms i den virtuelle testen fra fase 1. Etter både 10 og 20 rundturer var det 29 synlige mesh, 10 skjeletter, 349 noder og 62 377 627 byte statisk minne. Det er om lag 3 MB mer enn i fase 1. Målingen gjelder denne scenen og skjermfrekvensen.

## Ansvar og rekkefølge

1. Før implementering registreres resultatene fra fase 0. Arbeidet med kataloger, testprofiler og referansemålinger kan gå parallelt.
2. Under hver fase kan oppgaver i forskjellige filer utføres parallelt. Avtal felles hendelsesfelter, modellfester og kameratilstand først. Én person eller agent har ansvar for å samle endringene og teste den samlede versjonen.
3. A kontrollerer oppgave for oppgave mot kode og automatiserte tester. B spiller scenene i Godot med grafikk og ser på bevegelse over tid. C gjentar alle feilscener etter rettelser, kjører felleskontrollen og sjekker tidligere godkjente faser. Gjennomfør C også hvis A og B ikke fant feil.
4. Bruk en annen kontrollør enn den som implementerte ved B eller C. Registrer navn eller agent, versjon, dato, funn og bevis. En kontroll uten disse opplysningene forblir åpen. Ved ny endring etter C åpnes berørte runder igjen.
5. En feil i en tidligere fase åpner også den fasens oppgave og kontroll. Endelig godkjenning krever 12 godkjente runder, full variantdekning og null uløste krav eller feil.

## Faste scener

Bruk samme starttilstand for sammenligningen. Oppgi eventuelle avvik, og lagre referansen før første endring. Opptak skal vise hele handlingen fra opptakt til retur. Et enkelt bilde dokumenterer utseende, men kan ikke vise glidning eller timing.

| ID | Oppsett | Hva som skal kontrolleres |
|---|---|---|
| S1 | Kriger, sniker, vokter og feltlege. Gå fra gruveinngangen til krysset og videre til direkte rute. Prøv også sniking og returen. | Oppstilling, svinger, gulvkontakt, avstand, rytme og overgang mellom gange og ro. |
| S2 | Samme gruppe. Bruk `DungeonMap.generate("deep", 5, 9181, "Slaggkongen")`, fra `merge` til `hall`, vokter i front. Bytt aktiv figur og prøv alle startplassene. | Følg hver fot, kontakt mellom angriper og mål, treffreaksjon, retur, avbrudd, faseskifte og død. Bruk både isolert visning og en reell kamp. |
| S3 | Gruppe med grunnklasse, biklasse og prestisje som tilkaller. Gjenta med to eiere. Lagre og åpne midt i kampen. | Alle seks roller, riktig eier, flere samtidige modeller, støtte, angrep, bortfall og gjenoppliving. |
| S4 | To helter av samme klasse med ulikt utstyr. Bytt utrustning i leiren, planlegg et bytte underveis og last oppsettet på nytt. | Portrett og verden, grep, skygge, deformasjon, mørkt og lyst område, trapp, smal passasje og rom med tak. |
| S5 | Fire helter, flere fiender, Våt og lyn, vern, kombinasjon og bossvarsel. Prøv alle 17 klasser, prestisjevariantene og bossene i delplanen. | Sammenlign logg, mål, tidspunkt og synlig effekt. Prøv avbrudd, motstand, bom og dødelig treff. |
| S6 | Endre vinkel og zoom. Bruk kinomodus under kamp, faseskifte, seier og nivåøkning. Gjenta med tap, lagringsfeil, ny oppstart og frakoblet fremdrift. | Spillbildet forblir synlig. Gjenopprett valgene ved nåværende hendelse. Kontroller at belønning, rapport og varsling har riktig antall. |

### Foreslåtte godkjenningsgrenser

Avklar eventuelle endringer i grensene før implementering og noter begrunnelsen. Tallene nedenfor er krav i planen, ikke nye måleresultater.

- **Fotfeste og bevegelse** · Bruk [bevegelsestesten](../tests/abilities.gd) og gjenta S1–S2 med minst 240 posisjoner per rute. Mål horisontalt avvik i verdenskoordinater mens samme fot er plantet. Krev under 2 mm i disse testene, minst 500 sammenhengende kontaktprøver per rute og over 0,77 m mellom heltenes midtpunkter under transport. Kontroller i tillegg svingfase, trapp og overgang til ro i opptak.
- **Nærkamp** · Film ved 60 bilder/s. Merk første kontakt og første reaksjon. Godta høyst to bilders avvik. Mål treff mot synlig modell og våpen, også fra siden. Behold grensen på 1,3 m/s for det korte sluttutfallet i den eksisterende testen. Registrer tilnærmingen separat. Ingen angrep skal kreve at helten passerer gjennom en annen figur.
- **Ytelse** · Samme maskin, oppløsning, kamerabane, lys og gruppe. Varm opp i 30 sekunder og mål tre like 60-sekunders sekvenser før og etter. Sammenlign medianen av kjøringenes 95-persentil for bildetid. Undersøk og rett tilbakegang over 10 %. Sammenlign modellantall og minne etter to serier på ti rombytter tilbake til samme scene. Ingen stadig voksende mengde ubrukte modeller.
- **Visuell lesbarhet** · Kontroller norsk og engelsk ved 1200 × 800 og 1920 × 1080 med vanlig kamera og ytterste zoom når den finnes. Ingen klipping av knapper, kampvarsler eller viktig tekst. Spilleren skal kunne finne tilbake fra kinomodus med både mus og tastatur.
- **Spilltilstand** · Samme frø og profil skal gi samme handlinger, skade, HP, XP, gull, funn og sluttresultat. Registrer nye visningsfelt separat. Gjentatt visning av en rapport skal aldri gi ekstra belønning.

## Tolv gjennomganger

Kryss av i lista etter at bevis er registrert under «Kontrollposter». Fasegodkjenningen i hovedplanen er siste steg i hver fase.

### Fase 1
- [ ] 1A · Kontroller 1.1–1.7, eier og mål i hendelser, samtidige innkallinger, eldre lagringer og automatiske regresjonstester.
- [ ] 1B · Gjennomfør S1–S3. Se gjennom minst én full kamp uten kamplogg og én med logg. Dokumenter både normal hastighet og enkeltbilder rundt treff.
- [ ] 1C · Gjenskap hvert funn, gjenta S1–S3 etter rettelser og sammenlign målinger med fase 0. Kjør felleskontrollen.

### Fase 2
- [ ] 2A · Kontroller 2.1–2.6 og hver rad i utstyrslista. Verifiser katalogdekning, import, delte ressurser og at bytter gjelder rett helt.
- [ ] 2B · Gjennomfør S4 og prøv S1–S3 med nytt utstyr. Se etter kryssende modeller, flimring, skjulte figurer og endret lys ved kamerabevegelse.
- [ ] 2C · Gjenta feilscenene, kontroller alle områder og mål ytelse etter rombytter. Gjenta fase 1 og felleskontrollen.

### Fase 3
- [ ] 3A · Kontroller 3.1–3.6 mot hver katalog-ID. Finn manglende hendelser og feilaktig gjenbruk av grunnklassens effekt.
- [ ] 3B · Gjennomfør S2, S3 og S5. Se evnene både enkeltvis og samtidig. Kryss av hver variant etter visuell kontroll.
- [ ] 3C · Gjenta feilscenene og S1–S5, inkludert lasting midt i et faseskifte. Sammenlign kampresultat og ytelse med fase 0. Kjør felleskontrollen.

### Fase 4
- [ ] 4A · Kontroller 4.1–4.5 mot kameratester, innstillinger, tastaturfokus, lagring, rapport og gjenopptak.
- [ ] 4B · Gjennomfør S6 og vis S1–S5 med de nye kamerainnstillingene. Test alle språk- og oppløsningskombinasjoner, også med åpne paneler.
- [ ] 4C · Gjenta feilscenene, hele S1–S6 og felleskontrollen. Bekreft at spillerens profil og betjening fungerer etter omstart.

## Felleskontroll

Kjør fra prosjektroten med Godot 4.7.2. Bruk isolert testdata per skript, kontroller både returkode og logg og behold utdataene per kjøring. Kjør også grafikkprøven i et vindusmiljø. Denne erstatter ikke manuell kontroll av scenene.

```bash
set -eu
base=$(mktemp -d)
echo "$base"
verify() {
    local name="$1"
    shift
    local dir="$base/$name"
    mkdir -p "$dir"
    XDG_DATA_HOME="$dir" godot "$@" >"$dir/output.log" 2>&1 || { cat "$dir/output.log"; return 1; }
    if grep -E 'SCRIPT ERROR|ERROR|WARNING|FAILED' "$dir/output.log"; then return 1; fi
}
for test in tests/*.gd; do verify "test-$test" --headless --script "$test"; done
while IFS= read -r -d '' script; do
    verify "check-$script" --headless --check-only --script "$script"
done < <(find . -type f -name '*.gd' -print0)
verify startup --headless --quit-after 30 res://game/main.tscn
verify balance --headless --script tools/plan_trials.gd -- 20
verify graphics --audio-driver Dummy --script tests/abilities.gd
```

Sammenlign bossmålingene med [tidligere kontroll](kontrollrunde.md). Loggfør faktiske tall og forklar alle forskjeller. Behold testutskrifter og relevante opptak sammen med kontrollposten uten å legge personlige lagringer i prosjektet.

## Kontrollposter

Kopier raden per kontroll. Ett bevis kan dekke flere oppgaver hvis posten angir hva som er verifisert for hver ID. Merk gjentatte runder med løpenummer, for eksempel 1C.2. Behold også tidligere avvik.

| Dato og versjon | Kontrollør og rolle | Runde og oppgave-ID | Scene, oppsett og frø | Forventet og observert | Bevis eller teststi | Resultat og funn-ID |
|---|---|---|---|---|---|---|
| 12.12.2026 · 723020a9 | Hovedagent | 1A · 1.1–1.4 | S2, 9181 og ni fiendetyper | Alle fire startplasser, målbytte, lett og kritisk treff, blokkering, immunitet, fall og skygger testet | [Kamp](../tests/combat_view.gd) og [fiender](../tests/enemy_motion.gd) | Delvis. Sjekk siste treff visuelt for alle typer |
| 12.12.2026 · 723020a9 | Hovedagent | 1A · 1.5–1.7 | Fire helter i 30 s og S3 | Stabil fot, flere eiere, gjenoppliving, gjenoppretting og gamle hendelser. 222 hendelser ga samme resultat uten visningsfeltene | [Helter](../tests/party_life.gd), [følgesvenner](../tests/companions.gd) og S3 (`build/visual-review/after/S3.mp4`) | Bestått for funksjonskravene |
| 12.12.2026 · før siste HP-justering | Hovedagent | 1B–1C · 1.1–1.7 | Arena 9181, kriger, stifinner, vokter og druide | Hele kampen uten logg og enkeltbilder ved treff | Slaggkongen (`build/visual-review/after/Slaggkongen.mp4`) | Delvis. Se V1–V3 |

## Funn og ny kontroll

| ID og alvor | Berørt krav | Slik gjenskapes feilen | Ansvarlig og rettelse | Ny test og bevis | Lukket av og dato |
|---|---|---|---|---|---|
| V4 · høy | 4.3 | Utvid visningen mens beholderen styrer størrelsen | Hovedagenten frikoblet størrelsen i kino og gjenopprettet den ved retur | cinema.gd med grafikk på begge oppløsninger | Automatisk omprøve 12.12.2026 |
| V5 · middels | 3.3 | Sammenlign syre og gift uten farge | Bossagenten skilte stigende bobler fra syresprut i bue | boss_effects.gd besto etter endringen | Automatisk omprøve 12.12.2026 |
| V1 · høy | 1.1–1.2 | Bytt mål eller gå inn i nytt rom | Hovedagenten knyttet plassene til første og siste mål og jevnet ut innmarsjen | tests/combat_view.gd og S2 | Posisjonshopp rettet 12.12.2026, fart ved raske bytter åpen |
| V2 · middels | 1.3–1.4 | Se siste slag mot Slaggkongen | Hovedagenten jevnet ut vending og beholdt HP til treff | Bilde 2239 viser 4 HP, 2241 viser kritisk treff. Direkteruten deler HP-funksjon med romkamp | Hovedagent 12.12.2026 for bossen. Ny film av direkteruten gjenstår |
| V3 · middels | 1.6 | Dragen skjules bak stifinneren i S3 | Hovedagenten flyttet følgesvennene fra hverandre | S3, bilde 54 og 322 | Hovedagent 12.12.2026 |

## Sluttgodkjenning

- [ ] Fase 0 og alle oppgaver i hovedplanen er dokumentert. Variantlistene stemmer med gjeldende kataloger.
- [ ] Alle tolv gjennomganger er bestått på relevante versjoner. Hvert funn har dokumentert ny kontroll.
- [ ] Sluttkontrollen i hovedplanen er gjennomført og beskrevet nedenfor.

**Beslutning** · Ikke vurdert. Fyll inn dato, kodeversjon, kontrollør, måleresultater, eventuelle begrensninger og lenke til samlede bevis.

## Tilleggskontroll av leir og portretter · 12.12.2026

Skriptavtrykk `86f8d96aa1826d7cd847b164571523732d57f0edc178ab8f329679a53dc65821`. Alle 30 testskript og 109 skriptkontroller besto i isolerte datamapper. Oppstart med 30 bilder, de 600 bossforsøkene og grafikkprøven med Dummy-lyd var uten feil eller advarsler. [Kontrollskriptet](../tools/verify.sh) dekker den hodeløse delen. Se [måleresultatene](kontrollrunde.md).

Nye klasser og opphav bruker poserte 3D-portretter i gruppelista. Originalfigurene beholder de malte portrettene. Ved 1200 × 800 ble gruppa med trollmann, druide, barbar og åndemaner, leirbygningene og butikken kontrollert. Navnet i butikkvelgeren ble feiloversatt og er nå unntatt oversettelse. Den midlertidige bildeprøven avsluttet først før lydavspilleren frigjorde ressursene. Etter en kort ventetid ved avslutning var loggen ren. Lokale bevis ligger i `build/visual-review/camp/`. Denne prøven dekker et utvalg av figurene.

## Utfordringsmeny · 12.12.2026

Skriptavtrykk `1fa287877f656c2a617d72da0637ac51b311cf114963dc88273dae54f15823fb`. Alle 30 tester, 110 skriptkontroller og oppstart i 30 bilder besto uten feil eller advarsler. De 600 bossforsøkene ga identisk utskrift med referansen. Lokale logger og bilder fra kontrollen ved 1200 × 800 ligger i `build/visual-review/weekly/`. Etter bildeprøven ble tidsgrensen formatert som minutter og sekunder. Se [kontrollrapporten](kontrollrunde.md) for ukeskiftet.

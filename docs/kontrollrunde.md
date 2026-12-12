# Kontroll av de fem utviklingsmålene

Gjennomført 12. desember 2026 i Godot 4.7.2 med egen testmappe. [Sjekklista](utviklingsplan.md) angir kriteriene, og [spillguiden](kampvalg.md) viser hvor valgene finnes.

## Hva som ble kontrollert

| Punkt | Prøve | Dekning |
|---|---|---|
| 1A–1F | [Figurvekst](../tests/character_growth.gd), [klassepar](../tests/multiclass.gd), [klasseveier](../tests/guild.gd), [evnebok](../tests/abilities.gd), [plantest](../tests/plan.gd) | Nivå 1–20 for de ni nye klassene som hovedklasse og biklasse, 272 ordnede par, to utvalgte veier per ny klasse, eksklusive grener og fjerning av ugyldige valg. Alle 360 par av opphav og bakgrunn prøves med kriger. |
| 2A–2G | [Glødborgen](../tests/citadel.gd), [krigsråd](../tests/command.gd), [plantest](../tests/plan.gd), [bossmåling](../tools/plan_trials.gd) | Fast kast med Lynspyd og to mål, elementstein, våt, motstand, immunitet, svakhet, vern, målbytte, død, gjenoppliving, varighet og faseskifte. Stormspire og Gravklokke kjøres også som hele forsøk. |
| 3A–3F | [Strategi](../tests/strategy.gd), [søket](../tests/depth.gd), [plantest](../tests/plan.gd) | Én kamp for hver feltlegeprioritet, også overlappende behov. 30 av 101 HP utløser sterk heling, 30 av 100 gjør det ikke. Nesting, profiler, venting, sirkler, reservehandling, søk på én figur og låser. |
| 4A–4G | [Laugsplan](../tests/guild_plan.gd), [dybde](../tests/depth.gd), [plantest](../tests/plan.gd) | To kopier av samme modell, køreservasjon, omsmiing, lås og demontering. Automatisk salg av enda en kopi, kontroll mot dobbel utbetaling og ny innlasting. Kontroll av riktig boss, blandede sett, tre deler og legendarisk samspill. |
| 5A–5E | [Prestisje](../tests/prestige.gd), [plantest](../tests/plan.gd) | Gammel profil, avbrutt bekreftelse, opprykk 1–10, avvist ellevte opprykk, ny fordeling og gjenåpning av vanlige evner. Alle klassene testes med fem grader og én bruk per kamp. Blodmagiker, Tidsvever og Drageridder prøves på samme figur. |
| Felles | [Grensesnitt](../tests/interface.gd), [plantest](../tests/plan.gd), [dungeonløkken](../tests/dungeon_loop.gd) | Lagring, pågående tur, norske og engelske menytekster, kampoppsett, visning av lager og simulert natt. |

## Gjennomganger og rettelser

1. De første kontrollene avdekket manglende klassevalg på nivå 18 og 20, feil opphavsvalg ved gjenbruk av figurmodeller og et kast uten initialisert resonans. Disse ble rettet. Målingene med skriptfeil ble forkastet.
2. Gjennomgangen av kamp og utstyr avdekket at en del kunne telle som sin egen dublett i prøven. Den avdekket også manglende bossmål i laugsplanen og at Våt kunne få for mye av æren ved vern. Kontrollene dekker nå alle tre. Feltlegens prosentgrense bruker det nøyaktige HP-forholdet.
3. Ved ny gjennomgang ble venting koblet til selve turrekkefølgen. En sirkel eller en manglende figur blokkerer ikke kampen. Arenasøket kan låse enkeltvalg. Biklasser med magi fikk sekundærformler, og tilbakefallet til Glørnål når Lynspyd allerede er valgt ble bevart.
4. Sluttkontrollen omfatter alle 20 testprogrammer, inkludert [regresjonstestene](../tests/review.gd), gjennomlesing av loggene og en gjentakelse av hele bossmålingen. Testene for Lynspyd og salg kontrollerer også det faktiske runekastet og saldoen etter ny innlasting.

## Åtte timer med samme startfrø

[Plantesten](../tests/plan.gd) starter en kø på 150 forsøk med vokter, trollmann, druide og feltlege på vanlig nivå 20. Gruppa bruker dybde 2, Samlet angrep, automatisk demontering og et arbeidslag som samler malm. Startfrøet er 9181.

Etter ti minutter lagres profilen og leses inn igjen. Den ene kopien kjøres i 60-sekunders steg og den andre får resten av åtte timer i ett steg. Testen sammenligner hele profilen, inkludert XP, gull, figurer, funn, materialer, aktive hendelser, kø, arbeidslag og rapport. Resultatet var identisk. Ved åttetimersgrensen viste rapporten 58 beseirede bosser, serienummertelleren var 59 og arbeidslaget hadde samlet 310 malm. En kommende belønning kan være trukket før etappen er bokført. Køen var fortsatt aktiv.

## Målinger på like kart

[Arenaverktøyet](../tools/plan_trials.gd) bruker Dypgruvene, nivå 20, dybde 3, Samlet angrep, ingen prestisje, ingen trening og samme grunnutstyr. Alle forsøk bruker de samme fire hovedklassene. Hver serie har 20 startfrø i rekkefølge fra henholdsvis 9181 og 34821. Arenaen nullstiller startfrøet før neste forsøk selv etter et tidlig tap.

Ved **vanlig** får vokteren sin vanlige tur. **Våt** bruker Gjennombløt i første runde. **Avbryt** prøver å bryte konsentrasjon i første runde. Trollmannen har Lynspyd og enten Lysbønn med hellig pil eller Smeltekunst med syrepil. Druiden kan også gjøre mål våte. Rapportert ekstraskade i tabellen tilhører bare vokteren.

Etter andre gjennomgang av kampmotoren og startattributtene gikk Glødborgen fra 174 til 177 seire, Stormspire fra 26 til 28 og Gravklokke fra 58 til 48. Hver prøve omfatter 200 forsøk. Åttetimersprøven ga de samme tallene som før.

### Glødborgen

| Startfrø | Skole | Åpning | Seire | Bosser/t | Min/skår | Rundegrense | Ekstra lynskade |
|---:|---|---|---:|---:|---:|---:|---:|
| 9181 | Lysbønn | Vanlig | 17/20 | 4,38 | 6,85 | 3 | 0 |
| 9181 | Lysbønn | Våt | 19/20 | 5,00 | 6,00 | 1 | 1586 |
| 9181 | Lysbønn | Avbryt | 17/20 | 4,38 | 6,85 | 3 | 0 |
| 9181 | Smeltekunst | Vanlig | 18/20 | 4,78 | 6,28 | 2 | 0 |
| 9181 | Smeltekunst | Våt | 20/20 | 5,35 | 5,61 | 0 | 1543 |
| 34821 | Lysbønn | Vanlig | 16/20 | 4,06 | 7,39 | 4 | 0 |
| 34821 | Lysbønn | Våt | 17/20 | 4,51 | 6,65 | 3 | 1670 |
| 34821 | Lysbønn | Avbryt | 16/20 | 4,06 | 7,39 | 4 | 0 |
| 34821 | Smeltekunst | Vanlig | 20/20 | 5,23 | 5,73 | 0 | 0 |
| 34821 | Smeltekunst | Våt | 17/20 | 4,64 | 6,47 | 3 | 1654 |

### Stormspire

| Startfrø | Skole | Åpning | Seire | Bosser/t | Min/skår | Rundegrense | Ekstra lynskade |
|---:|---|---|---:|---:|---:|---:|---:|
| 9181 | Lysbønn | Vanlig | 3/20 | 1,39 | 21,51 | 17 | 0 |
| 9181 | Lysbønn | Våt | 1/20 | 0,56 | 53,45 | 19 | 0 |
| 9181 | Lysbønn | Avbryt | 3/20 | 1,40 | 21,40 | 17 | 0 |
| 9181 | Smeltekunst | Vanlig | 3/20 | 1,27 | 23,64 | 17 | 0 |
| 9181 | Smeltekunst | Våt | 2/20 | 1,05 | 28,48 | 18 | 0 |
| 34821 | Lysbønn | Vanlig | 4/20 | 1,71 | 17,54 | 16 | 0 |
| 34821 | Lysbønn | Våt | 0/20 | 0,00 | — | 20 | 0 |
| 34821 | Lysbønn | Avbryt | 3/20 | 1,27 | 23,62 | 17 | 0 |
| 34821 | Smeltekunst | Vanlig | 6/20 | 2,33 | 12,89 | 14 | 0 |
| 34821 | Smeltekunst | Våt | 3/20 | 1,33 | 22,57 | 17 | 0 |

### Gravklokke

| Startfrø | Skole | Åpning | Seire | Bosser/t | Min/skår | Rundegrense | Ekstra lynskade |
|---:|---|---|---:|---:|---:|---:|---:|
| 9181 | Lysbønn | Vanlig | 3/20 | 1,42 | 21,17 | 17 | 0 |
| 9181 | Lysbønn | Våt | 5/20 | 2,19 | 13,70 | 15 | 956 |
| 9181 | Lysbønn | Avbryt | 2/20 | 0,94 | 31,75 | 18 | 0 |
| 9181 | Smeltekunst | Vanlig | 2/20 | 0,90 | 33,23 | 18 | 0 |
| 9181 | Smeltekunst | Våt | 6/20 | 2,85 | 10,52 | 14 | 918 |
| 34821 | Lysbønn | Vanlig | 6/20 | 2,85 | 10,53 | 14 | 0 |
| 34821 | Lysbønn | Våt | 6/20 | 2,02 | 14,82 | 14 | 1275 |
| 34821 | Lysbønn | Avbryt | 4/20 | 1,89 | 15,86 | 16 | 0 |
| 34821 | Smeltekunst | Vanlig | 6/20 | 2,87 | 10,46 | 14 | 0 |
| 34821 | Smeltekunst | Våt | 8/20 | 2,82 | 10,64 | 12 | 1108 |

I Glødborgen med Lysbønn ga våt åpning flere seire i begge kartserier. Med Smeltekunst vant gruppa alle 20 forsøkene med våt åpning i første serie og med vanlig åpning i andre serie. I Stormspire ga vokterens Våt ingen ekstra lynskade. I Gravklokke ga våt åpning med Smeltekunst til sammen 14 seire mot 8 med vanlig åpning. Tankestrek for minutter per skår betyr at gruppa ikke fikk skår.

De 600 forsøkene ble gjentatt med uendret spillkode og ga identiske utskrifter. Alle registrerte tap i denne målingen kom ved rundegrensen. Tid per skår inkluderer hvile og er et gjennomsnitt for hele serien. Det er ikke en garanti for når en bestemt utstyrsdel faller.

## Gjenta kontrollen

Kjør fra prosjektroten med en separat testprofil.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
for test in tests/*.gd
do
    log="$XDG_DATA_HOME/$(basename "$test").log"
    godot --headless --script "$test" > "$log" 2>&1 || exit 1
    if grep -E 'ERROR|WARNING|FAILED' "$log"
    then
        exit 1
    fi
    tail -n 1 "$log"
done
godot --headless --script tools/plan_trials.gd -- 20
```

## Avgrensninger

Testene bruker Godot uten grafikkvindu. Kontroller av menyer og språk dekker utvalgte tekster, valg og bredder. Det er ikke gjennomført en manuell gjennomspilling på alle skjermstørrelser. Nye klasser og opphav gjenbruker eksisterende portretter og modeller. Tallene teller katalogoppføringer, inkludert styrkegrader og kombinasjoner av felles effekter. Forsøkene kan gjentas, men 20 kart per serie og én hovedgruppe er for lite til å fastslå sluttbalansen eller rangere spilleropplevelsen mot andre rollespill.

## Leir og morgenrapport · 12.12.2026

Godot 4.7.2. [Leirtesten](../tests/camp.gd) prøver den gamle profilstrukturen uten bygninger, tre arbeidslag i en lagret kø, kodeimport med pågående tur, avkortet kode, priser og maksnivåer. Den sammenligner hele profiler etter ett frøforsøk og etter fem vanlige forsøk med romvalg og sykestue, først én tidsfrist om gangen og så i én stor beregning. Begge sammenligninger besto. Etter endring av historikken avdekket strategitesten at klassenavn hadde havnet blant måltallene. De lagres nå på historikkraden. Testen besto uendret.

Åttetimersprøven ga 58 bosser, 59 bytterull og 310 malm. Alle 30 måleradene fra 600 bossforsøk var byte for byte like den lagrede referansen fra fase 2–4. Glødborgen fikk 177 av 200 seire, Stormspire 28 av 200 og Gravklokke 48 av 200.

Lokale GM-formater ble testet med konstruerte svar. Faktiske språkmodeller, GitHub-hostet kjøring, nettleserens utklippstavle og installasjon av eksportert PWA inngikk ikke i prøven.

## Ukens ekspedisjon

[Leirtesten](../tests/camp.gd) starter kode 512796 ett sekund før mandag kl. 00.00 UTC. Etter lagring og ny innlasting sammenlignes et samlet oppgjør med ett steg per etappe. Begge ga identisk profil og ukeskisten for avreiseuka. Et nytt forsøk med samme kode etter ukeskiftet behandles som en vanlig ekspedisjonsutfordring.

Prøvene dekker også kodegrensene, avbrudd, en forbedret rekord, et langsommere forsøk, gjentatt oppgjør, gjenoppliving etter fall og de eksakte grensene for HP og tid. Menyen ble kontrollert i Godot ved 1200 × 800 på bokmål og engelsk, og den manuelle startknappen startet kode 9181.

## Regresjonskontroll etter kodegjennomgang

[Leirtesten](../tests/camp.gd) starter kode 9181 fra dybde 1 uten forbannelser. Utfordringen bruker dybde 3 og Blodjakt. Bare felleregelen endres i utkastet. Etter oppgjøret er den nye regelen aktiv, og dybde 1 uten forbannelser er bevart. Byggkoden underveis har den vanlige planen.

Testen dekker også omsmidde og legendariske settdeler, oppdatering av bygninger ved hjemkomst, bevaring av innlimt tekst, søk på tvers av språk og lasting uten magisk utstyr. En separat prøve med 988 lagrede oppsett ga 16 478 454 tegn med det gamle formatet og 183 190 tegn med komprimering. Begge kodene kunne importeres. De 23 WAV-filene ble gjenskapt i en midlertidig mappe og sammenlignet byte for byte med filene i spillet.

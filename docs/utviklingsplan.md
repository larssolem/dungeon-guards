# Dungeon Guards – utviklingsplan og sjekkliste

**Mål:** Spilleren skal kunne bygge ulike grupper, velge hvordan de reagerer i kamp, la dem spille gjennom natta og forstå hva som bør endres neste morgen.

Gjennomført 12. desember 2026. De 31 utviklingsoppgavene og sju felles kontrollene er gjennomgått. Den opprinnelige rekkefølgen og kriteriene er beholdt. Se [spillguiden](kampvalg.md) for fremgangsmåte og [kontrollrapporten](kontrollrunde.md) for tester, målinger og begrensninger.

**Fast føring:** Prestisje tas i leiren på nivå 20. Gruppa starter på nivå 1 med 0 XP og får én ny prestisjegrad per figur. Ingen bonus-XP fra prestisje eller dybde.

## Utviklingsplan

Numrene 1–5 i sjekklista følger de opprinnelige målene. Rundene under følger avhengighetene i spillet. En ny status må for eksempel kunne påvirke kamp, brukes i en regel og forklares i rapporten før vi bygger mange klasser rundt den.

| Runde | Arbeid fra sjekklista | Hva skal spilleren kunne gjøre etter runden? |
|---|---|---|
| 1. Skadetyper og samspill | 2A–2C, første del av 3A og 3E | Gjøre én fiende våt, prioritere den med Lynspyd og se nøyaktig hva kombinasjonen bidro med. |
| 2. Klasseidentitet og kampvalg | 1A–1C, 2D–2F | Bygge en barbar rundt raseri og en druide rundt naturmagi eller en følgesvenn. Teste to ulike utviklingsveier per klasse. |
| 3. Utstyr og jakt på funn | 4A–4F | Velge en boss for et bestemt funn, tilpasse gjenstanden og la trygge sorteringsregler behandle resten. |
| 4. Automatisk kampstyring | 3A–3F | Programmere feltlegen i eksemplet nedenfor, se hvorfor hver regel ble valgt og sammenligne resultatet med et annet oppsett. |
| 5. Prestisje | 5A–5D | Spille fra nivå 20 gjennom et opprykk med en ny spillestil. Prøv Blodmagiker og Drageridder først. |
| 6. Bosser og langtidsspill | 2G, 3F og felles tester | Møte bosser som belønner ulike gruppesammensetninger, og sammenligne aktiv spilling med en hel natt frakoblet. |

### Første leveranse – våt fiende og Lynspyd

[Lynspyd](../game/build_options.gd) bruker lyn. [Elementberegningen](../game/battlefield.gd) leser elementsteinen først. Den opprinnelige prøven under er dekket av [plantesten](../tests/plan.gd) og [arenaen](../tools/plan_trials.gd).

1. Lag en test med to fiender og fast startfrø. Mål et vanlig treff med Lynspyd uten elementstein.
2. Gi Lynspyd lynskade. Avklar og vis hva som skjer når en elementstein overstyrer skadetypen. Test begge tilfeller.
3. Gi en eksisterende figur en handling som gjør ett mål vått. La våt forsterke neste lyntreff og forsvinne ved treff eller utløpt varighet. Vis gjenværende varighet.
4. La runekasteren prioritere våte mål. Test at målbytte ikke flytter effekten, at immunitet respekteres, og at en annen handling velges hvis målet dør.
5. Vis i rapporten hvem som gjorde målet vått, hvor mye ekstra skade det ga og hva gruppa brukte av handlinger. Sammenlign mot vanlig angrep på samme kart.
6. Gjenta utenfor Glødborgen og etter lagring og innlasting. Kontroller at en lagret gruppe uten nye regler fortsatt kan fullføre en tur.

**Ferdig når** spilleren kan bygge kombinasjonen i menyen, se den virke i kampen og avgjøre fra rapporten om den var verdt å bruke. Den skal kunne tape mot en annen strategi på en lynimmun fiende.

## Sjekkliste for de fem målene

### 1. Dypere figurbygging

- [x] Nivåplan til 20, 17 hovedklasser, 272 ordnede biklassekombinasjoner, klasseevner og hybridteknikker.
- [x] Flere utviklingsvalg per klassevei, talentkrav og valg av kraftoppbygging og gren.
- [x] **1A** Gi hver ny klasse en egen ressurs eller mekanikk som endrer hvilke handlinger spilleren prioriterer. Start med raseri og naturmagi.
- [x] **1B** Bygg talenttrær med synlige krav, gjensidig utelukkende valg og en forhåndsvisning av hva som blir utilgjengelig ved ombygging.
- [x] **1C** Test hver ny klasse fra nivå 1 til 20, som hovedklasse og biklasse. Sjekk at ombygging fjerner ugyldige valg og beholder gyldige.
- [x] **1D** Utvid videre med paladin, munk, nekromantiker, trollmann, inkvisitor, oppfinner og åndemaner. Lag klasseveier med ulike kampplaner.
- [x] **1E** Gi flere opphav og bakgrunner egne løsninger på møter, rutevalg og ferdighetsprøver.
- [x] **1F** Utvid skoler, formler og talenter. Vis i evneboka hvilke ressurser, skadetyper, reaksjoner og kombinasjoner hvert valg støtter.

**Kontroll:** Sammenlign to grupper med samme hovedklasser, nivå og utstyrsbudsjett. Dokumenter et møte der endret spesialisering endrer hvilken taktikk som lønner seg.

### 2. Et langt dypere kampsystem

- [x] Ild og frost i Glødborgen, tre bossfaser, støttefiender, giftbølger, rensing, binding, provokasjon og ulvefølgesvenn.
- [x] **2A** Bruk felles regler for fysisk skade, ild, frost, lyn, syre, gift, hellig og nekrotisk skade på alle ruter. Vis motstand, immunitet og svakhet.
- [x] **2B** Lag varige effekter per figur og fiende. Definer kilde, varighet, gjentatt påføring, rensing og utløp for våt, blødning, gift, brann og sykdom.
- [x] **2C** Bygg kombinasjoner på tvers av figurer. Start med våt og lyn. Test deretter hvordan svekket motstand og elementskifte påvirker kombinasjonen.
- [x] **2D** Utvid bedøvelse, frykt, lammelse og stillhet. Gi både spilleren og fiendene mottiltak og synlige grenser for gjentatt kontroll.
- [x] **2E** Innfør konsentrasjon, varslede handlinger og avbrytelse. Vis hvilken effekt som opphører hvis konsentrasjonen brytes.
- [x] **2F** Gi flere følgesvenner og innkalte skapninger egne roller. Koble trussel, beskyttelse og målbytte til hva figurene faktisk gjør.
- [x] **2G** Lag flere fasebosser og fiendegrupper som samarbeider. Gi hver boss minst to praktiske mottiltak, slik at én bestemt klasse ikke blir obligatorisk.

**Kontroll:** Test samme effekt mot et normalt, motstandsdyktig og immunt mål. Test også målbytte, død, gjenoppliving, faseskifte og utløp ved rundeslutt.

### 3. Avansert automatisk kampstyring

- [x] Prioriterte regler med OG, ELLER og IKKE, vilkårsgrupper, målvalg, ressursgrenser, reaksjoner, kampfaser og rotasjoner.
- [x] Lagrede oppsett, sammenligning i arenaen og søk gjennom 108 kombinasjoner av felles gruppevalg.
- [x] **3A** La regler lese skadetype, svakhet, immunitet, kommende fiendehandling og gjenværende varighet på en bestemt figur eller fiende.
- [x] **3B** Støtt fritt nestede uttrykk og telling av sårede, falne og forgiftede figurer. Skill mellom samlet gruppehelse og antall figurer under en grense.
- [x] **3C** Lag koordinerte åpningssekvenser, venting på en alliert og reservehandlinger hvis forutsetningene faller bort.
- [x] **3D** Bytt automatisk mellom lagrede taktikkprofiler etter fiendegruppe, bossfase og ressurser. Vis hvilken profil som er aktiv og hvorfor.
- [x] **3E** Vis en trinnvis forklaring av avgjørelsen. Ta med faktisk verdi, grense, valgt mål, hoppede regler og brukt ressurs. Varsle om regler som aldri kan nås.
- [x] **3F** Utvid arenasøket til individuelle valg per figur. La spilleren låse viktige valg, sammenligne på nye kart og se effekten av ett talent eller én gjenstand.

**Prøve for feltlegen:** Lag følgende regler i menyen og spill av en testkamp for hver rad. Når flere vilkår stemmer, skal første mulige handling vinne.

| Prioritet | Vilkår | Handling |
|---|---|---|
| 1 | En alliert har falt | Gjenoppliv hvis mulig |
| 2 | Bossen lever og frontfiguren har under 30 % HP | Bruk sterk enkeltheling |
| 3 | Minst tre levende figurer har under 60 % HP | Bruk gruppeheling |
| 4 | En alliert er forgiftet | Rens gift |
| 5 | Under 25 % av helerens ressurs gjenstår | Spar ressursen og bruk en gratis handling |
| 6 | Målet er svakt mot hellig skade | Bruk hellig angrep |
| 7 | Ellers | Bruk vanlig angrep |

### 4. Et omfattende utstyrssystem

- [x] 12 magiske plasser, tre grunnutstyrsvalg, 91 sett, inkludert 51 klassesett fra monstre, tre opprinnelige legendariske gjenstander og nummererte bossfunn, fem graveringer, runesokkel og håndverk.
- [x] Omsmiing, manuell demontering, automatisk salg av sjeldne dubletter og utstyrsoppsett per dungeon.
- [x] **4A** Avklar hvilke av dagens tre grunnutstyrsvalg som skal bli egne utskiftbare funn. Bygg mot 12–16 plasser med reelle konkurrerende valg. Behold eksisterende utstyr ved innlasting.
- [x] **4B** Gi enkeltgjenstander en stabil identitet. La prefiks, suffiks, kvalitet og styrke variere. To eksemplarer av samme grunnmodell skal kunne lagres og behandles hver for seg.
- [x] **4C** Utvid sokler, edelstener, runer og fortryllelser. Tillat omsmiing av én egenskap med synlig pris og forhåndsvisning av hva som beholdes.
- [x] **4D** Lag unike gjenstander som endrer en evne, ressurs eller kombinasjon. Gi sett flere terskler og test at en blanding av sett også kan være nyttig.
- [x] **4E** Gi bosser egne funn og utstyrsoppsett. Vis hvor en del kan finnes og anslå tid til funn fra observerte resultater.
- [x] **4F** Lag prioriterte regler for behold, lås, selg og demonter med prøvekjøring. Beskytt utstyr i bruk, låste deler og deler reservert av aktive planer.
- [x] **4G** Utvid settutvalget mot tallmålet og fordel det på klasser, spillestiler, områder og vanskelighetsgrader.

**Kontroll:** Lag to like gjenstander med ulike egenskaper. Reserver den ene i neste oppdrag. Etter salg, demontering og innlasting skal riktig eksemplar være igjen og materialer bare være utbetalt én gang.

### 5. Dypere prestisjesystem

- [x] Frivillig opprykk ved nivå 20, ny start på nivå 1, ingen bonus-XP og individuelle planer. 20 klasser med fem grader hver og ti opptjente grader totalt per profil.
- [x] **5A** Vis krav, kommende valg og konsekvenser før opprykk. Behold allerede opptjente grader når nye krav innføres.
- [x] **5B** Gi prestisjeklassene egne aktive evner og alternative grener. Vis hvordan disse endrer hovedklasse, biklasse og kampregler.
- [x] **5C** Prøv Blodmagiker med helse som ressurs og Drageridder med en dragefølgesvenn. Test at automatisk bruk respekterer helsegrenser og målvalg.
- [x] **5D** Bygg Runemester rundt kombinerte runer, Dødsridder rundt livstapping og Tidsvever rundt turrekkefølge. Test kryssvirkninger mellom to prestisjeklasser.
- [x] **5E** Utvid til minst 20 prestisjeklasser. De fem forslagene over gir 12 totalt, så ytterligere åtte trengs. Behold grensen på ti opptjente grader mens nye kombinasjoner balanseres.

**Kontroll:** Test en gammel profil, første og siste opprykk, avbrutt bekreftelse, ombygging og gjenåpning av nivåavhengige evner. Samme seier ved samme vanlige nivå og vilkår skal gi samme XP med og uten prestisje.

## Langsiktige tallmål

| Innhold | Før | Opprinnelig mål | Nå | Minst igjen |
|---|---:|---:|---:|---:|
| Hovedklasser | 8 | 16–20 | 17 | 0 |
| Klasseveier | 27 | 80+ | 81 | 0 |
| Prestisjeklasser | 7 | 20+ | 20 | 0 |
| Spillbare opphav | 5 | 12–16 | 12 | 0 |
| Bakgrunner | 9 | 30+ | 30 | 0 |
| Talentoppføringer | 452 | 1 000+ | 1 098 | 0 |
| Magiske skoler | 4 | 8–12 | 10 | 0 |
| Formler | 36 | 250+ | 252 | 0 |
| Utstyrssett | 8 | 40+ | 40 | 0 |

Talentkatalogen omfatter 594 klassetalenter, 403 stilvalg, 17 biklassevalg, 28 opphavsvalg, 34 ferdighetsvalg, 18 alminnelige valg og 4 arketyper. Formler inkluderer varianter av samme form ved ulike grader. Flere valg deler kampmekanismer. [Spillguiden](kampvalg.md) viser hvordan de kan kombineres. Se [figurdata](../game/characters.gd), [klasseveier og talenter](../game/build_options.gd), [skoler](../game/rune_schools.gd), [utstyr](../game/loot.gd) og [prestisje](../game/prestige.gd).

## Før vi krysser av en leveranse

Bruk denne lista på nytt for hver utviklingsrunde.

- [x] Spilleren kan finne valget, forstå konsekvensen og endre det i menyen på norsk og engelsk.
- [x] En test viser ønsket effekt, og en annen viser hva som skjer når målet, ressursen eller kravet mangler.
- [x] Gamle lagringer, oppsett og pågående turer fungerer etter oppdateringen.
- [x] Kjør samme plan aktivt og frakoblet med samme startfrø. Sammenlign XP, gull, funn, materialer, gruppe, kø og sluttrapport. Last inn underveis.
- [x] Sammenlign på samme kart med likt nivå, trening og utstyrsbudsjett. Bruk nye kart for å bekrefte resultatet. Mål seire, bosser per time, tid til funn og årsaker til tap.
- [x] Kjør relevante tester og hele testsettet før sammenslåing. Se etter skriptfeil i loggen selv ved null rapporterte testfeil.
- [x] Oppdater spillguide, opptelling og denne sjekklista med hva som ble testet og eventuelle begrensninger.

Gjenta [den samlede plantesten](../tests/plan.gd), [kamptester](../tests/citadel.gd), [dybde og arena](../tests/depth.gd), [kampregler](../tests/strategy.gd), [laugsplan](../tests/guild_plan.gd) og [prestisje](../tests/prestige.gd). Bruk [arenaverktøyet](../tools/depth_trials.gd) til å gjenta [målingen i Glødborgen](laugsplan.md#måling-i-glødborgen).

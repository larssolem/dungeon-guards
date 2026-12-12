# Spillplan

## Hva spilleren styrer

Spilleren bygger eventyreren mellom turene. Ferdigheter avgjør hva figuren kan gjøre, utstyr endrer hvor godt den gjør det, og taktikken avgjør hva den prøver først. Spilleren starter en ekspedisjon og kan lukke spillet. Figuren tar alle valg underveis og kommer tilbake med en logg og belønninger.

Første prototype har én aktiv eventyrer med to utviklingsretninger. Vi bruker det som ramme for å teste om én figur er interessant å bygge over flere turer. Flere rekrutter eller et helt lag kan utvide spillet senere.

## 2,5D i Godot

Gruven bygges som små 3D-rom med en fast, skrå, ortografisk kameravinkel. Eventyreren beveger seg på gulvplanet langs gangene. Lave eller åpne vegger på siden mot kameraet gjør at figuren og neste veivalg er synlige underveis. Vi starter med enkel geometri for å prøve ut kameravinkelen og se hvor lett det er å lese ruten.

I leiren velger spilleren ferdigheter, utstyr og taktikk. Under ekspedisjonen kan spilleren følge figuren fra rom til rom, med helse, oppdragsstatus og en kort logg i et 2D-grensesnitt. Første scene viser inngangen, vaktrommet og avstikkeren til sjakten. Ved retur til spillet viser loggen et sammendrag av det som skjedde mens spillet var lukket.

Vi bruker Godot 4 og GDScript i prototypen. GDScript kjører ekspedisjonens regler og leverer hendelser som 3D-scenen kan animere. Den samme simuleringen regner ut fremdrift mens spillet er lukket. Håndskrevne og genererte oppdrag kan bruke de samme romscenene, med faste innganger og utganger der motoren kobler dem sammen.

## Idle-spillet

Hvert oppdrag består av rom og møter med mulige veier videre. Ved hvert møte finner spillmotoren handlingene eventyreren har forutsetninger for å utføre. Den velger ut fra spillerens taktikk, sjekker ressursene og triller eventuelle d20-kast. Utfallet bestemmer hva som skjer og hvilken vei figuren kan ta videre.

| Taktikk | Hva eventyreren gjør |
| --- | --- |
| Forsiktig | Prioriterer skjulte og trygge ruter. Trekker seg tilbake ved lav helse. |
| Dristig | Prioriterer den direkte ruten. Fortsetter med lavere helse og bruker en helsedrikk dersom det kan redde turen. |

Ved avreise lagrer spillet oppdragsversjonen, figurbygget, taktikken, starttidspunktet og frøet for terningkastene. Når spilleren kommer tilbake, regner motoren ut hvor langt oppdraget har kommet ut fra tiden som har gått. Med samme frø og oppsett får en tur samme utfall om spillet holdes åpent eller gjenåpnes. Hver fullførte ekspedisjon gir belønning én gang.

Eventyrloggen viser de viktige valgene. «Du prøvde å snike deg forbi vakten, men slo 11 mot vanskelighetsgrad 13» forteller spilleren hvorfor det ble kamp. «Dirkene gjorde at du kunne åpne sideporten» viser hva utstyrsvalget faktisk ga tilgang til.

## Hvordan figuren vokser

- **XP gir nivåer og ferdighetspoeng.** De første poengene kan gi bedre sniking og ruter via låser, eller bedre utholdenhet og flere muligheter til å slåss seg frem.
- **Bytte gir utstyr med et formål.** Dirker åpner en handling i riktige møter. Et skjold reduserer faren i kamp. Spilleren velger hvilket verktøy som passer neste tur.
- **Funn åpner nytt innhold.** Et kart fra gruven åpner et dypere område. Gamle oppdrag kan gjentas for XP og bytte, med kortere eller tryggere ruter når figuren blir bedre.
- **Retrett gir noe å bygge videre på.** Eventyreren tar med seg XP for det den fikk til og byttet den allerede hentet. Belønningen for selve oppdraget krever at målet nås.

Gruppa får sin første oppgradering på nivå 2 etter flere turer. På turen etter skal spilleren kunne se oppgraderingen endre ruten, utfallet eller behovet for forsyninger.

## Ett oppdrag fra start til slutt

En gruvearbeider sitter fast bak en port. Det finnes en bevoktet hovedgang og en ventilasjonssjakt med en låst rist. Eventyreren møter begge mulighetene ved det gamle vaktrommet.

1. På første tur tar figuren hovedgangen og må trekke seg etter kampen. Den får XP og tar med seg et funn fra vaktrommet hjem.
2. Etter flere turer når spilleren neste nivå, bruker ferdighetspoenget på sniking og utstyrer dirker. Med forsiktig taktikk prøver figuren nå sjakten først. Med dristig taktikk kan figuren prioritere hovedgangen og bruke skjold og helsedrikk for å komme gjennom.
3. Hvis sjekk eller kamp feiler, kan figuren ta en omvei eller trekke seg. En vellykket redning låser opp kartet til den nedre gruven.

## Hvordan den lokale modellen brukes

I prototypen skriver vi den første gruven for hånd. Det gir motoren et fast oppdrag å kjøre og oss et utgangspunkt for å vurdere genererte oppdrag.

Etterpå kan modellen få en kort kampanjeoppsummering, relevante figurferdigheter og en katalog over lovlige møtetyper. Den returnerer et strukturert oppdrag med mål, rom, koblinger, referanser til handlinger og fortellertekst for utfallet. Spillmotoren definerer vanskelighetsgrader, terningregler, XP og bytte. Den sjekker før lagring at referansene finnes, at målet kan nås med de tiltenkte forutsetningene, og at feil kan føre videre eller til en retrett.

På en maskin med 16 GB VRAM er Qwen3.5 4B en første kandidat for å sette sammen byggesteinene. Gemma 4 12B er en kandidat å sammenligne med på historiekvalitet og norsk tekst. Vi kan gjenbruke det samme lagrede oppdraget på mange ekspedisjoner. Under selve ekspedisjonen kjører spillmotoren de ferdige møtene og viser teksten som passer utfallet.

## Byggerekkefølge

| Trinn | Hva vi bygger | Ferdig når |
| --- | --- | --- |
| 0. Gruvescene i 2,5D | En liten Godot-scene med skrått kamera, en figur og en gang som deler seg i to. | Figuren er synlig gjennom turen, og begge rutene er enkle å kjenne igjen. |
| 1. Automatisk ekspedisjon | Én figur, én håndskrevet gruve, to ruter, d20-sjekk, enkel kamp og logg. | En ekspedisjon kan fullføres eller ende med retrett uten spillerinput. |
| 2. Figurbygging | XP, første nivå, to ferdighetsvalg og byttbart utstyr. | Spilleren kan endre bygget og se at det endrer neste tur. |
| 3. Idle-progresjon | Lagring, fremdrift mens spillet er lukket og valgfri automatisk gjentakelse av kjente oppdrag. | Én tur gir samme resultat ved åpent og lukket spill. Gjentakelse stopper ved målet spilleren har valgt, og oppdatering av spillet gir aldri dobbel belønning. |
| 4. Lokale eventyr | Strukturert modelloutput, validering og ett nytt gruveoppdrag som følger opp det første. | Motoren kan kjøre en gyldig generert rute med reglene den allerede bruker for den håndskrevne gruven. |

Prøveversjonen kan ha turer på ett til to minutter, så tre ekspedisjoner kan testes på få minutter. Lengden på vanlige turer og belønningskurven avgjøres etter at vi har sett om spilleren faktisk vil endre bygget og prøve igjen.

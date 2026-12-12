# Dungeon Guards – første spillbare prototype

Dungeon Guards er en 2,5D idle-RPG i Godot 4. Åpne [Godot-prosjektet](../project.godot) og trykk F6 på hovedscenen eller F5 for å starte prosjektet. Fra terminalen kan du kjøre `godot --path .` i prosjektmappen.

[Slik planlegger du til nivå 20 og prøver alternative oppsett](nivaplan.md) · [Prestisjeklasser, utstyrssett og magiske skoler](prestisje.md) · [Krigsråd, målvalg og graveringer](krigsraad.md) · [Glødborgen og avansert taktikk](glodborgen.md) · [Laugsplan, klasseevner, dybde og oppsettsøk](laugsplan.md)

## Språk og lagring

Spillet starter på engelsk. Velg **Norsk** øverst til høyre for bokmål. Du kan bytte språk uten å lukke figurverkstedet eller stoppe en ekspedisjon. Menynavnene i denne guiden er de norske. Lokalt genererte oppdrag beholder språket de ble skrevet på.

Dungeon Guards leser den gamle lagringen fra Gruvevakten hvis det ikke finnes en nyere profil i den nye mappen. Originalfila blir liggende. Språkvalget lagres separat.

## Lyd

Åpne **Lydinnstillinger** med **F10** eller knappen ved siden av språkvalget. Hovedlyd, musikk og lydeffekter har egne nivåer og brytere. Når du slår lyden på igjen, får du tilbake det valgte volumet. Lydeffekter styrer også klikk, kritiske treff, blokkering, immunitet, fall, gjenoppliving, nivåøkning og bakgrunnslyd fra vind og ildsted. **Prøv lyd** spiller en kort belønningslyd. Valgene lagres lokalt.

Spillet veksler mellom sju spor. Gruvene og skogen har hvert sitt tema. Myra og de tåkete stiene har et roligere tema, mens ovnen og Stjernefallet har tyngre slagverk. Tårnet og festningen bruker en marsj. Mølla, vertshuset og langhvilen deler en roligere melodi. I bossrommet bytter musikken til **Den siste prøven**.

## Evnebok

Se [den samlede listen over evner og formler](abilities.md). Under **Opphav** kan du rotere samme klasse med alle tolv opphav i lik målestokk, opptil fem om gangen. I **Fiendebok** kan du velge område og søke etter navn eller virkning. De 229 oppføringene består av 13 opprinnelige typer og 216 varianter som deler 27 grunnmodeller. Det er 78 oppføringer per område, og noen fiender finnes flere steder.

## Spill en dungeon

1. Velg en figur under **Ferdige figurer**, trykk **Legg til** og så **Bruk gruppa**, eller velg **Lag egen figur**. Med en eksisterende gruppe velger du **Til spillet** fra figurarket.
2. Velg **Dungeon** og en rute. **Forsiktig** forsøker en stille vei der det er mulig. **Dristig** går direkte. Begge må møte bossen.
3. Velg **Til jeg stopper**, **Antall forsøk** eller **Til nivå**, og trykk **Start dungeon**. Et forsøk ender ved seier over bossen eller ved retrett. Nivåmålet sjekkes etter hver etappe.
4. Åpne **Rapport** for å se resultatene. Du kan åpne **Figurverksted** underveis. **Lagre til neste runde** lar gruppa som allerede er ute fullføre forsøket med sitt opprinnelige oppsett.
5. **Stopp etter etappen** avslutter når den pågående etappen er betalt ut. Under langhvile kan du stoppe med en gang. Eventuelle lagrede endringer i gruppa tas også i bruk ved stopp.

| Dungeon | Etapper | Boss | Redningskast for alle | Segl i rekkefølge |
| --- | ---: | --- | --- | --- |
| Dypgruvene | 6 | Slaggkongen | Refleks mot glødende slagg | Glød, basalt og ekko |
| Ravneskogen | 7 | Rotgnageren | Standhaftighet mot giftsporer | Mose, torn og kilde |
| Det falne festet | 8 | Den edløse | Vilje mot fryktskrik | Sølv, ed og sol |

Hver dungeon har et eget sammenhengende kart. Hver etappe er 72 meter på langs før svinger og avstikkere. Utgangen er inngangen til neste etappe. Stier, rom og fiendegrupper trekkes på nytt ved hvert forsøk. De elleve opprinnelige kartene er tilgjengelige i **Enkeltoppdrag**.

På minikartet følger du den gule prikken. Røde punkter er fiendeflokker, og en ring markerer bossrommet. Den grønne linjen viser tilbakelagt rute. Hver etappe har tre eller fire bevoktede rom med opptil tre fiender i hvert. Den gylne ringen i kamp viser hvem gruppa retter angrepet mot. Gjenlevende fiender får hvert sitt motsvar når gruppa har handlet.

**Forsiktig** prøver å unngå en patrulje med Sniking, Akrobatikk, Fingerferdighet eller Atletikk. **Dristig** tar også bevoktede omveier når de finnes. De gir ni ekstra gull ved fullført etappe.

Vanskeligheten øker hver tredje etappe. Skader følger personene mellom etappene, også ved nivåøkning. Behandling og runer fornyes ved neste kamp. Mellom forsøk tar gruppa **45 sekunders langhvile** (ned til 30 med [sykestue](leir.md)). Deretter starter alle med full helse, også falne figurer. Et nytt forsøk begynner på første etappe.

Rapporten viser siste serie, inkludert retretter, XP, gull, gjenstander og bidrag per figur. En ny serie erstatter detaljene og beholder nøkkeltall fra forrige serie i samme dungeon. Når spillet åpnes igjen, henter det inn både etapper og hvile fram til nå. På nivå 1 gir en vellykket etappe 8 XP og bossen 20 XP. En mislykket etappe gir 2 XP. Se nivåjusteringen under **Eventyr**.

## Taktikk og oppsett

I **Figurverksted** legger du til ferdige figurer én om gangen eller gjør ferdig nivå 1 for egne figurer. Åpne **Taktikk og oppsett** under gruppelista.

### Sammenlign to oppsett

Du kan også velge en av [de ferdige eksempelgruppene](biklasser.md) direkte i arenaen.

1. Åpne **Lagrede oppsett**, skriv «Utgangspunkt» og trykk **Lagre nytt oppsett**. Det lagrer en egen kopi av figurene med nivåvalg, utstyr, segl, regler og gruppeplan. XP og felles trening følger profilen.
2. I **Kampregler** velger du krigeren og trykker **Prøv et eksempel**. Første regel velger Dobbeltangrep fra etappe 4. Den neste velger Kraftslag ellers. Flytt regler med pilene for å endre prioriteten.
3. I **Treningsarena** velger du nivå, prøve, Dypgruvene, 100 forsøk og «Utgangspunkt». Trykk **Start test**. A er utkastet og B er den lagrede gruppa. Se på seiersandel, XP, gull og bosser per time. Se hvor ofte hver regel slo inn under resultatene.
4. Velg **Til figurverkstedet** og lagre gruppa for å ta endringene i bruk. Under en dungeon tar gruppa i bruk nye regler og nytt utstyr etter langhvile eller ved stopp. **Forkast endringer** lar det opprinnelige utkastet stå. Navngitte oppsett lagres og slettes med en gang.

Et lagret oppsett reserverer ingen gjenstander. **Hent til utkast** krever nok eksemplarer av alt utstyret i oppsettet og tilgang til seglene. Du kan ha samme ring i flere lagrede oppsett.

### Slik velger figurene

Før hver figur handler, prøver spillet reglene ovenfra. Du kan avgrense en regel til bosskamp eller vanlig kamp og lage flere grupper med ett eller to vilkår. Kombiner dem med **Og**, **Eller** og **Ikke**. Den første handlingen figuren kan utføre vinner. Uten treff gjelder **Samspill** og automatisk behandling som før. En figur kan fortsatt utløse sin vanlige teknikk ved treff.

- **Behandle** bruker et behandlingsforsøk og følger opp med vanlig våpenvalg. En rune følges av ett angrep. Velg en bestemt rune eller den første ledige av en type. Brukte eller utilgjengelige runer hoppes over.
- **Laveste HP** velger den med lavest helse i prosent, også en falt figur. **Frontens HP** og **Egen HP** styrer hvem som får heling. Andre vilkår velger den som mangler flest HP. Heling krever minst tre tapte HP.
- **Våpenvalg** hopper over automatisk behandling og runer på den turen. Hvis feltlegen skal vente til noen har 60 % HP eller mindre, sett «Laveste HP ≤ 60 % → Behandle» først og «Alltid → Dobbeltangrep» sist.

### Gruppeplan og rapport

Rutevalg vurderes i prioritert rekkefølge ved starten av hver dungeon-etappe. Du kan for eksempel velge Forsiktig ved lav gruppehelse, Dristig på andre vanlige etapper og bruke standardruta på bossetappen. Direkte uten omvei går gjennom patruljen uten å oppsøke ekstra bytte. En sperrebryter fra nivå 15 kan bruke brudd til å ta en snarvei her. Målprioritet bestemmer hvilken fiende i flokken som angripes først.

Ved planlagt retrett sjekkes summen av gruppas HP mot samlet maksimal helse etter en vellykket etappe før bossen. Forsøket avsluttes med belønningene fra etappen. Slike retretter telles separat i rapporten og inngår i antallet retretter. Sett grensen til 0 % for å slå av funksjonen.

**Rapport** regner timetall fra avsluttede etapper og fullførte hviler. Snittid og seiersandel bruker bare avsluttede forsøk. Gull utelater salg, og magiske funn utelater handelsvarer. Endring i seiersandel vises i prosentpoeng. Skadevern viser direkte skadereduksjon, og overheling er heling utover maks HP. Fiendelista viser hvilke motstandere som fortsatt var i live ved nederlag.

**Treningsarena** kjører 10, 50 eller 100 forsøk per oppsett på valgt nivå fra 1 til 20 med samme prøve og startfrø for opptil fire oppsett. Spillet beregner kart, kamp, skader og funn i en separat kopi. Ingen belønninger overføres. Timetallene inkluderer 45 sekunder hvile også etter siste forsøk for å anslå utbyttet ved kontinuerlig spilling.

## Samspill og magisk utstyr

**Figurverksted → Samspill** gir hver figur en rolle, en kampteknikk og to plasser for ulike segl. Runekastere kan velge om heling, angrep eller vern skal prioriteres. Rollene er uavhengige av klasse. En frontkjemper tar imot angrep før figurer i andre roller. Blant flere frontkjempere velges høyeste forsvar. Uten frontkjemper avgjør forsvar alene.

- **Dobbeltangrep** bruker to angrep med straff på det andre. **Kraftslag** bruker ett angrepskast og en ekstra skadeterning.
- **Skap åpning** gir gruppa +2 på de to neste angrepskastene, også med angrepsruner. **Dekk fronten** gir minst +2 forsvar mot neste fiendeangrep. Begge bruker figurens andre angrep. En runde med runekast bruker i stedet én rune og ett våpenangrep.
- De tre første seirene i hver dungeon åpner ett nytt segl hver. Alle i gruppa kan bruke det samme seglet. Beskrivelsene står i **Samspill**, og valgte effekter vises under **Figurark → Evner**.

**Butikk → Beholdning** tar vare på alt bytte. Selg handelsvarer enkeltvis eller samlet. Magisk utstyr selges enkeltvis. Butikken holder av kopier til både gruppa som er ute og den du har planlagt. Du kan flytte en gjenstand ved å ta den av før du setter den på en annen figur i samme utkast.

Hver vellykket etappe gir en handelsvare. Sjansen for magisk utstyr er 12 % på vanlige etapper og 50 % hos bossen. Bossen gir også en stjernestein. Det vanlige byttet inneholder tolv magiske gjenstander. Ni kan kjøpes for gull og tre kan lages i **Verksted**. De tre som kan lages, kan også oppgraderes til [legendarisk utstyr](biklasser.md#legendarisk-utstyr). Bruk **Figurverksted → Utstyr** for å velge én ring, én amulett og ett par støvler per person. [Glødborgen](glodborgen.md) gir også hansker, kapper og runesteiner.

## Eventyr

Velg **Eventyr** øverst, deretter kapittel og oppdrag. Et hakemerke viser hvilke eventyr du har klart. Prologen teller separat. Eventyr 1–10 har egne scener. De 90 neste har hvert sitt mål og en fast generert rute gjennom gruver, skog eller festning. En ferdighetssjekk ved utgangen kan gi 6 eller 12 ekstra gull. Hvert av de ni nye kapitlene avsluttes med en boss.

Prologen og de ti første eventyrene støtter lokal GM.

1. Sett sammen inntil fire eventyrere i **Figurverksted**. Velg en ferdig figur eller lag din egen for hver plass, og trykk **Bruk gruppa**. Velg så **Forsiktig** eller **Dristig** taktikk.
2. Velg et oppdragssted ved siden av oppdragstittelen og trykk **Start ekspedisjonen**. Gruppa velger hvem som tar ferdighetssjekkene og løser kamp automatisk. Et mislykket forsøk i sjakten kan føre til en omvei gjennom hovedgangen.
3. Bruk den første oppgraderingen når gruppa når nivå 2. **Låsesmedtrening** åpner sjakten for krigeren, **Våpenrune** gir +1 til angrep, og **Forsterket rustning** gir +1 til forsvar.
4. Start en ny ekspedisjon. Du kan lukke vinduet etter at turen har startet. Ved neste åpning regnes fremdriften ut fra lagret starttid, og hver avsluttet tur betales ut én gang.

På nivå 20 kan gruppa velge [Prestisje](prestisje.md) i leiren. Hver figur får én varig grad og gruppa starter på nivå 1 igjen. XP-belønningene er uendret.

XP, gull og oppgraderinger deles av gruppa. En eldre lagring med én figur åpnes med figuren på første gruppeplass. **Figurark** eller **C** åpner en egen visning med egenskaper, kampverdier, ferdigheter og klasseprogresjon. **Figurverksted** åpner redigering i leiren. Gruppa får et nytt nivå for hver 100 XP, opp til nivå 20. Pathfinder-utdraget omfatter treningsgrader, d20-sjekker med fire utfall, justering ved naturlig 1 og 20, angrep med en straff for gjentatte angrep og dirking. Den ortografiske 3D-visningen spiller av den samme tidslinjen som brukes til offline-fremdrift.

På nivå 1 gir korte oppdrag 12 XP, lange eventyr 28 XP og kapittelsjefer 40 XP. I automatiske dungeons gir en vanlig etappe 8 XP og en sjef 20 XP. For hvert nivå over det første øker innsatsen for neste nivå med omtrent 5 % av den opprinnelige innsatsen. Spillet deler grunnbelønningen for seier på `1 + 0,05 × (nivå − 1)` og runder av til nærmeste hele XP. Feltnotater gir alltid 3 ekstra XP ved seier. Ved retrett får gruppa 1 XP på korte oppdrag, 2 XP i dungeons og 3 XP på lange eventyr. Belønningen beregnes ved avreise for hvert oppdrag eller hver etappe.

## Figurark

Velg en figur i gruppelinja nederst. Portrett, nivå, XP, helse og egenskaper følger den valgte figuren på alle fanene.

- **Oversikt** viser angrep, rustningsklasse, redningskast og ferdigheter med både treningsgrad og kastbonus.
- **Kamp** viser hva som inngår i angrep og rustningsklasse, samt gjentatte angrep og skade ved treff. Hold pekeren over et redningskast for å se bidragene fra egenskap, trening og andre bonuser.
- **Evner** viser klassevei, arv, forberedte runer og valgte talenter.
- **Progresjon** lar deg velge et nivå fra 1 til 20 og se hva det gir. Fargemarkørene viser trening, talenter og klasseforbedringer. Et plusstegn ved nivået markerer ledige valg. Åpne **Trening** eller **Talenter** på det valgte nivået fra denne fanen.

Under en ekspedisjon viser arket helse fra den samme tidslinjen som kampvisningen. Hver figurs individuelle verdier er tilgjengelige mens gruppa er ute. Oppsettet er inspirert av Kingmakers kombinasjon av en fast figurprofil og egne faner for ferdigheter, kamp, evner og klasseprogresjon. [Owlcat Games om utformingen av figurarket](https://owlcat.games/de/news/60)

## Figurverksted og gruppe

Velg gruppeplass i venstre kolonne. Under **Identitet** velger du ett av 12 opphav, arv innenfor opphavet og én av 30 bakgrunner. Under **Klasse** har du 17 klasser og 81 klasseveier. Krigeren og de ni siste klassene i tabellen har seks veier hver. De sju øvrige har tre hver. **Last klasseeksempel** gir et ferdig nivå 1-bygg. Under **Utstyr** velger du våpenpakke, rustning og reiseutstyr. Runekaster, druide, nekromantiker, trollmann og åndemaner starter med to runeplasser og åpner en tredje på nivå 5 og en fjerde på nivå 11.

| Klasse | Bidrag |
| --- | --- |
| Sniker | Dirking, sniking og feller. |
| Kriger | Våpentrening, gjentatte angrep og tunge sperringer. |
| Vokter | Tar fronten og kan redusere innkommende skade. |
| Feltlege | Behandler sårede lagkamerater under kamp. |
| Runekaster | Forbereder runer for skade, vern eller heling. |
| Skald | Styrker lagets angrep med Marsj og helbreder gruppa med Hvilekvad. |
| Alkymist | Senker forsvar med Syrebrygg og redder sårede med Eliksir. |
| Stifinner | Leser terrenget og kan spesialisere seg på å forhandle med vakter. |
| Barbar | Raseri øker når du tar skade. Bruk kraften til å bryte gjennom forsvar. |
| Druide | Legg Våt på målet og kall inn en bjørn som skjermer fronten. |
| Inkvisitor | Bryt fiendens konsentrasjon og fjern motstand midlertidig. |
| Oppfinner | Bygg et vakttårn og gi gruppa resonans. |
| Åndemaner | Kall inn en ånd som helbreder ved rundeslutt. Rens laget. |
| Munk | Gjenopprett en reaksjon og samle ki ved andre treff. |
| Nekromantiker | Stjel liv og bind en skygge som blir sterkere når fiender faller. |
| Paladin | Hellig skade og et skjold på den mest sårede allierte. |
| Trollmann | Utløs lyn og forny den første brukte runen én gang per kamp. |

Figurarket viser de seks egenskapsmodifikatorene med Pathfinder-forkortelser. Hovedegenskapen vises med gullfarge. Angrepsfeltet og ferdighetslista viser hvilken egenskap som faktisk brukes.

| Egenskap | Bruk i Dungeon Guards |
| --- | --- |
| STR · Strength | Styrke gir nærkampskade og brukes til vanlige nærkampangrep og Atletikk. Krigerens sverd og Vokterens sverd med skjold bruker STR. |
| DEX · Dexterity | Smidighet brukes til bueangrep, Refleks, dirking og sniking. En dolk med finesse bruker den høyeste av STR og DEX til å treffe. Rustning kan begrense hvor mye DEX bidrar til forsvar. |
| CON · Constitution | Utholdenhet gir maksimal helse og Standhaftighet, særlig viktig for Vokteren i front. |
| INT · Intelligence | Intelligens styrer alkymistens brygg og angrep med gnistflaske. Den styrer også Runekasterens angreps- og heleruner, Arkanisme og Håndverk. Runestaven bruker STR som nærkampvåpen. |
| WIS · Wisdom | Visdom brukes til Vilje, speiding og Medisin. Feltlegen kaster Medisin for å behandle en såret lagkamerat. |
| CHA · Charisma | Karisma styrer skaldens kvad og angrep med ravlyre. Karisma brukes i Diplomati når eksempelvis Stifinnerens Sendebud eller Vokterens Vaktpost prøver å forhandle seg forbi en vakt. |

### Opprettelse på nivå 1

Opphavet gir én fast egenskapsøkning og én fri. Bakgrunnen gir én økning innenfor sitt felt, én fri og en trent ferdighet. Klassen gir +1 til hovedegenskapen. I **Trening** fordeler du deretter fire frie økninger til fire ulike egenskaper. En egenskap kan ende på maksimalt +4 ved opprettelse. Intelligens kan gi flere trente ferdigheter, og trening du får fra både klasse og bakgrunn kan brukes på en annen ferdighet.

Velg et opphavstalent og et klassetalent i **Talenter**. Snikeren får også et ferdighetstalent på nivå 1. **Fyll ut startvalg** fullfører ledige startvalg, mens **Last klasseeksempel** laster en ferdig figurbygging for valgt klasse.

### Nivåprogresjon

Velg et nivå i **Trening** eller **Talenter** for å se hva det gir. Framtidige nivåer er låst til du åpner **Bygg per nivå → Nivåplan 1–20**. Der kan du velge på forhånd, veksle mellom to forslag og angre. Forutsetninger for det enkelte talent står i valgmenyen.

| Nivå | Valg og automatiske forbedringer |
| --- | --- |
| Hvert nivå | Klassen gir helse. Treningsbonusen øker med nivået. Klassebestemte milepæler hever trening i våpen, rustning, redningskast eller runemagi. |
| 7 og 20 | Velg spesialisering for klasseveien. Se [nivåvalg og forbannelser](laug.md). |
| 2, 4, 6 … 20 | Ett klasse- og ett ferdighetstalent. En arketype kan velges som klassetalent fra nivå 2 og åpne egne oppfølgingstalenter. |
| 3, 5, 7 … 19 | Én økning i ferdighetsgrad. Ekspert krever nivå 3, mester nivå 7 og legendarisk nivå 15. Snikeren får ferdighetsøkninger og ferdighetstalenter på flere nivåer. |
| 3, 7, 11, 15, 19 | Ett alminnelig talent. |
| 5, 9, 13, 17 | Ett opphavstalent. |
| 5, 10, 15, 20 | Øk fire ulike egenskaper. Fra +4 gir første økning en halvt opptjent økning, markert med ½ på figurarket. Neste økning i samme egenskap gir et helt poeng. |

Gruppa deler XP og nivå. Hver figur har egne valg. Nivåøkninger vises i oppdragsloggen, og leiren viser ledige valg i **Figurark**. Du kan justere valg mellom turene. **Lagre gruppa** oppdaterer alle plassene og går tilbake til figurarket. For en ny gruppe åpner **Bruk gruppa** leiren.

Eldre figurer beholder tidligere startverdier og økningsreglene sine fram til nivå 10. **Fordel startøkninger på nytt** lar deg gjøre om en eldre figur i verkstedet. Uavhengig av opprettelsesmetode får figuren nye valg fram til nivå 20. En pågående tur spiller av den tidslinjen som ble lagret ved avreise.

Gruppa kan bruke Overlevelse i skogen, Håndverk i hus, og Arkanisme eller Håndverk i huler. Oppmerksomhet kan brukes på alle stedene. Lykkes speidingen, blir de neste rutekastene enklere. Forhandling kan unngå kamp med vakter og plyndrere. Refleks og Standhaftighet kan hindre skade etter mislykkede terrengprøver. Vilje motstår press fra fiender. Runekasteren prioriterer heling av sårede, vern av fronten og deretter angrepsruner. Hver forberedt rune kan brukes én gang per kamp. Runegraden stiger på oddetallsnivåer til grad 10, åpner nye runer og styrker tidligere runer. Den lagrede ekspedisjonen inneholder gruppe, helse per figur og utfallet av hvert kast.

Figurbyggingen følger Pathfinder 2e Remaster i opprettelsen, økningsintervallene og gradene. Dungeon Guards har egne klasseprofiler, talenter, runer og regler for automatisk kamp. [Paizos Remaster-regler for egenskaper](https://downloads.paizo.com/RemasterCorePreview.pdf) · [Nivåprogresjon i Player Core](https://app.roll20.net/compendium/pf2/Reading%20Class%20Entries)

## Modeller og animasjon

Snikeren, krigeren, gruvevakten, grotrotta, gruvearbeideren og lykten er laget i Blender. Den lokalt genererte Blender-filen `art/source/gruvevakten.blend` samler alle seks modellene. [Grunnmodellskriptet](../art/source/build_models.py) eksporterer gruvearbeideren og lykten til `art/models`. Spillet henter figurer fra `art/models/party` og fiender fra `art/models/roster`. Kampens tidslinje styrer animasjonene og fiendens HP.

For å gjenskape modellene fra [Blender-skriptet](../art/source/build_models.py), kjør dette fra prosjektmappen med Blender 5.3.

```sh
blender -b -t 2 --python-exit-code 1 --python art/source/build_models.py
```

Bruk [build_party.py](../art/source/build_party.py) for spillfigurene og [build_roster.py](../art/source/build_roster.py) for fiendene.

## Vaktrommet

Stil B – malt oker er grunnlaget for vaktposten. Inngangstunnelen bukter seg fram til et veiskille. To lengre ganger leder derfra gjennom fjellet og møtes igjen ved redningsrommet. Hovedgangen følger skinnene og åpner seg ved vaktposten, med steinheller, treverk og kobberlykter. En forlatt lagergang og en utgravd mineralåre ender blindt ved hver sin rute. Sjakten går gjennom kjølig, fuktig fjell. Kameraet følger figuren gjennom gangene. Svingene skjuler neste rom til figuren nærmer seg. Eventyrloggen foldes sammen ved avreise og vises sammen med resultatet.

- Vaktrommet i den genererte `art/source/vaktrom.blend` har redigerbar geometri og pakkede materialteksturer. [Byggeskriptet](../art/source/build_vaktrom.py) baker farget lys inn i meshens vertexfarger. Godot legger til dynamisk lys og skygger. Alle eksportmål bruker samme gruvescene.
- Den genererte `art/source/kamp_rigger.blend` inneholder armatur og klipp for hvile, gange, angrep, treffreaksjon og fall. [Riggeskript](../art/source/build_combat_rigs.py).
- Gruvematerialer fra Poly Haven brukes under CC0. [Steingulv](https://polyhaven.com/a/stone_floor) · [Gammelt treverk](https://polyhaven.com/a/wood_planks) · [Fjellvegg](https://polyhaven.com/a/rock_face_04).
- [B – malt oker](../art/concepts/b-malt-oker.png) er valgt stilretning. [A – dempet skifer](../art/concepts/a-dempet-skifer.png) er det andre konseptet. [Bildeprompter](../art/concepts/prompter.md).

## Oppdragssteder

Den stengte gruven er prologen. Tabellen viser de ti første oppdragsstedene. Stedsvelgeren viser oppdraget og gruvefiguren ved avreisepunktet. Hvert sted har en stille og en direkte rute med ulike hindringer. Valget lagres sammen med ekspedisjonen, så spillet åpner riktig scene når en tur fortsetter.

| Sted | Hva skjer der |
| --- | --- |
| Gnistgrotta | Våt krystallhule med smal fjellrygg, grotrotte og en lyskrystall innerst. |
| Kalksvelget | Kalkhule med vannkulper, et steinsprang og en målepinne ved flomlinjen. |
| Røykkløfta | Mørk smeltehule med en skjermet sotgang, en plyndrer og en gammel støpeform. |
| Furukammen | Furuskog med et bakhold bak en furu og forsyninger i vedhoggerleiren. |
| Ravnelunden | Tett lund med bjellesnor, utkikkspost bak bautasteiner og en smuglerleir. |
| Tåkemyr | Våte klopper, en veltet planke og en leir på en tørr holme. |
| Rødholt | Høstskog med løvdekket snare, en kjemperotte ved en rotvelt og et kart på jegerleiren. |
| Møllehuset | Møllegård, kvern og sekkelager på grunnplanet, og såkorn på loftet i andre etasje. |
| Vertshuset Blålykta | Gårdsplass, skjenkestue og spiskammers, med gjesteboka på et rom i andre etasje. |
| Vakttårnet | Portplass og vaktstue, med to trappeløp opp til signallykta i tredje etasje. |

[Stedsdataene](../game/locations.json) styrer oppdrag, ganglinjer og etasjehøyder. Husene har synlig fasade fra gårdsplassen, og kameraet viser etasjene etter hvert som figuren går inn og opp. De redigerbare scenene ligger i [Blender-mappen](../art/source/locations). Bygg dem på nytt fra prosjektmappen med Blender 5.3.

```sh
blender -b -noaudio --python-exit-code 1 --python art/source/build_locations.py
```

Se [gjennomgangen av alle elleve scenarioene](scenariogjennomgang.md) for testforløp og forbedringer per sted.

## Variasjon fra tur til tur

Hver ny ekspedisjon trekker blant forhåndsdefinerte start- og møtepunkt. Flyttbare mål veksler mellom plasseringer inne på samme kart. I originalgruva kan gruvearbeideren bli funnet på to plasser i cella. Faste mål som signallykta i Vakttårnet står på samme sted i bygget.

Forholdene vises over spillbildet ved avreise. Våte klopper og stram bjellesnor kan øke vanskeligheten på den stille ruta. Et rolig vaktskift eller lettere blokker kan endre den direkte ruta. Et funn ved målet kan gi fire ekstra gull eller 3 ekstra XP når turen fullføres. Figuren stanser kort ved målet, og eventyrloggen viser hva den fant.

[Variasjonene er kartdata](../game/expedition_variants.json). Det ferdige trekket lagres i ekspedisjonen sammen med tidslinjen. Dermed får en påbegynt tur de samme plasseringene, forholdene og den samme belønningen etter at spillet åpnes igjen. Eldre turer beholder sine opprinnelige kartpunkt. Stedstesten går alle kombinasjoner av valgte punkt mot den eksporterte scenen og sjekker utbetaling etter suksess og retrett.

## Lokal GM

Se [leirguiden](leir.md) for lokale OpenAI-kompatible tjenester og valgfri krønike.

De håndskrevne oppdragene fungerer uten nett. For å la en modell lage et nytt oppdrag, bruk en lokal Ollama-instans på `127.0.0.1:11434` og last ned `qwen3.5:4b` eller en annen lokal modell som støtter strukturert output. Skriv modellnavnet i spillet og velg **Lag oppdrag**. **Originaloppdrag** bytter tilbake til det håndskrevne oppdraget på stedet.

I originalgruva velger modellen utfordringer fra en liten katalog. På de nye stedene skriver modellen fortellerteksten til hindringene som er bygd inn i kartet. Motoren validerer strukturen før oppdraget lagres. Terningkast, belønning og oppdragsutfall kjøres av spillet. Den automatiske tidslinjen fortsetter uten modellkall.

I nettleseren kan tilgang til Ollama kreve lokalnettverkstillatelse og at webspillets konkrete origin er tillatt i `OLLAMA_ORIGINS`. For lokal testing med adressen `http://127.0.0.1:8000` kan Ollama startes med `OLLAMA_ORIGINS=http://127.0.0.1:8000 ollama serve`. Hold Ollama bundet til loopback. [Ollamas API](https://docs.ollama.com/api/generate) · [Ollama om CORS](https://docs.ollama.com/faq#how-can-i-allow-additional-web-origins-to-access-ollama)

## Nettleser og desktop

Prosjektet bruker GDScript og Compatibility-rendereren. Web-preseten kjører på én tråd og har PWA aktivert. Bruk HTTPS eller localhost ved testing av installasjon og hurtigbuffer. Det finnes også desktop-presets for Linux, Windows og macOS. Åpne **Project → Export** og installer eksportmalene som matcher Godot-versjonen om de mangler. [Godots eksportdokumentasjon](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_projects.html) · [Godots web-eksport](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html)

| Plattform | Eksport i prosjektmappen |
| --- | --- |
| Nettleser | `build/web/index.html` og de tilhørende filene. Server hele mappen over HTTP eller HTTPS. |
| Linux x86_64 | `build/linux/dungeon-guards.x86_64` |
| Windows x86_64 | `build/windows/Dungeon Guards.exe` |
| macOS | `build/macos/Dungeon Guards.zip`. Pakken er for lokal testing og mangler Apple-notarisering. |

Test nettleserbygget fra prosjektmappen.

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

Åpne deretter `http://127.0.0.1:8000` i nettleseren.

Spilldata ligger i Godots `user://`, separat per desktopinstallasjon eller nettleserprofil og origin. Enkeltoppdrag avsluttes etter én tur. Dungeons fortsetter automatisk til valgt stopp. Begge bruker den lagrede tidslinjen ved retur.

## Verifisering

Kjør de automatiserte sjekkene fra prosjektmappen.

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
done
find game tests tools -name '*.gd' -exec godot --headless --check-only --script {} \;
godot --headless --quit-after 30 res://game/main.tscn
```

Dungeonprøven sammenligner åpent og lukket spill på alle rutene og dekker bossmøter, skader, langhvile, stoppvilkår, planlagte gruppebytter, butikk og lagring. Spillsjekken dekker utfallsgrader, veivalg, figurvalg, oppretting, bakgrunner, kampens modellhendelser, lagring og én utbetaling etter gjenåpning. Rutesjekken tester ganglinjene mot den eksporterte gruvemodellen, med klaring til sidene, fri passasje i to høyder og gulv underveis. Den sjekker også at gangene har lengde, at fjellet sperrer siktlinjene direkte mellom rommene, og at snarveier gjennom berget mangler gangbart gulv.

### Sjekk av nye og endrede omgivelser

- Tegn gangene og rommene først. Form berget rundt åpningene, og se i oversikt at hvert veivalg har en egen, sammenhengende passasje.
- Spill alle rutene i begge retninger med det vanlige spillkameraet. Se etter tydelige overganger mellom gang og rom. Sjekk at figuren har gulv under føttene og plass til å passere, også ved retrett.
- Se rommene både på avstand og med nærkamera. Sjekk at veggene møter gulvet, at karmene er del av veggen, og at lykter og rekvisitter sitter der de skal.
- Test både åpen og lukket port. Figuren skal stanse foran den lukkede porten og gå gjennom selve åpningen når den åpner seg.
- Oppdater rutesjekken når nye ruter legges til eller ganglinjer endres.

## ORC og kreditering

Lisensvarselet følger med i [krediteringsfilen](../game/credits.txt) og i spillets krediteringsdialog. De tilpassede spillmekanikkene som er angitt der, tilbys under [ORC-lisensen](https://downloads.paizo.com/ORC_LicenseFINAL.pdf).

*Pathfinder Player Core* © 2023 Paizo Inc. Designere: Logan Bonner, Jason Bulmahn, Stephen Radney-MacFarland og Mark Seifter. Forfattere: Alexander Augunas, Kate Baker, Logan Bonner, Carlos Cabrera, Calder CaDavid, James Case, Eleanor Ferron, Steven Hammond, Joan Hong, Vanessa Hoskins, Jenny Jarzabski, Erik Keith, Dustin Knight, Lyz Liddell, Luis Loza, Patchen Mortimer, Dennis Muldoon, Stephen Radney-MacFarland, Michael Sayre, Mark Seifter, Kendra Leigh Speedling, Mark Thompson, Clark Valentine, Andrew White, Landon Winkler og Linda Zayas-Palmer. [Kilde](https://2e.aonprd.com/Sources.aspx?ID=216) · [Kildekreditering](https://2e.aonprd.com/Licenses.aspx)

# Dungeon Guards – plan for kamp, grafikk, evner og spillopplevelse

**Status 12. desember 2026 · Fase 1–4 er implementert for manuell gjennomgang.** Ingen av de fire fasene er godkjent ennå. [Kontrolljournalen](visuell-kontroll.md) følger arbeidet fra første måling til sluttgodkjenning.

Målet er at spilleren skal kunne følge hvem som gjør hva, hvem som treffes og hva gruppa oppnår, også uten å lese kamploggen. Justerbar avspillingshastighet er utsatt. Behold nåværende tidslinje, kampregler, belønninger og frakoblet fremdrift.

| Fase | Detaljert sjekkliste | Gjennomganger |
|---|---|---|
| 1 · Levende kamper | [Følgesvenner og kampvisning](visuell-kamp.md) | 1A, 1B, 1C |
| 2 · Grafikk | [Utstyr, opphav og områder](visuell-utstyr.md) | 2A, 2B, 2C |
| 3 · Evner | [Klasser, prestisje og bosser](visuell-kamp.md) | 3A, 3B, 3C |
| 4 · Spillopplevelse | [Kamera, kinomodus og belønninger](visuell-kamera.md) | 4A, 4B, 4C |

## Slik brukes planen

Etter avtale 12. desember er fase 2–4 utviklet parallelt før manuell kontroll. Kontroller deretter fase 1–4 i rekkefølge før sluttkontroll. Start hver fase med én spillbar scene som viser samspillet mellom endringene. Kontroller den før løsningen utvides til hele katalogen.

- Kryss av en oppgave først når resultatet er kontrollert og journalført med oppgave-ID, testscene og bevis. Delvis dekning står åpen.
- Gjennomfør tre separate gjennomganger per fase. A kontrollerer kode og funksjon, B vurderer faktisk spilling, C etterprøver rettelser og tidligere funksjoner. Hver runde har et eget sjekkpunkt i journalen.
- Ved funn skal den berørte oppgaven åpnes igjen. Logg hvordan feilen kan gjenskapes, rett den og gjenta berørte kontroller. Gjenta C til alle krav er oppfylt. En utsettelse krever en synlig endring av planen.
- Godkjenn fasen først når alle tilhørende funksjonskrav og A–C er avkrysset, alle funn er lukket og bevisene gjelder siste versjon. Merk hvem som faktisk kontrollerte resultatet. Skill egenkontroll fra uavhengig vurdering.

## 0 · Referanse før endringer

- [x] 0.1 Registrer Godot-versjon, grafikkort, gjengivelsesmetode, oppløsninger og kodeversjon. Ta vare på testprofil, gruppe, utstyr, rute, frø og hendelsesforløp.
- [x] 0.2 Kjør [felleskontrollen](visuell-kontroll.md#felleskontroll). Mål bildetid, antall aktive modeller og minne etter oppvarming og etter ti rombytter. Registrer dagens resultater før nye effekter legges til.
- [ ] 0.3 Ta korte referanseopptak av S1–S4 i journalen. Mål fotglidning, avstand mellom helter, utfallshastighet og tid mellom synlig treff og treffreaksjon.
- [x] 0.4 Registrer alle klasser, opphav, utstyrstyper, følgesvenner, prestisjeklasser, bosser og områder fra spillets kataloger. Bruk én rad per variant i dekningslista. Nye varianter skal bli synlige som manglende dekning.

## 1 · Levende kamper

**Første scene** · Fire helter mot Slaggkongen. En nærkjemper starter bakerst, en annen holder fronten. Vis også en avstandshelt og en tilkaller.

Dagens korte utfall, fotfeste og treffeffekter er utgangspunktet. Et langt slag kan fortsatt se ut som en effekt sendt fra bakerste rad. Kontroller derfor avstanden i trefføyeblikket.

- [ ] 1.1 Planlegg angrepsplasser rundt målet ut fra modellstørrelse og rekkevidde. La nærkjemperen ta plass før slaget, med plass til fronthelten. Bruk tilgjengelig tid før handlingen eller en nærmere startposisjon. En synlig nærkampbevegelse skal nå målet ved treff. En vanlig nærkampfigur skal ikke skyte en lysbue over rommet.
- [ ] 1.2 Prøv alle fire startplasser, målbytte og trang passasje. Kontroller plantet fot, vending, retur og avstand til medspillere. Behold den korte sluttbevegelsen. Ingen teleportering, gjennomløping eller serie med raske småsteg.
- [x] 1.3 Gi fiender retningsbestemt treffreaksjon med forskjell på lett treff, kritisk treff og blokkering. Kontroller bom og immunitet uten falsk skadereaksjon. Prøv både skjelettanimerte modeller og skapninger med andre typer animasjon.
- [ ] 1.4 Forbedre dødsfall for helter, landdyr, flygende fiender og bosser. Kontroller siste treff, fall, skygge, fjerning, gjenoppliving og overgang til neste rom. Ingen døde skal gli videre i vanlig gangstilling.
- [x] 1.5 Varier pust, blikk, vektoverføring og beredskap hos ventende helter. Vis fire figurer samtidig i minst 30 sekunder. Unngå synkron gjentakelse, fotglidning og rykk ved bytte av aktiv figur.
- [x] 1.6 Vis ulv, bjørn, ånd, skygge, vakttårn og drage. Knytt hver til eier og innkallingstype. Vis ankomst, angrep eller støtte og avslutning. Prøv flere samtidige innkallinger fra én helt og to eiere med samme type.
- [x] 1.7 Gjenopprett riktig visning ved innlasting midt i kamp. Kontroller eldre hendelser uten nye visningsdata. Effekter og innkallinger skal ikke påvirke skade, målvalg eller antall handlinger.
- [ ] 1.8 Gjennomfør og godkjenn 1A, 1B og 1C i journalen.

**Start i** [MineView](../game/mine_view.gd), [PartyRoute](../game/party_route.gd), [PartyMotion](../game/party_motion.gd), [MonsterPack](../game/monster_pack.gd) og [Discipline](../game/discipline.gd).

De åpne sjekkboksene i fase 2–4 omfatter manuell kontroll. Se [implementasjon og testdekning](visuell-kontroll.md#fase-24--automatisk-kontroll) for det som er levert.

## 2 · Figurer, utstyr og omgivelser

**Første scene** · Samme helt før og etter bytte av våpen og rustning, i figurvisning og kamp, i både en mørk gruve og et lyst uteområde.

- [ ] 2.1 Forbedre modeller, silhuetter, ansiktsdetaljer og materialer. Kontroller alle fem kroppsvariantene ved normal avstand og nærmeste planlagte zoom. Se etter deformasjon ved gange, slag og fall.
- [ ] 2.2 Kartlegg våpen og rustninger mot synlige modeller og festepunkter. Vis riktig variant ved bytte, bytte tilbake, lastet oppsett og ny oppstart. Prøv fjerning av rustning og et eldre oppsett uten gyldig våpenvalg. Fjern eventuelt fast modellert utstyr som gir doble våpen eller rustninger.
- [ ] 2.3 Kontroller grep, skjold, kapper og rustning gjennom hele animasjonen. Prøv to like klasser med forskjellig utstyr. Figurer skal ikke dele endringer gjennom gjenbrukte modeller eller materialer.
- [ ] 2.4 Forbedre overflater, kontakt med bakken, skygger og lokal belysning. Kontroller lyse og mørke rom i kompatibilitetsmodus med maksimalt åtte relevante punktlys per objekt.
- [ ] 2.5 Gi hvert område gjenkjennelige detaljer og bevegelige miljøeffekter. Kontroller vann, støv, glør eller vegetasjon der de passer. Behold fri sikt til figurene, gulvet, angrepsvarsler og utganger.
- [ ] 2.6 Kontroller delte teksturer, import, ressursbruk og modellgjenbruk etter ti rombytter. Sammenlign med fase 0 og kontroller at alle baner fortsatt kan lastes.
- [ ] 2.7 Gjennomfør og godkjenn 2A, 2B og 2C i journalen.

**Start i** [Models](../game/models.gd), [CharacterSheet](../game/character_sheet.gd), [CharacterPortrait](../game/character_portrait.gd), [DungeonTerrain](../game/dungeon_terrain.gd) og [MineTerrain](../game/mine_terrain.gd).

## 3 · Klasseevner, kombinasjoner og bosser

**Første scene** · Vis to klasser som deler grunnmodell. Spill av hver sin karakteristiske evne, deretter en kombinasjon og et bossangrep. Kontroller om forskjellen kan gjenkjennes uten tekst.

- [ ] 3.1 Lag en egen bevegelse og tydelig visuell signatur for hver av de 17 klassene. Kryss av hver klasse separat i journalen. En ny farge alene oppfyller ikke kravet.
- [ ] 3.2 Gi hver prestisjeklasse en gjenkjennelig effekt knyttet til dens faktiske evne. Kontroller både aktive og passive utløsere der de finnes, samt kombinasjoner med biklasser og innkallinger.
- [ ] 3.3 Skill elementer, heling, vern, kontroll og motstand gjennom form, bevegelse og timing. Prøv kritisk treff, bom, immunitet, motstand, delvis blokkering og full blokkering.
- [ ] 3.4 Vis oppbygging, utløser og resultat i kombinasjonsangrep. Prøv Våt og lyn, merke og utløsning samt brudd på vern. Sjekk riktig aktør, mål og mengde mot loggen.
- [ ] 3.5 Gi hver boss et særpreg ved spesialangrep og faseskifter. Kontroller varsel, avbrudd, treff og ettervirkning for alle fasene bossen har. Test også dødelig treff og avbrutt spesialangrep uten falsk effekt.
- [ ] 3.6 Prøv fire helter, flere fiender og samtidige effekter. Kontroller synlige helsetall, lesbare varsler og at effektene forsvinner ved rombytte og innlasting.
- [ ] 3.7 Gjennomfør og godkjenn 3A, 3B og 3C i journalen.

**Start i** [CombatEffects](../game/combat_effects.gd), [Frontier](../game/frontier.gd), [Ascended](../game/ascended.gd) og [Bestiary](../game/bestiary.gd).

## 4 · Kamera, kinomodus og belønninger

**Første scene** · Følg en kamp med manuelt kamera. Slå på kinomodus under kampen, se et faseskifte og en seier med nivåøkning, og gå tilbake til vanlig visning.

- [ ] 4.1 Legg til justerbar kameravinkel og zoom med synlige kontroller og snarveier. Begrens ytterpunktene, tilby tilbakestilling og unngå at rulling i menyer flytter kameraet.
- [ ] 4.2 Bevar spillerens utsnitt gjennom rombytter og gjenopprett det etter automatiske bossbevegelser. Test vegger, tak, smale rom, store bosser og yttergrenser for zoom. Avklar og dokumenter hvilke kameravalg som huskes ved ny oppstart.
- [ ] 4.3 Lag kinomodus som skjuler grensesnittet uten å stoppe ekspedisjonen. Gjør det tydelig før aktivering hvordan man går ut. Test tastatur og mus, åpne menyer, vindusbytte og retur til samme kameravalg og panelvalg ved den nåværende hendelsen. Spillbildet skal forbli synlig selv om grensesnittet skjules.
- [ ] 4.4 Skill seier, nytt nivå og funn med egne visuelle signaler. Kontroller flere nivåer samtidig, fullført tur, tap, frakoblet rapport og ny innlasting. Vis engangssignalet først etter vellykket lagring. Rapporten skal kunne leses på nytt uten ny varsling eller utbetaling.
- [ ] 4.5 Kontroller alle nye tekster på norsk og engelsk, snarveiskonflikter og lesbarhet ved 1200 × 800 og 1920 × 1080. Oppdater spillguiden med de faktiske kontrollene.
- [ ] 4.6 Gjennomfør og godkjenn 4A, 4B og 4C i journalen.

**Start i** [Main](../game/main.gd), [MineView](../game/mine_view.gd), [Soundscape](../game/soundscape.gd) og [English](../game/english.gd).

## Sluttkontroll

- [ ] Gjennomfør S1–S6 sammenhengende på siste versjon med en ny og en eksisterende profil. Gjenta felleskontrollen.
- [ ] Sammenlign før og etter med samme frø, profil og oppløsning. Kontroller kampresultat, ytelse og visuell kvalitet.
- [ ] Avstem oppgave-ID-er, variantlister, alle tolv gjennomganger og åpne funn mot journalen. En annen gjennomlesning skal kunne gjenskape resultatene fra bevisene.
- [ ] Registrer endelig vurdering, kjente begrensninger og eventuelle uttrykkelig utsatte ønsker i journalen. Dater godkjenningen først når kontrollene er gjennomført.

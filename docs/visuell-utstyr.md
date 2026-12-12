# Grafikk og utstyr · dekningsliste for 0.4 og fase 2

Kartlagt fra kildefilene 12. desember 2026. Ingen visuell test er godkjent her. Bruk [planen](visuell-utviklingsplan.md) og før bevis i [journalen](visuell-kontroll.md) med oppgavenummer, scenen nedenfor, variant-ID og versjon. Testfilene er støtte for gjennomgangen. De avgjør ikke om et grep, en skygge eller en silhuett ser riktig ut.

**Automatisk dekning** · [Utstyrstesten](../tests/equipment_view.gd) kontrollerer modellbytte, buestreng og gulvavstand. [Områdetesten](../tests/area_view.gd) laster alle 122 oppsett. Ved veiskillet viser innlegget i bakken en krystall, et blad eller en krone. De øverste strekene teller etappe eller oppdrag, de nederste teller kapittel i kampanjen. Kontroller også at innlegget følger terrenget.

## Figurer · 2.1–2.3

**U** · Bruk figurarket og kamp i prologen `mine` og i Furukammen. Bytt én ting om gangen, bytt tilbake, last oppsettet og start spillet på nytt. Sammenlign to helter med samme klasse og opphav. Kontroller grep, skjold, kappe og kropp ved hvile, gange, slag og fall på vanlig avstand og med nærmeste zoom. Før modellfil, festepunkt og eventuelt gjennomslag per rad.

### Våpenpakker (12)

[Characters.KITS](../game/characters.gd) og [klassevalg](../game/character_setup.gd). Prøv U med minst den angitte klassen. Kontrollpunktet beskriver ønsket synlig forskjell.

- [ ] U · `lyre` Ravlyre · skald · lyre i hendene
- [ ] U · `flask` Gnistflaske · alchemist · flaske ved kast
- [ ] U · `dagger` Lett dolk · rogue · kort blad
- [ ] U · `lock_kit` Dolk og finverktøy · rogue · finverktøy ved siden av dolken
- [ ] U · `heavy_dagger` Tung dolk · rogue · skill bladet fra lett dolk
- [ ] U · `sword` Sverd og skjold · fighter · sverd og skjold samtidig
- [ ] U · `shield_sword` Sverd og vaktskjold · warden · skill vaktskjoldet fra vanlig skjold
- [ ] U · `balanced_sword` Balansert sverd · fighter · kontroller at det gamle skjoldet forsvinner
- [ ] U · `heavy_sword` Tungt sverd · fighter · tyngre blad og klaring mot bakken
- [ ] U · `treatment_kit` Dolk og feltveske · medic · veske og dolk samtidig
- [ ] U · `rune_staff` Runestav · runecaster · stavtupp og håndgrep
- [ ] U · `hunter_bow` Jaktbue · ranger · grep og streng ved trekk

### Rustninger (4)

[BuildOptions.ARMOR](../game/build_options.gd), feltet `armor_kit`. Prøv også tomt rustningsvalg før og etter hver rad.

- [ ] U · `lined` Polstret jakke · albuer
- [ ] U · `leather` Forsterket lær · skuldre
- [ ] U · `mail` Ringbrynje · hofter ved steg
- [ ] U · `mantle` Vevd reisekappe · rygg, skjold og kappeplassen i Loot

### Opphav (12)

[Characters.ORIGINS](../game/characters.gd) og [Frontier.LINEAGES, RIGS og rig()](../game/frontier.gd). Kjør U for hvert opphav. Sjekk ansikt, høyde, føtter og utstyr mot riktig kropp. [Models](../game/models.gd) bruker `art/models/party/<grunnklasse>_<kropp>.glb`. Åtte grunnklasser ganger fem kropper gir 40 filer. [abilities.gd](../tests/abilities.gd) bygger modeller for kombinasjonene av klasse og opphav. [plan.gd](../tests/plan.gd) sjekker katalogstørrelsen.

- [ ] U · `highland` Fjellfolk · kropp `highland`
- [ ] U · `woodland` Skogfolk · kropp `woodland`
- [ ] U · `harbor` Havnefolk · kropp `harbor`
- [ ] U · `underfolk` Bergfolk · kropp `underfolk`
- [ ] U · `marshfolk` Myrfolk · kropp `marshfolk`
- [ ] U · `kin0` Isfolk · kropp `highland`
- [ ] U · `kin1` Øyfolk · kropp `harbor`
- [ ] U · `kin2` Dalfolk · kropp `underfolk`
- [ ] U · `kin3` Slettefolk · kropp `woodland`
- [ ] U · `kin4` Nattfolk · kropp `marshfolk`
- [ ] U · `kin5` Tåkefolk · kropp `highland`
- [ ] U · `kin6` Elvefolk · kropp `harbor`

## Områder · 2.4–2.6

**L** · Gå begge veier fra veiskillet til målet. Se etter mørke partier, terreng som skjuler angrepsvarsler, skygger under føttene og fri sikt i trapper. [MineLayout](../game/mine_layout.gd), [MineView](../game/mine_view.gd), [location_routes.gd](../tests/location_routes.gd) og for prologen [scene_routes.gd](../tests/scene_routes.gd).

### Prolog og ti håndlagde lokasjoner

[Locations.MINE](../game/locations.gd) og [locations.json](../game/locations.json).

- [ ] L · `mine` Prolog · gruva
- [ ] L · `gnistgrotta` Gnistgrotta · crystal
- [ ] L · `kalksvelget` Kalksvelget · chalk
- [ ] L · `roykklofta` Røykkløfta · basalt
- [ ] L · `furukammen` Furukammen · pine
- [ ] L · `ravnelunden` Ravnelunden · raven
- [ ] L · `taakemyr` Tåkemyr · marsh
- [ ] L · `rodholt` Rødholt · autumn
- [ ] L · `mollehuset` Møllehuset · mill
- [ ] L · `blaalykta` Vertshuset Blålykta · inn
- [ ] L · `vakttaarnet` Vakttårnet · tower

### Kampanje (90 lokasjoner)

**K** · Start oppdraget, følg ruta og kontroller inngang, kamp og utgang. Ved kapittelslutt skal boss og varsler synes samtidig. [Campaign.floor_for](../game/campaign.gd) bruker etappe 0 og frø `314159 + oppdragsnummer × 7919`. [campaign.gd](../tests/campaign.gd) går gjennom eventyrkatalogen. Bruk terrengfilen for temaet nedenfor.

#### Kobberdypet · deep

- [ ] K · `quest_011` Det stansede hjulet
- [ ] K · `quest_012` Lønning i mørket
- [ ] K · `quest_013` Tolv slag
- [ ] K · `quest_014` Blå flammer
- [ ] K · `quest_015` Støv på støvlene
- [ ] K · `quest_016` Kobberfeber
- [ ] K · `quest_017` Skiftets siste vogn
- [ ] K · `quest_018` Over sjakten
- [ ] K · `quest_019` Stille skritt i støvet
- [ ] K · `quest_020` Siste skift · Malmeteren

#### Tåkestiene · wild

- [ ] K · `quest_021` Pilene i barken
- [ ] K · `quest_022` Den grønne lykta
- [ ] K · `quest_023` Pollenregn
- [ ] K · `quest_024` Fanget i mudderet
- [ ] K · `quest_025` Fergemannens pris
- [ ] K · `quest_026` Skjulestedet
- [ ] K · `quest_027` Speilvannet
- [ ] K · `quest_028` Tre sølvlåser
- [ ] K · `quest_029` Sivbroen
- [ ] K · `quest_030` Dronningens bol · Myrdronningen

#### Den tomme tronen · keep

- [ ] K · `quest_031` Et segl i voks
- [ ] K · `quest_032` Under porten
- [ ] K · `quest_033` Tomme rustninger
- [ ] K · `quest_034` Navnet i steinen
- [ ] K · `quest_035` Falske mynter
- [ ] K · `quest_036` Søvn i vakthuset
- [ ] K · `quest_037` Vinduet mot øst
- [ ] K · `quest_038` Det syvende vitnet
- [ ] K · `quest_039` Stengte dører
- [ ] K · `quest_040` En lånt krone · Fogden uten ansikt

#### Salt under huden · deep

- [ ] K · `quest_041` Den hvite elva
- [ ] K · `quest_042` Et sprukket rør
- [ ] K · `quest_043` Saltporten
- [ ] K · `quest_044` Hvite hender
- [ ] K · `quest_045` Kilden
- [ ] K · `quest_046` Nattens karavane
- [ ] K · `quest_047` Krukken med to lokk
- [ ] K · `quest_048` Sangen i saltet
- [ ] K · `quest_049` En håndfull vann
- [ ] K · `quest_050` Den siste slusen · Saltvokteren

#### Ravnens bud · wild

- [ ] K · `quest_051` Den hvite fjæra
- [ ] K · `quest_052` I tretoppene
- [ ] K · `quest_053` Brukket vinge
- [ ] K · `quest_054` Knuten i snora
- [ ] K · `quest_055` Blekk i måneskinn
- [ ] K · `quest_056` Vindfall
- [ ] K · `quest_057` Fuglefangerens ord
- [ ] K · `quest_058` Fjærmarkedet
- [ ] K · `quest_059` Bur på avveie
- [ ] K · `quest_060` Den svarte flokken · Fjærtyven

#### Klokkeborgen · keep

- [ ] K · `quest_061` Den trettende timen
- [ ] K · `quest_062` Messingtenner
- [ ] K · `quest_063` Pendelen
- [ ] K · `quest_064` Lånt tid
- [ ] K · `quest_065` Ved midnatt
- [ ] K · `quest_066` Dagen som forsvant
- [ ] K · `quest_067` Byens stemme
- [ ] K · `quest_068` Motvekten
- [ ] K · `quest_069` Nøkkelen i verket
- [ ] K · `quest_070` Stillheten etterpå · Den døve klokkeren

#### Stjernefallet · deep

- [ ] K · `quest_071` Sporet av glass
- [ ] K · `quest_072` En kald stjerne
- [ ] K · `quest_073` Stjernestøv
- [ ] K · `quest_074` Ildfast skrin
- [ ] K · `quest_075` Nattens funn
- [ ] K · `quest_076` To eiere
- [ ] K · `quest_077` Glødende jern
- [ ] K · `quest_078` Falskt lys
- [ ] K · `quest_079` Sprekken i gulvet
- [ ] K · `quest_080` Den andre sola · Askefyrsten

#### Den vandrende skogen · wild

- [ ] K · `quest_081` Gjerder i skogen
- [ ] K · `quest_082` Røtter i veien
- [ ] K · `quest_083` Den sovende eika
- [ ] K · `quest_084` Svart sevje
- [ ] K · `quest_085` Løv som lytter
- [ ] K · `quest_086` Fast i røttene
- [ ] K · `quest_087` Gren for gren
- [ ] K · `quest_088` Harpikskammeret
- [ ] K · `quest_089` En pakt av løv
- [ ] K · `quest_090` Skogens hjerte · Rotkongen

#### Den siste varden · keep

- [ ] K · `quest_091` Mørke på muren
- [ ] K · `quest_092` Det falne tårnet
- [ ] K · `quest_093` Lykteglass
- [ ] K · `quest_094` Portnerens ring
- [ ] K · `quest_095` Den indre ringen
- [ ] K · `quest_096` Den siste budbringeren
- [ ] K · `quest_097` Røyk over sletta
- [ ] K · `quest_098` Vaktens ed
- [ ] K · `quest_099` Langs brystvernet
- [ ] K · `quest_100` Lys over riket · Vokteren av natten

### Dungeonmiljøer (3 temaer, 21 etapper)

**D** · Følg hele ruta. Kontroller overgang fra forrige etappe, særpreg, bevegelige detaljer, lys og utgang. Prøv et nytt frø også. [DungeonMap.AREAS](../game/dungeon_map.gd) gir navn i etapperekkefølge. ID-en etter navnet er tilknyttet lokasjon i [Dungeons.ROUTES](../game/dungeons.gd). Kartet genereres fra tema og etappe. [dungeon_maps.gd](../tests/dungeon_maps.gd) sammenligner blant annet frøene `156 + etappe` og `159 + etappe` med telling fra null. K bruker samme terrengfiler som D.

#### Dypgruvene · `deep` · [mine_terrain.gd](../game/mine_terrain.gd)

- [ ] D · `deep/0` Gruveporten · `furukammen`
- [ ] D · `deep/1` Heissjakten · `rodholt`
- [ ] D · `deep/2` Kobberåren · `mine`
- [ ] D · `deep/3` Saltgruvene · `kalksvelget`
- [ ] D · `deep/4` Krystallhvelvet · `gnistgrotta`
- [ ] D · `deep/5` Slagghallen · `roykklofta`

#### Ravneskogen · `wild` · [dungeon_terrain.gd](../game/dungeon_terrain.gd)

- [ ] D · `wild/0` Skogbrynet · `blaalykta`
- [ ] D · `wild/1` Bekkefaret · `mollehuset`
- [ ] D · `wild/2` Den hule eika · `furukammen`
- [ ] D · `wild/3` Ravnestien · `ravnelunden`
- [ ] D · `wild/4` Sumplandet · `taakemyr`
- [ ] D · `wild/5` Tornkrattet · `gnistgrotta`
- [ ] D · `wild/6` Rotkammeret · `rodholt`

#### Det falne festet · `keep` · [dungeon_terrain.gd](../game/dungeon_terrain.gd)

- [ ] D · `keep/0` Vindebrua · `mine`
- [ ] D · `keep/1` Kasemattene · `kalksvelget`
- [ ] D · `keep/2` Yttermuren · `roykklofta`
- [ ] D · `keep/3` Borggården · `taakemyr`
- [ ] D · `keep/4` Brakkene · `ravnelunden`
- [ ] D · `keep/5` Fangehullet · `mollehuset`
- [ ] D · `keep/6` Kongeveien · `blaalykta`
- [ ] D · `keep/7` Tronsalen · `vakttaarnet`

## Kodegjennomgang før fase 2

- **2.1** · Fem kropper dekker tolv opphav. Kontroller også at to opphav som deler kropp beholder riktig identitet etter bytte.
- **2.2** · [CharacterSheet](../game/character_sheet.gd) sender klasse og opphav til [CharacterPortrait.show_build](../game/character_portrait.gd). Samme par gir tidlig retur. [Models.instance](../game/models.gd) tar ikke imot våpen eller rustning. Kartlegg først hvilke deler som følger GLB-filen. Bruk samme valg av synlige deler i portrett, aktiv helt og resten av gruppa.
- **2.2** · Våpenmenyen tillater ikke tomt valg. Ved manglende valg viser menyen klassens første pakke. Test denne situasjonen med eldre oppsett og sjekk at gammelt utstyr forsvinner ved bytte. Test fjerning direkte på rustning.
- **2.3** · [MineView](../game/mine_view.gd) lagrer hovedmodellen etter klasse og opphav. `set_party` sammenligner medlemslistene. Prøv lederbytte og endring på samme medlem uten klassebytte. Sjekk også reisekappe sammen med [Loot.SLOTS](../game/loot.gd) sin `cloak`.
- **2.4–2.6** · MineView velger MineTerrain for genererte gruver. Prøv lysgrensen i begge terrengfilene og i de håndlagde scenene. Gjenta ti rombytter, mål mot fase 0 og sjekk at modellantallet stabiliserer seg.

## Avstemming før 2A, 2B og 2C

Sammenlign ID-ene fra hver kilde med radene over i begge retninger, også når antallet er uendret. Legg til manglende varianter som åpne rader. Ved ny kropp eller grunnklasse må også listen over GLB-filer kontrolleres på nytt. Før A med kode og tester, B med opptak fra U/L/K/D og C med gjentatte feiltilfeller og regresjonskontroll i journalen.

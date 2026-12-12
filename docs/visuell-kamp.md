# Dungeon Guards – sjekkliste for kampvisning

Del av [utviklingsplanen](visuell-utviklingsplan.md), oppgave 0.4. Katalogene er lest i kildekoden. Alle seks følgesvenner er prøvd i S3 og i automatiserte tester. På hver rad står katalogdata før pila og **forslag til visning og kontroll** etter pila. Detaljradene står åpne til særtilfellene etter pila også er kontrollert.

Bruk oppgavenummer og nøkkel eller bossnavn som ID i [kontrolljournalen](visuell-kontroll.md). Sammenlign hele nøkkelsettet med kildene ved hver gjennomgang. Legg til manglende rader og undersøk omdøpte eller fjernede nøkler selv om antallet stemmer.

## 1.6 · Følgesvenner (6)

[Discipline.summon](../game/discipline.gd) og [Ascended.cast](../game/ascended.gd) gir rollene. [Expedition](../game/expedition.gd) behandler dem ved rundeslutt. Prøv ankomst, handling, eiers fall og avslutning for hver rad. Gjenta med to eiere og med flere roller hos samme eier.

- [ ] Ulv `wolf` → La den løpe ut fra eieren og hoppe mot valgt mål. Prøv også ulveungen fra Flokkfører og kontroller at styrking ikke lager en ekstra ulv.
- [ ] Bjørn `bear` → La den reise seg og slå ned. Vis skjold på den allierte som faktisk får det, også når denne står bakerst.
- [ ] Ånd `spirit` → La den sveve opp og sende en bølge mot dem som får helse tilbake. Se etter falske angrep.
- [ ] Skygge `shade` → La en mørk silhuett løsne fra eieren og stryke gjennom målet. Prøv Nekromantiker og Dødsridder sammen.
- [ ] Vakttårn `turret` → Fold ut understellet og drei toppen mot målet valgt med `strong`. Sjekk at foten står stille.
- [ ] Drage `dragon` → La den lande med et vingeslag og puste ild mot målet eierens taktikk velger. Prøv målbytte.

**Automatisk dekning for fase 3** · [Evnetesten](../tests/skill_signatures.gd) sammenligner poseringer og form uten farge for hver klasse og hver prestisjeklasse. [Bosstesten](../tests/boss_effects.gd) dekker alle bossene, kombinasjoner, vern og elementer. Kontrollene nedenfor gjelder gjenkjennelighet og timing i spillet. Beskriv det som faktisk vises ved avvik fra forslagene.

## 3.1 · Klasser (17)

Navn fra [Characters.CLASSES](../game/characters.gd) og [Frontier.JOBS](../game/frontier.gd). Evner fra [Discipline.MOVES og release](../game/discipline.gd). Sammenlign først Kriger og Barbar med samme grunnmodell. Gjenkjenn hver handling uten tekst og kontroller resultatet mot loggen.

- [ ] Sniker `rogue` · Skyggefelle → Gå lavt til siden og trekk en løkke rundt målet. Vis blødningen ved rundeslutt.
- [ ] Kriger `fighter` · Stormstøt → Sett fremre fot fast og støt rett fram. Vis en kort sprekk i forsvaret ved kontakt.
- [ ] Vokter `warden` · Vaktrop → Rett ryggen og slå hånden mot brystet. La to skjoldbuer lukke seg rundt vokteren.
- [ ] Feltlege `medic` · Livspuls → Bøy kne og løft hånden i takt med en puls under pasienten. Prøv en fallen alliert.
- [ ] Runekaster `runecaster` · Stjerneregn → Tegn en bue over hodet og dra stjernene ned mot målet.
- [ ] Stifinner `ranger` · Kall ulven → Plystre og pek ut retningen. Skill ankomst fra ulvens angrep ved rundeslutt.
- [ ] Skald `skald` · Slagkvad → Slå takten utover gruppa. La en bølge gi skjold og en egen tone følge neste forsterkede treff.
- [ ] Alkymist `alchemist` · Etsende tåke → Vipp et glass fremover og la lav tåke tære bort synlig vern.
- [ ] Barbar `barbarian` · Raseriutbrudd → Vri overkroppen inn i et tungt nedslag. La støvringen vokse med brukt raseri.
- [ ] Druide `druid` · Regndans → Ta et dreietrinn og trekk regnet ned. Vis Våt på berørte mål mens bjørnen kommer inn.
- [ ] Paladin `paladin` · Solpakt → Før armen fra fienden til gruppa. Del solskiven mellom treffet og skjoldmottakeren.
- [ ] Munk `monk` · Stille hånd → Gjør et kort håndflatestøt med en smal trykkring og gå tilbake i beredskap.
- [ ] Nekromantiker `necromancer` · Beinkor → Trekk begge hender inn mot brystet og la beinsplinter samle seg til en skygge.
- [ ] Trollmann `sorcerer` · Stormkrets → Før hendene sammen så en elektrisk krets lukkes og lynet slår ut. Prøv et vått mål.
- [ ] Inkvisitor `inquisitor` · Domfellelse → Senk en utstrakt hånd og kløyv et segl. Vis avbrudd bare ved pågående magi.
- [ ] Oppfinner `inventor` · Vakttårn → Huk ned og drei en sveiv mens tårnet folder seg ut.
- [ ] Åndemaner `medium` · Åndesang → Åpne armene og la ånden stige gjennom en ring. Skill renselse fra senere heling.

## 3.2 · Prestisjeklasser (20)

[Prestige.CLASSES](../game/prestige.gd) utvides av [Ascended.EXTRA](../game/ascended.gd). De første sju radene viser delt aktiv virkning via `LEGACY`. Prøv den aktive evnen alene, deretter med passive evner fra opptjente nivåer og med biklasse. Sammenlign hvert delt par uten tekst.

- [ ] Edsverge `oathkeeper` · deler med Stjernevakt → Lukk et edssegl rundt egen barriere. Skill dette fra passiv avskjæring.
- [ ] Skyggejeger `harrier` · deler med Glassmaker → La tre kloremerker etse gjennom vernet. Kontroller merking separat.
- [ ] Stjernetyder `astronomer` · deler med Stormherre → Bind tre stjerner sammen før lynet. Vis refusjon bare ved første kvalifiserende rune.
- [ ] Kildevekker `wellspring` · deler med Pilegrim → La helingen stige som kildevann. Sjekk overheling til skjold ved behandling eller rune.
- [ ] Veibryter `pathmaker` · deler med Orakel → La en kile bryte besvergelsen og åpne en vernet passasje foran gruppa.
- [ ] Hærfører `marshal` · deler med Solbud → Senk en fane ved treffet og send heling langs rekka. Prøv også forsterket Skjoldmur.
- [ ] Flokkfører `caller` · deler med Drageridder → La et poteavtrykk varsle dragen. Sjekk at ulven fortsatt handler separat.
- [ ] Blodmagiker `blood` · HP-offer → Trekk dråper fra helten før treff. Prøv like under og på grensen for 35 % gjenværende HP.
- [ ] Drageridder `dragon` · drage → Spre et par vingeskygger bak helten før dragen kommer.
- [ ] Runemester `binder` · to runer → Flett to tegn. Bytt rekkefølge og kontroller første element og andre runes bidrag.
- [ ] Dødsridder `deathknight` · livstapping og skygge → Før en tråd tilbake fra treffet. Kontroller heling ved null skade og full helse.
- [ ] Tidsvever `time` · endret turrekkefølge → La en viser gå baklengs over den som skal handle først neste runde.
- [ ] Solbud `herald` · hellig skade og heling → La stråler fra treffpunktet nå levende allierte.
- [ ] Stormherre `stormlord` · lyn → La lynet forgrene seg i vanndråper på vått mål. Sammenlign med tørt mål.
- [ ] Giftmester `venomist` · gift og svekket motstand → Vis bobler og sprekker hver for seg. Kontroller når hver status utløper.
- [ ] Ishjerte `iceheart` · frost og svekket angrep → La iskrystaller trekke seg sammen rundt målets angrepsside.
- [ ] Orakel `oracle` · avbrudd og vern → Lukk et øye over besvergelsen og reis en kuppel. Prøv også uten aktiv besvergelse.
- [ ] Pilegrim `pilgrim` · renselse og gjenoppliving → La lysende fotspor nå den første falne. Prøv to falne og sjekk at bare én reises.
- [ ] Stjernevakt `sentinelstar` · tiltrekker angrep og får skjold → Trekk en stjerneformet barriere inn mot egen figur.
- [ ] Glassmaker `glass` · syre og brudd på vern → La en glassflate gå i oppløsning fra kanten. Prøv med og uten vern.

## 3.5 · Bosser (12)

Navn og modellnøkler fra [Bestiary.BOSSES](../game/bestiary.gd). Kontroller varsel, spesialangrep, treff, ettervirkning og dødelig treff per rad. Prøv avbrudd og faseskifte der kampen støtter det. Journalfør hvilke hendelser som faktisk finnes. Motivene under foreslår ingen ny skade, målflate eller status.

- [ ] Slaggkongen `golem` → Glødende fuger før nedslag. La slagg sprute lavt ved treff.
- [ ] Rotgnageren `boar` → Skrap bakken og kast rotbiter bakover ved utfall.
- [ ] Den edløse `revenant` → Spenn et lenkebånd over brystet og la leddene briste ved utløsing.
- [ ] Malmeteren `crab` → Før klørne sammen og knus malm til gnister.
- [ ] Myrdronningen `spider` → Løft forbeina og stram tråder som slipper ved angrepet.
- [ ] Fogden uten ansikt `hexer` → Trekk et vokssegl opp foran ansiktet og stemple det mot målet.
- [ ] Saltvokteren `golem` → La kantete saltkrystaller vokse langs armene og smuldre ved slaget.
- [ ] Fjærtyven `wolf` → Senk kroppen før spranget og la en fjærvirvel følge halen.
- [ ] Den døve klokkeren `guard` → Sving overkroppen som en kolv og slipp en kort lydbølge ved treff.
- [ ] Askefyrsten `hexer` → Samle aske i en søyle mellom hendene og la den falle sammen etter utløsing.
- [ ] Rotkongen `treant` → Vri stammen og la røtter stramme seg rundt egne føtter før slaget.
- [ ] Vokteren av natten `revenant` → La en månesigd bak hodet formørkes under angrepet og komme tilbake etterpå.

## Risiko og gjennomganger

- **A – kode.** Bevar opprinnelig `ascend_<id>` ved delt aktiv virkning. Kontroller eier, plass og rolle for følgesvenner. Ulveungen kan mangle eksplisitt rolle, og Åndesang ved rundeslutt oppgir eier uten egen rolle på hendelsen. Test eldre hendelser.
- **B – spilling.** Kontroller hvem som angriper. [Expedition](../game/expedition.gd) kan også merke heltehendelser med `boss_action`. Sammenlign bossene som deler modell. [Battlefield.advance_phase](../game/battlefield.gd) bruker prøvetype og gjenværende helse. Prøv både vanlig kamp og et treff som passerer to fasegrenser i en relevant prøve.
- **C – etterprøving.** Spill av funn på nytt med samme frø. Kontroller at innlasting og rombytte fjerner gamle effekter og at mål, skade, heling og antall handlinger stemmer med referansen. Før bevis under 1A–C og 3A–C i journalen før avkrysning.

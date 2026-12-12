# Dungeon Guards – visuell retning for Dypgruvene

[Gruveporten og grensesnittet](gruveporten.png) · [Seks etapper](dypgruvene.png) · [De seks klassene](klasser.png)

Skissene viser en mulig retning. De er laget med det innebygde ImageGen-verktøyet. Figurene og miljøene må fortsatt bygges i 3D. Navn, tall, utstyr og portretter i skissene er illustrasjoner. Behold spillets utstyrsvalg, opphav og språkinnstillinger.

## Visuell kontroll i Godot

Bruk spillkameraet og en egen testprofil. Sammenlign samme hendelse før og etter. Referansekampen i Gruveporten bruker startgruppa, dristig taktikk, frø 50087 og det første angrepet i Malmlageret ved 8,17 sekunder. Skjermbildene tas i 1200 × 800.

- Se på hvert bilde i full størrelse. Sjekk portretter, avkuttede navn, kamptekst og kontrast på både norsk og engelsk.
- Følg alle fire figurene gjennom svinger og trange passasjer. Kontroller at ingen forsvinner bak vegger eller minikart, og at kampvirkninger lar deg se hvem som handler.
- Se etter stein i portåpninger, svevende krystaller, gjenstander som går gjennom hverandre og spor som slutter uten grunn. Hold kampgulvet i Gruveporten fritt for skinner.
- Sjekk alle seks etappene, flere kartfrø og minst én ny oppstart. Ta et nytt bilde av samme situasjon etter hver rettelse.

## Opprinnelig plan

Bruk samme kartfrø, gruppe, kamptidspunkt og vindusstørrelse på 1200 × 800 før og etter. Ta ett bilde i bevegelse og ett når fire helter møter tre fiender. Test med både norsk og engelsk tekst.

1. **Gi kampen mer plass.** I `game/main.gd` kan vi prøve en høyrekolonne på 290 piksler og en kompakt topplinje. La stedsnavnet ligge på en mørk toning over scenen. Vis ett kort resultat nederst, og behold terningkast, bonuser og hendelsesforløp i den utvidede loggen. Behold tid, fremdrift, nivå, språk og innstillinger tilgjengelig. Kontroller at lange navn får plass.
2. **Bygg ett godt rom.** I `game/mine_terrain.gd` får Gruveporten en tømmerportal bak i rommet, en vogn ved veggen og en lav fjellkant foran. Bruk skiferblokker med bruddflater. Behold frie ganglinjer med `_clear()`. Bruk eksisterende MultiMesh for gjentatte former.
3. **La lyset vise vei.** Bruk varm lykt ved porten og kjølig sidelys langs steinen. Demp gløden fra småkrystaller. Prøv lavere kontrast i sprekkene i `game/stone_floor.gdshader` og avgrens blanke flater til fuktige partier. Behold en rolig bakgrunn bak figurene. Sammenlign bildefrekvens på samme maskin.
4. **Prøv to figurer.** Begynn med kriger og vokter i `art/source/build_party.py`. Prøv kort kappe og brede skuldre på krigeren, lang ryggflate og stødigere stilling på vokteren. Prøv å kjenne dem igjen i gråtoner, med ryggen til, mens en forsvarseffekt spilles. Vis nærbilder av ansiktene i gruppelista og en større, roterbar helfigur i figurverkstedet.

## Når første rom fungerer

`game/dungeon_map.gd` leverer allerede både tema og etappenummer. Bruk dem til å velge et særpreg for hver etappe i `game/dungeon_terrain.gd`. Gi hovedsalen ett stort landemerke og bruk mindre spor etter samme virksomhet på vei dit. Hold tilfeldige detaljer adskilt fra kartets tilfeldige valg slik at utsmykningen ikke endrer ruter eller møter.

| Etappe | Spor på vei inn | Landemerke i hovedsalen |
| --- | --- | --- |
| Gruveporten | Malmvogn og forsyningskasser | Tømmerportal med varme lykter |
| Heissjakten | Kjetting og planker | Heisbur over et mørkt dyp ved siden av gangveien |
| Kobberåren | Irrgrønt støv og malmkasser | Kobberåre på skrå gjennom veggen |
| Saltgruvene | Hvite avleiringer | Lyse terrasser rundt grunne saltbasseng |
| Krystallhvelvet | Blått gjenskinn i vann | En stor vifte av krystaller |
| Slagghallen | Sot og glør | Smelteovn som lyser opp når Slaggkongen kommer |

I de håndbygde oppdragene kan handlingen forandre rommet. La raset i Kalksvelget åpne seg ved vellykket rydding, la lyset i Gnistgrotta avta når krystallen tas, og la ovnen i Røykkløfta gløde opp ved målet.

## Bildeprompter

### Gruveporten

Referanse fra prosjektet var `build/screenshots/gruva.png`.

Use case: ui-mockup. Redesign the supplied Dungeon Guards PC game screenshot as one polished 3:2 landscape in-engine concept screenshot. Preserve its identity, party, orthographic 3D camera and crisp gold on dark blue-green Nordic serif interface, but let the living mine occupy much more space. Full bleed, no monitor, no annotations.
Composition: a single slim header across top with small gold shield emblem, 'Dungeon Guards' and compact icon + text navigation 'Rapport' 'Butikk' 'Figurark' 'Figurverksted' 'Evnebok' and a settings icon. Left 76 percent shows a spacious game world extending edge to edge under header. Floating top-left title 'Gruveporten', smaller 'Dypgruvene   1 / 6' on subtle dark fade. Small thin line route minimap lower left. Thin bottom strip containing a single legible combat log line 'Runa blokkerer 7 skade' and 'Logg'. Right 24 percent: single clean deep petrol column, small antique gold separators. 'Gruppa' with four detailed expressive close cropped head-and-shoulder portraits aligned in a column, matching names and mint health bars 'Eira Skifer' 'Torv Jernvik' 'Runa Fjellvern' 'Iver Siv'. Below a compact 'Ekspedisjon' area with small resource icons, '3 seire' '24 XP' '8 gull', thin gold progress bar. Subdued burgundy button 'Stopp etter etappen' at bottom. Clear readable text. No extra panels.
Focus on the scene: premium stylized low poly 3D miniatures, hand-painted chunky faceted planes, real contact shadows. Four distinct moderately larger heroes, seen from behind and side at a 45 degree downward game angle. Slender teal hooded Eira, burly red asymmetric mantle Torv, broad steel blue Runa with round gold-edged shield leading, and slim burgundy medic Iver with bright ivory satchel. In a readable staggered formation facing two clearly separated hostile violet cave spiders with asymmetrical amethyst carapaces on the right. One small clean arc of aqua light on the shield, nothing obscuring figures. Keep a generous worn ground plane in middle. Dramatic layered jagged slate cliffs instead of round boulders, recessed mine portal at rear left with massive rugged crooked timber frame, amber hanging lanterns casting pools of warm light on the party, minecart and old curved rails leading inside, one luminous blue mineral vein on right against dark rock, deep chasm at foreground edge, cool reflected light on damp patches, dusty air. Visually coherent stylized materials. Achievable Godot game aesthetic. No photorealism, no excessively ornate borders or glowing clutter.

### Dypgruvene

Referanse var `gruveporten.png`.

Use case: stylized-concept. Create one high quality landscape 3:2 production concept sheet for six environments of Dungeon Guards. Input reference: match the stylized hand-painted low-poly 3D mine scene and tiny adventurers from the supplied mockup. Remove all UI. Show SIX different playable rooms in an exact 3 columns by 2 rows grid, six equal square panels filling the page with very fine dark dividers. Each panel has one small ivory serif name in the bottom left on a shadowed background, no other text or numbers. The same orthographic isometric gameplay camera looking down 48 degrees in every panel. Same scale as a tactical RPG, no visible sky or horizon. One small teal hooded rogue and one small steel-blue warden with round shield seen from behind in every panel for scale. Strong layered slate rock forms, believable pool lighting, clean open ground for combat, readable landmarks, different paths through each square scene. No graphic frames, no text except these six precise Norwegian names.
Top left 'Gruveporten' – amber lanterns on a massive rugged timber portal, minecart on curved rails leading into it, warm wood against slate blue. Top center 'Heissjakten' – an enormous square vertical black chasm, narrow plank walkway around it on two sides connecting a suspended lift cage hanging on chains to the cliff edge, pale shaft of light and mist from below. Top right 'Kobberåren' – a diagonal fault of warm reddish copper ore with oxidized green verdigris bands cutting through the dark cliff, copper chunks in crates at the base, hammered steps in stone.
Bottom left 'Saltgruvene' – soft pearly white cubic rock salt terraces, mirror still shallow aquamarine brine ponds with white crust at edges, dry pale path across. Bottom center 'Krystallhvelvet' – one majestic fan of luminous turquoise quartz prisms emerging from a broken wall reflected in a dark wet cave floor, deep indigo shadow. Bottom right 'Slagghallen' – boss arena, blackened basalt forge room with a massive glowing arched smelter furnace at the rear, two narrow molten orange rivulets framing a flat charcoal platform. Each environment feels like a different chapter in a single coherent game.

### Klasser

Referanse var `gruveporten.png`.

Use case: stylized-concept. A beautiful production-ready 3D class lineup sheet for Dungeon Guards. Use the 4 hero miniatures inside the play area of the supplied screenshot as design reference for the first four heroes, with two more original characters in the same universe. Landscape, 3:2. Just SIX equally spaced individual full body 3D heroes, no game UI or environment, on a seamless matte warm dark slate backdrop with soft pools of contact shadow. 3 across x 2 rows, no panel borders. Each has a short elegant ivory serif class name beneath their feet. All characters are adults, all at the same scale. The camera for EACH is identical: seen from 3/4 BEHIND, looking down 35 degrees, as in actual isometric gameplay. Show large readable silhouettes with heads turned slightly right. Keep poses varied and lively as if facing an encounter. Strong shape language, chunky hand-painted low poly 3D game assets, beveled planar facets, broad fabric folds with sparse graphic trim, satin vs matte material contrast, soft warm keylight and cool edge light. Keep affordable for a small-team 3D game. Avoid excessive filigree, avoid tiny details, avoid circular bases, no decorative frames.
Top left 'Sniker' – lean crouching teal hooded rogue, short split asymmetrical cape with one angular gold stripe. Top center 'Kriger' – stocky powerful bearded adventurer with bright red short windswept shoulder mantle and fur collar over silver pauldrons, helmet and short red crest. Top right 'Vokter' – tall broad guardian with braid, long dark navy gold-trimmed tabard and huge round steel blue shield with one gold diamond highly visible to the camera, planted protective stance.
Bottom left 'Feltlege' – burgundy split coat, off-white scarf, conspicuous large ivory medical satchel with brass buckle and embroidered green leaf, holding a glowing green flask. Bottom center 'Runekaster' – slender older white-haired mage with tall upturned violet collar, long indigo robe with large luminous geometric rune and a floating amethyst above one palm. Bottom right 'Skogvokter' – alert forest ranger in leaf green, swept brown hair, short layered leafy mantle, diagonal quiver of white-fletched arrows visible across the back and curved wooden bow, mid-step.
Only text is the six specified Norwegian class labels exactly once each, aligned under each character.

Siste rettelse brukte det første klassebildet som referanse.

Use case: text-localization. Edit this exact class lineup image. Correct only the lower right label from 'Skogvokter' to 'Stifinner' (spelled S t i f i n n e r), same ivory font and baseline, centered below the green character. Leave the other five labels Sniker, Kriger, Vokter, Feltlege, Runekaster, all six character illustrations, poses, lighting, background, positions, size and framing unchanged.

## Gruppeportretter

Portrettarket i `art/ui/party_portraits.png` er laget med det innebygde ImageGen-verktøyet. Hver kolonne følger en klasse og hver rad et opphav. Spillet bruker utsnitt fra arket i gruppelista og på valgknappene.

Create one production-ready game texture atlas for the original fantasy RPG Dungeon Guards. Landscape canvas 6:5 aspect ratio. EXACT grid of 6 columns across by 5 rows down. Precisely thirty equal square portrait tiles, all aligned on identical regular grid, flush edge to edge, zero gutters, no outside margins, no lines or borders. Strictly no text, no labels, no interface or numerals. Each cell is a painted close-up head and shoulders portrait of a unique adult fantasy explorer on deep midnight blue background. Center each head within its own cell with a little headroom. Head occupies most of tile. Three-quarter view facing slightly to the viewer's right looking up with resolve. Hand-painted, heroic, stylized, weighty graphic planes of color, expressive eyes and faces, crisp edge highlights, warm amber key light, thin cool blue rim light. Each portrait must read very clearly when scaled to 70 pixels. Scandinavian adventure. Same equipment per column, same ancestry per row.
Six columns left to right, repeat this exact order five times:
1. Rogue woman in a prominent deep teal hood edged with a single thin gold trim, teal scarf, face visible.
2. Strong bearded veteran man, rounded steel helmet with a low red crest, rich red cape and fur collar.
3. Guardian woman, navy steel helmet with gold brow band and small gold wing detail, thick braid over shoulder, blue cloak, heavy silver shoulder armor. No beard.
4. Field medic man, uncovered wavy hair, white linen headband and cream scarf over burgundy tunic. No hood.
5. Wise mature rune mage with beard and narrow golden jeweled circlet, tall purple cloak collar.
6. Forest tracker in olive green hood with small russet feather, green cloak.
Five rows from top to bottom:
Row 1 woodland elves, light warm skin and auburn hair, pointed ears.
Row 2 highland humans, warm tanned skin and chestnut hair. Rugged burly warrior with big auburn beard and proud female guardian with bronze braid.
Row 3 harbor humans, warm rich brown skin, dark brown curly hair.
Row 4 stocky deep dwellers, muted mauve-grey skin, silvery white hair, broad features.
Row 5 marshfolk, medium olive bronze skin, pointed ears, black hair.
An aligned game sprite sheet. 6 heads in each row, 5 rows. Separate icons, never touching each other or crossing cell edges. Completely fill the canvas.

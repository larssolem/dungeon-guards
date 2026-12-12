# Prestisje, utstyrssett og magiske skoler

## Første opprykk

1. Åpne **Figurverksted → Prestisje**. Hver figur har en anbefalt rekkefølge for de ti gradene. Velg en annen klasse på en rad for å tilpasse planen. Hakemerket viser hvilke grader figuren allerede har. Lagre med gruppeknappen.
2. Velg **Til nivå** og **20** ved avreise. Da stanser gruppa når målet er nådd. En gruppe som går kontinuerlig, kan stoppes etter etappen.
3. I leiren på nivå 20 åpner **Prestisje** en oversikt over neste grad for hver figur. Du kan avbryte uten å miste fremdrift.
4. **Start på nivå 1** gir profilen ett permanent prestisjenivå og starter hele gruppa på nivå 1 med 0 XP. Det skjer bare etter bekreftelse. Opprykket kan ikke angres. Etter ti opprykk er profilen fullt utviklet.

**Prestisje gir ingen ekstra XP.** En seier gir samme XP ved samme vanlige nivå og samme oppdragsvilkår. Nye evner kan hjelpe gruppa å vinne flere kamper og fullføre raskere.

Gull, beholdning, utstyr, trening, segl, utforskning, rekorder, gruppa og planene beholdes. Tidligere XP inngår i totalen i nivåfeltets hjelpetekst. Vanlige klassevalg aktiveres igjen etter hvert som gruppa stiger i nivå. Når en valgt teknikk eller rune er låst, brukes en lagret tidligere evne først. Etter opprykk kan en midlertidig starteknikk eller startrune fylle den åpne plassen til den planlagte evnen er tilgjengelig.

## 20 prestisjeklasser

[Oversikten over kampvalg](kampvalg.md#prestisje-på-nivå-20) beskriver de 13 nye klassene og aktive handlinger for alle 20. Legg inn handlingene i kampreglene. Velg mellom økt styrke og skjold til gruppa. Tabellen her viser de sju opprinnelige klassene.

Alle figurene får like mange grader. Nye gruppemedlemmer får tilgang til de samme opptjente gradene. Rekkefølgen lagres per figur og kan endres fritt. Du kan ta opptil fem grader i samme klasse. Hvis du flytter en av fem planlagte grader fremover, bytter den plass med valget du erstatter.

| Klasse | Første grad | Hva kan du bygge videre mot? |
|---|---|---|
| Edsverge | +6 HP og +1 skadevern | Overtakelse av angrep, skjold til fronten og gruppeskjold ved treff med vern. |
| Skyggejeger | +1 angrep og +1 Sniking | Merking, mindre straff på neste angrep og ny bruk av hovedteknikken. |
| Stjernetyder | +1 runeangrep og +2 Arkanisme | Svekkelse, tilbakebetaling av resonans og åpninger ved runetreff. |
| Kildevekker | Behandling og +1 Medisin | Mer kraft til kvad og brygg, skjold fra overheling og gruppeheling. |
| Veibryter | +2 Oppmerksomhet og bedre speiding | Brudd, bedre dirking og støtte til neste allierte i bosskamper. |
| Hærfører | +1 kraft ved etappestart fra nivå 5 | Åpninger og sterkere kjeder med Samlet angrep eller Skjoldmur. |
| Flokkfører | En ulveunge angriper ved rundeslutt | Ulven velger svakeste fiende, gjør mer skade og skjermer fronten. |

Se [klasseevner, dybde og utstyr](laugsplan.md) for eksempler på samspill.

Prøv **Rimvakten** under **Taktikk og oppsett → Lagrede oppsett**. Krigeren kombinerer Sperrebryter og Veibryter for å få flere brudd. Under **Treningsarena** kan du simulere begge lag på samme prestisjenivå uten å endre profilen.

## Settbonuser

Se [nummererte bossfunn](kampvalg.md#finn-og-behold-riktig-eksemplar) for de 32 nye settene og tersklene ved to og tre deler.

Både figurarket og verkstedet viser antall deler og virkningen av to og tre deler. Bare deler på samme figur teller. Ved tre deler virker begge bonusene.

| Sett | Ring, amulett og støvler | To deler | Tre deler |
|---|---|---|---|
| Fjellvakt | Falkering, Jernhjerte, Bergtråkk | +1 forsvar og skadevern | Første treff fra fronten gir skjold til alle levende. |
| Nattlys | Ildskrift, Sendebudets sølv, Tåkesteg | +1 runeangrep og +2 runeskade | Første runetreff gir to åpninger og dobbel puls til neste allierte. |
| Feltleir | Hviskeringen, Livskilden, Rotfeste | +2 Medisin og én ekstra behandling | Første treff mens en alliert har halv HP eller mindre helbreder gruppa. |
| Vårpakt | Speilring, Vaktløfte, Vårsteg | +1 på alle tre redningskast | To reaksjoner per runde. En legendarisk oppgradering teller fortsatt som en del. |

## Skoler

Velg **Figurverksted → Klasse → Magisk skole** for en figur med runemagi fra hovedklasse, biklasse eller klassevei. De fire opprinnelige skolene har ni runer hver. [De seks nye skolene](kampvalg.md#velg-figur-og-klassevei) har 36 hver. Du kan fortsatt forberede runer på tvers av skoler. Bare vellykkede kast fra valgt skole teller. Telleren starter på nytt i hver kamp.

| Skole | Hvert vellykkede kast | Ekstra ved andre kast |
|---|---|---|
| Solskrift | +4 skade på neste alliertes treff | To åpninger |
| Rimkunst | Minst −3 på neste fiendeangrep | Senker målets forsvar med 4 |
| Livsvev | 4 skjold til fronten | 6 skjold til alle levende |
| Stjernekunst | Én åpning | Fornyer gruppas hovedteknikker |

Hver rune kan normalt brukes én gang per kamp. Forbered minst to fra samme skole for å utløse den andre effekten i tabellen. Bruk kampreglene for å velge rekkefølgen. Se [Evneboka](abilities.md) for grunnvirkning og kostnad.

## Etterprøving

Kjør `godot --headless --script tests/prestige.gd` for å teste opprykk, XP, lagring, kamp og menyer. Kjør `godot --headless --script tools/prestige_trials.gd` for å simulere Rimvakten gjennom alle opprykkene i Dypgruvene. Simuleringen bruker en egen profil i minnet.

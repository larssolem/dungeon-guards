# Skald, alkymist og forbannelser

## Prøv Kvad og kobber

1. Åpne **Figurverksted → Taktikk og oppsett → Lagrede oppsett** og hent **Kvad og kobber** under **Eksempelgrupper**. Du får en skald, en sperrebryter, en runekaster og en alkymist med planer til nivå 20.
2. Velg **Treningsarena → Dypgruvene → Beleiring** og sett nivået til 20. Test først uten forbannelser. Legg til **Tæring** og se hvor ofte gruppa fullfører turen. Arenaen bruker samme forbannelser og kartfrø for begge lag i en sammenligning.
3. Prøv å flytte **Eliksir** over eller under **Syrebrygg** i alkymistens kampregler. Undersøk hvor mange brygg som går til hver handling, hvor mye laget helbreder og hvor mange bosser du slår per time.
4. Velg forbannelsene du faktisk vil bruke under **Gruppeplan**. Gå tilbake til figurverkstedet og lagre gruppa. Endringer under en pågående tur trer i kraft ved neste avreise etter hvile.

## Når skal du bruke siste vers?

Skalden og alkymisten starter med to vers eller brygg hver per etappe. Klasseeksemplene velger et talent som gir én ekstra bruk. Beholdningen følger figuren mellom rom. En spesialhandling utføres før det gjenværende vanlige angrepet. Kraften er 2 + hovedegenskapen + ett poeng per tre nivåer, med eventuelle talentbonuser.

**Marsj** gir to åpninger og legger kraften til den neste alliertes treff. Hærskalden gir tre åpninger og to ekstra skade. **Hvilekvad** helbreder alle sårede med kraften. Trøsteren gir samtidig vern. Ekkomesteren får én resonans ved første kvad i hvert rom når gruppa bruker resonans.

**Syrebrygg** senker målets forsvar med tre og gir skade lik kraften ved rundeslutt dersom målet fortsatt lever. Etseren senker forsvaret med fem. **Eliksir** helbreder én figur med opptil dobbel kraft. Livsbryggeren gir samtidig seks skjoldpoeng. Destillatøren starter med ett ekstra brygg.

Uten en regel eller valgt manøver bruker begge heling ved halv HP og ellers støtte i første runde. Prøv denne prioriteringen for å spare én dose til et nødstilfelle.

| Prioritet | Betingelse | Handling |
|---|---|---|
| 1 | Laveste HP ≤ 35 % | Eliksir |
| 2 | Vers eller brygg ≥ 2 | Syrebrygg |
| 3 | Alltid | Dobbeltangrep |

En tom beholdning gjør at regelen hoppes over. Som biklasse gir skald og alkymist tilgang til teknikker og trefftalenter. Vers og brygg er forbeholdt hovedklassen.

## Velg retning på nivå 7

Under **Bygg per nivå → Nivåplan 1–20** viser hver av de to retningene hva den åpner på nivå 20. Som hærskald kan du for eksempel velge **Medspill** i bakre rekke og åpne **Kjedereaksjon** for å styrke den neste allierte. Velger du **Bastion** i front, åpner du **Felles skjold**. Begge retninger beholder tilgang til **Samling** i bosskamper.

På 25 klasseveier erstatter valget den automatiske effekten på dette nivået. Eldre figurer beholder den opprinnelige effekten så lenge feltet står åpent. Duellanten og sperrebryteren har egne valg på nivå 7 og 20 som kan kombineres fritt.

## Velg risiko per tur

| Forbannelse | Fare | Hva kan du gjøre? |
|---|---:|---|
| Tidspress | 1 | Kampen er én runde kortere. Prioriter åpninger, kombinasjoner og tidlig skade. |
| Blodjakt | 2 | Fiendene angriper den med lavest gjenværende helse i prosent. Oppretthold vern for å holde angrepene på fronten. |
| Tæring | 3 | Gruppen mister 10 % av maksimal helse ved rundeslutt. Svekk målets neste angrep, senk forsvaret eller bygg skjold. |

Alle kombinasjoner er tilgjengelige fra start. Hvert farepoeng gir fiendene 10 % mer helse og ett ekstra skadepoeng. I vanlige dungeons stiger også angrep og forsvar med ett per poeng. I Duell, Beleiring og Hvelvgang stiger de med ett per tre poeng.

Hver vunnet etappe gir ett ekstra gull per farepoeng, eller to med en særskilt prøve. Bossetappen gir sju ganger denne bonusen og én ekstra stjernestein per to farepoeng. Rekorden lagres separat for hver dungeon og prøve. Historikken skiller mellom ulike kombinasjoner med samme fare.

Kjør `godot --headless --script tools/curse_trials.gd -- 25` for å teste alle åtte kombinasjoner med Kvad og kobber på nivå 20 i Dypgruvene, både med vanlig prøve og Beleiring. Det gir 400 forsøk uten å lese eller skrive en spillerprofil.

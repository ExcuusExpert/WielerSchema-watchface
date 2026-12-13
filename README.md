# WielerSchema watch face voor Garmin (Connect IQ)

Een zwarte wijzerplaat met de training van vandaag als staafdiagram om de rand: de breedte van een blok is de duur, de dikte en kleur zijn de zone (Z1 blauw, Z2 groen, Z3 geel, Z4 oranje, Z5 rood, Z6 magenta, Z7 paars). Uren zijn wit, minuten WielerSchema-geel. Bovenin staat het logo met de datum, daaronder de tijd en twee metrics, dan de titel met duur en zone van de training, en onderaan de slogan TRAIN MET EEN PLAN. Op vierkante schermen komt hetzelfde profiel als staafjes onderaan.

Gebruikt dezelfde API als de widget in `../garmin` (`/api/garmin/pair/start` en `/api/garmin/sync`), dus aan de server hoeft niets te veranderen.

## Bouwen
1. Connect IQ SDK + VS Code-extensie "Monkey C", zoals in `../garmin/README.md`.
2. Open deze map, kies "Monkey C: Build for Device" (of Run Without Debugging voor de simulator).
3. Geeft de build een fout over een apparaat? Haal die regel uit `manifest.xml`.
4. Voor de store: "Monkey C: Export Project" en upload het .iq-bestand.

## Metrics instellen
In Garmin Connect (telefoon): Apparaten, je horloge, Wijzerplaten, WielerSchema Face, Instellingen. De metrics hebben een eigen icoontje (hart, bliksem, voetjes, batterij, zigzag, vlam, pin). Daar kies je voor links en rechts uit: hartslag, Body Battery, stappen, batterij horloge, stress, calorieën, afstand vandaag of niets. Standaard is het hartslag links en Body Battery rechts. Body Battery en stress tonen `--` op horloges zonder die meting.

## Koppelen
Zet de watch face aan. Binnen een paar minuten (via je telefoon) staat er `wielerschema.me/garmin` met een code op. Log in en vul de code daar in. Daarna ververst het schema elk kwartier. Het koppelen is los van de widget: dit is een eigen apparaat-token.

## Let op
- Ongetest op een echt horloge of in de simulator (SDK was hier niet beschikbaar). Reken op een of twee kleine compilerfoutjes bij de eerste build.
- Een watch face mag niet interactief zijn en de minimale ververstijd van de achtergrondtaak is 5 minuten.
- Op AMOLED-horloges toont de slaapstand alleen tijd en een dunne rand (inbranding).

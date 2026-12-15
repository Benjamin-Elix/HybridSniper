# Hybrid Sniper (XCOM 2: War of the Chosen)

Egen snikskytterrifle med egen modell, lyder, tre evner og et covert action-oppdrag for å hente den.
Publisert av echo2k. Workshop-ID: **3855907177**
(https://steamcommunity.com/sharedfiles/filedetails/?id=3855907177). GitHub: https://github.com/Benjamin-Elix/HybridSniper

- Modprosjekt: `HybridSniper\` (kode i `Src\HybridSniper\Classes`, innstillinger i `Config\XComHybridSniper.ini`).
- Innholdspakken `HybridSniper\Content\HybridSniperContent.upk` (ca. 315 MB) ligger i Git LFS.
- `SniperExports\`, `Backup\` og `BuildCache\` er lokale arbeidsmapper og er ikke i git.
- Krever X2 WOTC Community Highlander (settes som krav på Steam, nevnes ikke i beskrivelsen).

## Ting som er lett å gjøre feil

- Krit: rifla kan bare kritte med Laser Sight montert (`HybridSniper_Effect_LaserCrit`). Krit-skade = `Crit` i
  `BASEDAMAGE` pluss tilfeldig 0..`CRIT_EXTRA_MAX`. Overcharge og Rail Lance kritter aldri.
- Tekster for maler (templates) lastes ikke fra moddens egen .int for XComGame-klasser; de settes i kode.
- Oppdragstyper slås opp på `sType` (første treff), så en egen definisjon må ha unik `sType`.
- Ubrukte klasser (VeilLab-filene, UIMission, UIMapItem) står igjen med vilje, så gamle lagringer fortsatt laster.
- Ta en kopi til `Backup\` før større endringer.

## Bygging

- Bygg med `powershell -NoProfile -ExecutionPolicy Bypass -File .scripts\build.ps1` fra prosjektroten
  (X2ModBuildCommon). Bygget legger modden i SDK-ens og spillets `XComGame\Mods\HybridSniper`.
- Bygging er sperret mens `XCom2.exe` eller `XComGame.exe` (editoren) kjører. Sjekk med `tasklist` først.
- Bygget lager `.XComMod` på nytt ut fra `.x2proj`. `<SteamPublishID>` i x2proj MÅ derfor være riktig Workshop-ID,
  ellers nullstilles `publishedFileId` og opplastingen lager en ny mod i stedet for å oppdatere.
- SDK: `E:\SteamLibrary\steamapps\common\XCOM 2 War of the Chosen SDK`
- Spill: `E:\SteamLibrary\steamapps\common\XCOM 2\XCom2-WarOfTheChosen`
- Spillogg: `C:\Users\benja\Documents\My Games\XCOM2 War of the Chosen\XComGame\Logs\Launch.log`
- Brukeren starter spillet med AML (Alternative Mod Launcher).

## Arbeidsmåte

- Svar brukeren på norsk. All tekst i selve modden og på Workshop er engelsk.
- Når brukeren skal åpne en fil: gi alltid hele filstien.
- Si ærlig fra om hva som ikke er testet i spillet.

## Publisering til Steam Workshop

Bruk **Alternative Mod Uploader**, ikke ModBuddy:
`E:\SteamLibrary\steamapps\common\XCOM 2 War of the Chosen SDK\AlternativeModUploader\Firaxis.SteamWorkshop.exe`

- Den beholder tittel og beskrivelse på Workshop-siden og lar brukeren huke av tagger.
- ModBuddy skriver over tittel og beskrivelse ved hver opplasting, og husker Workshop-ID-en i
  `PublishedFileId.ID` i prosjektmappen. Står feil ID der, lager den et nytt, tomt Workshop-element.
- Brukeren gjør selve opplastingen. Flyten i verktøyet: **Begin** -> velg modden i listen og **Upload a new version**
  (eller **Upload...**) -> velg `.XComMod`-filen i SDK-mappen under -> **Next** -> sjekk tittel/tekst/tagger -> **Next**
  -> skriv endringsnotat -> **Upload** -> **Finish**.
- Tittel, beskrivelse og bilder på Workshop-siden er brukerens. Ikke endre dem uten å bli bedt om det.

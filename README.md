# Indkøbsliste

En indkøbsliste til iPhone, skrevet i Swift og SwiftUI. Appen virker uden netforbindelse, har ingen eksterne afhængigheder og følger telefonens lyse eller mørke udseende.

## Kom i gang

Du skal bruge en Mac med **Xcode 16 eller nyere**. Appen kræver iOS 17 eller nyere.

1. Åbn `Indkobsliste.xcodeproj`.
2. Vælg en iPhone 15 Pro-simulator øverst, og tryk **⌘R**.

På din egen iPhone:

1. Vælg projektet i venstre side, derefter **Signing & Capabilities**.
2. Vælg dit eget team, og skift `dk.example.indkobsliste` til et navn, der er dit eget.
3. Tilslut telefonen, vælg den øverst, og tryk **⌘R**.

## Test

Tryk **⌘U** i Xcode, eller kør testene i Terminal:

```sh
cd IndkobCore
swift test
```

## Hvad appen kan

- **Lister:** opret, rediger, slet og fremhæv lister. Søg på tværs af lister og varer.
- **Varer:** skriv nye varer hurtigt nederst. Appen gætter afdelingen og husker afdeling og antal fra sidste køb.
- **Køb hver uge:** varen bliver stående, når du fjerner købte varer, og skal købes igen, når en ny uge begynder.
- **Start indkøb:** store felter, én afdeling ad gangen, og skærmen slukker ikke undervejs.
- **Køber du tit:** forslag ud fra det, du har krydset af.
- **Send listen:** del de varer, der mangler, som tekst.

## Mapper

| Mappe | Indhold |
|---|---|
| `Indkobsliste/` | Selve appen: skærme, farver og ikoner |
| `IndkobCore/` | Al logik, lagring og alle tests |
| `ARCHITECTURE.md` | Hvordan koden hænger sammen, og hvor du ændrer hvad |

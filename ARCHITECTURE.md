# Arkitektur

Appen er delt i lag. Hvert lag er sit eget modul, og et modul kan kun bruge de moduler, det har adgang til i `IndkobCore/Package.swift`. Bryder nogen reglen, kan koden ikke kompileres.

```
┌──────────────────────────────────────────────────────────┐
│ Indkobsliste (appen)                                     │
│ SwiftUI-skærme, farver, ikoner                           │
│ AppDependencies samler delene                            │
└──────┬──────────────────────────────────────┬────────────┘
       │                                      │ kun i AppDependencies
       ▼                                      ▼
┌──────────────────────────────┐   ┌───────────────────────┐
│ ShoppingFeatures             │   │ ShoppingStorage       │
│ ShoppingStore, view models,  │   │ Gemmer og henter      │
│ danske tekster               │   │ en JSON-fil           │
└──────┬───────────────────────┘   └──────────┬────────────┘
       │                                      │
       ▼                                      ▼
┌──────────────────────────────────────────────────────────┐
│ ShoppingDomain                                           │
│ Lister, varer og regler. Kender hverken skærm eller disk │
└──────────────────────────────────────────────────────────┘
```

`ShoppingFeatures` kender ikke `ShoppingStorage`. Den kender kun protokollen `ShoppingRepository` i domænet. Derfor kan lagringen skiftes, uden at skærmene ændres, og testene kan køre uden en disk.

## Sådan flyder en ændring

Data går kun én vej. Eksempel: brugeren krydser mælk af.

1. `ItemRow` kalder `ListDetailViewModel.toggle`.
2. View modellen kalder `ShoppingStore.togglePurchased`.
3. `ShoppingStore` ændrer sin `ShoppingLibrary` med reglerne i domænet.
4. SwiftUI opdaterer de skærme, der viser varen, også listen bag butiksskærmen.
5. `ShoppingStore` gemmer i baggrunden.

`ShoppingStore` er det eneste sted, hvor data ligger, mens appen kører. View models har kun det, der hører til skærmen, for eksempel teksten i et felt.

## Robusthed

| Hvis | Så |
|---|---|
| Appen lukker midt i en skrivning | Filen skrives i ét hug, så den gamle fil er intakt |
| Filen er beskadiget | Den forrige version hentes fra en sikkerhedskopi |
| Sikkerhedskopien også er beskadiget | Brugeren får besked. "Start forfra" lægger filerne til side og sletter dem ikke |
| Filen er fra en nyere version af appen | Den bliver ikke rørt, og brugeren bliver bedt om at opdatere |
| Der ikke kan gemmes | Et banner siger det, og brugeren kan prøve igen |
| Der ændres meget på kort tid | Der gemmes én gang ad gangen, og den nyeste version vinder altid |
| Listerne ikke kunne hentes | Der gemmes intet, så de rigtige data aldrig overskrives af en tom liste |

## Hvor ændrer jeg hvad?

| Jeg vil | Fil |
|---|---|
| Tilføje en afdeling, fx "Kød og fisk" | `Department.swift`. Derefter viser compileren de steder, der mangler navn, ikon og farve. Tilføj nøgleord i `DepartmentClassifier.swift` |
| Lære appen flere varer | `danishKeywords` i `DepartmentClassifier.swift` |
| Ændre farver | `Theme.swift` og `DomainAppearance.swift` |
| Ændre tekster om varer og lister | `DanishText.swift`. Tekster på knapper står i den skærm, de hører til |
| Skifte til SwiftData eller iCloud | Lav en ny type, der følger `ShoppingRepository`, og brug den i `AppDependencies.swift` |
| Ændre filens format | Hæv `currentVersion` i `StoredLibrary.swift`, og oversæt de gamle versioner i `decode` |

## Valg

- **En JSON-fil i stedet for SwiftData.** Data er små og hentes altid samlet. En fil er enkel, nem at teste og nem at redde. Skal lister deles mellem personer, er det her, der skal skiftes.
- **Regler på værdityper.** `ShoppingLibrary` er en `struct`, så en ændring laves på en kopi og bruges først, når den er færdig.
- **Koden er på engelsk, teksterne på dansk.** Navnene følger dermed Apples egne.

## Regler for ny kode

- En skærm må ikke indeholde forretningsregler. Læg dem i domænet, og skriv en test.
- En skærm ændrer aldrig data direkte, men gennem sin view model.
- Kun `AppDependencies` må nævne `ShoppingStorage`.

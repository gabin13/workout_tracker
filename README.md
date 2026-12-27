# workout_tracker

Application de suivi sportif et nutritionnel (Flutter, en français).

> **Plateformes supportées : natif uniquement** (Android, iOS, macOS, Windows, Linux).
> Le web n'est pas supporté : la base de données Isar et plusieurs plugins
> (`sqflite`, `flutter_local_notifications`, `health`) ne fonctionnent pas
> sur le web. Voir `TODO.md` pour la feuille de route de migration.

## Fonctionnalités

L'application est organisée en 5 onglets :

- **Accueil** — tableau de bord : séance prévue du jour, résumé santé
  (pas / calories), résumé nutrition (calories restantes), raccourcis.
- **Planning** — calendrier des séances programmées, création de programmes
  de musculation (exercices, séries, répétitions, poids), notifications de
  rappel (alarme exacte).
- **Exos** — bibliothèque d'exercices (muscle principal, notes, image),
  programmes, historique des séances, records personnels (PR).
- **Santé** — pas et calories actives via Apple Health (iOS) / Health Connect
  (Android), poids, taille, IMC, mesures corporelles, graphiques
  hebdomadaires, photos de progression.
- **Nutrition** — suivi des repas (petit-déjeuner, déjeuner, dîner,
  collations), objectifs personnalisés (calories, macros : glucides,
  protéines, lipides, fibres), recherche d'aliments (Open Food Facts,
  CalorieNinjas), scan de code-barres, aliments personnalisés et favoris.

### Paramètres

- **Exporter** les données en JSON (partage de fichier)
- **Importer** une sauvegarde JSON
- **Tout effacer**

## Architecture technique

- **Flutter** (Dart) + **Riverpod** pour la gestion d'état
- **Isar** : base de données embarquée (exercices, programmes, séances,
  historique, PR, mesures, nutrition) — *non compatible web*
- **sqflite** : aliments personnalisés et favoris
- **shared_preferences** : préférences utilisateur
- **flutter_local_notifications** : rappels de séances
- **health** : Apple Health / Health Connect (pas, calories)
- **fl_chart** : graphiques, **table_calendar** : calendrier
- UI : Material 3, thème clair, police Inter (Google Fonts)

## Builder les APK

```bash
flutter build apk --split-per-abi
```

Sorties dans `build/app/outputs/flutter-apk/` (`arm64-v8a`, `armeabi-v7a`,
`x86_64`). Build release signé via `android/key.properties` (voir
`android/app/build.gradle.kts`).

## Notes de développement

- `TODO.md` : migration prévue pour remplacer Isar (fork `isar_community`,
  puis `drift`/`sqflite`) et compléter l'export/import (données manquantes :
  mesures, séances, nutrition, aliments personnalisés).
- Le build Android nécessite le contournement Gradle dans
  `android/build.gradle.kts` (namespace des vieux plugins) tant qu'Isar
  n'est pas remplacé.

## Getting Started

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

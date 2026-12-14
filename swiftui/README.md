# LawnNotifier — version SwiftUI native (iOS 17+, Liquid Glass sur iOS 26/27)

Réécriture 100 % Swift/SwiftUI : onglets natifs (Planifier, Historique, Conseils, Météo, Réglages),
calendrier en grille avec swipe, graphique Swift Charts, notifications locales, météo Open-Meteo,
6 thèmes, icône claire/sombre/teintée. Sur iOS 26 et plus, les cartes utilisent `glassEffect` (Liquid Glass).

Le projet Xcode est généré par XcodeGen (`project.yml`).

## IPA sur GitHub
Actions › « Build IPA SwiftUI (non signé) » › Run workflow › artefact **LawnNotifier-SwiftUI-ipa**.
Installe l'IPA avec AltStore / Sideloadly (identifiant Apple gratuit, 7 jours).

## Sur Mac
```bash
brew install xcodegen && cd swiftui && xcodegen generate && open LawnNotifier.xcodeproj
```
Puis choisis ton Team (Personal Team) dans Signing & Capabilities et lance ▶︎.

## Limites connues
Données non migrées depuis la version web (nouveau stockage). Pas de widget ni de push serveur.

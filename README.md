# LawnNotifier — version native iOS (Capacitor 9)

App web v9.4 (thèmes, verre dépoli, météo, calendrier…) embarquée dans une vraie app iOS.
Notifications locales natives (fonctionnent app fermée), haptique, écran de démarrage, icônes clair/sombre/teintée.

## Prérequis (sur ton Mac)
- **Xcode** (le plus récent, depuis le Mac App Store) avec le SDK iOS de ton iPhone
- **Node.js 24+** (`brew install node`) — exigé par Capacitor 9
- Un **identifiant Apple gratuit** (pas besoin des 99 €)

## Installation
```bash
cd lawnnotifier-ios
bash scripts/setup-ios.sh          # icône Clair (+ variante sombre auto)
# ou : ICON=sage bash scripts/setup-ios.sh    # icône Vert sauge
```
Le script : `npm install` → crée le projet iOS → copie icônes/écran de démarrage →
règle Info.plist (permission localisation, portrait, mode sombre) → `cap sync` → ouvre Xcode.

## Lancer sur ton iPhone (gratuit)
1. iPhone : Réglages › Confidentialité et sécurité › **Mode développeur** → activer, redémarrer.
2. Branche l'iPhone au Mac, « Faire confiance ».
3. Xcode › Réglages › **Comptes** › ajoute ton identifiant Apple.
4. Cible **App** › Signing & Capabilities › coche *Automatically manage signing*, choisis ton **Team** (Personal Team).
   Si l'identifiant est refusé, change le Bundle Identifier (ex. `ai.lahbib.lawnnotifier2`).
5. Choisis ton iPhone en haut, bouton ▶︎.
6. iPhone : Réglages › Général › Gestion des appareils › fais confiance à ton profil.

Limite du compte gratuit : l'app expire après **7 jours** → rebranche et relance ▶︎ (données conservées).
Alternative : AltStore (renouvellement automatique en Wi-Fi).

## Mettre à jour l'app plus tard
Remplace les fichiers dans `www/` (index.html…), puis `npx cap sync ios` et ▶︎ dans Xcode.
Pas de service worker ni de « vérification de mise à jour » dans la version native (masqués).

## App Store (plus tard, 99 €/an)
Product › Archive › Distribute App › App Store Connect.

## Ce qui est natif / adapté
- `www/native-bridge.js` : haptique (Taptic), `Notification` → LocalNotifications, planification réelle
  (jour J à l'heure choisie + veille 20 h), barre d'état, splash.
- Masqués en natif : ligne « mise à jour », sélecteur d'icône (l'icône se règle via le projet).
- Le push serveur (Cloudflare/VAPID) n'est pas utilisé en natif : tout passe par les notifications locales.

## Non vérifié (pas de Xcode dans mon environnement)
La compilation Xcode, le passage de la permission de localisation, les notifications sur l'appareil et le rendu
du verre dépoli sur iPhone n'ont pas pu être testés ici. Le pont JS a été testé avec un Capacitor simulé.
Icône « Vert sauge » : fournie comme variante à choisir à l'installation (pas de changement d'icône à chaud).

## IPA via GitHub Actions (sans Xcode local)
1. Crée un dépôt GitHub (ex. `LawnNotifier-iOS`) et pousse **tout ce dossier** (y compris `.github/`).
2. Onglet **Actions** › « Build IPA (non signé) » › **Run workflow**.
3. À la fin (~10 min), télécharge l'artefact **LawnNotifier-ipa** (zip contenant `LawnNotifier.ipa`).
4. L'IPA n'est **pas signé** : installe-le avec **AltStore** ou **Sideloadly** (Mac) avec ton identifiant Apple gratuit — ils le signent pour 7 jours.

#!/usr/bin/env bash
# LawnNotifier — création du projet Xcode. À lancer sur Mac depuis le dossier du projet.
#   bash scripts/setup-ios.sh            → icône claire (Clair) + variante sombre automatique
#   ICON=sage bash scripts/setup-ios.sh  → icône « Vert sauge » en version standard
set -euo pipefail
cd "$(dirname "$0")/.."

NODE_MAJOR=$(node -v 2>/dev/null | sed 's/v\([0-9]*\).*/\1/' || echo 0)
if [ "${NODE_MAJOR:-0}" -lt 24 ]; then
  echo "✗ Node.js 24+ requis (Capacitor 9). Version actuelle : $(node -v 2>/dev/null || echo aucune)"
  echo "  → https://nodejs.org  ou  brew install node"; exit 1
fi
command -v xcodebuild >/dev/null || { echo "✗ Xcode introuvable."; exit 1; }

echo "▸ npm install"; npm install
[ -d ios ] || { echo "▸ cap add ios"; npx cap add ios; }

A=ios/App/App/Assets.xcassets
ICON="${ICON:-light}"
echo "▸ Icônes ($ICON)"
mkdir -p "$A/AppIcon.appiconset"
cp "ios-assets/icon-$ICON.png"  "$A/AppIcon.appiconset/AppIcon-512@2x.png"
cp "ios-assets/icon-dark.png"   "$A/AppIcon.appiconset/AppIcon-dark.png"
cp "ios-assets/icon-tinted.png" "$A/AppIcon.appiconset/AppIcon-tinted.png"
cp "ios-assets/Contents.json"   "$A/AppIcon.appiconset/Contents.json"
if [ -d "$A/Splash.imageset" ]; then
  for f in "$A"/Splash.imageset/*.png; do cp ios-assets/splash.png "$f"; done
fi

PL=ios/App/App/Info.plist
PB=/usr/libexec/PlistBuddy
echo "▸ Info.plist"
set_str(){ $PB -c "Delete :$1" "$PL" 2>/dev/null || true; $PB -c "Add :$1 string $2" "$PL"; }
set_str NSLocationWhenInUseUsageDescription "LawnNotifier utilise ta position pour afficher la météo de ton jardin et te dire quand tondre."
set_str CFBundleDisplayName "LawnNotifier"
$PB -c "Delete :ITSAppUsesNonExemptEncryption" "$PL" 2>/dev/null || true
$PB -c "Add :ITSAppUsesNonExemptEncryption bool false" "$PL"
$PB -c "Delete :UIUserInterfaceStyle" "$PL" 2>/dev/null || true
$PB -c "Add :UIUserInterfaceStyle string Dark" "$PL"
$PB -c "Delete :UISupportedInterfaceOrientations" "$PL" 2>/dev/null || true
$PB -c "Add :UISupportedInterfaceOrientations array" "$PL"
$PB -c "Add :UISupportedInterfaceOrientations:0 string UIInterfaceOrientationPortrait" "$PL"

echo "▸ cap sync"; npx cap sync ios
echo
echo "✓ Projet prêt."
[ -n "${CI:-}" ] || npx cap open ios

#!/usr/bin/env bash
# CampusFind one-time setup (macOS / Linux). Run from this folder: bash setup_mac_linux.sh
set -e
echo "=== 1/4 Creating Android / iOS / Web platform folders ==="
flutter create . --project-name campus_find --org com.campusfind --platforms=android,ios,web,macos
echo "=== 2/4 Downloading packages ==="
flutter pub get
echo "=== 3/4 Installing FlutterFire CLI ==="
dart pub global activate flutterfire_cli
export PATH="$PATH:$HOME/.pub-cache/bin"
echo "=== 4/4 Connecting to your Firebase project (run 'firebase login' first if asked) ==="
flutterfire configure
echo
echo "Done. Publish firestore.rules and create your admin (see README.md), then run:"
echo "    flutter run -d chrome"

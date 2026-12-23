@echo off
REM CampusFind one-time setup (Windows). Run from this folder.
echo === 1/4 Creating Android / iOS / Web / Windows platform folders ===
call flutter create . --project-name campus_find --org com.campusfind --platforms=android,ios,web,windows
echo === 2/4 Downloading packages ===
call flutter pub get
echo === 3/4 Installing FlutterFire CLI ===
call dart pub global activate flutterfire_cli
echo === 4/4 Connecting to your Firebase project ===
echo (If asked, sign in first with:  firebase login)
call flutterfire configure
echo.
echo Done. Now publish firestore.rules and create your admin (see README.md), then run:
echo     flutter run -d chrome
pause

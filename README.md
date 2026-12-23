# Campus Find

Campus Find is a Flutter application for managing lost-and-found items at a university. It uses Firebase Authentication and Cloud Firestore for sign-in and data storage.

## Main features

- Student portal to browse, filter, and claim found items.
- Lost-item reporting and report-status tracking.
- Administration portal to register, edit, and delete found-item records.
- Claim review and approval/rejection.
- CSV export and demo-data reset.
- Campus map showing locations and the number of found items at each location.
- Handover history and recently found items.

## Requirements

- Flutter SDK (Dart SDK version ^3.6.0)
- Firebase project configured for the platforms you want to run.

## Run the application

```bash
flutter pub get
flutter run
```

## Run tests

```bash
flutter test
```

## Firebase setup

The project includes Firebase configuration files. If you connect it to a different Firebase project, regenerate the platform configuration using the FlutterFire CLI and verify your Firestore security rules before deployment.

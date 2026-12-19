# OpportunityHub

Responsive Flutter application for job seekers, employers, and administrators. Authentication, listings, applications, profiles, notifications, and reporting use Firebase-backed data; the client contains no sample/demo records.

## Firebase setup

1. Install the Firebase CLI and FlutterFire CLI, authenticate, then from this directory run:

   ```powershell
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

2. Enable Firebase Authentication email/password and Google providers, create Firestore and Storage, and enable Cloud Messaging. `flutterfire configure` generates the Android and iOS Firebase configuration. Android notifications require runtime permission; configure iOS push notification capabilities/APNs for FCM.
3. For web, provide the Firebase web app values at build/run time:

   ```powershell
   flutter run -d chrome `
     --dart-define=FIREBASE_API_KEY=your-api-key `
     --dart-define=FIREBASE_APP_ID=your-web-app-id `
     --dart-define=FIREBASE_MESSAGING_SENDER_ID=your-sender-id `
     --dart-define=FIREBASE_PROJECT_ID=your-project-id `
     --dart-define=FIREBASE_AUTH_DOMAIN=your-project.firebaseapp.com `
     --dart-define=FIREBASE_STORAGE_BUCKET=your-project.firebasestorage.app
   ```
4. Deploy rules, indexes, and the permission function:

   ```powershell
   flutter pub get
   cd functions
   npm install
   npm run build
   cd ..
   firebase deploy --only firestore:rules,firestore:indexes,storage,functions
   ```

5. Create the first administrator only through a trusted server/Admin SDK process: set the Firebase Auth custom claim `{ "admin": true }` and create/update the corresponding `users/{uid}` document with role `admin`. Never expose service-account credentials in the Flutter app. Admin self-registration is prohibited; UI roles are not a security boundary.
6. Manage employer permissions from the administrator Users screen. Permission maps and account status are written directly to `users/{uid}`; updates are also recorded in `permissionHistory` and `activityLogs`. Firestore rules restrict these writes to authenticated administrators.

The configured Firebase project must have billing/plan support for deployed Cloud Functions. Review and test rules against your project's intended privacy, data retention, and moderation policies before production release.

## Validation

```powershell
flutter pub get
flutter analyze
flutter test
```

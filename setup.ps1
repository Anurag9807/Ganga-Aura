# Run inside the ganga_aura folder
flutter create . --project-name ganga_aura --platforms=android,web
Remove-Item test\widget_test.dart -ErrorAction SilentlyContinue
flutter pub add firebase_core firebase_auth cloud_firestore
npm install -g firebase-tools
dart pub global activate flutterfire_cli
$env:Path += ";$env:LOCALAPPDATA\Pub\Cache\bin"
firebase login
flutterfire configure

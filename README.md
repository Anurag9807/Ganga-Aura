# Ganga Aura (Rishikesh hotel): guest app + web admin, one repo

Zaroorat: Flutter (latest), Node.js, Git, ek Firebase project.

## Setup (PowerShell)
1. console.firebase.google.com par project banao.
2. Authentication > Sign-in method > Email/Password enable karo.
3. Firestore Database create karo (production mode).
4. Firestore > Rules me `firestore.rules` ka content paste karke Publish karo.
5. Project folder me: `powershell -ExecutionPolicy Bypass -File .\setup.ps1`

## Run
    flutter run                                      # guest app (Android phone/emulator)
    flutter run -d chrome -t lib/main_admin.dart     # admin panel

## Admin banana (ek baar)
1. Authentication > Users > Add user (admin email + password).
2. Us user ka UID copy karo.
3. Firestore me collection `admins`, document ID = UID, koi bhi field (role: "admin").

## Build
    flutter build apk
    flutter build web -t lib/main_admin.dart

## GitHub
    git init; git add .; git commit -m "Ganga Aura"
    git branch -M main
    git remote add origin https://github.com/<username>/ganga_aura.git
    git push -u origin main

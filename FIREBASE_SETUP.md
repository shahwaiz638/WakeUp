# Switching on partner alarms

Partner alarms need a free Firebase project, because the two phones share alarms through it. Until this is done the app still works as a normal alarm; the People screen just says it is not set up.

Do the Android steps in README.md first (`setup.ps1`).

## 1. Create the project (browser)

1. Go to https://console.firebase.google.com and create a project.
2. Build > Authentication > Get started: enable **Email/Password** and **Google**.
3. Build > Firestore Database > Create database (production mode, any nearby region).

## 2. Connect the app (terminal, in the wakey folder)

```
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```

Pick your project and tick Android and iOS. This replaces `lib/firebase_options.dart` with your real settings.

## 3. Let Google sign-in work on Android

```
cd android
.\gradlew signingReport
```

Copy the SHA-1 line, paste it in Firebase console > Project settings > Your apps > Android app > Add fingerprint, then run `flutterfire configure` again.

## 4. Security rules

```
cd firebase
firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
```

## 5. Push, so alarms arrive while the app is closed

Without this step, an alarm someone sets for you only reaches your phone the next time you open the app. With it, the phone is woken in the background and schedules the alarm.

It uses a Cloud Function, and Cloud Functions need the Blaze (pay-as-you-go) plan, which asks for a payment card. Check the current free allowance on the Firebase pricing page before upgrading.

```
cd firebase\functions
npm install
cd ..
firebase deploy --only functions --project YOUR_PROJECT_ID
```

The same function sends a notification to the person who set an alarm when you switch it off.

## 6. iPhone only (on the Mac)

- Xcode > Runner > Signing & Capabilities: add **Push Notifications**, and under Background Modes tick **Remote notifications**.
- Firebase console > Project settings > Cloud Messaging: upload an APNs key from your Apple developer account.
- iOS can delay or drop background pushes (Low Power Mode, app force-closed). On iPhone, open the app once in the evening to be sure a new alarm has arrived.

## How it works for the two of you

1. Both people open People and sign in.
2. One adds the other by email; the other taps Accept.
3. Whoever wants to be woken switches on "Can set alarms for me" for that person.
4. The other person then sees "Alarms for <name>" and can add alarms with any puzzle and difficulty.
5. On the woken person's phone the alarm shows "From <name>". They can switch it off but not edit or delete it, and the setter sees "<name> turned this off". After the puzzle is solved the setter sees "Last woke up: ...".

Alarm times are in the local time of the phone that rings.

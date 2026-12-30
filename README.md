# DR Grocers Go

A grocery delivery app built with Flutter and Firebase. Customers fill a cart,
or send a photo of a handwritten list. The shop owner runs products, orders and
banners from the same app.

## Features

**Customers**: phone sign-in, categories, search, a cart that survives
restarts, a bill with GST and delivery, cash on delivery or online payment, orders by photo, order tracking and
cancellation, dark mode.

**Admins**: a daily overview, order handling, product and category editing, GST
rates, delivery fee, CSV import, home screen banners.

## Setup

You need Flutter 3.47+, Node 22 and the
[Firebase CLI](https://firebase.google.com/docs/cli). The Firebase project must
be on the Blaze plan, which phone sign-in, Storage and Cloud Functions require.

```sh
flutter pub get
(cd functions && npm install)

firebase login
firebase deploy --only firestore,storage,functions:placeOrder,functions:placePhotoOrder
flutter run
```

Orders cannot be placed until `placeOrder` and `placePhotoOrder` are deployed. If
the CLI asks for the Razorpay secrets and you do not take online payments, enter
a long random text for each.

In the Firebase console:

1. **Authentication**: enable Phone. For Android, add your SHA-1 and SHA-256
   fingerprints under Project settings (`cd android && ./gradlew signingReport`).
2. **App Check**: register the app with Play Integrity or DeviceCheck. Debug
   builds print a debug token to register before you turn on enforcement.
3. **Your admin account**: sign in to the app once, then set `role` to `admin`
   on your document in the `users` collection. The app cannot do this itself.

### Billing

Prices include GST. Set the rate of each category under **Shop > GST rates**,
and the bill shows how much of the price is CGST and SGST. The fee and the
amount from which delivery is free are under **Shop > Delivery fee**; until they
are set, delivery is free.

`placeOrder` works out the bill again and refuses an order whose total differs,
so deploy it together with a new version of the app. Printed slips are not tax
invoices: they carry no GSTIN or HSN codes.

### Delivery map

Customers can pin their door on Google Maps, and admins get directions to it.

1. In the Google Cloud console, open the project that Firebase uses and enable
   **Maps SDK for Android**.
2. Create an API key. Restrict it to **Android apps**, with the package name and
   the SHA-1 of every key you sign with, and to **Maps SDK for Android** only.
3. Add it to `android/local.properties`, which is not committed:

   ```properties
   MAPS_API_KEY=your-key
   ```

Without a key the map is blank, but addresses can still be typed. On iOS the
key has to be set in `AppDelegate.swift` first; until then, the map crashes
there.

### Reading photo orders

Admins can have a photographed list turned into text, correct it, enter the
items total and print it.

1. In the Google Cloud console, open the project that Firebase uses and enable
   the **Cloud Vision API**. It needs no key.
2. `firebase deploy --only firestore:rules,functions:readList`

Google reads 1,000 photos a month free of charge. The function counts them in
`usage/vision` and stops there, so it cannot cost anything on its own. To allow
more, raise `FREE_PHOTOS_PER_MONTH` in `functions/list_reader.js`.

### Online payments

Customers can pay any open order through Razorpay: at checkout, or later from
their orders. Photo orders can be paid once the shop has entered the total.

1. Store the keys. Paste each one only when the CLI asks for it, never in a
   file. Make up a long random webhook secret; the server refuses to work with
   one of fewer than 16 characters.

   ```sh
   firebase functions:secrets:set RAZORPAY_KEY_ID
   firebase functions:secrets:set RAZORPAY_KEY_SECRET
   firebase functions:secrets:set RAZORPAY_WEBHOOK_SECRET
   firebase deploy --only firestore:rules,functions
   ```

2. In the Razorpay dashboard, add a webhook for `payment.captured` with the URL
   of the deployed `paymentWebhook` and the same webhook secret.

Start with test keys. To go live, set the live keys, deploy again and add the
webhook in live mode too. Refunds are made in the dashboard. Build with
`--dart-define=ONLINE_PAYMENTS=false` to offer cash on delivery only.

### CSV import

The first row names the columns. `Name`, `Category` and `Price` are required;
`Weight`, `Description` and `Image URLs` are optional. Separate several image
URLs with a comma and quote the cell. When a product has more than one image,
the first is treated as a disclaimer and not shown.

## Releasing on Google Play

1. Replace `com.example.groceryapp`, which Google Play rejects, in
   `android/app/build.gradle` and in the package of `MainActivity.kt`. Then run
   `flutterfire configure` to register the new id.
2. Create an upload key and `android/key.properties`:

   ```properties
   storeFile=/absolute/path/to/upload-keystore.jks
   storePassword=...
   keyAlias=upload
   keyPassword=...
   ```

3. Build, and keep `build/symbols` to read crash reports later:

   ```sh
   flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
   ```

## Security

- Prices, bills, payments and daily order limits are decided in `functions`. The
  app only suggests; `firestore.rules` and `storage.rules` refuse the rest.
- Secrets live in Secret Manager, set with `firebase functions:secrets:set`.
  The Firebase keys in this repository identify the app and are public by
  design, so restrict them in the Google Cloud console instead of hiding them.
- **App Check** proves that calls come from the real app. After the app is on
  Google Play and its requests show as verified, enforce Firestore, Storage and
  Authentication in the Firebase console, put `ENFORCE_APP_CHECK=true` in
  `functions/.env` and deploy the functions again.
- Turn on 2-Step Verification for every account that can open the Firebase,
  Google Cloud or Razorpay consoles, and for the phone numbers of admins.

## Code layout

```
lib/app/data       models and Firebase repositories
lib/app/services   session, cart, theme, payments, images
lib/app/modules    screens, by feature
lib/app/components shared widgets
functions          server-side pricing and payments
*.rules            who can read and write what
```

## Tests

```sh
flutter analyze --no-fatal-infos
flutter test
(cd functions && npm test)

# The security rules. Needs Java 21.
(cd rules-tests && npm install && npm test)
```

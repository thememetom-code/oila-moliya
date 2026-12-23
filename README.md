# Oila moliyasi

A family finance app for Android, in Uzbek (Latin). Each family member signs in on their own
phone with their Google account, and the data lives on Tom's Contabo server at
https://pul.en-ersi.uz. The full plan is the Claude Doc "Family finance app for Android:
first version plan".

| Folder | What it is |
| --- | --- |
| `oila_moliya_flutter` | The Android app (Flutter, Material 3) |
| `oila_moliya_server` | The server (Dart with Serverpod, PostgreSQL) |
| `oila_moliya_client` | Client code that Serverpod generates for the app |
| `ops` | How the server runs on Contabo (Docker, nginx); see `ops/README.md` |

## Where it stands

- **Stage 1 (done):** server at pul.en-ersi.uz, Google sign-in, signed install file.
- **Stage 2 (now), the one-phone money book:** currencies, accounts (cash, cards, savings) and
  Uzbek categories; adding, changing and deleting expenses, income and transfers with the round
  + button; Home (Asosiy) and Amallar with real figures. Everything is kept in a database on the
  phone (Drift, `oila_moliya_flutter/lib/data`), so it works with no internet. Nothing is sent to
  the server yet: syncing between family phones is stage 3.

## Working on it

```
flutter pub get
cd oila_moliya_server && serverpod generate && dart test
cd ../oila_moliya_flutter && flutter test
```

After changing the tables in `lib/data/database.dart`, regenerate with
`dart run build_runner build` in `oila_moliya_flutter` (and raise `schemaVersion` with a
migration once real data exists on phones). The `ui-check` job runs the app on a virtual
Android phone (`integration_test/app_test.dart`) and keeps screenshots of each run.

The install file is built by the `build-apk` job on GitHub (see `ops/README.md`).

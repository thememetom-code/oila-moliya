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

## Stage 1 (now)

An empty app with four tabs (Asosiy, Amallar, Byudjet, Hisobot) and the round Add button,
which checks that the server answers. Google sign-in follows once the Google Cloud project
exists.

## Working on it

```
flutter pub get
cd oila_moliya_server && serverpod generate && dart test
cd ../oila_moliya_flutter && flutter test
```

The install file is built by the `build-apk` job on GitHub (see `ops/README.md`).

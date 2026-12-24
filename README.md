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
- **Stage 2 (done), the one-phone money book:** currencies, accounts and Uzbek categories;
  expenses, income and transfers in a database on the phone (Drift, `oila_moliya_flutter/lib/data`),
  so it works with no internet.
- **Stage 3 (done), family and sync:** invite codes, Admin/Member/Child presets, account access,
  and syncing every phone's records through the server.
- **Stage 4 (done), budgets and goals:** a monthly limit per category (it carries on to the next months
  until changed) and savings goals whose saved money is the balance of their account. The bars
  count the whole family's spending: someone who cannot open every account gets the totals from
  the server (`BudgetEndpoint.spent`), never the entries. Limits count the main currency only;
  other currencies are shown under the bar until monthly rates arrive in stage 5.
- **Stage 5, reports and rates:** a rate per currency per month, typed by hand under Valyutalar
  (`rate` records, id `<currency>:<month>`; a month with no rate uses the last rate typed before
  it). The Hisobot tab shows a month's income and spending in the main currency by category and
  by member, and the last six months side by side; the budget bars and Home's month card count
  other currencies at the month's rate. Members allowed the full report who cannot open every
  account get the totals from the server (`ReportEndpoint.totals`); a child sees only the entries
  they made themselves.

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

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
- **Stage 6:** final colours, icon, Inter font, dark mode, empty-screen hints, update banner.
- **Debts (0.7.0):** money lent to people and borrowed from them, under Menyu > Qarzlar
  (`debt` records; the money moves as `debtOut`/`debtIn` entries with the debt's id, so
  balances stay true and debts never count as spending or income). Each person writes their
  own debts, and the owner and Admins see everyone's; a debt between two members is written by
  each on their own side. Home shows what people owe and what is owed under the total, not in
  it, and a banner when a repayment day has come; the phone also shows a notification at 9:00
  on that day (`lib/notify`). Apps before 0.7.0 use `SyncEndpoint.pull`, which leaves debts
  out; 0.7.0 uses `pullWithDebts`.
- **Subcategories (0.8.0):** a category can have subcategories one level deep (Toifalar > + beside a
  category), such as Matematika under Repetitor. An entry goes on the main category or on one of
  its subcategories. Limits are set on main categories and their bars count the subcategories
  too; Hisobot shows main categories, and a tap opens the split. A category record carries
  `parentId`; the server keeps it as sent and needs no change, and the app adds subcategory money
  up under the main category. Apps before 0.8.0 show subcategories as main categories.
- **Telegram bot, stage 1 (0.11.0):** Menyu > Telegram gives a 6-digit code that works for 10
  minutes; sending it to the bot (or opening the bot from the app) links that Telegram account to
  the member (`telegram_link`). The bot answers only linked members, in private chats, with the
  same permissions as the app; it leaves groups. Telegram's updates reach the API server itself
  through a middleware at `/telegram/webhook` that checks Telegram's secret header
  (`lib/src/telegram`), so nginx needs no change. The server switches the bot on when it has the
  password `telegramBotToken` (from the repository secret `TELEGRAM_BOT_TOKEN`, written into
  `.env` by `release-server`) and registers the webhook in production. The bot plan is the Claude
  Doc "Telegram bot for the family finance app: plan"; later stages add entries, reports and alerts.
- **Telegram bot, stage 2 (0.12.0):** a linked member types "50000 bozor", "+3 mln maosh",
  "$20 kiyim kecha" or "naqd > karta 500000" and the entry is saved at once, with buttons to
  change its category, account, date or note, or take it back. Words are matched to category
  names, to words the family taught the bot (`telegram_word`) and to the starting categories'
  usual words (`quick_entry.dart`); the first entry asks for the account once. The bot saves
  through `SyncEndpoint.pushAs`, the phones' own checks, as the linked member, with
  `source: telegram` (the app shows "Telegram orqali"; Drift schema 8). /yangi walks through an
  entry step by step, /oxirgi lists one's last entries, /hisob changes the quick-entry account.
  An Admin can add a Telegram-only member (no app sign-in) under Oila aʼzolari and pass on their
  link code.
- **Telegram bot, stage 3 (server 0.13.0):** Balans, Bugun, Shu oy, Byudjet and Qarzlar answer
  from the family's records with the member's own permissions (accounts they may see, children
  see only their own entries, debts by the debts rule). Bugun and Shu oy give totals in the main
  currency at the month's rate, the top categories and buttons for other periods and for each
  category's entries. Hisobot sends two pictures drawn on the server with the `image` package
  (`telegram_charts.dart`): a ring of this month's spending and six months of income against
  spending. Typed questions like "shu oy taksi" or "oʻtgan oy" work too (`telegram_reports.dart`).
- **Telegram bot, stage 4 (server 0.14.0, app 0.13.0):** the bot sends reminders to linked
  members (`telegram_alerts.dart`, every 5 minutes in production, remembered in
  `telegram_alert` so each goes once): a repeating payment on its day at 9:00 to whoever set it
  up, with Qoʻshish, Summani oʻzgartirish and Oʻtkazib yuborish (the same entry ids the phones
  use, so a day is never handled twice); a debt the day before and on its due day to whoever
  wrote it down, with Qaytarildi (pick the account; the whole remainder is repaid) and Keyinroq
  (again the next morning); budget limits at 80% and 100% to the owner and Admins; and on Sunday
  at 20:00 each member's week in their own view. Nothing is sent from 22:00 to 8:00 Tashkent
  time. `FamilyState.telegramLinked` tells the app, which then sets no phone reminders for that
  member.
- **Telegram bot, stage 5 (server 0.15.0, app 0.14.0):** a member sends the bot a photo of a
  store cheque's QR code, or its ofd.soliq.uz link. The server reads the QR code (`zxing2`,
  `cheque/qr_decode.dart`), opens the cheque's page (only soliq.uz addresses, no redirect
  elsewhere, `cheque/cheque_page.dart`) and reads the total, store and day as the app does
  (`cheque/cheque_text.dart`, kept alike with the app's `lib/cheque/cheque.dart`). The bot then
  asks only for the category (and the account the first time); when the page does not open it
  asks for the amount. `cheque_seen` records every cheque entered in the app or the bot
  (`ChequeEndpoint.seen` and `mark`), so a second scan anywhere in the family gets a warning.
- **Shopping list, stage 1 (server 0.16.0, app 0.15.0):** one shared Bozorlik roʻyxati per
  family, under Menyu and on Home while something is left to buy. Items are free text ("Sut 2 l"),
  several at once split at commas and new lines, with past items offered as chips. Tap ticks an
  item (ticked ones go grey below), hold changes it, swipe removes it, and the AppBar button
  clears the ticked ones (each with an undo). Items sync as `shopping_item` records through the
  usual sync (Drift schema 9, everything fetched again once); everyone in the family, Children
  too, may add, tick, change and remove them, and the server keeps who added each.
- **Shopping list, stage 2 (server 0.17.0):** the list in the bot (`telegram_shopping.dart`).
  🛒 Bozorlik (or /bozorlik) shows the list with a button per item that ticks it, and turns on
  list mode: each message is split into items and added, through `SyncEndpoint.pushAs`, until
  Tayyor. Bozordaman marks the member as shopping now; until Bozordan qaytdim, `pushAs` tells
  them of every item someone else adds, from the app or the bot (not from 22:00 to 8:00). Both
  states are `telegram_pending` rows (`shopmode`, `shopper`), cleared with the others after two
  days.
- **Shopping list, stage 3 (server 0.18.0, app 0.16.0):** Xarid tugadi turns the ticked items
  into one expense. In the app it opens the Add sheet with their names as the note and the food
  category (found by its `food` icon), where the total is typed or read from the cheque; once
  saved, they leave the list. In the bot it waits 30 minutes (`shoptrip`) for the total or a
  cheque's QR photo or link, then saves through the usual quick-entry steps with `shopIds` in the
  draft, so `EntryFlow.onTripSaved` takes the items off the list and ends Bozordaman.
- **Smart list, stage 1 (server 0.19.0, app 0.17.0):** the list becomes a catalog list. The app
  carries a catalog of about 150 products in ten groups, each with its emoji and usual unit
  (`lib/data/shopping_catalog.dart`). Items keep `productId`, `quantity`, `unit` and `groupKey`;
  typed text ("sabzi 2 kg", "3 ta non", "ikki kilo kartoshka") is read into a product and a
  quantity, and older items and the bot's text are read the same way when shown. The list is
  grouped with a progress bar, a group filter and − and + per item; a picker offers search,
  favourites and products by group. New sync kinds, open to everyone in the family:
  `shopping_product` (the family's own products and favourites), `shopping_template` (saved
  lists) and `shopping_trip` (a finished trip's items and its expense, also saved by the bot's
  Xarid tugadi). The server keeps an item's product and quantity when an older app sends it
  without them.
- **Smart list, stage 2 (server 0.20.0, app 0.18.0):** prices. Xarid tugadi opens a trip sheet:
  a price per ticked item (typed, or read from the cheque), the total and a soʻm account. The
  cheque page's items are read (`parseChequeItems`: name, quantity, price and MXIK class name)
  and matched to the catalog (`matchChequeProduct`); lines that were not on the list are kept
  as unplanned. Saving makes one expense per category: each group's category is set on the Guruh
  va toifa screen (`shopping_group` records, default the food category), and `splitTrip` sends
  what the prices leave to the unpriced items' category. Trips keep their prices, store, total
  and expenses; the last price of each product (`latestPrices`) gives the ≈ total on the list,
  each item's price line (greyed after 60 days) and a warning when the list passes what is left
  of a category's limit. The bot keeps a trip's cheque lines with their prices; its trips stay
  one expense until stage 3.
- **Smart list, stage 3 (server 0.21.0, app 0.19.0):** smart help. "Vaqti keldi" suggests a
  product bought on at least three trips once its usual gap (the median) has passed
  (`dueProducts`); the cross hides it for one gap (a phone setting). The microphone button adds
  items by voice with the phone's own speech recognition (`speech_to_text`, Uzbek when the phone
  has it, `RECORD_AUDIO`); `splitSpokenText` splits "ikki kilo sabzi uchta non" into items. The
  bot uses the same catalog (`oila_moliya_server/lib/src/shopping/`, a copy of the app's): typed
  items become products with quantities, a product already on the list grows, the list shows
  groups, progress and ≈ prices, and a trip finished with a cheque is split per category like the
  app's (the saved expense keeps the biggest part). A typed total stays one expense, in the
  items' category when they share one.
- **Smart list, stage 4 (server 0.22.0, app 0.20.0):** the food report. `foodReport` adds up a
  month's trips (lines with prices): spending by group, the ten products that cost most, the price
  per unit against the month before, and what was bought though not on the list. Hisobot shows it
  as a card that opens the whole report, with how much of the month's spending in the groups'
  categories it covers (those who see the full report only). On the 1st at 9:00 the bot sends
  last month's report as a picture and a short text to the owner and Admins (`food:YYYY-MM`
  in `telegram_alert`), and nothing for a month without prices.
- **Telegram Mini App, stage 1 (server 0.23.0, web 0.21.0):** the app's own web build opens inside
  the bot from its "Ilova" menu button. `MiniAppEndpoint.signIn` checks Telegram's signed
  `initData` with the bot token and signs in the family member who linked that Telegram account
  (a Telegram-only member gets an auth user of their own). The server serves the build from
  `/app/miniapp/current` at `/ilova/` (gzip copies, ETags) and sets the chat menu button once the
  files are there. The web build follows Telegram's light or dark look, keeps its data in the
  browser (Drift with `sqlite3.wasm` + `drift_worker.js`), and hides what only the phone does
  (update banner, camera cheque scan until stage 2, voice adding).
- **Telegram Mini App, stage 2 (server 0.24.0, web 0.22.0):** cheque scanning in the Mini App
  opens Telegram's own QR scanner (`showScanQrPopup`, phones with Telegram 6.4+), and
  `ChequeEndpoint.pageText` has the server read the tax site's page (soliq.uz only, 30 pages per
  person per 10 minutes), since a browser page cannot. The `build-miniapp` job's Chrome test
  opens every tab and menu screen and saves an entry in the browser database; a server test
  checks that a Child and a Telegram-only member signed in through the Mini App see only their
  own part of the family.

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

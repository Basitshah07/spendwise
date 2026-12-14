# SpendWise — Premium Personal Expense Tracker

**Take control of your money.**

SpendWise is a premium, dark-mode-first personal expense tracking mobile
application built with **Flutter**, designed for **Pakistan** — the default
currency is **PKR**, payment methods include **JazzCash** and **Easypaisa**,
and the built-in demo data uses realistic Pakistani transactions (salary,
scholarship, biryani, petrol, PTCL internet, electricity bill, house rent…).

It is a university **Mobile Application Development (MAD) semester project**
demonstrating professional UI/UX, SQLite database integration, full CRUD
operations, data visualization, navigation, form validation and offline-first
functionality. The app works **100% offline**; all data persists locally in
SQLite after closing and reopening the app.

> Every number on every screen is calculated from the transactions actually
> stored in the database. There are no hardcoded dashboard values and no
> placeholder buttons.

---

## Screenshots

Rendered from the real app code with the built-in Pakistani demo data
(Flutter golden tests — see `test/golden_screenshots_test.dart`; regenerate
any time with `flutter test --update-goldens test/golden_screenshots_test.dart`):

| Dashboard | Transactions | Add Transaction | Analytics |
|---|---|---|---|
| ![Dashboard](docs/screenshots/01-dashboard.png) | ![Transactions](docs/screenshots/02-transactions.png) | ![Add Transaction](docs/screenshots/03-add-transaction.png) | ![Analytics](docs/screenshots/04-analytics.png) |

| Budgets | Savings Goals | Profile | Onboarding |
|---|---|---|---|
| ![Budgets](docs/screenshots/05-budgets.png) | ![Savings Goals](docs/screenshots/06-savings.png) | ![Profile](docs/screenshots/07-profile.png) | ![Onboarding](docs/screenshots/08-onboarding.png) |

---

## Features

### Dashboard
- Time-aware greeting, user avatar (initials), current month
- Gradient **Total Balance** card with show/hide (eye) toggle and animated counter
- Income vs. expenses for the current month
- Quick actions: Add Expense, Add Income, Reports
- **Weekly spending bar chart** (last 7 days, real data, tap for tooltips)
- Monthly budget overview with animated progress bar
- Latest 5 transactions + View All
- Notification bell with live budget warnings (75% / 90% / 100%)
- Pull-to-refresh

### Transactions
- Add / edit with Expense–Income toggle, large PKR amount entry, category
  icon grid, date picker, payment-method chips
  (Cash, Bank, Debit Card, Credit Card, JazzCash, Easypaisa), optional note
- Validation: amount must be > 0, title is required
- History with **search**, All/Income/Expense filter, **category filter**,
  newest/oldest **sort**, **daily groupings with daily net totals**, and
  income/expense/net totals for the current filter
- **Swipe-to-delete** with confirmation dialog
- Transaction detail screen with Edit / Delete

### Analytics
- Week / Month / Year time filters
- Total income, total expenses, net savings, average daily spending
- **Donut chart** of category distribution + category breakdown bars with %
- **Bar chart** of monthly expenses (last 6 months)
- **Line chart** of income vs. expenses trend (last 6 months)
- Highest / lowest spending category and a written insight
  (e.g. "Your top spending category is Rent at PKR 22,000 (40% of expenses)…")

### Budgets
- Overall monthly budget + category-specific budgets (full CRUD)
- Spent / remaining / percentage with animated progress bars
- Colour-coded warnings at **75%**, **90%** and **100%+ (exceeded)**
- Category budgets count only matching expense categories

### Savings Goals
- Create goals (New Laptop, Emergency Fund, …) with target amount and date
- Progress ring + progress bar, amount remaining
- **Add Contribution** — stored in a separate contributions table and applied
  to the goal atomically (database transaction)
- Edit / delete goals

### Profile & Settings
- Editable name and email, avatar initials
- Currency selector: **PKR (default)**, USD, EUR, GBP
  (symbol only — no fake conversion)
- Theme: **Dark (default)**, Light, System Default
- Budget notification toggle
- Load / reset Pakistani demo data, clear all data (with confirmation)
- About SpendWise + version 1.0.0

### First run
Branded splash screen → 3-page onboarding (Skip / Continue / Get Started,
page indicators) with a **"Load demo data & explore"** option so the app can
be demonstrated immediately with realistic data.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter (Dart) |
| State management | Provider (`ChangeNotifier`) |
| Database | SQLite via `sqflite` |
| Charts | `fl_chart` (bar, donut, line) |
| Local preferences | `shared_preferences` |
| Date / number formatting | `intl` |
| Architecture | Feature-based, clean modular structure |

Design system: premium dark navy fintech theme
(`#0B1220` background, `#172033` cards, `#3B82F6` accent, `#22C55E` income,
`#EF4444` expense), 16–20px card radii, Space Grotesk headings / Inter body
(font family names are set in the theme and fall back gracefully; to bundle
the real fonts, download them into `assets/fonts/`, declare them under
`flutter: fonts:` in `pubspec.yaml` — no code change needed).

---

## Project Structure

```
lib/
  main.dart                  # entry point, loads provider before first frame
  app.dart                   # MaterialApp, themes
  core/
    theme/app_theme.dart     # design system: colours, dark/light themes
    constants/categories.dart# categories, icons, payment methods
    utilities/formatters.dart# PKR money, dates, compact numbers
    database/database_helper.dart  # SQLite schema + CRUD + demo seed
    widgets/                 # AppCard, TransactionTile, EmptyState, SectionHeader
  models/
    transaction_model.dart
    budget_model.dart
    savings_goal_model.dart
  providers/
    app_provider.dart        # single ChangeNotifier: state + ALL calculations
  features/
    splash/  onboarding/  shell/        # bottom nav (5 tabs) + FAB
    dashboard/  transactions/  analytics/
    budgets/  savings/  profile/
```

## Database Schema (SQLite)

| Table | Columns |
|---|---|
| `users` | id (PK), name, email, created_at |
| `transactions` | id (PK), title, amount (>0), type (income/expense), category, payment_method, description, transaction_date, created_at, updated_at |
| `budgets` | id (PK), category (`Overall` or a category name), budget_limit, month, year, created_at |
| `savings_goals` | id (PK), title, target_amount, current_amount, target_date, created_at |
| `savings_contributions` | id (PK), goal_id (FK → savings_goals, ON DELETE CASCADE), amount, contribution_date |

All queries are **parameterized** (`whereArgs`) to prevent SQL injection.
Foreign keys are enabled (`PRAGMA foreign_keys = ON`), so deleting a goal
automatically deletes its contributions.

### Business logic
- Total Balance = Total Income − Total Expenses
- Net Savings = Total Income − Total Expenses (per selected period)
- Remaining Budget = Budget Limit − Expenses Against That Budget
- Budget Utilization = (Spent ÷ Limit) × 100
- Savings Progress = (Saved ÷ Target) × 100
- Editing/deleting a transaction recalculates every screen instantly
  (Provider `notifyListeners`)

---

## How to Run

Requirements: Flutter SDK 3.35+ (Dart 3.9+) and Android Studio / an Android
device or emulator.

This is a complete Flutter project — platform folders (`android/`, `ios/`,
`web/`) are already included, application ID `com.basitshah.spendwise`.
Just install packages and run:

```bash
flutter pub get
flutter run
```

> Note: SQLite (`sqflite`) targets Android/iOS. The `web/` folder is the
> default Flutter scaffolding; for the demo, run on an Android device or
> emulator.

On first launch, tap **"Load demo data & explore"** on the last onboarding
page to see the app populated with Pakistani demo data in PKR. Demo rows are
marked with a `[Demo]` description and can be reset or cleared any time from
**Profile → Data Management**.

Run the unit tests with:

```bash
flutter test
```

---

## Presentation Demo Script (5–7 minutes)

1. **Introduce SpendWise** — a premium offline expense tracker for Pakistan,
   PKR by default, built with Flutter + SQLite.
2. **Dashboard** — balance card, month income/expenses, weekly chart,
   budget overview, recent transactions.
3. **Add an expense** — tap **+**, enter e.g. "Chicken Biryani, PKR 450,
   Food, Cash", save.
4. **Balance changes** — return to Home; balance, weekly chart and recent
   list have already updated (Provider + SQLite).
5. **Transaction history** — search "biryani", filter Expenses / Food,
   show daily groupings and totals.
6. **Edit / delete** — open a transaction, edit the amount; swipe another
   one to delete (confirmation dialog).
7. **Analytics** — donut chart, category breakdown, monthly bars,
   income-vs-expense line, insight text; switch Week/Month/Year.
8. **Budgets** — overall + category budgets, 75/90/100% warnings.
9. **Savings goals** — add a contribution to "New Laptop", watch the ring move.
10. **Architecture** — 5 SQLite tables, Provider state management,
    feature-based folders, parameterized queries, offline-first.

---

## Testing Checklist

| # | Test | Expected |
|---|---|---|
| 1 | App launches | Splash → onboarding (first run) / dashboard |
| 2 | Onboarding | Skip, Continue, Get Started, demo-data button all work |
| 3 | Navigation | 5 tabs + FAB switch correctly, active tab highlighted |
| 4 | Add expense | Saved to SQLite, balance decreases, snackbar shown |
| 5 | Add income | Saved to SQLite, balance increases |
| 6 | Edit transaction | All totals/charts recalculate |
| 7 | Delete transaction | Confirmation, then removed everywhere |
| 8 | Dashboard maths | Balance = income − expenses (verify by hand) |
| 9 | Persistence | Kill and reopen app — data still there |
| 10 | Analytics | Charts match stored data for Week/Month/Year |
| 11 | Budgets | Spent/remaining/% correct; warnings at 75/90/100% |
| 12 | Savings goals | Contribution increases saved amount and progress |
| 13 | Search & filters | Title search, type, category, sort all work |
| 14 | Themes | Dark / Light / System switch instantly |
| 15 | Validation | Zero/empty amount and empty title are rejected |

Unit tests for PKR formatting and model serialization are in
`test/widget_test.dart` (`flutter test`).

**Verified status (Flutter 3.35.1 / Dart 3.9.0):**
- `flutter pub get` — dependencies resolved successfully
  (provider, sqflite 2.4.2, fl_chart 0.69.2, shared_preferences, intl).
- `flutter analyze` — **No issues found.**
- `flutter test` — **All tests passed** (2 unit tests).
- APK/device run: not built in the development environment (no Android SDK
  there) — run the manual checklist above on your Android device/emulator
  before the presentation.

## Limitations & Future Work

- Single local user; no accounts or cloud sync yet
  (future: Firebase sync + multi-device).
- Recurring transactions (rent, subscriptions) are planned but not automated yet.
- Currency switching changes the symbol only; real conversion needs an
  exchange-rate API.
- Future: PDF/CSV export, receipt photos, biometric lock, home-screen widget,
  Urdu language support, bank/JazzCash/Easypaisa SMS parsing.

---

**SpendWise v1.0.0** — MAD semester project. Made in Pakistan.

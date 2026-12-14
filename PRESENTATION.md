# SpendWise — Presentation & Viva Notes

## One-line pitch
SpendWise is a premium, offline-first personal expense tracker for Pakistan
(PKR by default) that helps users track income and expenses, control monthly
budgets, analyse spending habits and reach savings goals.

## Problem
Students and young professionals lose track of small daily expenses (chai,
petrol, mobile load, Careem rides). Existing apps are built for USD/bank-sync
markets, need internet, or look like basic forms. SpendWise is local-first,
PKR-first (JazzCash/Easypaisa included) and presentation-quality.

## Main Features
1. Dashboard: gradient balance card (show/hide), month income/expenses,
   weekly spending bar chart, budget overview, recent transactions,
   budget-warning notifications.
2. Transactions: full CRUD, category icon grid, search, type/category
   filters, sort, daily groupings with totals, swipe-to-delete with confirm.
3. Analytics: Week/Month/Year, donut category chart, category breakdown
   bars, monthly expense bars, income-vs-expense line chart, highest/lowest
   category, written insight.
4. Budgets: overall + category budgets, spent/remaining/%, animated bars,
   warnings at 75% / 90% / 100%.
5. Savings goals: progress ring/bar, contributions history table,
   add-contribution flow.
6. Profile/settings: editable profile, currency (PKR default), dark/light/
   system theme, notification toggle, demo-data load/reset, clear all data.
7. Splash + 3-page onboarding with demo-data option.

## Technology Stack
- Flutter + Dart (single codebase, Android-first)
- Provider for state management (single `AppProvider` ChangeNotifier)
- SQLite via `sqflite` for persistent offline storage
- `fl_chart` for bar / donut / line charts
- `shared_preferences` for settings (theme, currency, onboarding flag)
- `intl` for PKR number and date formatting

## Database Explanation (SQLite, 5 tables)
- `users(id, name, email, created_at)`
- `transactions(id, title, amount, type, category, payment_method,
  description, transaction_date, created_at, updated_at)`
  with CHECK constraints: amount > 0, type IN ('income','expense')
- `budgets(id, category, budget_limit, month, year, created_at)`
  — category = 'Overall' or a specific expense category
- `savings_goals(id, title, target_amount, current_amount, target_date, created_at)`
- `savings_contributions(id, goal_id FK → savings_goals ON DELETE CASCADE,
  amount, contribution_date)`
- Foreign keys ON; all queries parameterized (SQL-injection safe);
  contribution insert + goal update run in one DB transaction (atomic).

## Architecture
Feature-based clean structure:
`core/` (theme, constants, utilities, database, shared widgets),
`models/`, `providers/` (state + every financial calculation),
`features/` (splash, onboarding, shell, dashboard, transactions, analytics,
budgets, savings, profile).
Data flow: UI → AppProvider → DatabaseHelper (SQLite) → notifyListeners →
UI rebuilds. No screen computes its own totals; the provider is the single
source of truth, so dashboard, analytics and budgets can never disagree.

## Key Business Logic
- Balance = Σincome − Σexpenses (from stored rows only)
- Category budget spent = Σ expenses of that category in that month
- Utilization warnings at 75/90/100%; savings progress = saved ÷ target
- Validation: amount > 0, title required, no future transaction dates

## Testing Summary
Manual test plan covers launch, onboarding, navigation, add/edit/delete
income & expense, dashboard maths, persistence after restart, analytics
accuracy, budget warnings, savings contributions, search/filters, themes and
validation (full checklist in README). Unit tests cover PKR formatting
(`PKR 45,000`, decimals, negatives, compact `45k`) and model serialization
round-trip. Demo data is date-relative, so charts are always populated
during the demo.
Verified with Flutter 3.35.1 / Dart 3.9.0: `flutter analyze` → No issues
found; `flutter test` → All tests passed. The APK was not built in the
development environment (no Android SDK); the manual checklist is run on a
real Android device/emulator before presenting.

## Limitations
Single local user, no cloud sync/accounts; recurring transactions not yet
automated; currency switch changes symbol only (no exchange-rate API);
no export yet.

## Future Improvements
Firebase cloud sync, recurring transactions with reminders, PDF/CSV export,
receipt attachments, biometric app lock, Urdu localization, automatic
JazzCash/Easypaisa/bank SMS transaction parsing, home-screen widget.

## Likely Viva Questions
- **Why SQLite?** Structured relational data, offline, persistent, supports
  FK relationships (goal → contributions) and CHECK constraints.
- **Why Provider?** Simple, official-recommended, enough for one app-wide
  state object; screens rebuild automatically on `notifyListeners`.
- **How do charts stay correct?** They read provider calculations over the
  same transaction list; any CRUD reloads from SQLite and notifies.
- **How is demo data distinguished?** `[Demo]` description prefix + a
  settings flag; reset = clear tables + reseed.
- **Security?** Parameterized queries, local-only data, no network calls.

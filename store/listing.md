# PocketFlow — Google Play Store Listing

## App details

| Field | Value |
|---|---|
| App name | PocketFlow - Expense Tracker |
| Package | com.app.pocketflow |
| Category | Finance |
| Pricing | Free (with ads) |
| Contains ads | Yes (declare in Play Console) |
| In-app purchases | No |
| Target audience | 18+ (finance app, not directed at children) |
| Privacy policy URL | https://benimad.github.io/traker/privacy-policy.html |

## Short description (max 80 chars)

> Offline expense tracker: budgets, savings goals & beautiful reports. No account.

(79 characters)

## Full description (max 4000 chars)

**Take control of your money — completely offline.**

PocketFlow is a beautiful, private expense tracker that helps you understand where your money goes. No account, no cloud, no sign-up: your financial data stays on your phone, always.

**TRACK IN SECONDS**
• Add income or expenses with two taps
• 13 colorful categories plus your own custom ones
• Date, time, payment method and notes on every entry
• Swipe to edit or delete, undo included

**BUDGETS THAT KEEP YOU HONEST**
• Daily, weekly and monthly budgets
• Overall or per-category limits
• Animated progress rings with alerts at 80% and over-budget warnings

**SAVINGS GOALS**
• Create goals with target amounts and deadlines
• Add money as you save and watch the progress bar fill
• A little celebration every time you reach 100%

**REPORTS THAT MAKE SENSE**
• Daily, weekly, monthly and yearly views
• Interactive pie, bar and line charts
• Category analysis and income vs expense comparison
• Spending trend and daily insights

**YOUR DATA, YOUR DEVICE**
• 100% offline — works in airplane mode
• One-tap JSON backup and restore
• Export professional PDF reports or CSV files
• No account, no analytics, no data collection by us

**MADE TO BE USED EVERY DAY**
• Modern Material You design with dynamic colors
• Gorgeous dark mode (OLED friendly)
• Calendar view of your spending
• Daily reminder so you never forget to log
• Multi-currency: USD, EUR, GBP, MAD, AED, SAR, INR and more

Download PocketFlow today and give every dirham, dollar and euro a job.

## Keywords / ASO

expense tracker, budget planner, money manager, spending tracker, offline budget,
savings goals, personal finance, bill reminder, money tracker, budget app,
expense manager, finance tracker, no account budget, private finance

## Release notes (v1.0.0)

```
Welcome to PocketFlow 1.0!
• Track income & expenses offline — no account needed
• Daily, weekly & monthly budgets with progress rings
• Savings goals with celebrations
• Interactive reports: pie, bar & line charts
• Calendar view, PDF/CSV export, JSON backup
• Material You design with beautiful dark mode
```

## Data safety form (Play Console answers)

**Does your app collect or share any of the required user data types?** → Yes
(only because of AdMob; the app itself collects nothing)

| Question | Answer |
|---|---|
| Data collected by the app itself | None |
| Device or other IDs (Advertising ID) | Collected by AdMob — Advertising/marketing purpose, not shared by us, optional |
| Approximate location (IP-based, by AdMob) | Collected by AdMob — Advertising |
| App interactions (ad impressions) | Collected by AdMob — Advertising |
| Data encrypted in transit | Yes (ad traffic uses HTTPS) |
| Can users request data deletion | Financial data is local only — uninstalling deletes everything |

Reference: declare the Google AdMob SDK in the Data safety section using Google's
published data disclosure for AdMob:
https://support.google.com/admob/answer/10787303

## Content rating questionnaire

- Violence, sexuality, profanity, drugs: **None**
- Gambling (simulated or real): **No**
- User-generated content shared with others: **No**
- Result: expected rating **Everyone / PEGI 3**

## Before you publish — replace the test AdMob IDs

The project currently uses Google's public TEST ad units so reviews and development
never generate invalid traffic. Replace them with your real IDs:

1. `lib/core/constants/app_constants.dart` → `bannerAdUnitId`, `interstitialAdUnitId`, `rewardedAdUnitId`
2. `android/app/src/main/AndroidManifest.xml` → `com.google.android.gms.ads.APPLICATION_ID`

## Store assets (in `store/`)

- `feature_graphic.png` — 1024×500
- `screenshots/*.png` — phone screenshots (portrait)
- App icon is generated from `assets/icon/icon.png` (512×512 hi-res icon: export from that file)

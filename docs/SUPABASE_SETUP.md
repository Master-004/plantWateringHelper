# Supabase setup

About 30 minutes, once. Everything here is free-tier.

## 1. Create the project

1. [supabase.com/dashboard](https://supabase.com/dashboard) → **New project**.
2. **Name:** `plant-watering-helper`. **Region:** the one closest to you (e.g. West US). **Plan:** Free.
3. **Database password:** let it generate one and save it in your password manager. The app never uses it; you only need it for the CLI or direct database access.
4. Wait about 2 minutes for it to finish provisioning.

## 2. Create the tables, security rules, and photo bucket

1. Left sidebar → **SQL Editor** → **New query**.
2. Paste all of [`supabase/migrations/20261112000000_init.sql`](../supabase/migrations/20261112000000_init.sql) → **Run**. You should see "Success. No rows returned."
3. Check it worked:
   - **Table Editor**: five tables (`rooms`, `plants`, `waterings`, `postponements`, `reminder_days`), none marked "RLS disabled" / "Unrestricted".
   - **Storage**: a bucket `plant-photos`, marked **Private**.
   - **Advisors → Security Advisor**: no errors.

What the script sets up (SPEC §5):

| Piece | What it does |
|---|---|
| 5 tables | Matching the spec, with length/range checks (name 1–40, interval 1–60, postpone 1–14 days, notes ≤ 1000) |
| `owner_id` default | Filled in from the signed-in user automatically; the app never sends it |
| Row-level security | Every table: you can only read/write rows where `owner_id` is you. Signed-out requests get nothing |
| Owner-safe links | A plant can only be in *your* room; a watering can only point at *your* plant |
| Delete rules | Delete a room → its plants go to No Room. Delete a plant → its waterings and postponements go too. Delete the account → everything goes |
| Future-date guard | A watering can't be dated in the future (5-minute grace for clock drift) |
| Reminder days | 7 rows (Sun–Sat, 9:00, on) created automatically when someone first signs in. They can be edited, never added or deleted |
| `plant-photos` bucket | Private, JPEG only, 2 MB max. You can only touch files in the folder named after your user id |

## 3. Turn on Google sign-in

This uses Supabase's web OAuth flow: the app opens Google in a secure browser sheet, and Google sends you back to the app through a custom URL scheme. No Google SDK needed in the app.

### 3a. Google Cloud (makes the OAuth client)

1. [console.cloud.google.com](https://console.cloud.google.com) → create a project, e.g. `Plant Watering Helper`.
2. **APIs & Services → OAuth consent screen** (may be called **Google Auth Platform**):
   - User type **External**. App name `Plant Watering Helper`, your email as support and developer contact.
   - Scopes: just the defaults (`email`, `profile`, `openid`).
   - **Leave it in Testing**, and under **Test users / Audience** add your Gmail **and your instructor's Google account**. In Testing mode only listed accounts can sign in. Publishing for anyone needs Google review, which you don't need.
3. **Credentials → Create credentials → OAuth client ID**:
   - Type: **Web application** (yes, web, even for the iPhone app; Supabase does the exchange).
   - **Authorized redirect URI:** `https://<your-project-ref>.supabase.co/auth/v1/callback`
     (find the exact URL in Supabase under **Authentication → Sign In / Providers → Google**, "Callback URL").
   - Copy the **Client ID** and **Client secret**.

### 3b. Supabase

1. **Authentication → Sign In / Providers → Google** → enable, paste the Client ID and Client secret → Save.
2. **Authentication → URL Configuration → Redirect URLs** → add `plantwateringhelper://login-callback`.
   This is where Supabase sends you back into the app; the app will register the `plantwateringhelper` URL scheme.
3. Set **Site URL** to `plantwateringhelper://login-callback` too (replacing `http://localhost:3000`), so a mismatched redirect still lands in the app.
4. Optional tidy-up: **Email** provider → turn off, since the app only uses Google.

### 3c. Native Google sign-in (shows the app's name, not `<ref>.supabase.co`)

With only 3a–3b, Google's page says "continue to `<ref>`.supabase.co" and iOS asks to "use supabase.co to sign in". This step switches the app to Google's own sign-in sheet, which shows the consent screen's app name. Until it's done, the app keeps using the web flow above.

1. **Google Cloud → Credentials → Create credentials → OAuth client ID**:
   - Type: **iOS**. Name: `Plant Watering Helper iOS`.
   - **Bundle ID:** `com.tobyalder.PlantWateringHelper` (must match Xcode → target → Signing & Capabilities; if you change one, change the other).
   - Create, then copy the **Client ID** (`…apps.googleusercontent.com`) and the **iOS URL scheme** (`com.googleusercontent.apps.…`) shown on the client's page.
2. **Supabase → Authentication → Sign In / Providers → Google → Client IDs**: add the iOS Client ID **after** the web one, comma-separated (`WEB_ID,IOS_ID`). Keep the web Client secret. Leave **Skip nonce checks** off (the app sends a nonce).
3. **`Secrets.xcconfig`**: fill in
   ```
   GOOGLE_IOS_CLIENT_ID = 1234-abc.apps.googleusercontent.com
   GOOGLE_IOS_URL_SCHEME = com.googleusercontent.apps.1234-abc
   ```
   (No `//` in these, so no `$()` trick needed.) Rebuild.
4. Optional: **Google Auth Platform → Branding**: check the app name reads `Plant Watering Helper`. Skip uploading a logo; a logo makes Google require verification.

## 4. Get the keys for the app

**Project Settings → API Keys** (or **Data API**):

| What | Where it goes | Safe in the app? |
|---|---|---|
| **Project URL** `https://<ref>.supabase.co` | `SUPABASE_URL` | Yes |
| **Publishable key** (`sb_publishable_…`), or the legacy **anon** key | `SUPABASE_ANON_KEY` | Yes. It only does what the RLS rules allow |
| **Secret** / **service_role** key | **Nowhere in the app. Never.** | No. It skips every security rule |

Put them in `Secrets.xcconfig` at the project root (already in `.gitignore`, so it's never committed):

```
// Secrets.xcconfig: real values, never committed
SUPABASE_URL = https:/$()/YOUR-REF.supabase.co
SUPABASE_ANON_KEY = sb_publishable_xxxxxxxx
```

The `https:/$()/` is deliberate. In `.xcconfig` files `//` starts a comment, so a plain URL gets cut off at `https:`.

Wiring these into the app (Info.plist entries, the `supabase-swift` package, the URL scheme, and swapping the in-memory store for real queries) is **milestone 2**.

## 5. Keep it from pausing

Free projects **pause after about 7 days with no activity**. Before any demo (and Dec 8), open the dashboard or use the app the day before. A paused project restores from the dashboard in a few minutes, but you don't want to find that out live.

## 6. Nice to have

- **Supabase CLI** (`brew install supabase/tap/supabase`): `supabase link` then `supabase db push` applies future migrations from `supabase/migrations/` instead of pasting SQL. Also `supabase db dump > backup.sql` for a manual backup (the free plan has no downloadable backups).
- **Second test account.** Sign in once with a second Google account (added as a test user) and confirm it sees none of the first account's plants. That's the security demo.
- **Usage page** (Organization → Usage) shows storage and bandwidth against the free limits (1 GB files, 500 MB database, 5 GB egress).

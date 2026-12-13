# WebSewa Nepal — Ratan Bahadur Sunar Personal Developer Portfolio

A responsive, zero-build-step personal portfolio and owner-only administration dashboard built with **HTML5**, **CSS3**, **Tailwind CSS**, **Vanilla JavaScript (ES6+)**, **Lucide Icons**, and **Supabase** (PostgreSQL, Auth, Storage, and Row Level Security).

---

## Project Files

1. `index.html` — Public developer portfolio website for **Ratan Bahadur Sunar (WebSewa Nepal)**.
2. `admin.html` — Private owner-only CMS dashboard for managing projects, services, skills, website copy, contact details, social links, uploaded media, and private messages.
3. `supabase-schema.sql` — Complete PostgreSQL schema, triggers, indexes, Row Level Security (RLS) policies, `portfolio-media` storage bucket policies, and initial seed data.
4. `README.md` — Setup, security, deployment, and mobile testing guide.

---

## Step 1: Verify Your Supabase Project

1. Sign in to [Supabase](https://supabase.com/dashboard) and open your project (`https://gxdfyickxhyktzpwmojf.supabase.co`).
2. Under **Project Settings → API**, the frontend is already attached using:
   - **Project URL**: `https://gxdfyickxhyktzpwmojf.supabase.co`
   - **Publishable Key**: `sb_publishable_2RyRQ5cQDHnYJSwAi2htog_7RtY5WoI`

> **Security Note:** Only the public `sb_publishable_` key is used in browser code. Never place your `service_role` key, `sb_secret_...` key, or JWT Secret in `index.html`, `admin.html`, or any client app. Database and Storage security are enforced on the server by PostgreSQL Row Level Security (RLS).

---

## Step 2: Run the Database Schema (`supabase-schema.sql`)

1. In your Supabase Dashboard, open **SQL Editor → New Query**.
2. Paste the entire contents of `supabase-schema.sql` and click **Run**.
3. Verify that all 7 tables were created under **Table Editor**:
   - `admin_users`
   - `site_settings`
   - `projects`
   - `services`
   - `skills`
   - `contact_messages`
   - `social_links`
4. Verify that the **Storage** bucket `portfolio-media` exists and is marked **Public** (read-only for visitors, write-restricted to the owner).

---

## Step 3: Create the Owner Account & Authorization Record (UUID-Based)

This portfolio enforces single-owner access at the database level via `public.is_portfolio_owner()`, which verifies your Supabase Auth User **UUID** (`auth.uid()`), never a fixed email address.

1. In Supabase Dashboard, go to **Authentication → Providers → Email**:
   - Ensure **Email** provider is enabled.
   - Under **Authentication → Sign In / Providers** (or User Signups), **disable public sign-ups** so nobody else can register an account.
2. Go to **Authentication → Users → Add user → Create new user**.
   - Enter your owner email and a strong password.
   - Check **Auto Confirm User** and click **Create user**.
3. Copy the newly created user's **User UID** (UUID).
4. Open **SQL Editor** and authorize that specific UID as the sole owner:

```sql
INSERT INTO public.admin_users (user_id, role)
VALUES ('PASTE-YOUR-USER-UUID-HERE', 'owner')
ON CONFLICT (role) DO UPDATE
SET user_id = EXCLUDED.user_id,
    email = NULL,
    updated_at = now();
```

- **Changing Email or Password:** Updating your email or password in Supabase Authentication keeps the same User UUID, so admin login and RLS continue working automatically.
- **Owner Transfer (New Auth Account):** If you ever create a new Supabase Auth user with a different UUID, run the exact same SQL above with the new user's UUID to transfer ownership safely. Because `admin_users` has no client-side `INSERT`, `UPDATE`, or `DELETE` policies, no visitor or script can elevate privileges from the browser.

---

## Step 4: Connected Frontend & Android Configuration

Both `index.html` and `admin.html` initialize `@supabase/supabase-js` v2 with `createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY)` using:

```javascript
const SUPABASE_URL = 'https://gxdfyickxhyktzpwmojf.supabase.co';
const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_2RyRQ5cQDHnYJSwAi2htog_7RtY5WoI';
```

If you connect an Android app to the same backend, use the exact same **Project URL** and **Publishable Key** (`sb_publishable_...`), and sign in via Supabase Auth so RLS policies apply consistently.

---

## Step 5: Optional Email Notifications for Contact Forms

Contact form submissions in `index.html` always save directly to `public.contact_messages` in Supabase. If you want an email alert whenever a visitor submits the form:

1. Create a **Supabase Edge Function** (`supabase/functions/notify-contact/index.ts`) using a server-side email provider (e.g., Resend or Postmark).
2. Store the email provider API key as a Supabase Edge Function Secret (`supabase secrets set RESEND_API_KEY=...`) — **never** in browser JavaScript.
3. Configure a **Database Webhook** in Supabase on `INSERT` into `public.contact_messages` pointing to that Edge Function.

If email notifications are not configured, the contact form continues to save messages securely to Supabase and you can read them anytime inside `admin.html → Messages`.

---

## Step 6: Deploy to GitHub Pages (Zero Build Tools Required)

1. Create a new repository on GitHub (e.g., `websewa-portfolio`).
2. Upload:
   - `index.html`
   - `admin.html`
   - `src/assets/images/` (all portfolio images)
   - `README.md`
   *(Do **not** commit private keys or `.env` files.)*
3. In your GitHub repository, go to **Settings → Pages**.
4. Under **Source**, choose **Deploy from a branch**, select `main` and `/ (root)`, and click **Save**.
5. Your public portfolio will be live at `https://<username>.github.io/<repo-name>/` and your private dashboard at `https://<username>.github.io/<repo-name>/admin.html`.

---

## Step 7: Testing on Android Mobile

1. Open your deployed site (or local server via LAN IP) in **Chrome on Android**.
2. Verify:
   - The sticky header stays compact and the mobile menu opens/closes smoothly.
   - Hero typography, profile photo, and CTAs fit cleanly without horizontal scrolling.
   - Service cards, Project category tabs, Skills grid, and the Contact form have comfortable tap targets (`>= 44px`).
   - `admin.html` sidebar toggles cleanly from the top-left menu button on narrow screens and forms/tables scroll cleanly.

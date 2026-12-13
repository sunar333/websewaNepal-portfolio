-- ============================================================================
-- WebSewa Nepal — Ratan Bahadur Sunar Personal Portfolio Schema
-- Complete Supabase PostgreSQL + Auth + RLS + Storage Setup
-- Run this entire script inside the Supabase SQL Editor.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. Shared updated_at trigger function
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

-- ----------------------------------------------------------------------------
-- 2. Tables
-- ----------------------------------------------------------------------------

-- 2.1 Admin Users (Single-owner UUID authorization registry)
CREATE TABLE IF NOT EXISTS public.admin_users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT,
  role TEXT NOT NULL DEFAULT 'owner' CHECK (role = 'owner'),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Non-destructive migration for existing deployments:
-- Owner identity is bound strictly to Supabase Auth UUID (auth.uid()), not email.
ALTER TABLE public.admin_users ALTER COLUMN email DROP NOT NULL;
ALTER TABLE public.admin_users DROP CONSTRAINT IF EXISTS admin_users_email_key;
CREATE UNIQUE INDEX IF NOT EXISTS idx_admin_users_single_owner ON public.admin_users (role);

-- 2.2 Site Settings (Singleton public configuration & copy)
CREATE TABLE IF NOT EXISTS public.site_settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  singleton_key TEXT NOT NULL UNIQUE DEFAULT 'primary' CHECK (singleton_key = 'primary'),
  website_name TEXT NOT NULL DEFAULT 'WebSewa Nepal',
  personal_name TEXT NOT NULL DEFAULT 'Ratan Bahadur Sunar',
  profession TEXT NOT NULL DEFAULT 'Self-Taught AI-Powered Web & Application Developer',
  hero_heading TEXT NOT NULL DEFAULT 'Turning Your Ideas Into Powerful Digital Experiences.',
  hero_description TEXT NOT NULL DEFAULT 'Hello, I''m Ratan Bahadur Sunar, an AI-powered website and application developer from Nepal. I build modern, responsive and practical digital solutions for businesses, schools and individuals.',
  about_me TEXT NOT NULL DEFAULT E'I''m Ratan Bahadur Sunar, a self-taught developer from Nepalgunj, Nepal. I use modern AI tools and web technologies to turn ideas into useful websites and applications.\n\nI enjoy building digital solutions for schools, businesses and individuals. My focus is clean design, practical functionality, mobile-friendly experiences and continuous learning.',
  profile_photo_url TEXT NOT NULL DEFAULT 'src/assets/images/ratan_profile_portrait_1797055823795.jpg',
  location TEXT NOT NULL DEFAULT 'Nepalgunj, Nepal',
  availability_status TEXT NOT NULL DEFAULT 'Available for Freelance Projects',
  footer_tagline TEXT NOT NULL DEFAULT 'Your Ideas. Our Technology. Digital Growth.',
  seo_title TEXT NOT NULL DEFAULT 'WebSewa Nepal | Ratan Bahadur Sunar — Web & App Developer',
  seo_description TEXT NOT NULL DEFAULT 'Portfolio of Ratan Bahadur Sunar (WebSewa Nepal) from Nepalgunj, Nepal. Building modern websites, business apps, school portals, and Android solutions.',
  whatsapp_number TEXT NOT NULL DEFAULT '+977 9800000000',
  business_email TEXT NOT NULL DEFAULT 'ratan@websewanepal.com',
  contact_email TEXT NOT NULL DEFAULT 'contact@websewanepal.com',
  show_about BOOLEAN NOT NULL DEFAULT true,
  show_services BOOLEAN NOT NULL DEFAULT true,
  show_skills BOOLEAN NOT NULL DEFAULT true,
  show_projects BOOLEAN NOT NULL DEFAULT true,
  show_why_me BOOLEAN NOT NULL DEFAULT true,
  show_process BOOLEAN NOT NULL DEFAULT true,
  show_contact BOOLEAN NOT NULL DEFAULT true,
  maintenance_mode BOOLEAN NOT NULL DEFAULT false,
  maintenance_message TEXT NOT NULL DEFAULT 'Portfolio updates are currently underway. Please reach out directly via email or WhatsApp.',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2.3 Projects
CREATE TABLE IF NOT EXISTS public.projects (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL CHECK (char_length(trim(title)) >= 2 AND char_length(title) <= 160),
  slug TEXT NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9-]+$'),
  description TEXT NOT NULL CHECK (char_length(trim(description)) >= 10),
  category TEXT NOT NULL CHECK (char_length(trim(category)) >= 2),
  status TEXT NOT NULL DEFAULT 'Demo' CHECK (status IN ('Demo', 'Concept', 'Personal Project', 'In Progress', 'Live')),
  technologies TEXT[] NOT NULL DEFAULT '{}',
  image_url TEXT,
  live_demo_url TEXT CHECK (live_demo_url IS NULL OR live_demo_url = '' OR live_demo_url ~* '^https?://'),
  github_url TEXT CHECK (github_url IS NULL OR github_url = '' OR github_url ~* '^https?://'),
  is_published BOOLEAN NOT NULL DEFAULT true,
  display_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2.4 Services
CREATE TABLE IF NOT EXISTS public.services (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL CHECK (char_length(trim(title)) >= 2 AND char_length(title) <= 120),
  description TEXT NOT NULL CHECK (char_length(trim(description)) >= 8),
  icon_name TEXT NOT NULL DEFAULT 'code-2',
  is_published BOOLEAN NOT NULL DEFAULT true,
  display_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2.5 Skills
CREATE TABLE IF NOT EXISTS public.skills (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE CHECK (char_length(trim(name)) >= 1 AND char_length(name) <= 80),
  icon_name TEXT NOT NULL DEFAULT 'cpu',
  category TEXT NOT NULL DEFAULT 'Core Technology',
  is_public BOOLEAN NOT NULL DEFAULT true,
  display_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2.6 Contact Messages (Private to owner; public insert only)
CREATE TABLE IF NOT EXISTS public.contact_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sender_name TEXT NOT NULL CHECK (char_length(trim(sender_name)) >= 2 AND char_length(sender_name) <= 120),
  sender_email TEXT NOT NULL CHECK (sender_email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
  sender_phone TEXT CHECK (sender_phone IS NULL OR char_length(sender_phone) <= 40),
  subject TEXT NOT NULL CHECK (char_length(trim(subject)) >= 2 AND char_length(subject) <= 200),
  project_type TEXT,
  message TEXT NOT NULL CHECK (char_length(trim(message)) >= 10 AND char_length(message) <= 4000),
  is_read BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2.7 Social Links
CREATE TABLE IF NOT EXISTS public.social_links (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  platform TEXT NOT NULL UNIQUE CHECK (char_length(trim(platform)) >= 2),
  label TEXT NOT NULL,
  url TEXT NOT NULL CHECK (url ~* '^(https?://|mailto:|tel:)'),
  icon_name TEXT NOT NULL DEFAULT 'link',
  is_public BOOLEAN NOT NULL DEFAULT true,
  display_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ----------------------------------------------------------------------------
-- 3. Indexes
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_projects_published_order ON public.projects (is_published, display_order, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_projects_category ON public.projects (category);
CREATE INDEX IF NOT EXISTS idx_services_published_order ON public.services (is_published, display_order);
CREATE INDEX IF NOT EXISTS idx_skills_public_order ON public.skills (is_public, display_order);
CREATE INDEX IF NOT EXISTS idx_contact_messages_read_created ON public.contact_messages (is_read, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_social_links_public_order ON public.social_links (is_public, display_order);

-- ----------------------------------------------------------------------------
-- 4. Updated_at Triggers
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_admin_users_updated_at ON public.admin_users;
CREATE TRIGGER trg_admin_users_updated_at BEFORE UPDATE ON public.admin_users FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_site_settings_updated_at ON public.site_settings;
CREATE TRIGGER trg_site_settings_updated_at BEFORE UPDATE ON public.site_settings FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_projects_updated_at ON public.projects;
CREATE TRIGGER trg_projects_updated_at BEFORE UPDATE ON public.projects FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_services_updated_at ON public.services;
CREATE TRIGGER trg_services_updated_at BEFORE UPDATE ON public.services FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_skills_updated_at ON public.skills;
CREATE TRIGGER trg_skills_updated_at BEFORE UPDATE ON public.skills FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_contact_messages_updated_at ON public.contact_messages;
CREATE TRIGGER trg_contact_messages_updated_at BEFORE UPDATE ON public.contact_messages FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_social_links_updated_at ON public.social_links;
CREATE TRIGGER trg_social_links_updated_at BEFORE UPDATE ON public.social_links FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 5. Owner Authorization Function (Server-side RLS enforcement)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_portfolio_owner()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.admin_users
    WHERE user_id = auth.uid()
      AND role = 'owner'
  );
$$;

REVOKE ALL ON FUNCTION public.is_portfolio_owner() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_portfolio_owner() TO anon, authenticated;

-- ----------------------------------------------------------------------------
-- 5b. Explicit Least-Privilege Table Grants (Required for PostgREST + RLS)
-- ----------------------------------------------------------------------------
GRANT USAGE ON SCHEMA public TO anon, authenticated;

-- Public read-only tables (RLS restricts to published/public rows)
GRANT SELECT ON public.site_settings TO anon, authenticated;
GRANT SELECT ON public.projects TO anon, authenticated;
GRANT SELECT ON public.services TO anon, authenticated;
GRANT SELECT ON public.skills TO anon, authenticated;
GRANT SELECT ON public.social_links TO anon, authenticated;

-- Public contact form submission (INSERT only for anon; RLS keeps messages private)
GRANT INSERT ON public.contact_messages TO anon, authenticated;

-- Authenticated owner management (RLS enforces public.is_portfolio_owner())
GRANT SELECT ON public.admin_users TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.site_settings TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.projects TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.services TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.skills TO authenticated;
GRANT SELECT, UPDATE, DELETE ON public.contact_messages TO authenticated;
GRANT INSERT, UPDATE, DELETE ON public.social_links TO authenticated;

-- ----------------------------------------------------------------------------
-- 6. Row Level Security (RLS) Policies
-- ----------------------------------------------------------------------------
ALTER TABLE public.admin_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.site_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.services ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.skills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_links ENABLE ROW LEVEL SECURITY;

-- admin_users: Owner can read only their own row; NO client-side writes allowed
DROP POLICY IF EXISTS "admin_users_select_self" ON public.admin_users;
CREATE POLICY "admin_users_select_self"
  ON public.admin_users FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

-- site_settings: Public read; Owner write
DROP POLICY IF EXISTS "site_settings_public_read" ON public.site_settings;
CREATE POLICY "site_settings_public_read"
  ON public.site_settings FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "site_settings_owner_insert" ON public.site_settings;
CREATE POLICY "site_settings_owner_insert"
  ON public.site_settings FOR INSERT
  TO authenticated
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "site_settings_owner_update" ON public.site_settings;
CREATE POLICY "site_settings_owner_update"
  ON public.site_settings FOR UPDATE
  TO authenticated
  USING (public.is_portfolio_owner())
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "site_settings_owner_delete" ON public.site_settings;
CREATE POLICY "site_settings_owner_delete"
  ON public.site_settings FOR DELETE
  TO authenticated
  USING (public.is_portfolio_owner());

-- projects: Public read published; Owner full access
DROP POLICY IF EXISTS "projects_public_read" ON public.projects;
CREATE POLICY "projects_public_read"
  ON public.projects FOR SELECT
  TO anon, authenticated
  USING (is_published = true OR public.is_portfolio_owner());

DROP POLICY IF EXISTS "projects_owner_insert" ON public.projects;
CREATE POLICY "projects_owner_insert"
  ON public.projects FOR INSERT
  TO authenticated
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "projects_owner_update" ON public.projects;
CREATE POLICY "projects_owner_update"
  ON public.projects FOR UPDATE
  TO authenticated
  USING (public.is_portfolio_owner())
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "projects_owner_delete" ON public.projects;
CREATE POLICY "projects_owner_delete"
  ON public.projects FOR DELETE
  TO authenticated
  USING (public.is_portfolio_owner());

-- services: Public read published; Owner full access
DROP POLICY IF EXISTS "services_public_read" ON public.services;
CREATE POLICY "services_public_read"
  ON public.services FOR SELECT
  TO anon, authenticated
  USING (is_published = true OR public.is_portfolio_owner());

DROP POLICY IF EXISTS "services_owner_insert" ON public.services;
CREATE POLICY "services_owner_insert"
  ON public.services FOR INSERT
  TO authenticated
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "services_owner_update" ON public.services;
CREATE POLICY "services_owner_update"
  ON public.services FOR UPDATE
  TO authenticated
  USING (public.is_portfolio_owner())
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "services_owner_delete" ON public.services;
CREATE POLICY "services_owner_delete"
  ON public.services FOR DELETE
  TO authenticated
  USING (public.is_portfolio_owner());

-- skills: Public read public skills; Owner full access
DROP POLICY IF EXISTS "skills_public_read" ON public.skills;
CREATE POLICY "skills_public_read"
  ON public.skills FOR SELECT
  TO anon, authenticated
  USING (is_public = true OR public.is_portfolio_owner());

DROP POLICY IF EXISTS "skills_owner_insert" ON public.skills;
CREATE POLICY "skills_owner_insert"
  ON public.skills FOR INSERT
  TO authenticated
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "skills_owner_update" ON public.skills;
CREATE POLICY "skills_owner_update"
  ON public.skills FOR UPDATE
  TO authenticated
  USING (public.is_portfolio_owner())
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "skills_owner_delete" ON public.skills;
CREATE POLICY "skills_owner_delete"
  ON public.skills FOR DELETE
  TO authenticated
  USING (public.is_portfolio_owner());

-- contact_messages: Public can submit ONLY (with is_read = false); ONLY owner can read/update/delete
DROP POLICY IF EXISTS "contact_messages_public_insert" ON public.contact_messages;
CREATE POLICY "contact_messages_public_insert"
  ON public.contact_messages FOR INSERT
  TO anon, authenticated
  WITH CHECK (is_read = false);

DROP POLICY IF EXISTS "contact_messages_owner_select" ON public.contact_messages;
CREATE POLICY "contact_messages_owner_select"
  ON public.contact_messages FOR SELECT
  TO authenticated
  USING (public.is_portfolio_owner());

DROP POLICY IF EXISTS "contact_messages_owner_update" ON public.contact_messages;
CREATE POLICY "contact_messages_owner_update"
  ON public.contact_messages FOR UPDATE
  TO authenticated
  USING (public.is_portfolio_owner())
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "contact_messages_owner_delete" ON public.contact_messages;
CREATE POLICY "contact_messages_owner_delete"
  ON public.contact_messages FOR DELETE
  TO authenticated
  USING (public.is_portfolio_owner());

-- social_links: Public read public links; Owner full access
DROP POLICY IF EXISTS "social_links_public_read" ON public.social_links;
CREATE POLICY "social_links_public_read"
  ON public.social_links FOR SELECT
  TO anon, authenticated
  USING (is_public = true OR public.is_portfolio_owner());

DROP POLICY IF EXISTS "social_links_owner_insert" ON public.social_links;
CREATE POLICY "social_links_owner_insert"
  ON public.social_links FOR INSERT
  TO authenticated
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "social_links_owner_update" ON public.social_links;
CREATE POLICY "social_links_owner_update"
  ON public.social_links FOR UPDATE
  TO authenticated
  USING (public.is_portfolio_owner())
  WITH CHECK (public.is_portfolio_owner());

DROP POLICY IF EXISTS "social_links_owner_delete" ON public.social_links;
CREATE POLICY "social_links_owner_delete"
  ON public.social_links FOR DELETE
  TO authenticated
  USING (public.is_portfolio_owner());

-- ----------------------------------------------------------------------------
-- 7. Supabase Storage Bucket & Policies (`portfolio-media`)
-- ----------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'portfolio-media',
  'portfolio-media',
  true,
  5242880,
  ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

DROP POLICY IF EXISTS "portfolio_media_public_read" ON storage.objects;
CREATE POLICY "portfolio_media_public_read"
  ON storage.objects FOR SELECT
  TO anon, authenticated
  USING (bucket_id = 'portfolio-media');

DROP POLICY IF EXISTS "portfolio_media_owner_insert" ON storage.objects;
CREATE POLICY "portfolio_media_owner_insert"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (bucket_id = 'portfolio-media' AND public.is_portfolio_owner());

DROP POLICY IF EXISTS "portfolio_media_owner_update" ON storage.objects;
CREATE POLICY "portfolio_media_owner_update"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (bucket_id = 'portfolio-media' AND public.is_portfolio_owner())
  WITH CHECK (bucket_id = 'portfolio-media' AND public.is_portfolio_owner());

DROP POLICY IF EXISTS "portfolio_media_owner_delete" ON storage.objects;
CREATE POLICY "portfolio_media_owner_delete"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (bucket_id = 'portfolio-media' AND public.is_portfolio_owner());

-- ----------------------------------------------------------------------------
-- 7b. Supabase Realtime Publication (Live Sync to index.html)
-- ----------------------------------------------------------------------------
DO $$
DECLARE
  tbl TEXT;
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    FOREACH tbl IN ARRAY ARRAY['site_settings', 'projects', 'services', 'skills', 'social_links']
    LOOP
      BEGIN
        EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', tbl);
      EXCEPTION
        WHEN duplicate_object THEN NULL;
      END;
    END LOOP;
  END IF;
END;
$$;

-- ----------------------------------------------------------------------------
-- 8. Initial Seed Data (Authentic Portfolio Defaults)
-- ----------------------------------------------------------------------------
INSERT INTO public.site_settings (singleton_key)
VALUES ('primary')
ON CONFLICT (singleton_key) DO NOTHING;

INSERT INTO public.services (title, description, icon_name, is_published, display_order)
SELECT v.title, v.description, v.icon_name, v.is_published, v.display_order
FROM (
  VALUES
    ('School Website Development', 'Responsive school websites featuring notices, admission inquiries, academic calendars, and gallery sections tailored for educational institutions.', 'graduation-cap', true, 1),
    ('Business Website Development', 'Clean, fast-loading company websites designed to present your services clearly, build customer trust, and capture inquiries.', 'building-2', true, 2),
    ('E-commerce Website Development', 'Practical online storefronts with product catalogs, mobile-friendly browsing, cart workflows, and order inquiry integration.', 'shopping-bag', true, 3),
    ('Android Application Development', 'Focused mobile applications for Android devices built for day-to-day utility, local businesses, and community tools.', 'smartphone', true, 4),
    ('Custom Web Applications', 'Tailored browser-based tools built around your specific workflow—from record keeping to client portals.', 'layout-grid', true, 5),
    ('Admin Dashboard Development', 'Private management panels that let you update content, review inquiries, and organize records without editing code.', 'sliders-horizontal', true, 6),
    ('Supabase Database Integration', 'Structured PostgreSQL databases, user authentication, file storage, and row-level security policies.', 'database', true, 7),
    ('Website Maintenance', 'Ongoing updates, layout adjustments, content changes, and reliability checks to keep your site running smoothly.', 'wrench', true, 8),
    ('AI-Powered Digital Solutions', 'Practical integration of modern AI workflows and smart automation tools to solve everyday business tasks.', 'sparkles', true, 9)
) AS v(title, description, icon_name, is_published, display_order)
WHERE NOT EXISTS (SELECT 1 FROM public.services LIMIT 1);

INSERT INTO public.projects (title, slug, description, category, status, technologies, image_url, live_demo_url, github_url, is_published, display_order)
VALUES
  (
    'Kopila Vidhya Sadan School Website Demo',
    'kopila-vidhya-sadan-school-demo',
    'A responsive school website demonstration showcasing institutional pages, admissions information, notice boards, and mobile-first navigation designed for Nepali schools.',
    'School & Education',
    'Demo',
    ARRAY['HTML5', 'Tailwind CSS', 'JavaScript', 'Responsive Design'],
    'src/assets/images/project_kopila_school_1797055822944.jpg',
    '',
    '',
    true,
    1
  ),
  (
    'Karobar Business Management Application',
    'karobar-business-management-app',
    'A practical business management application concept built to track daily sales, inventory stock, expenses, and customer balances in a clean web interface.',
    'Business App',
    'Concept',
    ARRAY['JavaScript', 'Tailwind CSS', 'Supabase', 'Database Integration'],
    'src/assets/images/project_karobar_app_1797055822739.jpg',
    '',
    '',
    true,
    2
  ),
  (
    'Poultry Management Application',
    'poultry-management-application',
    'A personal project exploring daily flock records, feed consumption tracking, mortality logs, and batch summaries for small and medium poultry farms.',
    'Business App',
    'Personal Project',
    ARRAY['HTML5', 'JavaScript', 'Supabase', 'Responsive Design'],
    'src/assets/images/project_poultry_app_1797055823041.jpg',
    '',
    '',
    true,
    3
  ),
  (
    'Local Business Website',
    'local-business-website-demo',
    'A clean, conversion-oriented website demonstration for local businesses in Nepal featuring service showcases, WhatsApp inquiry links, and location details.',
    'Websites',
    'Demo',
    ARRAY['HTML5', 'CSS3', 'Tailwind CSS', 'JavaScript'],
    '',
    '',
    '',
    true,
    4
  ),
  (
    'Family Safety Application',
    'family-safety-application',
    'An Android-focused personal project concept designed around quick emergency contact alerts, check-in status sharing, and clear single-tap accessibility.',
    'Mobile App',
    'Concept',
    ARRAY['Android Development', 'JavaScript', 'Database Integration'],
    'src/assets/images/project_family_safety_1797055821674.jpg',
    '',
    '',
    true,
    5
  )
ON CONFLICT (slug) DO NOTHING;

INSERT INTO public.skills (name, icon_name, category, is_public, display_order)
VALUES
  ('HTML5', 'file-code-2', 'Frontend', true, 1),
  ('CSS3', 'palette', 'Frontend', true, 2),
  ('JavaScript', 'braces', 'Frontend', true, 3),
  ('Tailwind CSS', 'wind', 'Frontend', true, 4),
  ('Supabase', 'database', 'Backend & Data', true, 5),
  ('GitHub', 'git-branch', 'Workflow', true, 6),
  ('AI-Assisted Development', 'cpu', 'Workflow', true, 7),
  ('Android Development', 'smartphone', 'Mobile', true, 8),
  ('Responsive Design', 'monitor-smartphone', 'Frontend', true, 9),
  ('Database Integration', 'layers', 'Backend & Data', true, 10)
ON CONFLICT (name) DO NOTHING;

INSERT INTO public.social_links (platform, label, url, icon_name, is_public, display_order)
VALUES
  ('WhatsApp', 'WhatsApp', 'https://wa.me/9779800000000', 'message-circle', true, 1),
  ('Email', 'Email', 'mailto:contact@websewanepal.com', 'mail', true, 2),
  ('Facebook', 'Facebook', 'https://facebook.com/', 'facebook', true, 3),
  ('GitHub', 'GitHub', 'https://github.com/', 'github', true, 4),
  ('LinkedIn', 'LinkedIn', 'https://linkedin.com/', 'linkedin', false, 5)
ON CONFLICT (platform) DO NOTHING;

-- ============================================================================
-- OWNER AUTHORIZATION & TRANSFER PROCEDURE (UUID-Based, Email-Independent)
-- ============================================================================
-- Owner access is verified strictly by Supabase Auth user UUID (auth.uid()),
-- so changing your email address or password in Supabase Authentication keeps
-- dashboard login and RLS permissions working automatically.
--
-- A. Initial Owner Setup (Run AFTER creating your owner account in Auth -> Users):
--
-- INSERT INTO public.admin_users (user_id, role)
-- VALUES ('YOUR-AUTH-USER-UUID-HERE', 'owner')
-- ON CONFLICT (role) DO UPDATE
-- SET user_id = EXCLUDED.user_id,
--     email = NULL,
--     updated_at = now();
--
-- B. Transfer Ownership to a Brand-New Auth Account (Different UUID):
--    1. Create the new user in Supabase Dashboard -> Authentication -> Users.
--    2. Copy the new user's User UID (UUID) and run the SQL above with the new UUID.
--    3. Optionally remove the old user from Authentication -> Users.
-- ============================================================================

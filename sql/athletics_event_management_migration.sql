-- Athletics Event Management Migration
-- Adds: lane, timing, heats persistence, finals persistence, qualification linkage.

DO $$ BEGIN
  -- 1) Add lane & timing to athletics_registrations
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'athletics_registrations' AND column_name = 'lane'
  ) THEN
    ALTER TABLE public.athletics_registrations
      ADD COLUMN lane integer;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'athletics_registrations' AND column_name = 'timing'
  ) THEN
    -- numeric allows decimals like 12.45 precisely
    ALTER TABLE public.athletics_registrations
      ADD COLUMN timing numeric;
  END IF;

END $$;

-- 2) Heats table (Heat 1 / Heat 2)
CREATE TABLE IF NOT EXISTS public.athletics_heats (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),

  event_name text NOT NULL,
  division text NOT NULL,
  heat_number integer NOT NULL CHECK (heat_number IN (1,2)),

  -- lane numbers within the event/division (1..8)
  lane integer NOT NULL CHECK (lane BETWEEN 1 AND 8),

  registration_id uuid NOT NULL REFERENCES public.athletics_registrations(id) ON DELETE CASCADE,

  -- For easy validation/queries
  full_name text,
  house text,
  timing numeric,

  created_at timestamptz default now()
);

CREATE INDEX IF NOT EXISTS athletics_heats_event_div_heat_idx
  ON public.athletics_heats (event_name, division, heat_number);

CREATE UNIQUE INDEX IF NOT EXISTS athletics_heats_registration_unique
  ON public.athletics_heats (registration_id);

-- 3) Finals table (top 4 from heat best timings)
CREATE TABLE IF NOT EXISTS public.athletics_finals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),

  event_name text NOT NULL,
  division text NOT NULL,

  -- finals lanes are 1..4
  lane integer NOT NULL CHECK (lane BETWEEN 1 AND 4),

  registration_id uuid NOT NULL REFERENCES public.athletics_registrations(id) ON DELETE CASCADE,

  -- Denormalized for printing/report stability
  full_name text NOT NULL,
  house text NOT NULL,
  timing numeric,

  created_at timestamptz default now()
);

CREATE INDEX IF NOT EXISTS athletics_finals_event_div_idx
  ON public.athletics_finals (event_name, division);

CREATE UNIQUE INDEX IF NOT EXISTS athletics_finals_registration_unique
  ON public.athletics_finals (registration_id);

-- 4) RLS
-- Enable RLS
ALTER TABLE public.athletics_heats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.athletics_finals ENABLE ROW LEVEL SECURITY;

-- Select allowed for admin/faculty/student
CREATE POLICY IF NOT EXISTS "athletics_heats_select" ON public.athletics_heats
FOR SELECT
USING (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role in ('faculty','admin','student')
  )
);

CREATE POLICY IF NOT EXISTS "athletics_finals_select" ON public.athletics_finals
FOR SELECT
USING (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role in ('faculty','admin','student')
  )
);

-- Admin/faculty can manage (insert/update/delete) heats & finals (used by admin actions)
CREATE POLICY IF NOT EXISTS "athletics_heats_admin_write" ON public.athletics_heats
FOR INSERT
WITH CHECK (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role in ('faculty','admin')
  )
);

CREATE POLICY IF NOT EXISTS "athletics_heats_admin_update" ON public.athletics_heats
FOR UPDATE
USING (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role in ('faculty','admin')
  )
);

CREATE POLICY IF NOT EXISTS "athletics_heats_admin_delete" ON public.athletics_heats
FOR DELETE
USING (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role in ('faculty','admin')
  )
);

CREATE POLICY IF NOT EXISTS "athletics_finals_admin_write" ON public.athletics_finals
FOR INSERT
WITH CHECK (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role in ('faculty','admin')
  )
);

CREATE POLICY IF NOT EXISTS "athletics_finals_admin_update" ON public.athletics_finals
FOR UPDATE
USING (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role in ('faculty','admin')
  )
);

CREATE POLICY IF NOT EXISTS "athletics_finals_admin_delete" ON public.athletics_finals
FOR DELETE
USING (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role in ('faculty','admin')
  )
);


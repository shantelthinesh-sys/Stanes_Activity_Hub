-- Athletics Official Registration Sheet Migration
-- Official Registration Sheet Migration
-- Adds Admin-editable fields to both athletics and games registration tables.

DO $$
BEGIN
  -- Update athletics_registrations
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='athletics_registrations' AND column_name='place') THEN
    ALTER TABLE public.athletics_registrations ADD COLUMN place TEXT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='athletics_registrations' AND column_name='performance') THEN
    ALTER TABLE public.athletics_registrations ADD COLUMN performance TEXT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='athletics_registrations' AND column_name='report_date') THEN
    ALTER TABLE public.athletics_registrations ADD COLUMN report_date TEXT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='athletics_registrations' AND column_name='venue') THEN
    ALTER TABLE public.athletics_registrations ADD COLUMN venue TEXT;
  END IF;

  -- Update general registrations (Games)
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='registrations' AND column_name='place') THEN
    ALTER TABLE public.registrations ADD COLUMN place TEXT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='registrations' AND column_name='performance') THEN
    ALTER TABLE public.registrations ADD COLUMN performance TEXT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='registrations' AND column_name='report_date') THEN
    ALTER TABLE public.registrations ADD COLUMN report_date TEXT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='registrations' AND column_name='venue') THEN
    ALTER TABLE public.registrations ADD COLUMN venue TEXT;
  END IF;
END $$;

-- RLS: ensure Admin can update these columns.
-- Existing RLS policy `athletics_update` already allows faculty/admin updates at row-level.
-- We keep it, and rely on column presence.

-- Optional: prevent students from updating place/performance/report_date/venue via RLS.
-- Existing policy `athletics_update` does not allow students.

-- No data migration needed; existing rows will have NULL values for new fields.

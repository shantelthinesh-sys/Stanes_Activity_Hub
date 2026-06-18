-- Adds required Games demographics columns to unified registrations table.
-- These columns are optional for legacy records but required for new inserts.
-- Canonical values are still stored in registrations.form_data; these columns provide fast querying and consistency.

DO $$
BEGIN
  -- date of birth
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name='registrations' AND table_schema='public' AND column_name='date_of_birth'
  ) THEN
    ALTER TABLE public.registrations
      ADD COLUMN date_of_birth text;
  END IF;

  -- gender
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name='registrations' AND table_schema='public' AND column_name='gender'
  ) THEN
    ALTER TABLE public.registrations
      ADD COLUMN gender text;
  END IF;

  -- division
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name='registrations' AND table_schema='public' AND column_name='division'
  ) THEN
    ALTER TABLE public.registrations
      ADD COLUMN division text;
  END IF;
END $$;

-- Optional backfill for existing Games rows.
UPDATE public.registrations r
SET
  date_of_birth = COALESCE(
    r.date_of_birth,
    r.form_data->>'date_of_birth',
    r.form_data->>'dob'
  ),
  gender = COALESCE(r.gender, r.form_data->>'gender'),
  division = COALESCE(r.division, r.form_data->>'division')
WHERE r.module_type = 'Games'
  AND (
    r.date_of_birth IS NULL OR r.gender IS NULL OR r.division IS NULL
  );


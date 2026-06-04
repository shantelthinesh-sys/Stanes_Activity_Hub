-- SQL Migration: Add gender and division columns to athletics_heats table
-- This allows heats to store participant metadata for easier querying

-- Add gender column if it doesn't exist
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'athletics_heats' AND column_name = 'gender'
  ) THEN
    ALTER TABLE athletics_heats ADD COLUMN gender TEXT;
  END IF;
END $$;

-- Add division column if it doesn't exist
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'athletics_heats' AND column_name = 'division'
  ) THEN
    ALTER TABLE athletics_heats ADD COLUMN division TEXT;
  END IF;
END $$;

-- Backfill gender and division from athletics_registrations for existing records
UPDATE athletics_heats h
SET 
  gender = r.gender,
  division = r.division
FROM athletics_registrations r
WHERE h.registration_id = r.id
  AND (h.gender IS NULL OR h.division IS NULL);

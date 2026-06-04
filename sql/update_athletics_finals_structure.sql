-- SQL Migration: Update athletics_finals table structure
-- Adds timing column and updates heat_performance to NUMERIC type

-- Add timing column if it doesn't exist (for finals performance)
DO $$ 
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'athletics_finals' AND column_name = 'timing'
  ) THEN
    ALTER TABLE athletics_finals ADD COLUMN timing NUMERIC;
  END IF;
END $$;

-- Update heat_performance column type from TEXT to NUMERIC if needed
DO $$ 
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'athletics_finals' 
      AND column_name = 'heat_performance'
      AND data_type = 'text'
  ) THEN
    -- Convert existing text values to numeric where possible
    ALTER TABLE athletics_finals 
    ALTER COLUMN heat_performance TYPE NUMERIC 
    USING CASE 
      WHEN heat_performance ~ '^[0-9]+\.?[0-9]*$' 
      THEN heat_performance::NUMERIC 
      ELSE NULL 
    END;
  END IF;
END $$;

-- Remove NOT NULL constraint from heat_qualified_from if it exists
DO $$ 
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'athletics_finals' 
      AND column_name = 'heat_qualified_from'
      AND is_nullable = 'NO'
  ) THEN
    ALTER TABLE athletics_finals 
    ALTER COLUMN heat_qualified_from DROP NOT NULL;
  END IF;
END $$;

-- Drop finals_performance column if it exists (replaced by timing)
DO $$ 
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'athletics_finals' AND column_name = 'finals_performance'
  ) THEN
    -- Migrate data from finals_performance to timing if timing is null
    UPDATE athletics_finals 
    SET timing = CASE 
      WHEN finals_performance ~ '^[0-9]+\.?[0-9]*$' 
      THEN finals_performance::NUMERIC 
      ELSE NULL 
    END
    WHERE timing IS NULL;
    
    -- Drop the old column
    ALTER TABLE athletics_finals DROP COLUMN finals_performance;
  END IF;
END $$;

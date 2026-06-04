-- SQL Migration: Create athletics_finals table for finals round data persistence
-- Stores finalist information, heat qualifications, and finals performances

CREATE TABLE IF NOT EXISTS athletics_finals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  
  -- Event/Division/Gender identification
  event_name TEXT NOT NULL,
  division TEXT NOT NULL,
  gender TEXT,
  
  -- Finalist identification
  registration_id UUID REFERENCES athletics_registrations(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  house TEXT,
  
  -- Heat information
  heat_qualified_from INTEGER, -- 1 or 2
  heat_performance NUMERIC, -- Original time/distance from heat
  
  -- Finals performance
  timing NUMERIC, -- Finals performance (renamed from finals_performance for consistency)
  lane INTEGER, -- Finals lane assignment
  rank INTEGER, -- Finals ranking (1st, 2nd, etc.)
  
  -- Metadata
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for common queries
CREATE INDEX IF NOT EXISTS idx_athletics_finals_event_div
  ON athletics_finals(event_name, division);

CREATE INDEX IF NOT EXISTS idx_athletics_finals_event_div_gender
  ON athletics_finals(event_name, division, gender)
  WHERE gender IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_athletics_finals_registration
  ON athletics_finals(registration_id);

CREATE INDEX IF NOT EXISTS idx_athletics_finals_lane
  ON athletics_finals(lane);

-- Row Level Security (RLS) Policies
-- Admin/Faculty can select all finals records for their assigned events
ALTER TABLE athletics_finals ENABLE ROW LEVEL SECURITY;

-- Allow authenticated admin/faculty to read finals records
CREATE POLICY "Allow admin and faculty to view finals"
  ON athletics_finals
  FOR SELECT
  TO authenticated
  USING (
    -- Check if user has admin or faculty role
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid()
      AND users.role IN ('admin', 'faculty')
    )
  );

-- Allow admin to insert finals records
CREATE POLICY "Allow admin to create finals"
  ON athletics_finals
  FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid()
      AND users.role = 'admin'
    )
  );

-- Allow admin to update finals records
CREATE POLICY "Allow admin to update finals"
  ON athletics_finals
  FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid()
      AND users.role = 'admin'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid()
      AND users.role = 'admin'
    )
  );

-- Allow admin to delete finals records
CREATE POLICY "Allow admin to delete finals"
  ON athletics_finals
  FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE users.id = auth.uid()
      AND users.role = 'admin'
    )
  );

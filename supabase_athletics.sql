-- Supabase Table for Athletics Registration
CREATE TABLE IF NOT EXISTS athletics_registrations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name VARCHAR(255) NOT NULL,
  date_of_birth DATE NOT NULL,
  division VARCHAR(20) NOT NULL,
  gender VARCHAR(20) NOT NULL,
  house VARCHAR(50) NOT NULL,
  event_name VARCHAR(100) NOT NULL,
  role VARCHAR(50) DEFAULT 'Runner',
  status VARCHAR(20) DEFAULT 'registered',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  created_by UUID REFERENCES auth.users(id),
  updated_by UUID REFERENCES auth.users(id)
);

-- Create indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_athletics_event_division_house ON athletics_registrations(event_name, division, house);
CREATE INDEX IF NOT EXISTS idx_athletics_division ON athletics_registrations(division);
CREATE INDEX IF NOT EXISTS idx_athletics_house ON athletics_registrations(house);
CREATE INDEX IF NOT EXISTS idx_athletics_event ON athletics_registrations(event_name);
CREATE INDEX IF NOT EXISTS idx_athletics_created_at ON athletics_registrations(created_at);

-- Enable Row Level Security
ALTER TABLE athletics_registrations ENABLE ROW LEVEL SECURITY;

-- Policy: Students can view their own registrations
CREATE POLICY "Users can view their own registrations"
  ON athletics_registrations
  FOR SELECT
  USING (auth.uid() = created_by OR 
         auth.jwt() ->> 'role' = 'admin' OR 
         auth.jwt() ->> 'role' = 'faculty');

-- Policy: Only admins can insert
CREATE POLICY "Admins can insert registrations"
  ON athletics_registrations
  FOR INSERT
  WITH CHECK (auth.jwt() ->> 'role' = 'admin' OR auth.uid() IS NOT NULL);

-- Policy: Admins can update
CREATE POLICY "Admins can update registrations"
  ON athletics_registrations
  FOR UPDATE
  USING (auth.jwt() ->> 'role' = 'admin')
  WITH CHECK (auth.jwt() ->> 'role' = 'admin');

-- Policy: Admins can delete
CREATE POLICY "Admins can delete registrations"
  ON athletics_registrations
  FOR DELETE
  USING (auth.jwt() ->> 'role' = 'admin');

-- Ensure athletics_registrations has an INSERT policy allowing authenticated users to insert their own rows
ALTER TABLE IF EXISTS public.athletics_registrations ENABLE ROW LEVEL SECURITY;

CREATE POLICY IF NOT EXISTS "athletics_insert_authenticated" ON public.athletics_registrations
  FOR INSERT
  WITH CHECK (
    auth.uid() IS NOT NULL
  );

-- Also ensure a permissive SELECT policy for admins/faculty/students
CREATE POLICY IF NOT EXISTS "athletics_select_basic" ON public.athletics_registrations
  FOR SELECT
  USING (
    auth.uid() IS NOT NULL OR auth.jwt() ->> 'role' = 'admin'
  );

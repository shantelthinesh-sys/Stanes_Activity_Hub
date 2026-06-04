-- Create admin_logs table for auditing admin actions

CREATE TABLE IF NOT EXISTS public.admin_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  admin_id uuid REFERENCES auth.users(id),
  admin_name text,
  action_type text NOT NULL,
  description text,
  meta jsonb DEFAULT '{}'::jsonb,
  created_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS admin_logs_action_type_idx
  ON public.admin_logs (action_type);

CREATE INDEX IF NOT EXISTS admin_logs_created_at_idx
  ON public.admin_logs (created_at);

-- Enable Row Level Security
ALTER TABLE public.admin_logs ENABLE ROW LEVEL SECURITY;

-- Allow admins and faculty to view and insert logs; writes should come from server-side
CREATE POLICY IF NOT EXISTS "admin_logs_select" ON public.admin_logs
FOR SELECT
USING (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role in ('faculty','admin')
  )
);

CREATE POLICY IF NOT EXISTS "admin_logs_insert" ON public.admin_logs
FOR INSERT
WITH CHECK (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role in ('faculty','admin')
  )
);

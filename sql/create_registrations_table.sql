-- Create unified registrations table used by the app
-- Create unified registrations table used by the app
create extension if not exists pgcrypto;

create table if not exists public.registrations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid references public.events(id) on delete cascade,
  student_id uuid references auth.users(id) on delete cascade,
  module_type text,
  event_name text,
  form_data jsonb,
  status text not null default 'Pending',
  created_at timestamptz default now()
);

create index if not exists idx_registrations_student on public.registrations(student_id);
create index if not exists idx_registrations_event on public.registrations(event_id);

-- Recommended RLS: allow students to insert their own registrations
alter table public.registrations enable row level security;
create policy if not exists "registrations_insert_student" on public.registrations
  for insert with check (auth.uid() = student_id);

-- Games registrations table (legacy)
create extension if not exists pgcrypto;

create table if not exists games_registrations (
  id uuid default gen_random_uuid() primary key,
  student_id uuid references auth.users(id),
  sport_type text,
  event_name text,
  form_data jsonb,
  status text default 'Pending',
  created_at timestamptz default now()
);

create index if not exists idx_games_event on games_registrations(event_name);
create index if not exists idx_games_student on games_registrations(student_id);

-- Optional: enable RLS and a permissive insert policy for authenticated students
alter table games_registrations enable row level security;

create policy if not exists "games_insert_auth" on games_registrations
  for insert with check (auth.uid() = student_id);

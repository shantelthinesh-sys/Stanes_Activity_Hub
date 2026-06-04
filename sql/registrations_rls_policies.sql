-- Recommended RLS policies for `registrations` and `athletics_registrations`

-- registrations: allow students to insert their own registrations
alter table public.registrations enable row level security;

create policy if not exists "registrations_insert_student" on public.registrations
  for insert with check (auth.uid() = student_id);

create policy if not exists "registrations_select" on public.registrations
  for select using (
    student_id = auth.uid() or
    exists (select 1 from public.profiles where id = auth.uid() and role in ('faculty','admin'))
  );

-- athletics_registrations: allow students to insert their own entries (legacy)
alter table public.athletics_registrations enable row level security;

create policy if not exists "athletics_insert_student" on public.athletics_registrations
  for insert with check (auth.uid() = created_by or auth.jwt() ->> 'role' = 'admin' or auth.uid() IS NOT NULL);

create policy if not exists "athletics_select" on public.athletics_registrations
  for select using (
    exists (select 1 from public.profiles where id = auth.uid() and role in ('faculty','admin','student'))
  );

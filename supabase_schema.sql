-- ============================================================
-- Stanes Activity Hub — Supabase Schema (v2)
-- Run this in Supabase → SQL Editor → New query
-- ============================================================

-- Drop old tables if re-running
drop table if exists public.registrations cascade;
drop table if exists public.events cascade;
drop table if exists public.profiles cascade;

-- 1. PROFILES
create table public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  full_name   text not null,
  role        text not null check (role in ('student','faculty','admin')),
  class_dept  text,
  mobile      text,          -- mobile number (faculty/admin)
  house       text,          -- students only
  created_at  timestamptz default now()
);

-- 2. EVENTS
create table public.events (
  id          uuid primary key default gen_random_uuid(),
  title       text not null,
  description text,
  event_date  text not null,
  category    text not null,
  created_by  uuid references auth.users(id) on delete set null,
  created_at  timestamptz default now()
);

-- 3. REGISTRATIONS
create table public.registrations (
  id          uuid primary key default gen_random_uuid(),
  event_id    uuid references public.events(id) on delete cascade,
  student_id  uuid references auth.users(id) on delete cascade,
  status      text not null default 'Pending' check (status in ('Pending','Approved','Rejected')),
  created_at  timestamptz default now(),
  unique(event_id, student_id)
);

-- 4. ATHLETICS REGISTRATIONS
-- Business rule: only 2 students per house per division can register for each event.
create table public.athletics_registrations (
  id              uuid primary key default gen_random_uuid(),
  full_name       text not null,
  date_of_birth   date not null,
  division        text not null,
  gender          text not null,
  house           text not null,
  event_name      text not null,
  role            text not null default 'student',
  created_at      timestamptz default now()
);

create index athletics_registrations_event_div_house_idx
  on public.athletics_registrations (event_name, division, house);

-- 5. ANNOUNCEMENTS & DOCUMENTS
create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,

  -- Display grouping
  category text not null,

  -- Audience targeting
  audience_type text not null,
  audience_value text,

  -- Attachment stored in Supabase Storage
  attachment_url text,
  attachment_type text,

  uploaded_by uuid references auth.users(id) on delete set null,
  created_at timestamptz default now(),
  is_published boolean not null default false
);

create index if not exists announcements_category_published_idx
  on public.announcements (category, is_published, created_at desc);

create index if not exists announcements_audience_type_idx
  on public.announcements (audience_type);


-- ── RLS ───────────────────────────────────────────────────────────────────────
alter table public.profiles      enable row level security;
alter table public.events         enable row level security;
alter table public.registrations  enable row level security;
alter table public.athletics_registrations enable row level security;
alter table public.announcements enable row level security;



create policy "profiles_select" on public.profiles for select using (true);
create policy "profiles_insert" on public.profiles for insert with check (auth.uid() = id);
create policy "profiles_update" on public.profiles for update using (auth.uid() = id);

create policy "events_select"  on public.events for select using (true);
create policy "events_insert"  on public.events for insert with check (
  exists (select 1 from public.profiles where id = auth.uid() and role in ('admin','faculty'))
);
create policy "events_delete"  on public.events for delete using (
  exists (select 1 from public.profiles where id = auth.uid() and role in ('admin','faculty'))
);

create policy "reg_select" on public.registrations for select using (
  student_id = auth.uid() or
  exists (select 1 from public.profiles where id = auth.uid() and role in ('faculty','admin'))
);
create policy "reg_insert" on public.registrations for insert with check (auth.uid() = student_id);
create policy "reg_update" on public.registrations for update using (
  exists (select 1 from public.profiles where id = auth.uid() and role in ('faculty','admin'))
);

-- ── ATHLETICS_REGISTRATIONS RLS ─────────────────────────────────────────────
create policy "athletics_select" on public.athletics_registrations for select using (
  exists (select 1 from public.profiles where id = auth.uid() and role in ('faculty','admin','student'))
);

create policy "athletics_insert" on public.athletics_registrations for insert with check (
  exists (select 1 from public.profiles where id = auth.uid() and role = 'student')
);

create policy "athletics_update" on public.athletics_registrations for update using (
  exists (select 1 from public.profiles where id = auth.uid() and role in ('faculty','admin'))
);

create policy "athletics_delete" on public.athletics_registrations for delete using (
  exists (select 1 from public.profiles where id = auth.uid() and role = 'admin')
);


-- ── Trigger: auto-create profile on signup ────────────────────────────────────
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer as $$
begin
  insert into public.profiles (id, full_name, role, class_dept, mobile, house)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    coalesce(new.raw_user_meta_data->>'role', 'student'),
    new.raw_user_meta_data->>'class_dept',
    new.raw_user_meta_data->>'mobile',
    new.raw_user_meta_data->>'house'
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

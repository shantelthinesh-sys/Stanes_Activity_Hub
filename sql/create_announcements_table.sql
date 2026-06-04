-- ============================================================
-- Stanes Activity Hub — Announcements & Documents module
-- ============================================================

-- Table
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

-- RLS
alter table public.announcements enable row level security;

-- Admin/faculty can select/update/insert/delete
create policy "announcements_admin_all" on public.announcements
  for all
  using (
    exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('admin','faculty'))
  )
  with check (
    exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('admin','faculty'))
  );

-- Students can select only published announcements
-- and only those matching their audience.
--
-- audience_type supported:
--  - all_students: shown to everyone
--  - department: audience_value = class_dept from profiles
--  - year: audience_value = class_dept-year (not enforced in UI) OR store full string
--  - class: audience_value = class from profiles (if provided) 
--  - division: audience_value = division (if provided)
--  - division_department (optional): treat same as division
--
-- Since current profiles table has (class_dept, mobile, house), we map:
--  - Specific Department -> class_dept
--  - Others -> audience_value compared against audience_value fields in profiles if they exist.
--
-- If fields are missing, mismatch will simply hide the announcement.
create policy "announcements_student_select" on public.announcements
  for select
  using (
    is_published = true
    and (
      audience_type = 'all_students'
      or (
        audience_type = 'department'
        and exists (
          select 1 from public.profiles p
          where p.id = auth.uid()
            and coalesce(p.class_dept,'') = coalesce(announcements.audience_value,'')
        )
      )
      or (
        audience_type = 'year'
        and exists (
          select 1 from public.profiles p
          where p.id = auth.uid()
            and coalesce(p.class_dept,'') = coalesce(announcements.audience_value,'')
        )
      )
      or (
        audience_type = 'class'
        and exists (
          select 1 from public.profiles p
          where p.id = auth.uid()
            and coalesce(p.class_dept,'') = coalesce(announcements.audience_value,'')
        )
      )
      or (
        audience_type = 'division'
        and exists (
          select 1 from public.profiles p
          where p.id = auth.uid()
            and coalesce(p.class_dept,'') = coalesce(announcements.audience_value,'')
        )
      )
    )
  );


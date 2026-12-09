-- Nena Saviya: repair student profile read/create/update permissions
-- Run this file in Supabase SQL Editor for the existing project.
-- Students can read and edit ONLY their own profile. They cannot change roles.

create sequence if not exists public.student_code_seq start 100001;
alter table public.profiles
  add column if not exists student_code text unique
    default ('NS-' || lpad(nextval('public.student_code_seq')::text, 6, '0')),
  add column if not exists age integer check (age between 5 and 100),
  add column if not exists education_level text check (education_level in ('OL','AL')),
  add column if not exists grade text,
  add column if not exists preferred_subjects text[] not null default '{}',
  add column if not exists interests text,
  add column if not exists updated_at timestamptz not null default now();

alter table public.profiles enable row level security;

grant select, insert, update on table public.profiles to authenticated;
grant usage, select on sequence public.student_code_seq to authenticated;

drop policy if exists "Read own profile or admin" on public.profiles;
create policy "Read own profile or admin" on public.profiles
for select to authenticated
using (id = (select auth.uid()) or (select public.is_admin()));

drop policy if exists "Update own profile or admin" on public.profiles;
create policy "Update own profile or admin" on public.profiles
for update to authenticated
using (id = (select auth.uid()) or (select public.is_admin()))
with check (
  (id = (select auth.uid()) and role = 'student')
  or (select public.is_admin())
);

drop policy if exists "Insert own student profile" on public.profiles;
create policy "Insert own student profile" on public.profiles
for insert to authenticated
with check (id = (select auth.uid()) and role = 'student');

-- Backfill profiles for existing Auth users that do not yet have a profile row.
insert into public.profiles (id, full_name, role)
select u.id, coalesce(u.raw_user_meta_data ->> 'full_name',''), 'student'
from auth.users u
where not exists (select 1 from public.profiles p where p.id = u.id)
on conflict (id) do nothing;

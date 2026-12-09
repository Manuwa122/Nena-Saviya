-- Nena Saviya student profile extension
-- Run this AFTER supabase/schema.sql in Supabase SQL Editor.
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

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles
    (id, full_name, age, education_level, grade, preferred_subjects, interests)
  values
    (
      new.id,
      new.raw_user_meta_data ->> 'full_name',
      nullif(new.raw_user_meta_data ->> 'age','')::integer,
      nullif(new.raw_user_meta_data ->> 'education_level',''),
      nullif(new.raw_user_meta_data ->> 'grade',''),
      coalesce(
        array(select jsonb_array_elements_text(
          coalesce(new.raw_user_meta_data -> 'preferred_subjects','[]'::jsonb)
        )),
        '{}'
      ),
      new.raw_user_meta_data ->> 'interests'
    )
  on conflict (id) do update set
    full_name = excluded.full_name,
    age = excluded.age,
    education_level = excluded.education_level,
    grade = excluded.grade,
    preferred_subjects = excluded.preferred_subjects,
    interests = excluded.interests,
    updated_at = now();
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

drop policy if exists "Update own profile or admin" on public.profiles;
create policy "Update own profile or admin" on public.profiles
for update to authenticated
using (id = (select auth.uid()) or (select public.is_admin()))
with check (
  (id = (select auth.uid()) and role = 'student')
  or (select public.is_admin())
);


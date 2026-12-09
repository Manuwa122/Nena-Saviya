-- Nena Saviya: permissions repair for profiles, student data and teacher content
-- Run once in Supabase SQL Editor AFTER schema.sql, profile_upgrade.sql and teacher_portal.sql.
-- This grants API roles the SQL privileges; RLS policies still decide which rows each user can access.

grant usage on schema public to anon, authenticated;
grant select on public.profiles to authenticated;
grant update (full_name, age, education_level, grade, preferred_subjects, interests, updated_at)
  on public.profiles to authenticated;

grant select on public.subjects, public.lessons, public.resources, public.quizzes, public.questions
  to anon, authenticated;
grant insert, update, delete on public.subjects, public.lessons, public.resources, public.quizzes, public.questions
  to authenticated;

grant select, insert, update on public.teacher_applications to authenticated;
grant select, insert on public.quiz_attempts to authenticated;
grant select, insert, update, delete on public.student_progress to authenticated;

grant usage, select on all sequences in schema public to authenticated;

-- Reassert own-profile update policy while preventing users from changing role or IDs.
drop policy if exists "Update own profile or admin" on public.profiles;
create policy "Update own profile or admin" on public.profiles
for update to authenticated
using (id = (select auth.uid()) or (select public.is_admin()))
with check (
  (id = (select auth.uid()) and role = 'student')
  or (select public.is_admin())
);

-- Teacher applications: applicants may submit and read only their own application.
-- Admin review remains controlled by the existing RLS policies.

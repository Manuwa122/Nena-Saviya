-- Nena Saviya: automatic approval for volunteer teachers
-- Run in Supabase SQL Editor after schema.sql, profile_upgrade.sql and teacher_portal.sql.
-- SECURITY: this auto-approves TEACHER applications only. It never grants admin/owner access.

create or replace function public.auto_approve_teacher_application()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.profiles
     set role = 'teacher',
         full_name = coalesce(nullif(new.full_name, ''), full_name),
         updated_at = now()
   where id = new.user_id;

  new.status := 'approved';
  return new;
end;
$$;

drop trigger if exists auto_approve_teacher_application_trigger
  on public.teacher_applications;
create trigger auto_approve_teacher_application_trigger
before insert on public.teacher_applications
for each row execute function public.auto_approve_teacher_application();

-- Also activate existing pending volunteer-teacher applications.
update public.profiles p
   set role = 'teacher',
       updated_at = now()
  from public.teacher_applications a
 where a.user_id = p.id
   and a.status = 'pending'
   and p.role = 'student';

update public.teacher_applications
   set status = 'approved'
 where status = 'pending';

-- Do not add any public policy that lets a user set their own role.

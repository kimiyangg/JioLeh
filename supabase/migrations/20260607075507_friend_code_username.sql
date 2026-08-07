-- Creates the profile row on sign up, with a random 8-character username
-- unless the user chose one themselves.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
as $$
declare
  letters text := 'abcdefghijklmnopqrstuvwxyz0123456789';
  code    text;
  i       int;
begin
  loop
    code := '';
    for i in 1..8 loop
      code := code || substr(letters, floor(random() * length(letters))::int + 1, 1);
    end loop;

    begin
      insert into public.profiles (id, username, display_name)
      values (
        new.id,
        coalesce(new.raw_user_meta_data->>'username', code),
        new.raw_user_meta_data->>'display_name'
      );
      return new;

    exception when unique_violation then
      -- A user-chosen username that clashes is an error; a generated one
      -- just gets retried.
      if new.raw_user_meta_data->>'username' is not null then
        raise;
      end if;
    end;
  end loop;
end;
$$;


drop policy "Users can view own profile" on "public"."profiles";


create policy "Authenticated users can view all profiles"
  on "public"."profiles"
  as permissive
  for select
  to authenticated
using (true);

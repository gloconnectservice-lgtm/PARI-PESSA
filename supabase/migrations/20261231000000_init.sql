create extension if not exists supabase_vault;
create table public.user_keys(user_id uuid references auth.users on delete cascade, kind text check (kind in ('odds','ai','football')), secret_id uuid not null, primary key(user_id,kind));
create table public.usage(user_id uuid references auth.users on delete cascade, day date default current_date, n int not null default 1, primary key(user_id,day));
create table public.cache(user_id uuid references auth.users on delete cascade, key text, body jsonb not null, at timestamptz not null default now(), primary key(user_id,key));
alter table public.user_keys enable row level security;
alter table public.usage enable row level security;
alter table public.cache enable row level security;

create function public.set_key(p_user uuid, p_kind text, p_value text) returns void language plpgsql security definer set search_path = '' as $$
declare sid uuid;
begin
  select secret_id into sid from public.user_keys where user_id = p_user and kind = p_kind;
  if sid is null then
    sid := vault.create_secret(p_value);
    insert into public.user_keys values (p_user, p_kind, sid);
  else
    perform vault.update_secret(sid, p_value);
  end if;
end $$;

create function public.get_keys(p_user uuid) returns jsonb language sql security definer set search_path = '' as $$
  select coalesce(jsonb_object_agg(k.kind, s.decrypted_secret), '{}'::jsonb)
  from public.user_keys k join vault.decrypted_secrets s on s.id = k.secret_id where k.user_id = p_user
$$;

create function public.hit(p_user uuid, p_limit int) returns boolean language sql security definer set search_path = '' as $$
  insert into public.usage as u (user_id) values (p_user)
  on conflict (user_id, day) do update set n = u.n + 1
  returning n <= p_limit
$$;

revoke execute on function public.set_key(uuid,text,text), public.get_keys(uuid), public.hit(uuid,int) from public, anon, authenticated;
grant execute on function public.set_key(uuid,text,text), public.get_keys(uuid), public.hit(uuid,int) to service_role;

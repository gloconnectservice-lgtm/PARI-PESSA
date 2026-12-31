grant select, insert, update, delete on public.cache to service_role;

create function public.delete_keys(p_user uuid) returns void language sql security definer set search_path = '' as $$
  delete from vault.secrets where id in (select secret_id from public.user_keys where user_id = p_user)
$$;
revoke execute on function public.delete_keys(uuid) from public, anon, authenticated;
grant execute on function public.delete_keys(uuid) to service_role;

-- Execute em um projeto Supabase novo. Mestre: crie usuário em Authentication e insira seu UUID abaixo.
create table public.masters(user_id uuid primary key references auth.users(id));
create table public.campaigns(id uuid primary key default gen_random_uuid(), name text not null, owner uuid not null default auth.uid() references auth.users(id), invite uuid not null default gen_random_uuid());
create table public.members(campaign uuid references public.campaigns on delete cascade, user_id uuid references auth.users on delete cascade, primary key(campaign,user_id));
create table public.characters(id uuid primary key default gen_random_uuid(), campaign uuid not null references public.campaigns on delete cascade, owner uuid references auth.users, claim uuid default gen_random_uuid(), data jsonb not null, updated_at timestamptz default now());
alter table public.masters enable row level security; alter table public.campaigns enable row level security; alter table public.members enable row level security; alter table public.characters enable row level security;
create function public.is_master(c uuid) returns boolean language sql stable security definer set search_path='' as $$select exists(select 1 from public.campaigns where id=c and owner=auth.uid())$$;
create function public.is_member(c uuid) returns boolean language sql stable security definer set search_path='' as $$select exists(select 1 from public.members where campaign=c and user_id=auth.uid())$$;
create policy own_master on public.masters for select to authenticated using(user_id=auth.uid());
create policy campaign_read on public.campaigns for select to authenticated using(owner=auth.uid() or public.is_member(id));
create policy campaign_create on public.campaigns for insert to authenticated with check(owner=auth.uid() and exists(select 1 from public.masters where user_id=auth.uid()));
create policy member_read on public.members for select to authenticated using(user_id=auth.uid() or public.is_master(campaign));
create policy character_read on public.characters for select to authenticated using(owner=auth.uid() or public.is_master(campaign));
create policy character_master on public.characters for all to authenticated using(public.is_master(campaign)) with check(public.is_master(campaign));
create policy character_create on public.characters for insert to authenticated with check(owner=auth.uid() and public.is_member(campaign) and data->>'level'='1' and data->>'ei'='1' and data->>'exp'='0');
create policy character_player on public.characters for update to authenticated using(owner=auth.uid()) with check(owner=auth.uid());
create function public.guard_character() returns trigger language plpgsql set search_path='' as $$ begin
if public.is_master(old.campaign) then return new; end if;
if new.owner is distinct from old.owner or new.campaign is distinct from old.campaign or new.claim is distinct from old.claim or new.id is distinct from old.id then raise exception 'Acesso negado'; end if;
if (new.data - array['lostPV','lostPE','gear','story','token','tx','ty','zoom','rotation','flip','exp']) is distinct from (old.data - array['lostPV','lostPE','gear','story','token','tx','ty','zoom','rotation','flip','exp']) then raise exception 'Campos reservados ao mestre'; end if;
if (new.data->>'exp')::int < (old.data->>'exp')::int then raise exception 'Exposição não pode diminuir'; end if;
new.updated_at=now(); return new; end $$;
create trigger guard_character before update on public.characters for each row execute function public.guard_character();
create function public.join_campaign(code uuid) returns uuid language plpgsql security definer set search_path='' as $$declare c uuid; begin if auth.uid() is null then raise exception 'Autenticação necessária'; end if; select id into c from public.campaigns where invite=code; if c is null then raise exception 'Convite inválido'; end if; insert into public.members values(c,auth.uid()) on conflict do nothing; return c; end $$;
-- Atribuição de ficha pré-criada por convite individual de alta entropia.
create function public.claim_character(code uuid) returns uuid language plpgsql security definer set search_path='' as $$declare r public.characters; begin if auth.uid() is null then raise exception 'Autenticação necessária'; end if; select * into r from public.characters where claim=code and owner is null for update; if not found or not public.is_member(r.campaign) then raise exception 'Convite inválido'; end if; -- bypass do trigger apenas nesta transação via função proprietária separada não é necessário: trigger reconhece abaixo o contexto de execução
update public.characters set owner=auth.uid(),claim=null where id=r.id; return r.id; end $$;
-- Permite a atribuição somente pela função SECURITY DEFINER (não pelo papel authenticated).
create or replace function public.guard_character() returns trigger language plpgsql set search_path='' as $$ begin
if current_user not in ('authenticated','anon') or public.is_master(old.campaign) then return new; end if;
if new.owner is distinct from old.owner or new.campaign is distinct from old.campaign or new.claim is distinct from old.claim or new.id is distinct from old.id then raise exception 'Acesso negado'; end if;
if (new.data - array['lostPV','lostPE','gear','story','token','tx','ty','zoom','rotation','flip','exp']) is distinct from (old.data - array['lostPV','lostPE','gear','story','token','tx','ty','zoom','rotation','flip','exp']) then raise exception 'Campos reservados ao mestre'; end if;
if (new.data->>'exp')::int < (old.data->>'exp')::int then raise exception 'Exposição não pode diminuir'; end if; new.updated_at=now(); return new; end $$;
revoke execute on function public.join_campaign(uuid),public.claim_character(uuid) from public,anon;
grant execute on function public.join_campaign(uuid),public.claim_character(uuid) to authenticated;
-- insert into public.masters values ('UUID-DO-MESTRE');

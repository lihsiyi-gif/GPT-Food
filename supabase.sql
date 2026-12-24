-- GPT-Food v0.1 database schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.households (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  invite_code text not null unique default upper(substr(encode(gen_random_bytes(8),'hex'),1,8)),
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);
create table if not exists public.household_members (
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','member')),
  joined_at timestamptz not null default now(),
  primary key(household_id,user_id)
);
create table if not exists public.foods (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  name text not null,
  category text not null default '其他',
  unit text not null default '个',
  location text not null default '冰箱冷藏室',
  note text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create table if not exists public.stock_batches (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  food_id uuid not null references public.foods(id) on delete cascade,
  quantity numeric(12,2) not null default 0 check(quantity>=0),
  purchase_date date not null default current_date,
  expiry_date date,
  unit_cost numeric(12,2),
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create table if not exists public.stock_transactions (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  food_id uuid not null references public.foods(id) on delete cascade,
  batch_id uuid references public.stock_batches(id) on delete set null,
  type text not null check(type in ('in','out','adjust')),
  quantity numeric(12,2) not null check(quantity>0),
  unit_cost numeric(12,2),
  note text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create index if not exists idx_foods_household on public.foods(household_id);
create index if not exists idx_batches_household_expiry on public.stock_batches(household_id,expiry_date);
create index if not exists idx_transactions_household_date on public.stock_transactions(household_id,created_at desc);

create or replace function public.is_household_member(hid uuid)
returns boolean language sql security definer stable set search_path=public
as $$ select exists(select 1 from public.household_members m where m.household_id=hid and m.user_id=auth.uid()); $$;

create or replace function public.create_household(p_name text)
returns public.households language plpgsql security definer set search_path=public
as $$ declare h public.households; begin
  if auth.uid() is null then raise exception '请先登录'; end if;
  insert into public.households(name,created_by) values(trim(p_name),auth.uid()) returning * into h;
  insert into public.household_members(household_id,user_id,role) values(h.id,auth.uid(),'owner');
  return h;
end; $$;

create or replace function public.join_household(p_invite_code text)
returns public.households language plpgsql security definer set search_path=public
as $$ declare h public.households; begin
  if auth.uid() is null then raise exception '请先登录'; end if;
  select * into h from public.households where invite_code=upper(trim(p_invite_code));
  if h.id is null then raise exception '邀请码无效，请检查后重试'; end if;
  insert into public.household_members(household_id,user_id,role) values(h.id,auth.uid(),'member') on conflict do nothing;
  return h;
end; $$;
grant execute on function public.create_household(text) to authenticated;
grant execute on function public.join_household(text) to authenticated;
grant execute on function public.is_household_member(uuid) to authenticated;

alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.foods enable row level security;
alter table public.stock_batches enable row level security;
alter table public.stock_transactions enable row level security;

drop policy if exists "households read by members" on public.households;
create policy "households read by members" on public.households for select to authenticated using(public.is_household_member(id));
drop policy if exists "members read household roster" on public.household_members;
create policy "members read household roster" on public.household_members for select to authenticated using(public.is_household_member(household_id));

drop policy if exists "foods household access" on public.foods;
create policy "foods household access" on public.foods for all to authenticated using(public.is_household_member(household_id)) with check(public.is_household_member(household_id));
drop policy if exists "batches household access" on public.stock_batches;
create policy "batches household access" on public.stock_batches for all to authenticated using(public.is_household_member(household_id)) with check(public.is_household_member(household_id));
drop policy if exists "transactions household access" on public.stock_transactions;
create policy "transactions household access" on public.stock_transactions for all to authenticated using(public.is_household_member(household_id)) with check(public.is_household_member(household_id));

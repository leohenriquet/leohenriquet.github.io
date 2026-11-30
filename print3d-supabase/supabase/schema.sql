-- Execute no SQL Editor do Supabase como administrador.
create extension if not exists pgcrypto;

create table if not exists public.workspaces (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz not null default now()
);
create table if not exists public.workspace_members (
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','member')),
  created_at timestamptz not null default now(),
  primary key (workspace_id,user_id)
);
create or replace function public.is_workspace_member(target_workspace uuid)
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.workspace_members m where m.workspace_id=target_workspace and m.user_id=auth.uid()); $$;
revoke all on function public.is_workspace_member(uuid) from public;
grant execute on function public.is_workspace_member(uuid) to authenticated;

create table if not exists public.settings (
  workspace_id uuid primary key references public.workspaces(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);
create table if not exists public.materials (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  name text not null,
  brand text,
  material_type text not null default 'PLA',
  color text,
  spool_weight_g numeric(12,2) not null check(spool_weight_g>0),
  purchase_price numeric(12,2) not null default 0 check(purchase_price>=0),
  shipping_cost numeric(12,2) not null default 0 check(shipping_cost>=0),
  notes text,
  active boolean not null default true,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create index if not exists materials_workspace_idx on public.materials(workspace_id,active);
create table if not exists public.quotes (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references public.workspaces(id) on delete cascade,
  quote_number text not null,
  customer_name text not null,
  customer_contact text,
  product_name text not null,
  quantity integer not null check(quantity>0),
  material_name text,
  material_snapshot jsonb,
  inputs jsonb not null default '{}'::jsonb,
  cost_breakdown jsonb not null default '{}'::jsonb,
  cost_total numeric(12,2) not null default 0,
  sale_total numeric(12,2) not null default 0,
  profit numeric(12,2) not null default 0,
  status text not null default 'Orçado',
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  unique(workspace_id,quote_number)
);
create index if not exists quotes_workspace_date_idx on public.quotes(workspace_id,created_at desc);

alter table public.workspaces enable row level security;
alter table public.workspace_members enable row level security;
alter table public.settings enable row level security;
alter table public.materials enable row level security;
alter table public.quotes enable row level security;

-- Workspace e membership: membro só enxerga sua organização e os membros dela.
create policy "members can view own workspace" on public.workspaces for select to authenticated using(public.is_workspace_member(id));
create policy "members can view workspace membership" on public.workspace_members for select to authenticated using(public.is_workspace_member(workspace_id));
create policy "members manage settings" on public.settings for all to authenticated using(public.is_workspace_member(workspace_id)) with check(public.is_workspace_member(workspace_id));
create policy "members manage materials" on public.materials for all to authenticated using(public.is_workspace_member(workspace_id)) with check(public.is_workspace_member(workspace_id));
create policy "members manage quotes" on public.quotes for all to authenticated using(public.is_workspace_member(workspace_id)) with check(public.is_workspace_member(workspace_id));

-- Bootstrap: após criar usuários em Authentication > Users, substitua os UUIDs abaixo
-- e execute este bloco uma única vez. Adicione o segundo usuário como membro.
-- insert into public.workspaces(name) values ('Linus Store') returning id;
-- insert into public.workspace_members(workspace_id,user_id,role)
-- values ('UUID_DO_WORKSPACE','UUID_DO_PRIMEIRO_USUARIO','owner'),
--        ('UUID_DO_WORKSPACE','UUID_DO_SEGUNDO_USUARIO','member');
-- insert into public.settings(workspace_id,data) values ('UUID_DO_WORKSPACE','{}'::jsonb);

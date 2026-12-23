-- REVENDEURS 2.0 — Schéma Supabase (Tables, RLS de base & Storage)

create table if not exists public.profiles (
  id uuid references auth.users on delete cascade primary key,
  name text not null,
  phone text unique not null,
  role text not null default 'client' check (role in ('client', 'reseller', 'admin')),
  created_at timestamptz default now()
);

create table if not exists public.offers (
  id bigserial primary key,
  name text not null,
  price integer not null,
  commission integer not null default 0,
  description text,
  status text not null default 'open' check (status in ('open', 'closed')),
  created_at timestamptz default now()
);

insert into public.offers (name, price, commission, description, status)
select * from (values
  ('Forfait Moov 500F', 500, 200, 'Recharge rapide Moov', 'open'),
  ('Forfait Moov 1000F', 1000, 400, 'Offre populaire', 'open'),
  ('Forfait Moov 2000F', 2000, 600, 'Bonus data inclus', 'open'),
  ('Forfait Moov 4000F', 4000, 1000, 'Pack Maxi', 'open')
) as v(name, price, commission, description, status)
where not exists (select 1 from public.offers);

create table if not exists public.shops (
  id uuid default gen_random_uuid() primary key,
  owner_id uuid references public.profiles(id) on delete set null,
  owner_phone text not null,
  name text not null,
  logo_url text,
  certified boolean default false,
  locked boolean default false,
  tax_paid boolean default false,
  tax_due_at timestamptz default (now() + interval '14 days'),
  payment_info text not null,
  announcement text default 'Ouvert tous les jours.',
  rating numeric(2,1) default 5.0,
  created_at timestamptz default now()
);

create table if not exists public.orders (
  id uuid default gen_random_uuid() primary key,
  offer_id bigint references public.offers(id),
  offer_name text not null,
  price integer not null,
  client_id uuid references public.profiles(id) on delete set null,
  client_name text not null,
  moov_number text not null,
  contact_whatsapp text not null,
  shop_id uuid references public.shops(id) on delete set null,
  source text not null check (source in ('public', 'shop')),
  proof_url text,
  status text not null default 'EN ATTENTE' check (status in ('EN ATTENTE', 'TRANSMISE ADMIN', 'VALIDÉE', 'REFUSÉE')),
  created_at timestamptz default now()
);

create table if not exists public.shop_comments (
  id bigserial primary key,
  shop_id uuid references public.shops(id) on delete cascade,
  author_name text not null,
  text text not null,
  stars integer check (stars between 1 and 5) default 5,
  created_at timestamptz default now()
);

create table if not exists public.group_messages (
  id bigserial primary key,
  sender_id uuid references public.profiles(id) on delete set null,
  sender_name text not null,
  text text,
  image_url text,
  created_at timestamptz default now()
);

create table if not exists public.settings (
  key text primary key,
  value jsonb not null
);

insert into public.settings (key, value) values
  ('hours', '{"open":"07:00","close":"22:00","isOpen":true}'::jsonb),
  ('group_info', '{"name":"Groupe Privé Revendeurs 2.0","logo":""}'::jsonb)
on conflict (key) do nothing;

insert into storage.buckets (id, name, public) values
  ('proofs', 'proofs', true),
  ('logos', 'logos', true),
  ('group-media', 'group-media', true)
on conflict (id) do nothing;

-- Activation RLS (accès public/anonyme contrôlé pour démarrage rapide ; à durcir en prod)
alter table public.offers enable row level security;
alter table public.shops enable row level security;
alter table public.orders enable row level security;
alter table public.shop_comments enable row level security;
alter table public.group_messages enable row level security;
alter table public.settings enable row level security;

drop policy if exists "public_all_offers" on public.offers;
create policy "public_all_offers" on public.offers for all using (true) with check (true);

drop policy if exists "public_all_shops" on public.shops;
create policy "public_all_shops" on public.shops for all using (true) with check (true);

drop policy if exists "public_all_orders" on public.orders;
create policy "public_all_orders" on public.orders for all using (true) with check (true);

drop policy if exists "public_all_comments" on public.shop_comments;
create policy "public_all_comments" on public.shop_comments for all using (true) with check (true);

drop policy if exists "public_all_group_messages" on public.group_messages;
create policy "public_all_group_messages" on public.group_messages for all using (true) with check (true);

drop policy if exists "public_all_settings" on public.settings;
create policy "public_all_settings" on public.settings for all using (true) with check (true);

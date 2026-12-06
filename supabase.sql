-- Obroki in nakupi: shema za Supabase (prilepi v SQL Editor in klikni Run)
-- Vse tabele so ločene po "gospodinjstvu" (household = SHA-256 koda gospodinjstva).

create table if not exists public.ingredients (
  household  text not null,
  id         text not null,
  name       text not null,
  unit       text not null default 'g',
  cat        text not null default 'Ostalo',
  created_at timestamptz not null default now(),
  primary key (household, id)
);

create table if not exists public.recipes (
  household  text not null,
  id         text not null,
  name       text not null,
  steps      text not null default '',
  servings   int  not null default 2,
  items      jsonb not null default '[]'::jsonb,   -- [{ "ing": "<id sestavine>", "qty": 200 }]
  created_at timestamptz not null default now(),
  primary key (household, id)
);

create table if not exists public.plan_slots (
  household  text not null,
  slot       text not null,                         -- npr. "0l" = ponedeljek kosilo, "4v" = petek večerja
  recipe_id  text not null,
  persons    int,
  created_at timestamptz not null default now(),
  primary key (household, slot)
);

create table if not exists public.shopping_items (
  household  text not null,
  id         text not null,
  name       text not null,
  unit       text,
  cat        text,
  qty        numeric,
  done       boolean not null default false,
  auto       boolean not null default false,
  key        text,
  created_at timestamptz not null default now(),
  primary key (household, id)
);

-- Koda gospodinjstva (že zgoščena) pride z vsako zahtevo v glavi x-household.
create or replace function public.household_hash()
returns text language sql stable as $$
  select coalesce(nullif(current_setting('request.headers', true), '')::json ->> 'x-household', '')
$$;

-- Varnost na ravni vrstic: vsak vidi in ureja samo vrstice svoje kode.
do $$
declare t text;
begin
  foreach t in array array['ingredients','recipes','plan_slots','shopping_items'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists "household access" on public.%I', t);
    execute format(
      'create policy "household access" on public.%I for all to anon, authenticated
         using (household = public.household_hash() and length(household) = 64)
         with check (household = public.household_hash() and length(household) = 64)', t);
    execute format('grant select, insert, update, delete on public.%I to anon, authenticated', t);
  end loop;
end $$;

-- Realtime: aplikacija uporablja Realtime Broadcast (kanal, imenovan po kodi),
-- zato v SQL-u ni treba dodajati tabel v publikacijo. Podatki se ob obvestilu
-- osvežijo prek zaščitenih (RLS) poizvedb.

-- =====================================================
-- Relax KG — настройка базы Supabase
-- Вставьте весь текст в SQL Editor и нажмите Run.
-- Можно запускать повторно — ничего не сломается.
-- =====================================================

-- 1. Товары
create table if not exists public.products (
  id             text primary key default gen_random_uuid()::text,
  cat            text not null check (cat in ('men','women','couple')),
  name           text not null,
  name_ky        text not null default '',
  description    text not null default '',
  description_ky text not null default '',
  price          integer not null default 0,
  old_price      integer not null default 0,
  badge          text not null default '',
  stock          boolean not null default true,
  img            text not null default '',
  shape          text not null default 'heart',
  hue            integer not null default 280,
  pop            integer not null default 0,
  created_at     timestamptz not null default now()
);

-- 2. Настройки магазина (одна строка)
create table if not exists public.settings (
  id         int primary key default 1 check (id = 1),
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
insert into public.settings (id, data) values (1, '{}'::jsonb) on conflict (id) do nothing;

-- 3. Доступ: смотреть могут все, менять — только вошедший админ
alter table public.products enable row level security;
alter table public.settings enable row level security;

grant select on public.products, public.settings to anon, authenticated;
grant insert, update, delete on public.products, public.settings to authenticated;

drop policy if exists "products read"        on public.products;
drop policy if exists "products admin write" on public.products;
drop policy if exists "settings read"        on public.settings;
drop policy if exists "settings admin write" on public.settings;

create policy "products read"        on public.products for select using (true);
create policy "products admin write" on public.products for all to authenticated using (true) with check (true);
create policy "settings read"        on public.settings for select using (true);
create policy "settings admin write" on public.settings for all to authenticated using (true) with check (true);

-- 4. Хранилище фото товаров (до 2 МБ на файл, только картинки)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('product-images', 'product-images', true, 2097152, array['image/webp','image/jpeg','image/png'])
on conflict (id) do update set public = true, file_size_limit = 2097152,
  allowed_mime_types = array['image/webp','image/jpeg','image/png'];

drop policy if exists "relaxkg images read"   on storage.objects;
drop policy if exists "relaxkg images insert" on storage.objects;
drop policy if exists "relaxkg images update" on storage.objects;
drop policy if exists "relaxkg images delete" on storage.objects;

create policy "relaxkg images read"   on storage.objects for select using (bucket_id = 'product-images');
create policy "relaxkg images insert" on storage.objects for insert to authenticated with check (bucket_id = 'product-images');
create policy "relaxkg images update" on storage.objects for update to authenticated using (bucket_id = 'product-images');
create policy "relaxkg images delete" on storage.objects for delete to authenticated using (bucket_id = 'product-images');

-- Готово. Проверка: в Table Editor должны появиться таблицы products и settings,
-- а в Storage — бакет product-images.

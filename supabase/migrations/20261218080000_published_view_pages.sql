-- Site model builder: view-only pages ("Share a view-only page" in the app)
-- Project: site-analysis (ref ntcshqbtbjctemxrbyeh). Apply once.
--
-- What it makes
--   * table public.published: one row per shared page (its link id, header text, version, where the file is)
--   * storage bucket "projects": the shared project files (gzip JSON), public to read, 15 MB each at most
--   * rules (RLS): anyone can read published pages; only a signed-in owner can add, change or delete their own
--   * limits: 15 MB per file, 50 pages per person

-- 1. table -----------------------------------------------------------------
create table if not exists public.published (
  id           uuid primary key default gen_random_uuid(),
  slug         text not null unique check (slug ~ '^[a-z0-9]{10,32}$'),
  owner        uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name         text not null default '' check (char_length(name) <= 200),
  author       text not null default '' check (char_length(author) <= 200),
  description  text not null default '' check (char_length(description) <= 2000),
  path         text not null check (char_length(path) <= 200),
  version      integer not null default 1 check (version >= 1),
  size_bytes   integer not null default 0 check (size_bytes between 0 and 15728640),
  app_version  text not null default '' check (char_length(app_version) <= 40),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  -- the file must sit in the owner's own folder: <owner>/<slug>/<version>.json.gz
  constraint published_path_in_owner_folder check (path like owner::text || '/' || slug || '/%')
);
create index if not exists published_owner_idx on public.published (owner);

-- keep updated_at current, and never let the owner or the link id change
create or replace function public.published_touch()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  new.owner := old.owner;
  new.slug := old.slug;
  new.created_at := old.created_at;
  return new;
end $$;
drop trigger if exists published_touch on public.published;
create trigger published_touch before update on public.published
  for each row execute function public.published_touch();

-- at most 50 pages per person (keeps the free 1 GB of storage safe)
create or replace function public.published_limit()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if (select count(*) from public.published p where p.owner = new.owner) >= 50 then
    raise exception 'You have 50 shared pages already. Delete one to share another.';
  end if;
  return new;
end $$;
revoke all on function public.published_limit() from public, anon, authenticated;
drop trigger if exists published_limit on public.published;
create trigger published_limit before insert on public.published
  for each row execute function public.published_limit();

alter table public.published enable row level security;

revoke all on public.published from anon, authenticated;
grant select on public.published to anon, authenticated;
grant insert (slug, name, author, description, path, version, size_bytes, app_version) on public.published to authenticated;
grant update (name, author, description, path, version, size_bytes, app_version) on public.published to authenticated;
grant delete on public.published to authenticated;

drop policy if exists "published: anyone can read" on public.published;
create policy "published: anyone can read" on public.published
  for select to anon, authenticated using (true);

drop policy if exists "published: owner adds" on public.published;
create policy "published: owner adds" on public.published
  for insert to authenticated with check (owner = (select auth.uid()));

drop policy if exists "published: owner changes" on public.published;
create policy "published: owner changes" on public.published
  for update to authenticated using (owner = (select auth.uid())) with check (owner = (select auth.uid()));

drop policy if exists "published: owner deletes" on public.published;
create policy "published: owner deletes" on public.published
  for delete to authenticated using (owner = (select auth.uid()));

-- 2. storage bucket ----------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('projects', 'projects', true, 15728640, array['application/gzip', 'application/json'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- files are read through the public URL (no listing policy for others).
-- the owner may list, add, replace and delete files only in their own folder <owner>/...
drop policy if exists "projects: owner reads own folder" on storage.objects;
create policy "projects: owner reads own folder" on storage.objects
  for select to authenticated
  using (bucket_id = 'projects' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "projects: owner adds to own folder" on storage.objects;
create policy "projects: owner adds to own folder" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'projects' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "projects: owner changes own folder" on storage.objects;
create policy "projects: owner changes own folder" on storage.objects
  for update to authenticated
  using (bucket_id = 'projects' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'projects' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "projects: owner deletes in own folder" on storage.objects;
create policy "projects: owner deletes in own folder" on storage.objects
  for delete to authenticated
  using (bucket_id = 'projects' and (storage.foldername(name))[1] = (select auth.uid())::text);

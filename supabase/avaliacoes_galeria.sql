-- =====================================================================
-- Avaliações (Épico 6) + Galeria de fotos de trabalhos (Épico 2)
-- Rode no Supabase: SQL Editor > New query > colar tudo > Run
-- Pode rodar de novo sem quebrar (usa "if not exists" / "drop ... if exists").
-- Pressupõe: public.profiles(id uuid = auth.uid(), status 'pending'|'approved'|'rejected')
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1) AVALIAÇÕES
-- ---------------------------------------------------------------------
create table if not exists public.reviews (
  id            uuid primary key default gen_random_uuid(),
  provider_id   uuid not null references public.profiles(id) on delete cascade,
  reviewer_id   uuid not null references auth.users(id)     on delete cascade,
  reviewer_name text check (reviewer_name is null or char_length(reviewer_name) <= 30),
  stars         smallint not null check (stars between 1 and 5),
  comment       text     check (comment is null or char_length(comment) <= 200),
  status        text not null default 'approved' check (status in ('approved', 'hidden')),
  created_at    timestamptz not null default now(),
  unique (provider_id, reviewer_id),          -- 1 avaliação por pessoa por profissional
  check (provider_id <> reviewer_id)          -- ninguém avalia a si mesmo
);

create index if not exists reviews_provider_idx
  on public.reviews (provider_id, created_at desc);

alter table public.reviews enable row level security;

drop policy if exists "reviews: ver aprovadas"   on public.reviews;
drop policy if exists "reviews: criar"           on public.reviews;
drop policy if exists "reviews: editar a minha"  on public.reviews;
drop policy if exists "reviews: apagar a minha"  on public.reviews;

-- Qualquer pessoa vê as avaliações aprovadas (prova social).
create policy "reviews: ver aprovadas" on public.reviews
  for select using (status = 'approved');

-- Só logado, só em nome próprio, só para perfil aprovado, nunca em si mesmo.
create policy "reviews: criar" on public.reviews
  for insert to authenticated
  with check (
    reviewer_id = auth.uid()
    and provider_id <> auth.uid()
    and status = 'approved'
    and exists (select 1 from public.profiles p
                where p.id = provider_id and p.status = 'approved')
  );

-- Só a própria avaliação, e só enquanto ela não foi ocultada por um admin.
create policy "reviews: editar a minha" on public.reviews
  for update to authenticated
  using      (reviewer_id = auth.uid() and status = 'approved')
  with check (reviewer_id = auth.uid() and status = 'approved');

create policy "reviews: apagar a minha" on public.reviews
  for delete to authenticated
  using (reviewer_id = auth.uid());

-- Na edição, o usuário só pode mudar nota, comentário e nome
-- (não pode "mover" a avaliação para outro profissional).
revoke update on public.reviews from anon, authenticated;
grant  update (stars, comment, reviewer_name) on public.reviews to authenticated;

-- Média e total por profissional (só avaliações aprovadas).
create or replace view public.provider_rating_stats
with (security_invoker = true) as
  select provider_id                       as profile_id,
         round(avg(stars)::numeric, 1)     as avg_stars,
         count(*)::int                     as total
  from public.reviews
  where status = 'approved'
  group by provider_id;

grant select on public.provider_rating_stats to anon, authenticated;

-- ---------------------------------------------------------------------
-- 2) GALERIA DE FOTOS DE TRABALHOS
-- ---------------------------------------------------------------------
create table if not exists public.work_photos (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  path        text not null unique,            -- caminho no Storage: <profile_id>/<arquivo>
  created_at  timestamptz not null default now(),
  check (path like profile_id::text || '/%')   -- a foto tem que estar na pasta do dono
);

create index if not exists work_photos_profile_idx
  on public.work_photos (profile_id, created_at);

alter table public.work_photos enable row level security;

drop policy if exists "fotos: ver"       on public.work_photos;
drop policy if exists "fotos: adicionar" on public.work_photos;
drop policy if exists "fotos: apagar"    on public.work_photos;

-- Fotos de perfis aprovados são públicas; o dono vê as suas sempre.
create policy "fotos: ver" on public.work_photos
  for select using (
    exists (select 1 from public.profiles p
            where p.id = profile_id
              and (p.status = 'approved' or p.id = auth.uid()))
  );

create policy "fotos: adicionar" on public.work_photos
  for insert to authenticated with check (profile_id = auth.uid());

create policy "fotos: apagar" on public.work_photos
  for delete to authenticated using (profile_id = auth.uid());

-- Limite de 6 fotos por profissional (protege o plano gratuito e o 3G de quem vê).
create or replace function public.limit_work_photos()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if (select count(*) from public.work_photos where profile_id = new.profile_id) >= 6 then
    raise exception 'Limite de 6 fotos por perfil';
  end if;
  return new;
end;
$$;

drop trigger if exists work_photos_limit on public.work_photos;
create trigger work_photos_limit
  before insert on public.work_photos
  for each row execute function public.limit_work_photos();

-- ---------------------------------------------------------------------
-- 3) STORAGE (bucket das imagens)
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('work-photos', 'work-photos', true, 1048576,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public             = excluded.public,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "work-photos: enviar na propria pasta"  on storage.objects;
drop policy if exists "work-photos: listar a propria pasta"   on storage.objects;
drop policy if exists "work-photos: apagar da propria pasta"  on storage.objects;

create policy "work-photos: enviar na propria pasta" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'work-photos'
              and (storage.foldername(name))[1] = auth.uid()::text);

create policy "work-photos: listar a propria pasta" on storage.objects
  for select to authenticated
  using (bucket_id = 'work-photos'
         and (storage.foldername(name))[1] = auth.uid()::text);

create policy "work-photos: apagar da propria pasta" on storage.objects
  for delete to authenticated
  using (bucket_id = 'work-photos'
         and (storage.foldername(name))[1] = auth.uid()::text);

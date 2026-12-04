create table if not exists public.hcc_articles (
 id bigint generated always as identity primary key,
 category text not null check(category in ('tin-tuc','bieu-mau','thong-bao','huong-dan','thu-tuc')),
 title text not null, body text not null default '', image_url text not null default '',
 published boolean not null default false, pinned boolean not null default false,
 created_at timestamptz not null default now(), legacy_slug text unique
);
alter table public.hcc_articles drop constraint if exists hcc_articles_category_check;
alter table public.hcc_articles add constraint hcc_articles_category_check check(category in ('tin-tuc','bieu-mau','thong-bao','huong-dan','thu-tuc'));
alter table public.hcc_articles enable row level security;
grant select on public.hcc_articles to anon, authenticated;
grant insert,update,delete on public.hcc_articles to authenticated;
grant usage,select on sequence public.hcc_articles_id_seq to authenticated;
drop policy if exists hcc_articles_read on public.hcc_articles;
create policy hcc_articles_read on public.hcc_articles for select using (published);
drop policy if exists hcc_articles_admin on public.hcc_articles;
create policy hcc_articles_admin on public.hcc_articles for all to authenticated using (exists(select 1 from public.admins where user_id=auth.uid())) with check (exists(select 1 from public.admins where user_id=auth.uid()));
insert into public.hcc_articles(category,title,body,published,legacy_slug)
select slug,public_title,public_html,true,slug from public.rich_pages where published and slug in ('tin-tuc','bieu-mau','thong-bao','huong-dan','thu-tuc') and public_title<>'' on conflict(legacy_slug) do nothing;

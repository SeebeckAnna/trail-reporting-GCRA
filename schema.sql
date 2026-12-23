-- Run ONCE in a new Supabase project via SQL Editor.
begin;
create schema if not exists trail_private;
revoke all on schema trail_private from public, anon, authenticated;
grant usage on schema trail_private to anon, authenticated;
create table trail_private.admins (user_id uuid primary key references auth.users(id) on delete cascade);
revoke all on trail_private.admins from public, anon, authenticated;
create function trail_private.is_admin() returns boolean language sql stable security definer set search_path = '' as $$
 select exists (select 1 from trail_private.admins a where a.user_id = auth.uid());
$$;
revoke all on function trail_private.is_admin() from public, anon, authenticated;
grant execute on function trail_private.is_admin() to authenticated;

create table public.trail_reports (
 id uuid primary key,
 trail_name text not null default '' check (char_length(trail_name)<=150),
 observed_at timestamptz not null,
 mile_marker text not null default '' check (char_length(mile_marker)<=60),
 latitude double precision not null check (latitude between -90 and 90),
 longitude double precision not null check (longitude between -180 and 180),
 hazard text not null check (hazard in ('Trail washout','Downed tree blocking trail','Animal observation','Poisonous plants')),
 description text not null default '' check (char_length(description)<=2500),
 severity text check (severity in ('Low','Medium','High','Urgent')),
 status text not null default 'New' check (status in ('New','In progress','Resolved')),
 admin_notes text not null default '' check (char_length(admin_notes)<=2500),
 created_at timestamptz not null default now()
);
alter table public.trail_reports enable row level security;
revoke all on public.trail_reports from public, anon, authenticated;
grant insert (id,trail_name,observed_at,mile_marker,latitude,longitude,hazard,description,severity) on public.trail_reports to anon;
grant select on public.trail_reports to authenticated;
grant update (status,admin_notes) on public.trail_reports to authenticated;
create policy public_report on public.trail_reports for insert to anon with check (true);
create policy admin_read on public.trail_reports for select to authenticated using ((select trail_private.is_admin()));
create policy admin_update on public.trail_reports for update to authenticated using ((select trail_private.is_admin())) with check ((select trail_private.is_admin()));
create index trail_reports_created_idx on public.trail_reports(created_at desc);

-- Private storage, up to three fixed JPEG paths per newly submitted report.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('trail-photos','trail-photos',false,2000000,array['image/jpeg']);
create function trail_private.can_upload(p text) returns boolean language sql stable security definer set search_path = '' as $$
 select case when p ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/[1-3]\.jpg$'
 then exists (select 1 from public.trail_reports r where r.id::text=split_part(p,'/',1) and r.created_at > now()-interval '20 minutes')
 else false end;
$$;
revoke all on function trail_private.can_upload(text) from public, anon, authenticated;
grant execute on function trail_private.can_upload(text) to anon;
create policy report_photo_insert on storage.objects for insert to anon with check (bucket_id='trail-photos' and trail_private.can_upload(name));
create policy admin_photo_read on storage.objects for select to authenticated using (bucket_id='trail-photos' and (select trail_private.is_admin()));
commit;

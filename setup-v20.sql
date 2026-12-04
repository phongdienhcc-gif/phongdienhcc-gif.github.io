create table if not exists public.hcc_queue_daily (day date not null, counter integer not null check(counter between 1 and 7), last_number integer not null default 0, primary key(day,counter));
create table if not exists public.hcc_queue_receipts (day date not null, counter integer not null, request_id uuid not null, number integer not null, primary key(day,counter,request_id));
alter table public.hcc_queue_daily enable row level security;
alter table public.hcc_queue_receipts enable row level security;
revoke all on public.hcc_queue_daily, public.hcc_queue_receipts from anon, authenticated;
create or replace function public.hcc_queue_count(p_counter integer) returns integer language sql stable security definer set search_path = '' as $$ select coalesce((select last_number from public.hcc_queue_daily where day=(now() at time zone 'Asia/Ho_Chi_Minh')::date and counter=p_counter),0) $$;
create or replace function public.hcc_queue_book(p_counter integer,p_request uuid) returns jsonb language plpgsql security definer set search_path = '' as $$
declare d date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; n integer;
begin
if p_counter is null or p_counter not between 1 and 7 or p_request is null then raise exception 'Invalid request'; end if;
insert into public.hcc_queue_daily(day,counter) values(d,p_counter) on conflict do nothing;
perform 1 from public.hcc_queue_daily where day=d and counter=p_counter for update;
select number into n from public.hcc_queue_receipts where day=d and counter=p_counter and request_id=p_request;
if n is null then
update public.hcc_queue_daily set last_number=last_number+1 where day=d and counter=p_counter returning last_number into n;
insert into public.hcc_queue_receipts values(d,p_counter,p_request,n);
end if;
return jsonb_build_object('day',d,'number',n,'counter',p_counter);
end $$;
revoke all on function public.hcc_queue_count(integer), public.hcc_queue_book(integer,uuid) from public;
grant execute on function public.hcc_queue_count(integer), public.hcc_queue_book(integer,uuid) to anon, authenticated;

-- Только для старой схемы, содержащей telemetry.unit. В рабочей базе уже выполнено.
begin;
lock table public.telemetry in access exclusive mode;
do $$ begin
if exists (select metric_name from public.telemetry group by metric_name having count(distinct unit)>1) then raise exception 'Conflicting metric units'; end if;
end $$;
create table public.metric_types (metric_name text primary key check(length(btrim(metric_name))>0), unit text not null);
insert into public.metric_types select distinct metric_name,unit from public.telemetry;
insert into public.metric_types values ('cpu_usage','%'),('memory_usage','%'),('network_latency','ms') on conflict (metric_name) do nothing;
alter table public.telemetry add constraint telemetry_metric_name_fkey foreign key(metric_name) references public.metric_types(metric_name);
alter table public.telemetry drop column unit;
alter table public.metric_types enable row level security;
revoke all on public.metric_types from public,anon,authenticated;
grant select,insert,update on public.metric_types to service_role;
comment on table public.metric_types is 'Справочник метрик и единиц измерения (3НФ)';
commit;

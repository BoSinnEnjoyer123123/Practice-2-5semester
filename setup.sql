-- Учебные данные для нормализованной схемы.
insert into public.metric_types(metric_name,unit) values ('cpu_usage','%'),('memory_usage','%'),('network_latency','ms') on conflict (metric_name) do nothing;
insert into public.devices(id,name,ip_address,platform,collection_method) values
('f2000000-0000-4000-8000-000000000001','Учебный Windows','192.0.2.21','windows','winrm'),
('f2000000-0000-4000-8000-000000000002','Учебный Linux','192.0.2.22','linux','ssh'),
('f2000000-0000-4000-8000-000000000003','Учебный MikroTik','192.0.2.23','mikrotik','syslog')
on conflict (id) do nothing;
insert into public.log_events(id,device_id,occurred_at,severity,source,message) values
('f2000000-0000-4000-8000-000000000011','f2000000-0000-4000-8000-000000000001','2026-12-15T09:00:00Z','info','practice2/windows','Служба запущена'),
('f2000000-0000-4000-8000-000000000012','f2000000-0000-4000-8000-000000000002','2026-12-15T09:01:00Z','warning','practice2/linux','Высокая загрузка CPU'),
('f2000000-0000-4000-8000-000000000013','f2000000-0000-4000-8000-000000000003','2026-12-15T09:02:00Z','error','practice2/mikrotik','Интерфейс недоступен')
on conflict (id) do nothing;
alter table public.log_events enable row level security;
grant select (id,occurred_at,severity,source,message) on public.log_events to anon;
drop policy if exists practice2_demo_read on public.log_events;
create policy practice2_demo_read on public.log_events for select to anon using (id in ('f2000000-0000-4000-8000-000000000011'::uuid,'f2000000-0000-4000-8000-000000000012'::uuid,'f2000000-0000-4000-8000-000000000013'::uuid) and source in ('practice2/windows','practice2/linux','practice2/mikrotik'));

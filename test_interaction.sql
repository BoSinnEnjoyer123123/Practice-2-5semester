insert into public.log_events(id,device_id,occurred_at,severity,source,message)
select 'f2000000-0000-4000-8000-000000000014'::uuid,id,now(),'info','practice2/test','Тест: соединение работает' from public.devices where ip_address='192.0.2.21'::inet
on conflict(id) do nothing;
create policy practice2_test_read on public.log_events for select to anon using (id='f2000000-0000-4000-8000-000000000014'::uuid and source='practice2/test');
grant update (severity,message) on public.log_events to anon;
create policy practice2_test_update on public.log_events for update to anon
using (id='f2000000-0000-4000-8000-000000000014'::uuid and source='practice2/test')
with check (id='f2000000-0000-4000-8000-000000000014'::uuid and source='practice2/test' and ((severity='info' and message='Тест: соединение работает') or (severity='warning' and message='Тест: предупреждение') or (severity='error' and message='Тест: ошибка соединения')));

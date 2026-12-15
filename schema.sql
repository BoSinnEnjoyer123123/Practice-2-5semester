-- Схема для новой базы Supabase.
create table public.devices (
 id uuid primary key default gen_random_uuid(),
 name text not null check(length(btrim(name))>0),
 ip_address inet not null unique,
 platform text not null check(platform in ('windows','linux','mikrotik','keenetic','other')),
 collection_method text not null check(collection_method in ('winrm','ssh','snmp','syslog','api','other')),
 enabled boolean not null default true,
 last_seen_at timestamptz,
 created_at timestamptz not null default now()
);
create table public.log_events (
 id uuid primary key default gen_random_uuid(),
 device_id uuid not null references public.devices(id) on delete restrict,
 occurred_at timestamptz not null,
 received_at timestamptz not null default now(),
 severity text not null default 'unknown' check(severity in ('debug','info','notice','warning','error','critical','alert','emergency','unknown')),
 source text not null,
 event_code text,
 message text not null,
 raw_data jsonb not null default '{}'::jsonb
);
create table public.metric_types (
 metric_name text primary key check(length(btrim(metric_name))>0),
 unit text not null
);
create table public.telemetry (
 id uuid primary key default gen_random_uuid(),
 device_id uuid not null references public.devices(id) on delete restrict,
 measured_at timestamptz not null,
 metric_name text not null check(length(btrim(metric_name))>0) references public.metric_types(metric_name),
 metric_value double precision not null,
 labels jsonb not null default '{}'::jsonb,
 received_at timestamptz not null default now()
);
create table public.analysis_results (
 id uuid primary key default gen_random_uuid(),
 log_event_id uuid not null references public.log_events(id) on delete restrict,
 model_name text not null,
 category text not null,
 risk_level text not null check(risk_level in ('low','medium','high','critical','unknown')),
 summary text not null,
 recommendation text,
 confidence numeric(5,4) check(confidence between 0 and 1),
 review_status text not null default 'pending' check(review_status in ('pending','accepted','rejected')),
 analyzed_at timestamptz not null default now()
);
create index log_events_device_time_idx on public.log_events(device_id,occurred_at desc);
create index log_events_time_idx on public.log_events(occurred_at desc);
create index telemetry_device_metric_time_idx on public.telemetry(device_id,metric_name,measured_at desc);
create index telemetry_time_idx on public.telemetry(measured_at desc);
create index analysis_results_log_event_idx on public.analysis_results(log_event_id);
create index analysis_results_risk_time_idx on public.analysis_results(risk_level,analyzed_at desc);
alter table public.devices enable row level security;
alter table public.log_events enable row level security;
alter table public.metric_types enable row level security;
alter table public.telemetry enable row level security;
alter table public.analysis_results enable row level security;
revoke all on public.devices,public.log_events,public.metric_types,public.telemetry,public.analysis_results from public,anon,authenticated;
grant select,insert,update on public.devices,public.log_events,public.metric_types,public.telemetry,public.analysis_results to service_role;

-- Read-only schema dump for the 2DOO Supabase project.
-- Run in Dashboard -> SQL Editor. It changes nothing.
-- Export the result (Results -> Export/Copy as CSV) and paste it back.

with
cols as (
  select 1 as ord, 'column' as kind,
         c.table_name || '.' || c.column_name as name,
         c.data_type
           || case when c.is_nullable = 'NO' then ' not null' else '' end
           || coalesce(' default ' || c.column_default, '') as def
  from information_schema.columns c
  where c.table_schema = 'public'
),
enums as (
  select 2, 'enum', t.typname,
         string_agg(e.enumlabel, ', ' order by e.enumsortorder)
  from pg_type t
  join pg_enum e on e.enumtypid = t.oid
  join pg_namespace n on n.oid = t.typnamespace
  where n.nspname = 'public'
  group by t.typname
),
cons as (
  select 3, 'constraint', r.relname || '.' || k.conname, pg_get_constraintdef(k.oid)
  from pg_constraint k
  join pg_class r on r.oid = k.conrelid
  join pg_namespace n on n.oid = r.relnamespace
  where n.nspname = 'public'
),
idx as (
  select 4, 'index', tablename || '.' || indexname, indexdef
  from pg_indexes
  where schemaname = 'public'
),
rls as (
  select 5, 'rls', r.relname,
         'enabled=' || r.relrowsecurity || ' forced=' || r.relforcerowsecurity
  from pg_class r
  join pg_namespace n on n.oid = r.relnamespace
  where n.nspname = 'public' and r.relkind = 'r'
),
pols as (
  select 6, 'policy', tablename || '.' || policyname,
         cmd || ' to ' || array_to_string(roles, ',')
           || coalesce(' using (' || qual || ')', '')
           || coalesce(' with check (' || with_check || ')', '')
           || case when permissive = 'PERMISSIVE' then '' else ' RESTRICTIVE' end
  from pg_policies
  where schemaname = 'public'
),
funcs as (
  select 7, 'function',
         p.proname || '(' || pg_get_function_identity_arguments(p.oid) || ')',
         'security_definer=' || p.prosecdef
           || ' config=' || coalesce(array_to_string(p.proconfig, ','), '-')
           || ' acl=' || coalesce(p.proacl::text, 'default')
           || E'\n' || pg_get_functiondef(p.oid)
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.prokind = 'f'
),
trigs as (
  select 8, 'trigger', n.nspname || '.' || r.relname || '.' || t.tgname, pg_get_triggerdef(t.oid)
  from pg_trigger t
  join pg_class r on r.oid = t.tgrelid
  join pg_namespace n on n.oid = r.relnamespace
  where not t.tgisinternal and n.nspname in ('public', 'auth')
),
views as (
  select 9, 'view', viewname, definition
  from pg_views
  where schemaname = 'public'
),
grants as (
  select 10, 'table_grant', table_name || ' ' || grantee,
         string_agg(privilege_type, ',' order by privilege_type)
  from information_schema.role_table_grants
  where table_schema = 'public' and grantee in ('anon', 'authenticated')
  group by table_name, grantee
),
pubs as (
  select 11, 'realtime', schemaname || '.' || tablename, pubname
  from pg_publication_tables
  where pubname = 'supabase_realtime'
),
exts as (
  select 12, 'extension', extname, extversion
  from pg_extension
),
counts as (
  -- Row counts only, no row data.
  select 13, 'row_count', 'tasks', count(*)::text from public.tasks
)
select kind, name, def
from (
  select * from cols   union all select * from enums  union all
  select * from cons   union all select * from idx    union all
  select * from rls    union all select * from pols   union all
  select * from funcs  union all select * from trigs  union all
  select * from views  union all select * from grants union all
  select * from pubs   union all select * from exts   union all
  select * from counts
) all_rows
order by ord, name;

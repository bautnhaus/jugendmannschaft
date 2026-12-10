-- AP-BR02 B1/B4: read-only Fingerabdruck aller ap_br02-Objekte (Funktionen, Tabellen, Rechte).
-- Nur Lesen. Gleiche Ausgabe lokal (8 Migrationen) und in DEV = gleicher Stand.
with fn as (
 select 'function' k, n.nspname||'.'||p.proname||'('||pg_get_function_identity_arguments(p.oid)||')' obj,
  md5(p.prosrc) body_md5,
  concat_ws('|', 'secdef='||p.prosecdef, 'vol='||p.provolatile::text, 'ret='||pg_get_function_result(p.oid),
   'cfg='||coalesce(array_to_string(p.proconfig,','),''),
   'acl='||coalesce((select string_agg(case when a.grantee=0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end||':'||a.privilege_type, ',' order by a.grantee, a.privilege_type)
      from aclexplode(coalesce(p.proacl, acldefault('f',p.proowner))) a
      where (a.grantee=0 or pg_get_userbyid(a.grantee) in ('anon','authenticated','service_role'))),'')) detail
 from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname='ap_br02_private' or (n.nspname='public' and p.proname like 'ap_br02%')),
tb as (
 select 'table' k, c.oid::regclass::text obj,
  md5(coalesce((select string_agg(a.attname||' '||format_type(a.atttypid,a.atttypmod)||' nn='||a.attnotnull||' def='||coalesce(pg_get_expr(d.adbin,d.adrelid),''), ';' order by a.attnum)
     from pg_attribute a left join pg_attrdef d on d.adrelid=a.attrelid and d.adnum=a.attnum where a.attrelid=c.oid and a.attnum>0 and not a.attisdropped),'')) body_md5,
  concat_ws('|','rls='||c.relrowsecurity,'force='||c.relforcerowsecurity,
   'con='||md5(coalesce((select string_agg(conname||':'||pg_get_constraintdef(oid),';' order by conname) from pg_constraint where conrelid=c.oid),'')),
   'idx='||md5(coalesce((select string_agg(pg_get_indexdef(indexrelid),';' order by pg_get_indexdef(indexrelid)) from pg_index where indrelid=c.oid),'')),
   'trg='||coalesce((select string_agg(tgname,',' order by tgname) from pg_trigger where tgrelid=c.oid and not tgisinternal),''),
   'pol='||(select count(*) from pg_policy where polrelid=c.oid),
   'acl='||coalesce((select string_agg(case when a.grantee=0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end||':'||a.privilege_type, ',' order by a.grantee, a.privilege_type)
      from aclexplode(coalesce(c.relacl, acldefault('r',c.relowner))) a
      where (a.grantee=0 or pg_get_userbyid(a.grantee) in ('anon','authenticated','service_role'))),'')) detail
 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='ap_br02_private' and c.relkind='r'),
sc as (
 select 'schema' k, nspname::text obj, '' body_md5,
  'acl='||coalesce((select string_agg(case when a.grantee=0 then 'PUBLIC' else pg_get_userbyid(a.grantee) end||':'||a.privilege_type, ',' order by a.grantee, a.privilege_type)
      from aclexplode(coalesce(nspacl, acldefault('n',nspowner))) a
      where (a.grantee=0 or pg_get_userbyid(a.grantee) in ('anon','authenticated','service_role'))),'') detail
 from pg_namespace where nspname='ap_br02_private')
select k||' ¦ '||obj||' ¦ '||body_md5||' ¦ '||detail as line from (select * from sc union all select * from tb union all select * from fn) x order by k, obj;

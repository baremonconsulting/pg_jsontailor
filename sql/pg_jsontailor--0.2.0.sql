\echo Use "CREATE EXTENSION pg_jsontailor" to load this file. \quit

-- SPDX-FileCopyrightText: 2026 Baremon s.r.o.
-- SPDX-License-Identifier: MPL-2.0
-- Generated output grant: see LICENSING.md and GENERATED_SQL_NOTICE.

SET LOCAL search_path = pg_catalog, pg_temp;

CREATE FUNCTION jsontailor.duality_view_ddl(view_name text, spec jsonb)
RETURNS text
LANGUAGE plpgsql STABLE SECURITY INVOKER
SET search_path = pg_catalog, pg_temp
AS $generator$
DECLARE
    vp text[]; tp text[]; s text; j jsonb; k text; r record;
    cfg jsonb; rel oid; kind "char"; att smallint; typ text; ident "char"; generated "char";
    root_rel oid; object_rel oid; array_rel oid;
    fk_oid oid; fk_enforced boolean;
    root_pk smallint; object_pk smallint; array_pk smallint;
    root_schema text; root_table text; object_schema text; object_table text; array_schema text; array_table text;
    qview text; qrel text; qbinding text; qinsert text; qupdate text; qdelete text; qdelete_document text; qcheck text; qguard text; qbounded text;
    limits jsonb; default_limits constant jsonb:='{"request_bytes":1048576,"json_depth":32,"supplied_children":10000,"stored_children":10000}'; limit_max integer;
    bounded_body text; bounded_ddl text:=''; index_checks text:='';
    root_pairs text := ''; object_pairs text := ''; array_pairs text := '';
    pair_count integer;
    object_expr text; object_lookup text; array_expr text; order_expr text; payload text; etag_payload text; json_expr text; root_key_json_expr text;
    object_key_field text; object_key_type text; array_key_field text;
    body text; delete_body text; check_body text; guard_body text; source_lock text; ddl text; binding_ddl text := ''; names text[]; binding_columns text[]; binding_ordinals integer[]; binding_pk_name text; relation_checks text := ''; guard_checks text; guard_lock_targets text[]; runtime_enforced_clause text; root_key_type text; root_touch_column text; generator_hash text; metadata jsonb; health_bindings jsonb := '{}'::jsonb;
BEGIN
    IF view_name IS NULL OR spec IS NULL THEN
        RAISE EXCEPTION USING ERRCODE='22023', MESSAGE='view_name and spec must not be SQL NULL';
    END IF;
    BEGIN vp:=parse_ident(view_name,true); EXCEPTION WHEN OTHERS THEN
        RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='view_name must be a qualified schema.name';
    END;
    IF cardinality(vp)<>2 THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='view_name must have exactly two parts'; END IF;
    IF octet_length(vp[2]||'__insert')>63 OR octet_length(vp[2]||'__update')>63 OR octet_length(vp[2]||'__delete')>63 OR octet_length(vp[2]||'__delete_document')>63 OR octet_length(vp[2]||'__check')>63 OR octet_length(vp[2]||'__guard')>63 THEN
        RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='generated object name exceeds 63 bytes';
    END IF;
    IF jsonb_typeof(spec) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='spec must be an object'; END IF;
    SELECT x INTO k FROM jsonb_object_keys(spec)x WHERE x<>ALL(ARRAY['root','object','array','limits']) LIMIT 1;
    IF k IS NOT NULL THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('unknown specification key %s',k); END IF;
    IF jsonb_typeof(spec->'root') IS DISTINCT FROM 'object' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='root must be an object'; END IF;
    IF spec?'object' AND jsonb_typeof(spec->'object') IS DISTINCT FROM 'object' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='object must be an object'; END IF;
    IF spec?'array' AND jsonb_typeof(spec->'array') IS DISTINCT FROM 'object' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='array must be an object'; END IF;

    limits:=coalesce(spec->'limits','{}'::jsonb);
    IF jsonb_typeof(limits) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='limits must be an object';END IF;
    FOR k IN SELECT jsonb_object_keys(limits) LOOP
      limit_max:=CASE k WHEN 'request_bytes' THEN 16777216 WHEN 'json_depth' THEN 128
        WHEN 'supplied_children' THEN 100000 WHEN 'stored_children' THEN 100000 ELSE NULL END;
      IF limit_max IS NULL OR jsonb_typeof(limits->k)<>'number' OR limits->>k !~ '^(0|[1-9][0-9]*)$' THEN
        RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='resource limit must be a supported integer';END IF;
      IF (limits->>k)::numeric>limit_max
        OR (limits->>k)::numeric<(CASE k WHEN 'request_bytes' THEN 1024 WHEN 'json_depth' THEN 1 ELSE 0 END) THEN
        RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='resource limit outside supported bounds';END IF;
    END LOOP;
    FOR s,j IN SELECT key,value FROM jsonb_each(spec) WHERE key<>'limits' LOOP
        IF s='root' THEN names:=ARRAY['table','key','fields','insert','update','delete'];
        ELSIF s='object' THEN names:=ARRAY['name','table','key','root_fk','fields','etag'];
        ELSE names:=ARRAY['name','table','key','parent_fk','order_by','fields','insert','update','delete']; END IF;
        SELECT x INTO k FROM jsonb_object_keys(j)x WHERE x<>ALL(names) LIMIT 1;
        IF k IS NOT NULL THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('unknown key %s.%s',s,k); END IF;
        names:=CASE s WHEN 'root' THEN ARRAY['table','key','fields'] WHEN 'object' THEN ARRAY['name','table','key','root_fk','fields'] ELSE ARRAY['name','table','key','parent_fk','fields'] END;
        SELECT x INTO k FROM unnest(names)x WHERE NOT j?x LIMIT 1;
        IF k IS NOT NULL THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('missing key %s.%s',s,k); END IF;
        IF jsonb_typeof(j->'fields') IS DISTINCT FROM 'object' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('%s.fields must be an object',s); END IF;
        FOR k IN SELECT unnest(ARRAY['table','key','name','root_fk','parent_fk','order_by']) LOOP
            IF j?k AND jsonb_typeof(j->k) IS DISTINCT FROM 'string' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('%s.%s must be a string',s,k); END IF;
        END LOOP;
        FOR k IN SELECT unnest(ARRAY['insert','update','delete','etag']) LOOP
            IF j?k AND jsonb_typeof(j->k) IS DISTINCT FROM 'boolean' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('%s.%s must be boolean',s,k); END IF;
        END LOOP;
        FOR r IN SELECT key,value FROM jsonb_each(j->'fields') LOOP
            IF r.key!~'^[A-Za-z][A-Za-z0-9_]{0,62}$' OR jsonb_typeof(r.value) IS DISTINCT FROM 'string' THEN
                RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('invalid mapping %s.fields.%s',s,r.key);
            END IF;
        END LOOP;
    END LOOP;

    cfg:=jsonb_set(spec,'{root,insert}',coalesce(spec#>'{root,insert}','false'::jsonb),true);
    cfg:=jsonb_set(cfg,'{limits}',default_limits||limits,true);
    cfg:=jsonb_set(cfg,'{root,update}',coalesce(cfg#>'{root,update}','false'::jsonb),true);
    cfg:=jsonb_set(cfg,'{root,delete}',coalesce(cfg#>'{root,delete}','false'::jsonb),true);
    IF cfg?'object' THEN cfg:=jsonb_set(cfg,'{object,etag}',coalesce(cfg#>'{object,etag}','true'::jsonb),true); END IF;
    IF cfg?'array' THEN
        cfg:=jsonb_set(cfg,'{array,insert}',coalesce(cfg#>'{array,insert}','false'::jsonb),true);
        cfg:=jsonb_set(cfg,'{array,update}',coalesce(cfg#>'{array,update}','false'::jsonb),true);
        cfg:=jsonb_set(cfg,'{array,delete}',coalesce(cfg#>'{array,delete}','false'::jsonb),true);
        cfg:=jsonb_set(cfg,'{array,order_by}',coalesce(cfg#>'{array,order_by}',to_jsonb(cfg#>>'{array,key}')),true);
    END IF;

    FOR s IN SELECT unnest(ARRAY['root','object','array']) LOOP
        IF NOT cfg?s THEN CONTINUE; END IF; j:=cfg->s;
        BEGIN tp:=parse_ident(j->>'table',true); EXCEPTION WHEN OTHERS THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('%s.table must be schema.table',s); END;
        IF cardinality(tp)<>2 THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('%s.table must have two parts',s); END IF;
        SELECT c.oid,c.relkind INTO rel,kind FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname=tp[1] AND c.relname=tp[2];
        IF rel IS NULL OR kind<>ALL(ARRAY['r'::"char",'p'::"char"]) THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('%s.table is not an ordinary or partitioned table',s); END IF;
        IF kind='r' AND EXISTS(SELECT 1 FROM pg_inherits WHERE inhparent=rel) THEN
            RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('%s.table has unsupported classic inheritance descendants',s);
        END IF;
        SELECT a.attnum,a.attidentity,a.attgenerated,t.typname INTO att,ident,generated,typ FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid JOIN pg_namespace n ON n.oid=t.typnamespace WHERE a.attrelid=rel AND a.attname=j->>'key' AND a.attnum>0 AND NOT a.attisdropped AND n.nspname='pg_catalog';
        IF att IS NULL OR generated<>'' OR typ<>ALL(ARRAY['text','varchar','bpchar','int2','int4','int8','numeric','bool','date','timestamp','timestamptz','uuid']) THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('invalid or unsupported %s.key',s); END IF;
        IF NOT EXISTS(SELECT 1 FROM pg_constraint WHERE conrelid=rel AND contype='p' AND conkey=ARRAY[att]::smallint[]) THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('%s.key is not a single-column primary key',s); END IF;
        FOR r IN SELECT key,value#>>'{}' value FROM jsonb_each(j->'fields') LOOP
            SELECT a.attnum,a.attidentity,a.attgenerated,t.typname INTO att,ident,generated,typ FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid JOIN pg_namespace n ON n.oid=t.typnamespace WHERE a.attrelid=rel AND a.attname=r.value AND a.attnum>0 AND NOT a.attisdropped AND n.nspname='pg_catalog';
            IF att IS NULL OR generated<>'' OR typ<>ALL(ARRAY['text','varchar','bpchar','int2','int4','int8','numeric','bool','date','timestamp','timestamptz','uuid']) THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('invalid or unsupported %s.fields.%s',s,r.key); END IF;
            IF ident='a' AND (s='root' OR (s='array' AND r.value<>j->>'key')) THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('GENERATED ALWAYS identity is not writable at %s.fields.%s',s,r.key); END IF;
        END LOOP;
        IF EXISTS(SELECT 1 FROM jsonb_each_text(j->'fields') GROUP BY value HAVING count(*)>1) THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('%s maps a column twice',s); END IF;
        IF s='root' THEN root_rel:=rel;root_schema:=tp[1];root_table:=tp[2];SELECT a.attnum,format_type(a.atttypid,a.atttypmod) INTO root_pk,root_key_type FROM pg_attribute a WHERE a.attrelid=rel AND a.attname=j->>'key' AND a.attnum>0 AND NOT a.attisdropped;
        ELSIF s='object' THEN object_rel:=rel;object_pk:=att;object_schema:=tp[1];object_table:=tp[2];SELECT format_type(a.atttypid,a.atttypmod) INTO object_key_type FROM pg_attribute a WHERE a.attrelid=rel AND a.attname=j->>'key' AND a.attnum>0 AND NOT a.attisdropped;
        ELSE array_rel:=rel;array_pk:=att;array_schema:=tp[1];array_table:=tp[2]; END IF;
    END LOOP;

    SELECT a.attnum,a.attidentity INTO root_pk,ident FROM pg_attribute a WHERE a.attrelid=root_rel AND a.attname=cfg#>>'{root,key}' AND a.attnum>0 AND NOT a.attisdropped;
    IF NOT EXISTS(SELECT 1 FROM jsonb_object_keys(cfg#>'{root,fields}')) AND NOT cfg?'object' AND ident='a' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='root has no column that can be rewritten';END IF;
    IF EXISTS(SELECT 1 FROM jsonb_each_text(cfg#>'{root,fields}') WHERE value IN (cfg#>>'{root,key}',cfg#>>'{object,root_fk}')) THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='root.fields contains a reserved key or root_fk'; END IF;
    IF cfg?'object' THEN
        SELECT key INTO object_key_field FROM jsonb_each_text(cfg#>'{object,fields}') WHERE value=cfg#>>'{object,key}' LIMIT 1;
        IF object_key_field IS NULL THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='object.key must be mapped'; END IF;
        SELECT attnum,attidentity,attgenerated INTO att,ident,generated FROM pg_attribute WHERE attrelid=root_rel AND attname=cfg#>>'{object,root_fk}' AND attnum>0 AND NOT attisdropped;
        IF att IS NULL OR ident='a' OR generated<>'' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='object.root_fk is not writable'; END IF;
        SELECT a.attnum INTO object_pk FROM pg_attribute a WHERE a.attrelid=object_rel AND a.attname=cfg#>>'{object,key}' AND a.attnum>0 AND NOT a.attisdropped;
        IF cfg#>>'{object,root_fk}'=cfg#>>'{root,key}' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='object.root_fk must not be the root primary key'; END IF;
        SELECT oid INTO fk_oid FROM pg_constraint WHERE conrelid=root_rel AND confrelid=object_rel AND contype='f' AND conkey=ARRAY[att]::smallint[] AND confkey=ARRAY[object_pk]::smallint[] AND NOT condeferrable AND convalidated LIMIT 1;
        IF fk_oid IS NULL THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='object.root_fk requires a validated enforced non-deferrable foreign key'; END IF;
        IF current_setting('server_version_num')::integer>=180000 THEN
            EXECUTE 'SELECT conenforced FROM pg_catalog.pg_constraint WHERE oid=$1' INTO fk_enforced USING fk_oid;
            IF NOT fk_enforced THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='object.root_fk requires a validated enforced non-deferrable foreign key'; END IF;
        END IF;
    END IF;
    IF cfg?'array' THEN
        SELECT key INTO array_key_field FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value=cfg#>>'{array,key}' LIMIT 1;
        IF array_key_field IS NULL THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='array.key must be mapped'; END IF;
        IF EXISTS(SELECT 1 FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value=cfg#>>'{array,parent_fk}') THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='array.fields contains parent_fk'; END IF;
        SELECT attnum,attidentity,attgenerated INTO att,ident,generated FROM pg_attribute WHERE attrelid=array_rel AND attname=cfg#>>'{array,parent_fk}' AND attnum>0 AND NOT attisdropped;
        SELECT a.attnum INTO array_pk FROM pg_attribute a WHERE a.attrelid=array_rel AND a.attname=cfg#>>'{array,key}' AND a.attnum>0 AND NOT a.attisdropped;
        IF att IS NULL OR ident='a' OR generated<>'' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='array.parent_fk is not writable'; END IF;
        SELECT oid INTO fk_oid FROM pg_constraint WHERE conrelid=array_rel AND confrelid=root_rel AND contype='f' AND conkey=ARRAY[att]::smallint[] AND confkey=ARRAY[root_pk]::smallint[] AND NOT condeferrable AND convalidated AND confdeltype IN ('a','r') LIMIT 1;
        IF fk_oid IS NULL THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='array.parent_fk requires a validated enforced non-deferrable NO ACTION/RESTRICT foreign key'; END IF;
        IF current_setting('server_version_num')::integer>=180000 THEN
            EXECUTE 'SELECT conenforced FROM pg_catalog.pg_constraint WHERE oid=$1' INTO fk_enforced USING fk_oid;
            IF NOT fk_enforced THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='array.parent_fk requires a validated enforced non-deferrable NO ACTION/RESTRICT foreign key'; END IF;
        END IF;
        IF NOT EXISTS(SELECT 1 FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid JOIN pg_namespace n ON n.oid=t.typnamespace WHERE a.attrelid=array_rel AND a.attname=cfg#>>'{array,order_by}' AND a.attnum>0 AND NOT a.attisdropped AND a.attgenerated='' AND n.nspname='pg_catalog' AND t.typname=ANY(ARRAY['text','varchar','bpchar','int2','int4','int8','numeric','bool','date','timestamp','timestamptz','uuid'])) THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='array.order_by is invalid or unsupported'; END IF;
    END IF;

    names:=ARRAY(SELECT key FROM jsonb_each(cfg#>'{root,fields}'));
    IF cfg?'object' THEN names:=array_append(names,cfg#>>'{object,name}'); END IF;
    IF cfg?'array' THEN names:=array_append(names,cfg#>>'{array,name}'); END IF;
    FOREACH k IN ARRAY names LOOP IF k!~'^[A-Za-z][A-Za-z0-9_]{0,62}$' THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE=format('invalid document field %s',k); END IF; END LOOP;
    IF cardinality(names)<>(SELECT count(DISTINCT x) FROM unnest(names)x) THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='duplicate document-level field'; END IF;

    SELECT value INTO root_touch_column FROM jsonb_each_text(cfg#>'{root,fields}') ORDER BY key LIMIT 1;
    root_touch_column:=coalesce(root_touch_column,cfg#>>'{object,root_fk}',cfg#>>'{root,key}');

    SELECT CASE WHEN t.typname='timestamptz' THEN format('CASE WHEN isfinite(r.%1$I) THEN to_char(r.%1$I AT TIME ZONE ''UTC'',''YYYY-MM-DD"T"HH24:MI:SS.US"Z"'')||CASE WHEN extract(year FROM r.%1$I AT TIME ZONE ''UTC'')<0 THEN '' BC'' ELSE '''' END ELSE r.%1$I::text END',cfg#>>'{root,key}') ELSE format('r.%I',cfg#>>'{root,key}') END INTO root_key_json_expr FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid WHERE a.attrelid=root_rel AND a.attname=cfg#>>'{root,key}';
    pair_count:=1;
    FOR r IN SELECT f.key,f.value#>>'{}' value,t.typname FROM jsonb_each(cfg#>'{root,fields}') f JOIN pg_attribute a ON a.attrelid=root_rel AND a.attname=f.value#>>'{}' JOIN pg_type t ON t.oid=a.atttypid LOOP json_expr:=CASE WHEN r.typname='timestamptz' THEN format('CASE WHEN isfinite(r.%1$I) THEN to_char(r.%1$I AT TIME ZONE ''UTC'',''YYYY-MM-DD"T"HH24:MI:SS.US"Z"'')||CASE WHEN extract(year FROM r.%1$I AT TIME ZONE ''UTC'')<0 THEN '' BC'' ELSE '''' END ELSE r.%1$I::text END',r.value) ELSE format('r.%I',r.value) END;root_pairs:=root_pairs||CASE WHEN pair_count%40=0 THEN ')||jsonb_build_object(' ELSE ',' END||format('%L,%s',r.key,json_expr);pair_count:=pair_count+1; END LOOP;
    IF cfg?'object' THEN
        pair_count:=0;
        FOR r IN SELECT f.key,f.value#>>'{}' value,t.typname FROM jsonb_each(cfg#>'{object,fields}') f JOIN pg_attribute a ON a.attrelid=object_rel AND a.attname=f.value#>>'{}' JOIN pg_type t ON t.oid=a.atttypid LOOP json_expr:=CASE WHEN r.typname='timestamptz' THEN format('CASE WHEN isfinite(o.%1$I) THEN to_char(o.%1$I AT TIME ZONE ''UTC'',''YYYY-MM-DD"T"HH24:MI:SS.US"Z"'')||CASE WHEN extract(year FROM o.%1$I AT TIME ZONE ''UTC'')<0 THEN '' BC'' ELSE '''' END ELSE o.%1$I::text END',r.value) ELSE format('o.%I',r.value) END;object_pairs:=object_pairs||CASE WHEN object_pairs='' THEN '' WHEN pair_count%40=0 THEN ')||jsonb_build_object(' ELSE ',' END||format('%L,%s',r.key,json_expr);pair_count:=pair_count+1; END LOOP;
        object_expr:=format('(SELECT jsonb_build_object(%s) FROM %I.%I o WHERE o.%I=r.%I)',object_pairs,object_schema,object_table,cfg#>>'{object,key}',cfg#>>'{object,root_fk}');
        object_lookup:=format('SELECT jsonb_build_object(%s) FROM %I.%I o WHERE o.%I=(SELECT x.%I FROM jsonb_to_record(jsonb_build_object(%L,$1)) AS x(%I %s))',object_pairs,object_schema,object_table,cfg#>>'{object,key}',cfg#>>'{object,key}',cfg#>>'{object,key}',cfg#>>'{object,key}',object_key_type);
        root_pairs:=root_pairs||format(')||jsonb_build_object(%L,%s',cfg#>>'{object,name}',object_expr);
    END IF;
    IF cfg?'array' THEN
        pair_count:=0;
        FOR r IN SELECT f.key,f.value#>>'{}' value,t.typname FROM jsonb_each(cfg#>'{array,fields}') f JOIN pg_attribute a ON a.attrelid=array_rel AND a.attname=f.value#>>'{}' JOIN pg_type t ON t.oid=a.atttypid LOOP json_expr:=CASE WHEN r.typname='timestamptz' THEN format('CASE WHEN isfinite(a.%1$I) THEN to_char(a.%1$I AT TIME ZONE ''UTC'',''YYYY-MM-DD"T"HH24:MI:SS.US"Z"'')||CASE WHEN extract(year FROM a.%1$I AT TIME ZONE ''UTC'')<0 THEN '' BC'' ELSE '''' END ELSE a.%1$I::text END',r.value) ELSE format('a.%I',r.value) END;array_pairs:=array_pairs||CASE WHEN array_pairs='' THEN '' WHEN pair_count%40=0 THEN ')||jsonb_build_object(' ELSE ',' END||format('%L,%s',r.key,json_expr);pair_count:=pair_count+1; END LOOP;
        SELECT t.typname INTO typ FROM pg_attribute x JOIN pg_type t ON t.oid=x.atttypid WHERE x.attrelid=array_rel AND x.attname=cfg#>>'{array,order_by}';
        order_expr:=format('a.%I%s',cfg#>>'{array,order_by}',CASE WHEN typ IN ('text','varchar','bpchar') THEN ' COLLATE "C"' ELSE '' END);
        SELECT t.typname INTO typ FROM pg_attribute x JOIN pg_type t ON t.oid=x.atttypid WHERE x.attrelid=array_rel AND x.attname=cfg#>>'{array,key}';
        order_expr:=order_expr||format(',a.%I%s',cfg#>>'{array,key}',CASE WHEN typ IN ('text','varchar','bpchar') THEN ' COLLATE "C"' ELSE '' END);
        qbounded:=format('%I.%I',vp[1],vp[2]||'__bounded_array');
        array_expr:=format('CASE WHEN %s((SELECT count(*) FROM (SELECT 1 FROM %I.%I a WHERE a.%I=r.%I LIMIT %s) bounded)) THEN coalesce((SELECT jsonb_agg(jsonb_build_object(%s) ORDER BY %s) FROM %I.%I a WHERE a.%I=r.%I),''[]''::jsonb) END',qbounded,array_schema,array_table,cfg#>>'{array,parent_fk}',cfg#>>'{root,key}',(cfg#>>'{limits,stored_children}')::integer+1,array_pairs,order_expr,array_schema,array_table,cfg#>>'{array,parent_fk}',cfg#>>'{root,key}');
        root_pairs:=root_pairs||format(')||jsonb_build_object(%L,%s',cfg#>>'{array,name}',array_expr);
    END IF;
    payload:=format('jsonb_build_object(''_id'',%s%s)',root_key_json_expr,root_pairs);
    etag_payload:='d.payload';
    IF cfg?'object' AND NOT (cfg#>>'{object,etag}')::boolean THEN
        etag_payload:=format('jsonb_set(d.payload,ARRAY[%L],CASE WHEN jsonb_typeof(d.payload->%L)=''object'' THEN jsonb_build_object(%L,d.payload#>ARRAY[%L,%L]) ELSE ''null''::jsonb END)',cfg#>>'{object,name}',cfg#>>'{object,name}',object_key_field,cfg#>>'{object,name}',object_key_field);
    END IF;
    qview:=format('%I.%I',vp[1],vp[2]);qinsert:=format('%I.%I',vp[1],vp[2]||'__insert');qupdate:=format('%I.%I',vp[1],vp[2]||'__update');qdelete:=format('%I.%I',vp[1],vp[2]||'__delete');qdelete_document:=format('%I.%I',vp[1],vp[2]||'__delete_document');qcheck:=format('%I.%I',vp[1],vp[2]||'__check');qguard:=format('%I.%I',vp[1],vp[2]||'__guard');
    FOR s IN SELECT unnest(ARRAY['root','object','array']) LOOP
        IF NOT cfg?s THEN CONTINUE; END IF;
        tp:=parse_ident(cfg#>>ARRAY[s,'table']);
        qrel:=format('%I.%I',tp[1],tp[2]);
        qbinding:=format('%I.%I',vp[1],vp[2]||'__'||s||'_binding');
        binding_columns:=ARRAY[cfg#>>ARRAY[s,'key']]||ARRAY(SELECT value FROM jsonb_each_text(cfg#>ARRAY[s,'fields']));
        IF s='root' AND cfg?'object' THEN binding_columns:=array_append(binding_columns,cfg#>>'{object,root_fk}'); END IF;
        IF s='array' THEN binding_columns:=binding_columns||ARRAY[cfg#>>'{array,parent_fk}',cfg#>>'{array,order_by}']; END IF;
        binding_columns:=ARRAY(SELECT DISTINCT x FROM unnest(binding_columns)x);
        SELECT c.conname INTO binding_pk_name
        FROM pg_constraint c JOIN pg_attribute a
          ON a.attrelid=c.conrelid AND a.attnum=c.conkey[1]
        WHERE c.conrelid=to_regclass(qrel) AND c.contype='p'
          AND cardinality(c.conkey)=1 AND a.attname=cfg#>>ARRAY[s,'key'];
        SELECT array_agg(x.ordinal ORDER BY x.name) INTO binding_ordinals
        FROM (
            SELECT c.name,row_number() OVER (ORDER BY a.attnum)::integer AS ordinal
            FROM unnest(binding_columns)c(name)
            JOIN pg_attribute a ON a.attrelid=to_regclass(qrel)
                               AND a.attname=c.name AND a.attnum>0 AND NOT a.attisdropped
        )x;
        binding_columns:=ARRAY(SELECT x FROM unnest(binding_columns)x ORDER BY x);
        health_bindings:=health_bindings||jsonb_build_object(s,jsonb_build_object(
          'table',qrel,'binding_view',qbinding,'primary_key',binding_pk_name,
          'key',cfg#>>ARRAY[s,'key'],'columns',to_jsonb(binding_columns),
          'ordinals',to_jsonb(binding_ordinals)));
        binding_ddl:=binding_ddl||format('CREATE VIEW %s WITH (security_invoker=true) AS SELECT %s FROM %s binding_source WHERE false OFFSET 0;',qbinding,(SELECT string_agg(format('binding_source.%I',x),',') FROM unnest(binding_columns)x),qrel)||E'\n';
        relation_checks:=relation_checks||format('IF NOT EXISTS(SELECT 1 FROM pg_constraint c JOIN pg_attribute a ON a.attrelid=c.conrelid AND a.attnum=c.conkey[1] WHERE c.conrelid=to_regclass(%L) AND c.contype=''p'' AND cardinality(c.conkey)=1 AND c.conname=%L AND a.attname=%L) THEN RAISE EXCEPTION USING ERRCODE=''PT422'',MESSAGE=''source relation role changed; regenerate the duality view'';END IF;',qrel,binding_pk_name,cfg#>>ARRAY[s,'key']);
        relation_checks:=relation_checks||format('IF (SELECT count(*) FROM unnest(%L::text[],%L::integer[]) expected(attname,ordinal) JOIN LATERAL (SELECT a.attname,row_number() OVER (ORDER BY a.attnum)::integer ordinal FROM pg_attribute a WHERE a.attrelid=to_regclass(%L) AND a.attnum>0 AND NOT a.attisdropped AND EXISTS(SELECT 1 FROM pg_rewrite rw JOIN pg_depend d ON d.classid=''pg_rewrite''::regclass AND d.objid=rw.oid AND d.refclassid=''pg_class''::regclass WHERE rw.ev_class=to_regclass(%L) AND d.refobjid=to_regclass(%L) AND d.refobjsubid=a.attnum)) current USING(attname,ordinal))<>%s THEN RAISE EXCEPTION USING ERRCODE=''PT422'',MESSAGE=''source relation or column binding changed; regenerate the duality view'';END IF;',binding_columns::text,binding_ordinals::text,qrel,qbinding,qrel,cardinality(binding_columns));
        relation_checks:=relation_checks||format('IF EXISTS(SELECT 1 FROM pg_class c WHERE c.oid=to_regclass(%L) AND c.relkind=''r'' AND EXISTS(SELECT 1 FROM pg_inherits i WHERE i.inhparent=c.oid)) THEN RAISE EXCEPTION USING ERRCODE=''PT422'',MESSAGE=''source relation gained unsupported classic inheritance descendants; regenerate the duality view'';END IF;',qrel);
    END LOOP;
    runtime_enforced_clause:=CASE WHEN current_setting('server_version_num')::integer>=180000 THEN 'c.conenforced' ELSE 'true' END;
    IF cfg?'object' THEN
        relation_checks:=relation_checks||format('IF NOT EXISTS(SELECT 1 FROM pg_constraint c JOIN pg_attribute fk ON fk.attrelid=c.conrelid AND fk.attnum=c.conkey[1] JOIN pg_attribute pk ON pk.attrelid=c.confrelid AND pk.attnum=c.confkey[1] WHERE c.conrelid=to_regclass(%L) AND c.confrelid=to_regclass(%L) AND c.contype=''f'' AND c.conkey=ARRAY[fk.attnum]::smallint[] AND c.confkey=ARRAY[pk.attnum]::smallint[] AND fk.attname=%L AND pk.attname=%L AND NOT c.condeferrable AND c.convalidated AND %s) THEN RAISE EXCEPTION USING ERRCODE=''PT422'',MESSAGE=''source relation role changed; regenerate the duality view'';END IF;',format('%I.%I',root_schema,root_table),format('%I.%I',object_schema,object_table),cfg#>>'{object,root_fk}',cfg#>>'{object,key}',runtime_enforced_clause);
    END IF;
    IF cfg?'array' THEN
        relation_checks:=relation_checks||format('IF NOT EXISTS(SELECT 1 FROM pg_constraint c JOIN pg_attribute fk ON fk.attrelid=c.conrelid AND fk.attnum=c.conkey[1] JOIN pg_attribute pk ON pk.attrelid=c.confrelid AND pk.attnum=c.confkey[1] WHERE c.conrelid=to_regclass(%L) AND c.confrelid=to_regclass(%L) AND c.contype=''f'' AND c.conkey=ARRAY[fk.attnum]::smallint[] AND c.confkey=ARRAY[pk.attnum]::smallint[] AND fk.attname=%L AND pk.attname=%L AND NOT c.condeferrable AND c.convalidated AND c.confdeltype IN (''a'',''r'') AND %s) THEN RAISE EXCEPTION USING ERRCODE=''PT422'',MESSAGE=''source relation role changed; regenerate the duality view'';END IF;',format('%I.%I',array_schema,array_table),format('%I.%I',root_schema,root_table),cfg#>>'{array,parent_fk}',cfg#>>'{root,key}',runtime_enforced_clause);
    END IF;
    SELECT encode(sha256(convert_to(pg_get_functiondef('jsontailor.duality_view_ddl(text,jsonb)'::regprocedure),'UTF8')),'hex') INTO generator_hash;
    metadata:=jsonb_build_object('format',1,'spec',cfg,
      'generator',jsonb_build_object('version','0.2.0','hash',generator_hash),
      'health',jsonb_build_object('bindings',health_bindings));
    guard_checks:=relation_checks;
    IF cfg?'array' THEN
      index_checks:=format($index$IF EXISTS(
        WITH RECURSIVE sources(rel) AS (SELECT to_regclass(%L)::oid UNION ALL
          SELECT i.inhrelid FROM pg_inherits i JOIN sources s ON s.rel=i.inhparent)
        SELECT 1 FROM sources s WHERE NOT EXISTS(
          SELECT 1 FROM pg_index i JOIN pg_class ic ON ic.oid=i.indexrelid
          JOIN pg_am am ON am.oid=ic.relam
          JOIN pg_attribute fk ON fk.attrelid=s.rel AND fk.attname=%L AND NOT fk.attisdropped
          JOIN pg_attribute ord ON ord.attrelid=s.rel AND ord.attname=%L AND NOT ord.attisdropped
          JOIN pg_attribute pk ON pk.attrelid=s.rel AND pk.attname=%L AND NOT pk.attisdropped
          WHERE i.indrelid=s.rel AND i.indisvalid AND i.indisready AND i.indislive
            AND i.indpred IS NULL AND i.indexprs IS NULL AND am.amname='btree'
            AND i.indnkeyatts>=CASE WHEN ord.attnum IN(fk.attnum,pk.attnum) THEN 2 ELSE 3 END
            AND i.indkey[0]=fk.attnum
            AND i.indkey[1]=CASE WHEN ord.attnum=fk.attnum THEN pk.attnum ELSE ord.attnum END
            AND (ord.attnum IN(fk.attnum,pk.attnum) OR i.indkey[2]=pk.attnum))) THEN
        RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='valid child parent-FK/order/key index required';END IF;$index$,
        cfg#>>'{array,table}',cfg#>>'{array,parent_fk}',cfg#>>'{array,order_by}',cfg#>>'{array,key}');
      bounded_body:=format($bounded$BEGIN
        IF visible_count IS NULL OR visible_count>%s THEN
          RAISE EXCEPTION USING ERRCODE='PT413',MESSAGE='stored child limit exceeded';END IF;
        RETURN true;END$bounded$,cfg#>>'{limits,stored_children}');
      bounded_ddl:=format('CREATE FUNCTION %s(visible_count bigint) RETURNS boolean LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path=pg_catalog,pg_temp AS %L;',qbounded,bounded_body)||E'\n';
    END IF;
    check_body:=format('DECLARE cfg constant jsonb:=%L::jsonb; BEGIN %s %s RETURN jsonb_build_object(''status'',''OK'',''generator_version'',''0.2.0'',''generator_hash'',%L); END',cfg,guard_checks,index_checks,generator_hash);
    guard_lock_targets:=ARRAY[format('%I.%I',root_schema,root_table)];
    IF cfg?'object' THEN guard_lock_targets:=array_append(guard_lock_targets,format('%I.%I',object_schema,object_table));END IF;
    IF cfg?'array' THEN guard_lock_targets:=array_append(guard_lock_targets,format('%I.%I',array_schema,array_table));END IF;
    source_lock:=format('BEGIN LOCK TABLE %s IN ACCESS SHARE MODE; EXCEPTION WHEN undefined_table OR invalid_schema_name THEN RAISE EXCEPTION USING ERRCODE=''PT422'',MESSAGE=''source relation role changed; regenerate the duality view'';END;',array_to_string(guard_lock_targets,','));
    guard_body:=format('BEGIN IF current_setting(''transaction_isolation'')<>''read committed'' THEN RAISE EXCEPTION USING ERRCODE=''0A000'',MESSAGE=''document writes require READ COMMITTED isolation'';END IF; %s %s RETURN NULL; END',source_lock,guard_checks);
    relation_checks:='';
    ddl:=binding_ddl||bounded_ddl||format('CREATE VIEW %s WITH (security_invoker=true) AS SELECT r.%I AS _id,d.payload||jsonb_build_object(''_metadata'',jsonb_build_object(''etag'',upper(encode(substr(sha256(convert_to((%s)::text,''UTF8'')),1,16),''hex'')))) AS data FROM %I.%I r CROSS JOIN LATERAL (SELECT %s AS payload OFFSET 0)d;',qview,cfg#>>'{root,key}',etag_payload,root_schema,root_table,payload);

    body:=format($body$
DECLARE cfg constant jsonb:=%L::jsonb; doc jsonb; cur jsonb; el jsonb; oldel jsonb; bad text; unknown_field text; violation_schema text; violation_table text; violation_constraint text; idj jsonb; keyj jsonb; sql_kind text; sql_type text; sql_typname text; cols text[]; vals text[]; map jsonb; mapped jsonb; sets text; diff text; col_list text; select_list text; record_def text; n int; expected int; new_explicit int:=0; locked_n int:=0; changed boolean:=false; all_full boolean:=false; array_pk_deferrable boolean:=false; root_id %s;
BEGIN
  IF current_setting('transaction_isolation')<>'read committed' THEN
    RAISE EXCEPTION USING ERRCODE='0A000',MESSAGE='document writes require READ COMMITTED isolation';END IF;
  %s
  IF TG_OP<>'DELETE' THEN
    IF octet_length(NEW.data::text)>(cfg#>>'{limits,request_bytes}')::integer THEN
      RAISE EXCEPTION USING ERRCODE='PT413',MESSAGE='document byte limit exceeded';END IF;
    IF EXISTS(WITH RECURSIVE nodes(value,depth) AS (
      SELECT NEW.data,1 UNION ALL
      SELECT child.value,n.depth+1 FROM nodes n CROSS JOIN LATERAL (
        SELECT value FROM jsonb_each(CASE WHEN jsonb_typeof(n.value)='object' THEN n.value ELSE '{}'::jsonb END)
        UNION ALL SELECT value FROM jsonb_array_elements(CASE WHEN jsonb_typeof(n.value)='array' THEN n.value ELSE '[]'::jsonb END)) child
      WHERE n.depth<=(cfg#>>'{limits,json_depth}')::integer)
      SELECT 1 FROM nodes WHERE depth>(cfg#>>'{limits,json_depth}')::integer
        AND jsonb_typeof(value) IN ('object','array')) THEN
      RAISE EXCEPTION USING ERRCODE='PT413',MESSAGE='document JSON depth limit exceeded';END IF;
    IF cfg?'array' AND jsonb_typeof(NEW.data->(cfg#>>'{array,name}'))='array'
      AND jsonb_array_length(NEW.data->(cfg#>>'{array,name}'))>(cfg#>>'{limits,supplied_children}')::integer THEN
      RAISE EXCEPTION USING ERRCODE='PT413',MESSAGE='supplied child limit exceeded';END IF;
  END IF;
  IF cfg?'array' THEN
    SELECT c.condeferrable INTO array_pk_deferrable
    FROM pg_constraint c JOIN pg_attribute a ON a.attrelid=c.conrelid AND a.attnum=c.conkey[1]
    WHERE c.conrelid=to_regclass(cfg#>>'{array,table}') AND c.contype='p'
      AND cardinality(c.conkey)=1 AND a.attname=cfg#>>'{array,key}';
  END IF;
  IF TG_OP='INSERT' THEN
    IF NOT (cfg#>>'{root,insert}')::boolean THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='root insert is disabled'; END IF;
    doc:=NEW.data;
    IF jsonb_typeof(doc) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document must be an object'; END IF;
    IF NEW._id IS NOT NULL AND NOT (doc?'_id') THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='_id column requires _id in the document';END IF;
    IF doc?'_id' AND doc->'_id'='null'::jsonb THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='_id must not be null'; END IF;
    IF doc?'_id' AND doc->'_id'<>'null'::jsonb THEN
      SELECT CASE WHEN t.typname=ANY(ARRAY['text','varchar','bpchar','date','timestamp','timestamptz','uuid']) THEN 'string' WHEN t.typname=ANY(ARRAY['int2','int4','int8','numeric']) THEN 'number' WHEN t.typname='bool' THEN 'boolean' END,format_type(a.atttypid,a.atttypmod),t.typname INTO sql_kind,sql_type,sql_typname FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid WHERE a.attrelid=to_regclass(cfg#>>'{root,table}') AND a.attname=cfg#>>'{root,key}' AND a.attnum>0 AND NOT a.attisdropped;
      IF jsonb_typeof(doc->'_id') IS DISTINCT FROM sql_kind AND NOT (sql_typname='numeric' AND jsonb_typeof(doc->'_id')='string' AND doc->>'_id'=ANY(ARRAY['NaN','Infinity','-Infinity'])) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='_id has wrong JSON type';END IF;
      IF NOT pg_input_is_valid(doc->>'_id',sql_type) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
      IF EXISTS(SELECT 1 FROM pg_attribute a WHERE a.attrelid=to_regclass(cfg#>>'{root,table}') AND a.attname=cfg#>>'{root,key}' AND a.attidentity='a' AND a.attnum>0 AND NOT a.attisdropped) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='explicit value is not allowed for a GENERATED ALWAYS identity';END IF;
      IF sql_kind='number' THEN EXECUTE format('SELECT to_jsonb(x.v) IS DISTINCT FROM $1 FROM jsonb_to_record(jsonb_build_object(''v'',$1)) AS x(v %%s)',sql_type) INTO changed USING doc->'_id';IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='_id loses precision in the mapped SQL type';END IF;END IF;
      IF NEW._id IS NOT NULL THEN EXECUTE format('SELECT x.v IS DISTINCT FROM $2 FROM jsonb_to_record(jsonb_build_object(''v'',$1)) AS x(v %%s)',sql_type) INTO changed USING doc->'_id',NEW._id;IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='_id differs';END IF;END IF;
    END IF;
    SELECT x INTO bad FROM jsonb_object_keys(doc)x WHERE x<>ALL(ARRAY['_id','_metadata']||ARRAY(SELECT key FROM jsonb_each(cfg#>'{root,fields}'))||CASE WHEN cfg?'object' THEN ARRAY[cfg#>>'{object,name}'] ELSE ARRAY[]::text[] END||CASE WHEN cfg?'array' THEN ARRAY[cfg#>>'{array,name}'] ELSE ARRAY[]::text[] END) LIMIT 1;
    IF bad IS NOT NULL THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('unknown field %%s',bad); END IF;
    IF doc?'_metadata' AND jsonb_typeof(doc->'_metadata') IS DISTINCT FROM 'object' THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='_metadata must be an object';END IF;
    IF cfg?'object' AND doc?(cfg#>>'{object,name}') THEN
      IF jsonb_typeof(doc->(cfg#>>'{object,name}')) NOT IN ('object','null') THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='object field has wrong type';END IF;
      IF jsonb_typeof(doc->(cfg#>>'{object,name}'))='object' THEN
        SELECT x INTO bad FROM jsonb_object_keys(doc->(cfg#>>'{object,name}'))x WHERE x<>ALL(ARRAY(SELECT key FROM jsonb_each(cfg#>'{object,fields}'))) LIMIT 1;
        IF bad IS NOT NULL THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('unknown object field %%s',bad);END IF;
        SELECT key INTO bad FROM jsonb_each_text(cfg#>'{object,fields}') WHERE value=cfg#>>'{object,key}';
        IF NOT (doc->(cfg#>>'{object,name}'))?bad OR doc#>ARRAY[cfg#>>'{object,name}',bad]='null'::jsonb THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='object key is required';END IF;
        SELECT CASE WHEN t.typname=ANY(ARRAY['text','varchar','bpchar','date','timestamp','timestamptz','uuid']) THEN 'string' WHEN t.typname=ANY(ARRAY['int2','int4','int8','numeric']) THEN 'number' WHEN t.typname='bool' THEN 'boolean' END,format_type(a.atttypid,a.atttypmod),t.typname INTO sql_kind,sql_type,sql_typname FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid WHERE a.attrelid=to_regclass(cfg#>>'{object,table}') AND a.attname=cfg#>>'{object,key}' AND a.attnum>0 AND NOT a.attisdropped;
        IF jsonb_typeof(doc#>ARRAY[cfg#>>'{object,name}',bad]) IS DISTINCT FROM sql_kind AND NOT (sql_typname='numeric' AND jsonb_typeof(doc#>ARRAY[cfg#>>'{object,name}',bad])='string' AND doc#>>ARRAY[cfg#>>'{object,name}',bad]=ANY(ARRAY['NaN','Infinity','-Infinity'])) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='object key has wrong JSON type';END IF;
        IF NOT pg_input_is_valid(doc#>>ARRAY[cfg#>>'{object,name}',bad],sql_type) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
        IF sql_kind='number' THEN EXECUTE format('SELECT to_jsonb(x.v) IS DISTINCT FROM $1 FROM jsonb_to_record(jsonb_build_object(''v'',$1)) AS x(v %%s)',sql_type) INTO changed USING doc#>ARRAY[cfg#>>'{object,name}',bad];IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='object key loses precision in the mapped SQL type';END IF;END IF;
        IF EXISTS(
          SELECT 1 FROM jsonb_each(cfg#>'{object,fields}') f
          JOIN pg_attribute a ON a.attrelid=to_regclass(cfg#>>'{object,table}')
           AND a.attname=f.value#>>'{}' AND a.attnum>0 AND NOT a.attisdropped
          JOIN pg_type t ON t.oid=a.atttypid
          WHERE doc#>ARRAY[cfg#>>'{object,name}',f.key]<>'null'::jsonb
            AND jsonb_typeof(doc#>ARRAY[cfg#>>'{object,name}',f.key]) IS DISTINCT FROM CASE WHEN t.typname=ANY(ARRAY['text','varchar','bpchar','date','timestamp','timestamptz','uuid']) THEN 'string' WHEN t.typname=ANY(ARRAY['int2','int4','int8','numeric']) THEN 'number' WHEN t.typname='bool' THEN 'boolean' END
            AND NOT (t.typname='numeric' AND jsonb_typeof(doc#>ARRAY[cfg#>>'{object,name}',f.key])='string' AND doc#>>ARRAY[cfg#>>'{object,name}',f.key]=ANY(ARRAY['NaN','Infinity','-Infinity']))
        ) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='object field has wrong JSON type';END IF;
        IF EXISTS(
          SELECT 1 FROM jsonb_each(cfg#>'{object,fields}') f
          JOIN pg_attribute a ON a.attrelid=to_regclass(cfg#>>'{object,table}')
           AND a.attname=f.value#>>'{}' AND a.attnum>0 AND NOT a.attisdropped
          WHERE doc#>ARRAY[cfg#>>'{object,name}',f.key]<>'null'::jsonb
            AND NOT pg_input_is_valid(doc#>>ARRAY[cfg#>>'{object,name}',f.key],format_type(a.atttypid,a.atttypmod))
        ) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
      END IF;
    END IF;
    IF EXISTS(
      SELECT 1 FROM jsonb_each(cfg#>'{root,fields}') f
      JOIN pg_attribute a ON a.attrelid=to_regclass(cfg#>>'{root,table}')
       AND a.attname=f.value#>>'{}' AND a.attnum>0 AND NOT a.attisdropped
      WHERE doc?f.key AND doc->f.key<>'null'::jsonb
        AND NOT pg_input_is_valid(doc->>f.key,format_type(a.atttypid,a.atttypmod))
    ) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
    FOR bad,keyj IN SELECT key,value FROM jsonb_each(cfg#>'{root,fields}') LOOP
      IF doc?bad AND doc->bad<>'null'::jsonb THEN
        SELECT CASE WHEN t.typname=ANY(ARRAY['text','varchar','bpchar','date','timestamp','timestamptz','uuid']) THEN 'string' WHEN t.typname=ANY(ARRAY['int2','int4','int8','numeric']) THEN 'number' WHEN t.typname='bool' THEN 'boolean' END,format_type(a.atttypid,a.atttypmod),t.typname INTO sql_kind,sql_type,sql_typname FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid WHERE a.attrelid=to_regclass(cfg#>>'{root,table}') AND a.attname=keyj#>>'{}' AND a.attnum>0 AND NOT a.attisdropped;
        IF jsonb_typeof(doc->bad) IS DISTINCT FROM sql_kind AND NOT (sql_typname='numeric' AND jsonb_typeof(doc->bad)='string' AND doc->>bad=ANY(ARRAY['NaN','Infinity','-Infinity'])) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('field %%s has wrong JSON type',bad);END IF;
        -- The changing type name must not be cached as a stable expression.
        IF NOT pg_input_is_valid(doc->>bad,concat(sql_type)) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
        IF sql_typname='numeric' AND sql_type<>'numeric' AND doc->>bad=ANY(ARRAY['Infinity','-Infinity']) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
        IF sql_kind='number' THEN EXECUTE format('SELECT to_jsonb(x.v) IS DISTINCT FROM $1 FROM jsonb_to_record(jsonb_build_object(''v'',$1)) AS x(v %%s)',sql_type) INTO changed USING doc->bad;IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('field %%s loses precision in the mapped SQL type',bad);END IF;END IF;
      END IF;
    END LOOP;
    IF cfg?'array' AND doc?(cfg#>>'{array,name}') AND jsonb_typeof(doc->(cfg#>>'{array,name}')) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array field must be an array'; END IF;
    IF cfg?'array' AND jsonb_array_length(coalesce(doc->(cfg#>>'{array,name}'),'[]'))>0 AND NOT (cfg#>>'{array,insert}')::boolean THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array insert is disabled'; END IF;
    IF cfg?'array' THEN
      SELECT key INTO bad FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value=cfg#>>'{array,key}';
      IF EXISTS(SELECT 1 FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]')) e WHERE e.value?bad)
         AND EXISTS(SELECT 1 FROM pg_attribute a WHERE a.attrelid=to_regclass(cfg#>>'{array,table}') AND a.attname=cfg#>>'{array,key}' AND a.attidentity='a' AND a.attnum>0 AND NOT a.attisdropped)
      THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='explicit value is not allowed for a GENERATED ALWAYS array key';END IF;
      FOR el IN SELECT value FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]')) LOOP
        IF jsonb_typeof(el)<>'object' THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element must be an object';END IF;
        SELECT x INTO unknown_field FROM jsonb_object_keys(el)x WHERE x<>ALL(ARRAY(SELECT key FROM jsonb_each(cfg#>'{array,fields}'))) LIMIT 1;
        IF unknown_field IS NOT NULL THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('unknown array field %%s',unknown_field);END IF;
        IF el?bad AND el->bad='null'::jsonb THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array key must not be null';END IF;
      END LOOP;
      FOR unknown_field,keyj IN SELECT key,value FROM jsonb_each(cfg#>'{array,fields}') LOOP
        SELECT CASE WHEN t.typname=ANY(ARRAY['text','varchar','bpchar','date','timestamp','timestamptz','uuid']) THEN 'string' WHEN t.typname=ANY(ARRAY['int2','int4','int8','numeric']) THEN 'number' WHEN t.typname='bool' THEN 'boolean' END,format_type(a.atttypid,a.atttypmod),t.typname INTO sql_kind,sql_type,sql_typname FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid WHERE a.attrelid=to_regclass(cfg#>>'{array,table}') AND a.attname=keyj#>>'{}' AND a.attnum>0 AND NOT a.attisdropped;
        IF EXISTS(SELECT 1 FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]')) e WHERE e.value?unknown_field AND e.value->unknown_field<>'null'::jsonb AND jsonb_typeof(e.value->unknown_field) IS DISTINCT FROM sql_kind AND NOT (sql_typname='numeric' AND jsonb_typeof(e.value->unknown_field)='string' AND e.value->>unknown_field=ANY(ARRAY['NaN','Infinity','-Infinity']))) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('array field %%s has wrong JSON type',unknown_field);END IF;
        IF EXISTS(SELECT 1 FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]')) e WHERE e.value?unknown_field AND e.value->unknown_field<>'null'::jsonb AND NOT pg_input_is_valid(e.value->>unknown_field,sql_type)) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
        IF sql_kind='number' THEN EXECUTE format('SELECT EXISTS(SELECT 1 FROM jsonb_array_elements($1)e CROSS JOIN LATERAL jsonb_to_record(jsonb_build_object(''v'',e.value->$2)) AS x(v %%s) WHERE e.value?$2 AND e.value->$2<>''null''::jsonb AND to_jsonb(x.v) IS DISTINCT FROM e.value->$2)',sql_type) INTO changed USING coalesce(doc->(cfg#>>'{array,name}'),'[]'),unknown_field;IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('array field %%s loses precision in the mapped SQL type',unknown_field);END IF;END IF;
      END LOOP;
      IF (SELECT count(*) FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]'))e WHERE e?bad)<>(SELECT count(DISTINCT e->bad) FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]'))e WHERE e?bad) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='duplicate array key';END IF;
      SELECT coalesce(jsonb_agg(jsonb_build_object(cfg#>>'{array,key}',e.value->bad)),'[]'::jsonb) INTO mapped FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]'))e WHERE e.value?bad;
      SELECT string_agg(format('%%I %%s',a.attname,format_type(a.atttypid,a.atttypmod)),',' ORDER BY a.attnum) INTO record_def FROM pg_attribute a WHERE a.attrelid=to_regclass(cfg#>>'{array,table}') AND a.attname=ANY(ARRAY[cfg#>>'{array,parent_fk}']||ARRAY(SELECT value FROM jsonb_each_text(cfg#>'{array,fields}'))) AND a.attnum>0 AND NOT a.attisdropped;
      EXECUTE format('SELECT count(*)<>count(DISTINCT x.%%I) FROM jsonb_to_recordset($1) AS x(%%s) WHERE x.%%I IS NOT NULL',cfg#>>'{array,key}',record_def,cfg#>>'{array,key}') INTO changed USING mapped;
      IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='duplicate typed array key';END IF;
    END IF;
    cols:=ARRAY[]::text[];map:='{}';
    IF doc?'_id' THEN cols:=array_append(cols,cfg#>>'{root,key}');map:=map||jsonb_build_object(cfg#>>'{root,key}',doc->'_id'); END IF;
    FOR bad,keyj IN SELECT key,value FROM jsonb_each(cfg#>'{root,fields}') LOOP IF doc?bad THEN cols:=array_append(cols,keyj#>>'{}');map:=map||jsonb_build_object(keyj#>>'{}',doc->bad); END IF; END LOOP;
    IF cfg?'object' AND doc?(cfg#>>'{object,name}') THEN cols:=array_append(cols,cfg#>>'{object,root_fk}');map:=map||jsonb_build_object(cfg#>>'{object,root_fk}',doc#>ARRAY[cfg#>>'{object,name}',%L]); END IF;
    IF cardinality(cols)=0 THEN EXECUTE format('INSERT INTO %%I.%%I DEFAULT VALUES RETURNING %%I',%L,%L,%L) INTO root_id;
    ELSE
      SELECT string_agg(format('%%I %%s',a.attname,format_type(a.atttypid,a.atttypmod)),',' ORDER BY u.ord) INTO record_def FROM unnest(cols) WITH ORDINALITY u(name,ord) JOIN pg_attribute a ON a.attrelid=to_regclass(cfg#>>'{root,table}') AND a.attname=u.name AND a.attnum>0 AND NOT a.attisdropped;
      EXECUTE format('INSERT INTO %%I.%%I(%%s) SELECT %%s FROM jsonb_to_record($1) AS x(%%s) /* source_hex %%s.%%s */ RETURNING %%I',%L,%L,(SELECT string_agg(quote_ident(x),',') FROM unnest(cols)x),(SELECT string_agg('x.'||quote_ident(x),',') FROM unnest(cols)x),record_def,encode(convert_to(%L,'UTF8'),'hex'),encode(convert_to(%L,'UTF8'),'hex'),%L) USING map INTO root_id;
    END IF;
    idj:=to_jsonb(root_id);
    IF cfg?'array' THEN
      SELECT string_agg(format('%%I %%s',a.attname,format_type(a.atttypid,a.atttypmod)),',' ORDER BY a.attnum) INTO record_def FROM pg_attribute a WHERE a.attrelid=to_regclass(cfg#>>'{array,table}') AND a.attname=ANY(ARRAY[cfg#>>'{array,parent_fk}']||ARRAY(SELECT value FROM jsonb_each_text(cfg#>'{array,fields}'))) AND a.attnum>0 AND NOT a.attisdropped;
      -- Validate element types before choosing the bulk or fallback path.
      IF EXISTS(SELECT 1 FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]'))e WHERE jsonb_typeof(e.value)<>'object') THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element must be an object';END IF;
      SELECT key INTO bad FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value=cfg#>>'{array,key}';
      -- A single recordset INSERT is safe when every non-key field is present.
      -- Otherwise retain the per-element path so omitted fields use defaults.
      all_full:=NOT EXISTS(SELECT 1 FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]'))e CROSS JOIN jsonb_each_text(cfg#>'{array,fields}')f WHERE f.value<>cfg#>>'{array,key}' AND NOT e.value?f.key);
      IF jsonb_array_length(coalesce(doc->(cfg#>>'{array,name}'),'[]'))=0 THEN
        NULL;
      ELSIF all_full AND jsonb_array_length(doc->(cfg#>>'{array,name}'))>1 THEN
        SELECT coalesce(jsonb_agg((SELECT coalesce(jsonb_object_agg(f.value,e.value->f.key),'{}'::jsonb) FROM jsonb_each_text(cfg#>'{array,fields}')f WHERE e.value?f.key)||jsonb_build_object(cfg#>>'{array,parent_fk}',idj)),'[]'::jsonb) INTO mapped FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]'))e;
        SELECT count(*) FILTER(WHERE value?bad),count(*) FILTER(WHERE NOT value?bad) INTO n,expected FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]'));
        IF n>0 THEN
          SELECT format('%%I',cfg#>>'{array,parent_fk}')||','||string_agg(format('%%I',value),','),format('x.%%I',cfg#>>'{array,parent_fk}')||','||string_agg(format('x.%%I',value),',') INTO col_list,select_list FROM jsonb_each_text(cfg#>'{array,fields}');
          IF array_pk_deferrable THEN
            diff:=format('INSERT INTO %%I.%%I(%%s) SELECT %%s FROM jsonb_to_recordset($1) AS x(%%s) WHERE x.%%I IS NOT NULL AND NOT EXISTS(SELECT 1 FROM %%I.%%I t WHERE t.%%I=x.%%I)',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],col_list,select_list,record_def,cfg#>>'{array,key}',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],cfg#>>'{array,key}',cfg#>>'{array,key}');
            BEGIN EXECUTE diff USING mapped;EXCEPTION WHEN unique_violation THEN GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;SELECT EXISTS(SELECT 1 FROM pg_constraint c JOIN pg_class t ON t.oid=c.conrelid JOIN pg_namespace ns ON ns.oid=t.relnamespace JOIN pg_attribute a ON a.attrelid=c.conrelid AND a.attnum=c.conkey[1] WHERE ns.nspname=violation_schema AND t.relname=violation_table AND c.conname=violation_constraint AND c.contype='p' AND cardinality(c.conkey)=1 AND a.attname=cfg#>>'{array,key}' AND (c.conrelid=to_regclass(cfg#>>'{array,table}') OR c.conrelid IN(SELECT relid FROM pg_partition_tree(to_regclass(cfg#>>'{array,table}'))))) INTO changed;IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array key does not belong to document';ELSE RAISE;END IF;WHEN check_violation THEN GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;IF EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass(cfg#>>'{array,table}') AND relkind='p') AND coalesce(violation_constraint,'')='' AND violation_schema=(parse_ident(cfg#>>'{array,table}'))[1] AND violation_table=(parse_ident(cfg#>>'{array,table}'))[2] THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element does not match an available partition';ELSE RAISE;END IF;END;
          ELSE
            diff:=format('INSERT INTO %%I.%%I(%%s) SELECT %%s FROM jsonb_to_recordset($1) AS x(%%s) WHERE x.%%I IS NOT NULL ON CONFLICT (%%I) DO NOTHING',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],col_list,select_list,record_def,cfg#>>'{array,key}',cfg#>>'{array,key}');
            IF EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass(cfg#>>'{array,table}') AND relkind='p') THEN BEGIN EXECUTE diff USING mapped;EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;IF coalesce(violation_constraint,'')='' AND violation_schema=(parse_ident(cfg#>>'{array,table}'))[1] AND violation_table=(parse_ident(cfg#>>'{array,table}'))[2] THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element does not match an available partition';ELSE RAISE;END IF;END;ELSE EXECUTE diff USING mapped;END IF;
          END IF;
          GET DIAGNOSTICS new_explicit=ROW_COUNT;IF new_explicit<>n THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array key does not belong to document';END IF;
        END IF;
        IF expected>0 THEN
          SELECT format('%%I',cfg#>>'{array,parent_fk}')||coalesce(','||string_agg(format('%%I',value),','),''),format('x.%%I',cfg#>>'{array,parent_fk}')||coalesce(','||string_agg(format('x.%%I',value),','),'') INTO col_list,select_list FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value<>cfg#>>'{array,key}';
          diff:=format('INSERT INTO %%I.%%I(%%s) SELECT %%s FROM jsonb_to_recordset($1) AS x(%%s) WHERE x.%%I IS NULL',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],col_list,select_list,record_def,cfg#>>'{array,key}');
          IF EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass(cfg#>>'{array,table}') AND relkind='p') THEN BEGIN EXECUTE diff USING mapped;EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;IF coalesce(violation_constraint,'')='' AND violation_schema=(parse_ident(cfg#>>'{array,table}'))[1] AND violation_table=(parse_ident(cfg#>>'{array,table}'))[2] THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element does not match an available partition';ELSE RAISE;END IF;END;ELSE EXECUTE diff USING mapped;END IF;
        END IF;
      ELSE
        FOR el IN SELECT value FROM jsonb_array_elements(coalesce(doc->(cfg#>>'{array,name}'),'[]')) LOOP
          cols:=ARRAY[cfg#>>'{array,parent_fk}'];map:=jsonb_build_object(cfg#>>'{array,parent_fk}',idj);
          FOR bad,keyj IN SELECT key,value FROM jsonb_each(cfg#>'{array,fields}') LOOP IF el?bad THEN cols:=array_append(cols,keyj#>>'{}');map:=map||jsonb_build_object(keyj#>>'{}',el->bad); END IF; END LOOP;
          SELECT key INTO bad FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value=cfg#>>'{array,key}';
          SELECT string_agg(format('%%I %%s',a.attname,format_type(a.atttypid,a.atttypmod)),',' ORDER BY u.ord) INTO record_def FROM unnest(cols) WITH ORDINALITY u(name,ord) JOIN pg_attribute a ON a.attrelid=to_regclass(cfg#>>'{array,table}') AND a.attname=u.name AND a.attnum>0 AND NOT a.attisdropped;
          diff:=format('INSERT INTO %%I.%%I(%%s) SELECT %%s FROM jsonb_to_record($1) AS x(%%s) /* source_hex %%s.%%s */',%L,%L,(SELECT string_agg(quote_ident(x),',')FROM unnest(cols)x),(SELECT string_agg('x.'||quote_ident(x),',')FROM unnest(cols)x),record_def,encode(convert_to(%L,'UTF8'),'hex'),encode(convert_to(%L,'UTF8'),'hex'));
          IF el?bad THEN
            IF array_pk_deferrable THEN diff:=diff||format(' WHERE NOT EXISTS(SELECT 1 FROM %%I.%%I t WHERE t.%%I=x.%%I)',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],cfg#>>'{array,key}',cfg#>>'{array,key}');
            ELSE diff:=diff||format(' ON CONFLICT (%%I) DO NOTHING',cfg#>>'{array,key}');END IF;
          END IF;
          IF array_pk_deferrable OR EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass(cfg#>>'{array,table}') AND relkind='p') THEN BEGIN
            EXECUTE diff USING map;
          EXCEPTION
            WHEN unique_violation THEN
              GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;
              SELECT EXISTS(SELECT 1 FROM pg_constraint c JOIN pg_class t ON t.oid=c.conrelid JOIN pg_namespace ns ON ns.oid=t.relnamespace JOIN pg_attribute a ON a.attrelid=c.conrelid AND a.attnum=c.conkey[1] WHERE ns.nspname=violation_schema AND t.relname=violation_table AND c.conname=violation_constraint AND c.contype='p' AND cardinality(c.conkey)=1 AND a.attname=cfg#>>'{array,key}' AND (c.conrelid=to_regclass(cfg#>>'{array,table}') OR c.conrelid IN(SELECT relid FROM pg_partition_tree(to_regclass(cfg#>>'{array,table}'))))) INTO changed;
              IF array_pk_deferrable AND el?bad AND changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array key does not belong to document';ELSE RAISE;END IF;
            WHEN check_violation THEN
              GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;
              IF EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass(cfg#>>'{array,table}') AND relkind='p') AND coalesce(violation_constraint,'')='' AND violation_schema=(parse_ident(cfg#>>'{array,table}'))[1] AND violation_table=(parse_ident(cfg#>>'{array,table}'))[2] THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element does not match an available partition';ELSE RAISE;END IF;
          END;ELSE EXECUTE diff USING map;END IF;
          IF el?bad THEN GET DIAGNOSTICS n=ROW_COUNT;IF n<>1 THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array key does not belong to document';END IF;END IF;
        END LOOP;
      END IF;
    END IF;
    EXECUTE format('SELECT _id,data FROM %%s WHERE _id=$1',%L) USING root_id INTO NEW._id,NEW.data;
    IF octet_length(NEW.data::text)>(cfg#>>'{limits,request_bytes}')::integer THEN
      RAISE EXCEPTION USING ERRCODE='PT413',MESSAGE='materialised document exceeds replacement byte limit';END IF;
    RETURN NEW;
  ELSIF TG_OP='UPDATE' THEN
    root_id:=OLD._id;doc:=NEW.data;IF NEW._id IS DISTINCT FROM OLD._id OR jsonb_typeof(doc)<>'object' THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='invalid document identity';END IF;
    SELECT CASE WHEN t.typname=ANY(ARRAY['text','varchar','bpchar','date','timestamp','timestamptz','uuid']) THEN 'string' WHEN t.typname=ANY(ARRAY['int2','int4','int8','numeric']) THEN 'number' WHEN t.typname='bool' THEN 'boolean' END,format_type(a.atttypid,a.atttypmod),t.typname INTO sql_kind,sql_type,sql_typname FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid WHERE a.attrelid=to_regclass(cfg#>>'{root,table}') AND a.attname=cfg#>>'{root,key}' AND a.attnum>0 AND NOT a.attisdropped;
    IF jsonb_typeof(doc->'_id') IS DISTINCT FROM sql_kind AND NOT (sql_typname='numeric' AND jsonb_typeof(doc->'_id')='string' AND doc->>'_id'=ANY(ARRAY['NaN','Infinity','-Infinity'])) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='invalid document identity';END IF;
    IF NOT pg_input_is_valid(doc->>'_id',sql_type) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
    IF sql_kind='number' THEN EXECUTE format('SELECT to_jsonb(x.v) IS DISTINCT FROM $1 FROM jsonb_to_record(jsonb_build_object(''v'',$1)) AS x(v %%s)',sql_type) INTO changed USING doc->'_id';IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='_id loses precision in the mapped SQL type';END IF;END IF;
    EXECUTE format('SELECT x.v IS DISTINCT FROM $2 FROM jsonb_to_record(jsonb_build_object(''v'',$1)) AS x(v %%s)',sql_type) INTO changed USING doc->'_id',OLD._id;
    IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='invalid document identity';END IF;
    SELECT x INTO bad FROM jsonb_object_keys(doc)x WHERE x<>ALL(ARRAY['_id','_metadata']||ARRAY(SELECT key FROM jsonb_each(cfg#>'{root,fields}'))||CASE WHEN cfg?'object' THEN ARRAY[cfg#>>'{object,name}'] ELSE ARRAY[]::text[] END||CASE WHEN cfg?'array' THEN ARRAY[cfg#>>'{array,name}'] ELSE ARRAY[]::text[] END) LIMIT 1;
    IF bad IS NOT NULL THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('unknown field %%s',bad);END IF;
    SELECT x INTO bad FROM jsonb_object_keys(cfg#>'{root,fields}')x WHERE NOT doc?x LIMIT 1;
    IF bad IS NOT NULL OR (cfg?'object' AND NOT doc?(cfg#>>'{object,name}')) OR (cfg?'array' AND NOT doc?(cfg#>>'{array,name}')) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document is incomplete';END IF;
    IF EXISTS(
      SELECT 1 FROM jsonb_each(cfg#>'{root,fields}') f
      JOIN pg_attribute a ON a.attrelid=to_regclass(cfg#>>'{root,table}')
       AND a.attname=f.value#>>'{}' AND a.attnum>0 AND NOT a.attisdropped
      WHERE doc->f.key<>'null'::jsonb
        AND NOT pg_input_is_valid(doc->>f.key,format_type(a.atttypid,a.atttypmod))
    ) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
    FOR bad,keyj IN SELECT key,value FROM jsonb_each(cfg#>'{root,fields}') LOOP
      IF doc->bad<>'null'::jsonb THEN
        SELECT CASE WHEN t.typname=ANY(ARRAY['text','varchar','bpchar','date','timestamp','timestamptz','uuid']) THEN 'string' WHEN t.typname=ANY(ARRAY['int2','int4','int8','numeric']) THEN 'number' WHEN t.typname='bool' THEN 'boolean' END,format_type(a.atttypid,a.atttypmod),t.typname INTO sql_kind,sql_type,sql_typname FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid WHERE a.attrelid=to_regclass(cfg#>>'{root,table}') AND a.attname=keyj#>>'{}' AND a.attnum>0 AND NOT a.attisdropped;
        IF jsonb_typeof(doc->bad) IS DISTINCT FROM sql_kind AND NOT (sql_typname='numeric' AND jsonb_typeof(doc->bad)='string' AND doc->>bad=ANY(ARRAY['NaN','Infinity','-Infinity'])) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('field %%s has wrong JSON type',bad);END IF;
        -- The changing type name must not be cached as a stable expression.
        IF NOT pg_input_is_valid(doc->>bad,concat(sql_type)) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
        IF sql_typname='numeric' AND sql_type<>'numeric' AND doc->>bad=ANY(ARRAY['Infinity','-Infinity']) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
        IF sql_kind='number' THEN EXECUTE format('SELECT to_jsonb(x.v) IS DISTINCT FROM $1 FROM jsonb_to_record(jsonb_build_object(''v'',$1)) AS x(v %%s)',sql_type) INTO changed USING doc->bad;IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('field %%s loses precision in the mapped SQL type',bad);END IF;END IF;
      END IF;
    END LOOP;
    IF cfg?'object' THEN
      IF jsonb_typeof(doc->(cfg#>>'{object,name}')) NOT IN ('object','null') THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='object field has wrong type';END IF;
      IF jsonb_typeof(doc->(cfg#>>'{object,name}'))='object' THEN
        SELECT x INTO bad FROM jsonb_object_keys(doc->(cfg#>>'{object,name}'))x WHERE x<>ALL(ARRAY(SELECT key FROM jsonb_each(cfg#>'{object,fields}'))) LIMIT 1;
        IF bad IS NOT NULL OR NOT (doc->(cfg#>>'{object,name}'))?%L OR doc#>ARRAY[cfg#>>'{object,name}',%L]='null'::jsonb THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='invalid object field';END IF;
        SELECT key INTO bad FROM jsonb_each_text(cfg#>'{object,fields}') WHERE value=cfg#>>'{object,key}';
        SELECT CASE WHEN t.typname=ANY(ARRAY['text','varchar','bpchar','date','timestamp','timestamptz','uuid']) THEN 'string' WHEN t.typname=ANY(ARRAY['int2','int4','int8','numeric']) THEN 'number' WHEN t.typname='bool' THEN 'boolean' END,format_type(a.atttypid,a.atttypmod),t.typname INTO sql_kind,sql_type,sql_typname FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid WHERE a.attrelid=to_regclass(cfg#>>'{object,table}') AND a.attname=cfg#>>'{object,key}' AND a.attnum>0 AND NOT a.attisdropped;
        IF jsonb_typeof(doc#>ARRAY[cfg#>>'{object,name}',bad]) IS DISTINCT FROM sql_kind AND NOT (sql_typname='numeric' AND jsonb_typeof(doc#>ARRAY[cfg#>>'{object,name}',bad])='string' AND doc#>>ARRAY[cfg#>>'{object,name}',bad]=ANY(ARRAY['NaN','Infinity','-Infinity'])) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='object key has wrong JSON type';END IF;
        IF NOT pg_input_is_valid(doc#>>ARRAY[cfg#>>'{object,name}',bad],sql_type) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
        IF sql_kind='number' THEN EXECUTE format('SELECT to_jsonb(x.v) IS DISTINCT FROM $1 FROM jsonb_to_record(jsonb_build_object(''v'',$1)) AS x(v %%s)',sql_type) INTO changed USING doc#>ARRAY[cfg#>>'{object,name}',bad];IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='object key loses precision in the mapped SQL type';END IF;END IF;
      END IF;
    END IF;
    IF cfg?'array' THEN
      SELECT key INTO bad FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value=cfg#>>'{array,key}';
      IF jsonb_typeof(doc->(cfg#>>'{array,name}')) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array field must be an array';END IF;
      FOR el IN SELECT value FROM jsonb_array_elements(doc->(cfg#>>'{array,name}')) LOOP
        IF jsonb_typeof(el)<>'object' THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element must be an object';END IF;
        SELECT x INTO bad FROM jsonb_object_keys(el)x WHERE x<>ALL(ARRAY(SELECT key FROM jsonb_each(cfg#>'{array,fields}'))) LIMIT 1;
        IF bad IS NOT NULL OR (el?%L AND el->%L='null'::jsonb) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='invalid array element';END IF;
        IF el?%L AND EXISTS(SELECT 1 FROM jsonb_object_keys(cfg#>'{array,fields}')x WHERE x<>%L AND NOT el?x) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='existing array element is incomplete';END IF;
      END LOOP;
      FOR unknown_field,keyj IN SELECT key,value FROM jsonb_each(cfg#>'{array,fields}') LOOP
        SELECT CASE WHEN t.typname=ANY(ARRAY['text','varchar','bpchar','date','timestamp','timestamptz','uuid']) THEN 'string' WHEN t.typname=ANY(ARRAY['int2','int4','int8','numeric']) THEN 'number' WHEN t.typname='bool' THEN 'boolean' END,format_type(a.atttypid,a.atttypmod),t.typname INTO sql_kind,sql_type,sql_typname FROM pg_attribute a JOIN pg_type t ON t.oid=a.atttypid WHERE a.attrelid=to_regclass(cfg#>>'{array,table}') AND a.attname=keyj#>>'{}' AND a.attnum>0 AND NOT a.attisdropped;
        IF EXISTS(SELECT 1 FROM jsonb_array_elements(doc->(cfg#>>'{array,name}')) e WHERE e.value?unknown_field AND e.value->unknown_field<>'null'::jsonb AND jsonb_typeof(e.value->unknown_field) IS DISTINCT FROM sql_kind AND NOT (sql_typname='numeric' AND jsonb_typeof(e.value->unknown_field)='string' AND e.value->>unknown_field=ANY(ARRAY['NaN','Infinity','-Infinity']))) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('array field %%s has wrong JSON type',unknown_field);END IF;
        IF EXISTS(SELECT 1 FROM jsonb_array_elements(doc->(cfg#>>'{array,name}')) e WHERE e.value?unknown_field AND e.value->unknown_field<>'null'::jsonb AND NOT pg_input_is_valid(e.value->>unknown_field,sql_type)) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='document value cannot be converted to the mapped SQL type';END IF;
        IF sql_kind='number' THEN EXECUTE format('SELECT EXISTS(SELECT 1 FROM jsonb_array_elements($1)e CROSS JOIN LATERAL jsonb_to_record(jsonb_build_object(''v'',e.value->$2)) AS x(v %%s) WHERE e.value?$2 AND e.value->$2<>''null''::jsonb AND to_jsonb(x.v) IS DISTINCT FROM e.value->$2)',sql_type) INTO changed USING doc->(cfg#>>'{array,name}'),unknown_field;IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE=format('array field %%s loses precision in the mapped SQL type',unknown_field);END IF;END IF;
      END LOOP;
      IF (SELECT count(*) FROM jsonb_array_elements(doc->(cfg#>>'{array,name}'))e WHERE e?%L)<>(SELECT count(DISTINCT e->%L) FROM jsonb_array_elements(doc->(cfg#>>'{array,name}'))e WHERE e?%L) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='duplicate array key';END IF;
      SELECT key INTO bad FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value=cfg#>>'{array,key}';
      SELECT coalesce(jsonb_agg(jsonb_build_object(cfg#>>'{array,key}',e.value->bad)),'[]'::jsonb) INTO mapped FROM jsonb_array_elements(doc->(cfg#>>'{array,name}'))e WHERE e.value?bad;
      SELECT string_agg(format('%%I %%s',a.attname,format_type(a.atttypid,a.atttypmod)),',' ORDER BY a.attnum) INTO record_def FROM pg_attribute a WHERE a.attrelid=to_regclass(cfg#>>'{array,table}') AND a.attname=ANY(ARRAY[cfg#>>'{array,parent_fk}']||ARRAY(SELECT value FROM jsonb_each_text(cfg#>'{array,fields}'))) AND a.attnum>0 AND NOT a.attisdropped;
      EXECUTE format('SELECT count(*)<>count(DISTINCT x.%%I) FROM jsonb_to_recordset($1) AS x(%%s) WHERE x.%%I IS NOT NULL',cfg#>>'{array,key}',record_def,cfg#>>'{array,key}') INTO changed USING mapped;
      IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='duplicate typed array key';END IF;
    END IF;
    IF doc?'_metadata' AND jsonb_typeof(doc->'_metadata') IS DISTINCT FROM 'object' THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='_metadata must be an object';END IF;
    IF jsonb_typeof(doc#>'{_metadata,etag}') IS DISTINCT FROM 'string' THEN RAISE EXCEPTION USING ERRCODE='PT428',MESSAGE='etag is required';END IF;
    n:=NULL;EXECUTE format('SELECT 1 FROM %%I.%%I WHERE %%I=$1 FOR UPDATE',%L,%L,%L) INTO n USING root_id;
    IF n IS NULL THEN EXECUTE format('SELECT EXISTS(SELECT 1 FROM %%I.%%I WHERE %%I=$1)',%L,%L,%L) INTO changed USING root_id;IF changed THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='row-level security prevents locking root';ELSE RAISE EXCEPTION USING ERRCODE='PT412',MESSAGE='document no longer exists';END IF;END IF;
    IF cfg?'object' AND NOT (cfg#>>'{root,update}')::boolean THEN SELECT key INTO bad FROM jsonb_each_text(cfg#>'{object,fields}') WHERE value=cfg#>>'{object,key}';IF doc#>ARRAY[cfg#>>'{object,name}',bad] IS DISTINCT FROM OLD.data#>ARRAY[cfg#>>'{object,name}',bad] THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='root update is disabled';END IF;END IF;
    IF cfg?'object' AND (cfg#>>'{object,etag}')::boolean THEN
      SELECT key INTO bad FROM jsonb_each_text(cfg#>'{object,fields}') WHERE value=cfg#>>'{object,key}';
      SELECT format_type(a.atttypid,a.atttypmod) INTO sql_type FROM pg_attribute a WHERE a.attrelid=to_regclass(cfg#>>'{object,table}') AND a.attname=cfg#>>'{object,key}' AND a.attnum>0 AND NOT a.attisdropped;
      EXECUTE format('WITH requested(k) AS (SELECT x.v FROM jsonb_to_record(jsonb_build_object(''v'',$1)) AS x(v %%s) UNION SELECT y.v FROM jsonb_to_record(jsonb_build_object(''v'',$2)) AS y(v %%s)),locked AS (SELECT o.%%I FROM %%I.%%I o JOIN requested r ON r.k=o.%%I WHERE r.k IS NOT NULL ORDER BY o.%%I FOR SHARE OF o) SELECT (SELECT count(*) FROM requested WHERE k IS NOT NULL),(SELECT count(*) FROM locked)',sql_type,sql_type,cfg#>>'{object,key}',(parse_ident(cfg#>>'{object,table}'))[1],(parse_ident(cfg#>>'{object,table}'))[2],cfg#>>'{object,key}',cfg#>>'{object,key}') INTO expected,n USING CASE WHEN jsonb_typeof(OLD.data->(cfg#>>'{object,name}'))='object' THEN OLD.data#>ARRAY[cfg#>>'{object,name}',bad] ELSE 'null'::jsonb END,CASE WHEN jsonb_typeof(doc->(cfg#>>'{object,name}'))='object' THEN doc#>ARRAY[cfg#>>'{object,name}',bad] ELSE 'null'::jsonb END;
      IF n<>expected THEN
        IF NOT row_security_active(to_regclass(cfg#>>'{object,table}')) THEN
          RAISE EXCEPTION USING ERRCODE='23503',MESSAGE='referenced object does not exist';END IF;
        RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='referenced object is unavailable for locking';END IF;
    END IF;
    IF cfg?'array' THEN EXECUTE format('SELECT data FROM %%I.%%I WHERE _id=$1',TG_TABLE_SCHEMA,TG_TABLE_NAME) USING root_id;END IF;
    locked_n:=0;IF cfg?'array' AND jsonb_array_length(OLD.data->(cfg#>>'{array,name}'))>0 THEN EXECUTE format('SELECT count(*) FROM (SELECT %%I FROM %%I.%%I WHERE %%I=$1 ORDER BY %%I FOR UPDATE)s',%L,%L,%L,%L,%L) INTO locked_n USING root_id;END IF;
    EXECUTE format('SELECT data FROM %%s WHERE _id=$1',%L) USING root_id INTO cur;
    IF cur IS NULL OR cur#>>'{_metadata,etag}' IS DISTINCT FROM doc#>>'{_metadata,etag}' THEN RAISE EXCEPTION USING ERRCODE='PT412',MESSAGE='etag does not match';END IF;
    IF cfg?'array' AND locked_n<jsonb_array_length(cur->(cfg#>>'{array,name}')) THEN
      RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='row-level security prevents locking array elements';END IF;
    IF cfg?'object' AND (cfg#>>'{object,etag}')::boolean AND jsonb_typeof(doc->(cfg#>>'{object,name}'))='object' THEN EXECUTE %L INTO el USING doc#>ARRAY[cfg#>>'{object,name}',%L];IF el IS NOT NULL AND el IS DISTINCT FROM doc->(cfg#>>'{object,name}') THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='object fields do not match referenced row';END IF;END IF;
    IF (doc-'_metadata') IS DISTINCT FROM (cur-'_metadata') THEN
      IF NOT (cfg#>>'{root,update}')::boolean AND (EXISTS(SELECT 1 FROM jsonb_each(cfg#>'{root,fields}')f WHERE doc->f.key IS DISTINCT FROM cur->f.key) OR (cfg?'object' AND doc#>ARRAY[cfg#>>'{object,name}',%L] IS DISTINCT FROM cur#>ARRAY[cfg#>>'{object,name}',%L])) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='root update is disabled';END IF;
      cols:=ARRAY[]::text[];map:='{}';FOR bad,keyj IN SELECT key,value FROM jsonb_each(cfg#>'{root,fields}') LOOP IF doc->bad IS DISTINCT FROM cur->bad THEN cols:=array_append(cols,keyj#>>'{}');map:=map||jsonb_build_object(keyj#>>'{}',doc->bad);END IF;END LOOP;
      IF cfg?'object' AND doc->(cfg#>>'{object,name}') IS DISTINCT FROM cur->(cfg#>>'{object,name}') THEN cols:=array_append(cols,cfg#>>'{object,root_fk}');map:=map||jsonb_build_object(cfg#>>'{object,root_fk}',doc#>ARRAY[cfg#>>'{object,name}',%L]);END IF;
      IF cardinality(cols)>0 THEN
        SELECT string_agg(format('%%I %%s',a.attname,format_type(a.atttypid,a.atttypmod)),',' ORDER BY u.ord) INTO record_def FROM unnest(cols) WITH ORDINALITY u(name,ord) JOIN pg_attribute a ON a.attrelid=to_regclass(cfg#>>'{root,table}') AND a.attname=u.name AND a.attnum>0 AND NOT a.attisdropped;
        EXECUTE format('UPDATE %%I.%%I t SET (%%s)=(SELECT %%s FROM jsonb_to_record($1) AS x(%%s) /* source_hex %%s.%%s */) WHERE t.%%I=$2',%L,%L,(SELECT string_agg(quote_ident(x),',')FROM unnest(cols)x),(SELECT string_agg('x.'||quote_ident(x),',')FROM unnest(cols)x),record_def,encode(convert_to(%L,'UTF8'),'hex'),encode(convert_to(%L,'UTF8'),'hex'),%L) USING map,root_id;
      ELSE EXECUTE format('UPDATE %%I.%%I SET %%I=%%I WHERE %%I=$1',%L,%L,%L,%L,%L) USING root_id;END IF;
      GET DIAGNOSTICS n=ROW_COUNT;IF n<>1 THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='root update denied';END IF;
      -- Array reconciliation is key based and never rewrites unchanged elements.
      IF cfg?'array' THEN
        IF doc->(cfg#>>'{array,name}') IS DISTINCT FROM cur->(cfg#>>'{array,name}') AND locked_n<jsonb_array_length(cur->(cfg#>>'{array,name}')) THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE=format('row-level security prevents locking changed array elements (locked %%s of %%s)',locked_n,jsonb_array_length(cur->(cfg#>>'{array,name}')));END IF;
        IF doc->(cfg#>>'{array,name}') IS DISTINCT FROM cur->(cfg#>>'{array,name}') THEN
        -- Materialise mapped JSON once; individual set operations convert it
        -- to typed records and use database equality, including numeric keys.
        SELECT key INTO bad FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value=cfg#>>'{array,key}';
        SELECT coalesce(jsonb_agg((SELECT coalesce(jsonb_object_agg(f.value#>>'{}',e.value->f.key),'{}'::jsonb) FROM jsonb_each(cfg#>'{array,fields}')f WHERE e.value?f.key)||jsonb_build_object(cfg#>>'{array,parent_fk}',to_jsonb(root_id))),'[]'::jsonb) INTO mapped FROM jsonb_array_elements(doc->(cfg#>>'{array,name}'))e;
        SELECT string_agg(format('%%I %%s',a.attname,format_type(a.atttypid,a.atttypmod)),',' ORDER BY a.attnum) INTO record_def FROM pg_attribute a WHERE a.attrelid=to_regclass(cfg#>>'{array,table}') AND a.attname=ANY(ARRAY[cfg#>>'{array,parent_fk}']||ARRAY(SELECT value FROM jsonb_each_text(cfg#>'{array,fields}'))) AND a.attnum>0 AND NOT a.attisdropped;
        EXECUTE format('SELECT coalesce(bool_or(t.%%I IS NOT NULL AND t.%%I IS DISTINCT FROM $2),false),count(*) FILTER(WHERE n.%%I IS NOT NULL AND t.%%I IS NULL) FROM jsonb_to_recordset($1) AS n(%%s) LEFT JOIN %%I.%%I t ON t.%%I=n.%%I',cfg#>>'{array,key}',cfg#>>'{array,parent_fk}',cfg#>>'{array,key}',cfg#>>'{array,key}',record_def,(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],cfg#>>'{array,key}',cfg#>>'{array,key}') INTO changed,new_explicit USING mapped,root_id;
        IF changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array key does not belong to document';END IF;
        IF new_explicit>0 AND NOT (cfg#>>'{array,insert}')::boolean THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array insert is disabled';END IF;
        IF new_explicit>0 AND EXISTS(SELECT 1 FROM pg_attribute a WHERE a.attrelid=to_regclass(cfg#>>'{array,table}') AND a.attname=cfg#>>'{array,key}' AND a.attidentity='a' AND a.attnum>0 AND NOT a.attisdropped) THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='explicit value is not allowed for a GENERATED ALWAYS array key';END IF;

        EXECUTE format('SELECT count(*) FROM %%I.%%I t WHERE t.%%I=$2 AND NOT EXISTS(SELECT 1 FROM jsonb_to_recordset($1) AS n(%%s) WHERE n.%%I=t.%%I)',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],cfg#>>'{array,parent_fk}',record_def,cfg#>>'{array,key}',cfg#>>'{array,key}') INTO expected USING mapped,root_id;
        IF expected>0 THEN
          IF NOT (cfg#>>'{array,delete}')::boolean THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array delete is disabled';END IF;
          EXECUTE format('DELETE FROM %%I.%%I t WHERE t.%%I=$2 AND NOT EXISTS(SELECT 1 FROM jsonb_to_recordset($1) AS x(%%s) WHERE x.%%I=t.%%I)',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],cfg#>>'{array,parent_fk}',record_def,cfg#>>'{array,key}',cfg#>>'{array,key}') USING mapped,root_id;
          GET DIAGNOSTICS n=ROW_COUNT;IF n<>expected THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='array delete denied';END IF;
        END IF;

        SELECT string_agg(format('%%1$I=CASE WHEN t.%%1$I IS DISTINCT FROM x.%%1$I THEN x.%%1$I ELSE t.%%1$I END',value),','),string_agg(format('t.%%I IS DISTINCT FROM x.%%I',value,value),' OR ') INTO sets,diff FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value<>cfg#>>'{array,key}';
        IF sets IS NOT NULL THEN
          EXECUTE format('SELECT count(*) FROM %%I.%%I t JOIN jsonb_to_recordset($1) AS x(%%s) ON x.%%I=t.%%I WHERE t.%%I=$2 AND (%%s)',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],record_def,cfg#>>'{array,key}',cfg#>>'{array,key}',cfg#>>'{array,parent_fk}',diff) INTO expected USING mapped,root_id;
          IF expected>0 THEN
            IF NOT (cfg#>>'{array,update}')::boolean THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array update is disabled';END IF;
            select_list:=format('UPDATE %%I.%%I t SET %%s FROM jsonb_to_recordset($1) AS x(%%s) WHERE t.%%I=$2 AND t.%%I=x.%%I AND (%%s)',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],sets,record_def,cfg#>>'{array,parent_fk}',cfg#>>'{array,key}',cfg#>>'{array,key}',diff);
            IF EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass(cfg#>>'{array,table}') AND relkind='p') THEN BEGIN EXECUTE select_list USING mapped,root_id;EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;IF coalesce(violation_constraint,'')='' AND violation_schema=(parse_ident(cfg#>>'{array,table}'))[1] AND violation_table=(parse_ident(cfg#>>'{array,table}'))[2] THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element does not match an available partition';ELSE RAISE;END IF;END;ELSE EXECUTE select_list USING mapped,root_id;END IF;
            GET DIAGNOSTICS n=ROW_COUNT;IF n<>expected THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='array update denied';END IF;
          END IF;
        END IF;

        -- A supplied key may identify either an existing element or a new
        -- business-key element.  Insert only globally unused keys; a conflict
        -- after the ownership check is a concurrent ownership change.
        IF new_explicit>0 THEN
          SELECT format('%%I',cfg#>>'{array,parent_fk}')||','||string_agg(format('%%I',value),','),format('x.%%I',cfg#>>'{array,parent_fk}')||','||string_agg(format('x.%%I',value),',') INTO col_list,select_list FROM jsonb_each_text(cfg#>'{array,fields}');
          IF array_pk_deferrable THEN
            diff:=format('INSERT INTO %%I.%%I(%%s) SELECT %%s FROM jsonb_to_recordset($1) AS x(%%s) WHERE x.%%I IS NOT NULL AND NOT EXISTS(SELECT 1 FROM %%I.%%I t WHERE t.%%I=x.%%I)',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],col_list,select_list,record_def,cfg#>>'{array,key}',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],cfg#>>'{array,key}',cfg#>>'{array,key}');
          ELSE
            diff:=format('INSERT INTO %%I.%%I(%%s) SELECT %%s FROM jsonb_to_recordset($1) AS x(%%s) WHERE x.%%I IS NOT NULL AND NOT EXISTS(SELECT 1 FROM %%I.%%I t WHERE t.%%I=x.%%I) ON CONFLICT (%%I) DO NOTHING',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],col_list,select_list,record_def,cfg#>>'{array,key}',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],cfg#>>'{array,key}',cfg#>>'{array,key}',cfg#>>'{array,key}');
          END IF;
          IF array_pk_deferrable OR EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass(cfg#>>'{array,table}') AND relkind='p') THEN BEGIN
            EXECUTE diff USING mapped;
          EXCEPTION
            WHEN unique_violation THEN
              GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;
              SELECT EXISTS(SELECT 1 FROM pg_constraint c JOIN pg_class t ON t.oid=c.conrelid JOIN pg_namespace ns ON ns.oid=t.relnamespace JOIN pg_attribute a ON a.attrelid=c.conrelid AND a.attnum=c.conkey[1] WHERE ns.nspname=violation_schema AND t.relname=violation_table AND c.conname=violation_constraint AND c.contype='p' AND cardinality(c.conkey)=1 AND a.attname=cfg#>>'{array,key}' AND (c.conrelid=to_regclass(cfg#>>'{array,table}') OR c.conrelid IN(SELECT relid FROM pg_partition_tree(to_regclass(cfg#>>'{array,table}'))))) INTO changed;
              IF array_pk_deferrable AND changed THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array key does not belong to document';ELSE RAISE;END IF;
            WHEN check_violation THEN
              GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;
              IF EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass(cfg#>>'{array,table}') AND relkind='p') AND coalesce(violation_constraint,'')='' AND violation_schema=(parse_ident(cfg#>>'{array,table}'))[1] AND violation_table=(parse_ident(cfg#>>'{array,table}'))[2] THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element does not match an available partition';ELSE RAISE;END IF;
          END;ELSE EXECUTE diff USING mapped;END IF;
          GET DIAGNOSTICS n=ROW_COUNT;
          IF n<>new_explicit THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array key does not belong to document';END IF;
        END IF;

        -- New elements have no key.  Bulk-insert complete groups, while one
        -- element or a partial shape keeps the default-preserving fallback.
        SELECT count(*),NOT EXISTS(SELECT 1 FROM jsonb_array_elements(doc->(cfg#>>'{array,name}'))e CROSS JOIN jsonb_each_text(cfg#>'{array,fields}')f WHERE NOT e.value?bad AND f.value<>cfg#>>'{array,key}' AND NOT e.value?f.key) INTO expected,all_full FROM jsonb_array_elements(doc->(cfg#>>'{array,name}')) WHERE NOT value?bad;
        IF expected>0 AND NOT (cfg#>>'{array,insert}')::boolean THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array insert is disabled';END IF;
        IF expected>1 AND all_full THEN
          SELECT format('%%I',cfg#>>'{array,parent_fk}')||coalesce(','||string_agg(format('%%I',value),','),''),format('x.%%I',cfg#>>'{array,parent_fk}')||coalesce(','||string_agg(format('x.%%I',value),','),'') INTO col_list,select_list FROM jsonb_each_text(cfg#>'{array,fields}') WHERE value<>cfg#>>'{array,key}';
          diff:=format('INSERT INTO %%I.%%I(%%s) SELECT %%s FROM jsonb_to_recordset($1) AS x(%%s) WHERE x.%%I IS NULL',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],col_list,select_list,record_def,cfg#>>'{array,key}');
          IF EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass(cfg#>>'{array,table}') AND relkind='p') THEN BEGIN EXECUTE diff USING mapped;EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;IF coalesce(violation_constraint,'')='' AND violation_schema=(parse_ident(cfg#>>'{array,table}'))[1] AND violation_table=(parse_ident(cfg#>>'{array,table}'))[2] THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element does not match an available partition';ELSE RAISE;END IF;END;ELSE EXECUTE diff USING mapped;END IF;
        ELSE
          FOR el IN SELECT value FROM jsonb_array_elements(doc->(cfg#>>'{array,name}')) WHERE NOT value?bad LOOP
            cols:=ARRAY[cfg#>>'{array,parent_fk}'];map:=jsonb_build_object(cfg#>>'{array,parent_fk}',to_jsonb(OLD._id));FOR bad,idj IN SELECT key,value FROM jsonb_each(cfg#>'{array,fields}') LOOP IF el?bad THEN cols:=array_append(cols,idj#>>'{}');map:=map||jsonb_build_object(idj#>>'{}',el->bad);END IF;END LOOP;
            SELECT string_agg(format('%%I %%s',a.attname,format_type(a.atttypid,a.atttypmod)),',' ORDER BY u.ord) INTO record_def FROM unnest(cols) WITH ORDINALITY u(name,ord) JOIN pg_attribute a ON a.attrelid=to_regclass(cfg#>>'{array,table}') AND a.attname=u.name AND a.attnum>0 AND NOT a.attisdropped;
            diff:=format('INSERT INTO %%I.%%I(%%s) SELECT %%s FROM jsonb_to_record($1) AS x(%%s) /* source_hex %%s.%%s */',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],(SELECT string_agg(quote_ident(x),',')FROM unnest(cols)x),(SELECT string_agg('x.'||quote_ident(x),',')FROM unnest(cols)x),record_def,encode(convert_to((parse_ident(cfg#>>'{array,table}'))[1],'UTF8'),'hex'),encode(convert_to((parse_ident(cfg#>>'{array,table}'))[2],'UTF8'),'hex'));
            IF EXISTS(SELECT 1 FROM pg_class WHERE oid=to_regclass(cfg#>>'{array,table}') AND relkind='p') THEN BEGIN EXECUTE diff USING map;EXCEPTION WHEN check_violation THEN GET STACKED DIAGNOSTICS violation_schema=SCHEMA_NAME,violation_table=TABLE_NAME,violation_constraint=CONSTRAINT_NAME;IF coalesce(violation_constraint,'')='' AND violation_schema=(parse_ident(cfg#>>'{array,table}'))[1] AND violation_table=(parse_ident(cfg#>>'{array,table}'))[2] THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='array element does not match an available partition';ELSE RAISE;END IF;END;ELSE EXECUTE diff USING map;END IF;
          END LOOP;
        END IF;
        END IF;
      END IF;
    END IF;
    EXECUTE format('SELECT data FROM %%s WHERE _id=$1',%L) USING root_id INTO NEW.data;
    IF octet_length(NEW.data::text)>(cfg#>>'{limits,request_bytes}')::integer THEN
      RAISE EXCEPTION USING ERRCODE='PT413',MESSAGE='materialised document exceeds replacement byte limit';END IF;
    RETURN NEW;
  ELSE
    IF NOT (cfg#>>'{root,delete}')::boolean THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='root delete is disabled';END IF;
    root_id:=OLD._id;
    n:=NULL;EXECUTE format('SELECT 1 FROM %%I.%%I WHERE %%I=$1 FOR UPDATE',%L,%L,%L) INTO n USING root_id;IF n IS NULL THEN EXECUTE format('SELECT EXISTS(SELECT 1 FROM %%I.%%I WHERE %%I=$1)',%L,%L,%L) INTO changed USING root_id;IF changed THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='row-level security prevents locking root';ELSE RETURN NULL;END IF;END IF;
    IF cfg?'object' AND (cfg#>>'{object,etag}')::boolean AND jsonb_typeof(OLD.data->(cfg#>>'{object,name}'))='object' THEN
      EXECUTE format('SELECT count(*) FROM (SELECT o.%%I FROM %%I.%%I o JOIN %%I.%%I r ON o.%%I=r.%%I WHERE r.%%I=$1 FOR SHARE OF o)s',cfg#>>'{object,key}',(parse_ident(cfg#>>'{object,table}'))[1],(parse_ident(cfg#>>'{object,table}'))[2],(parse_ident(cfg#>>'{root,table}'))[1],(parse_ident(cfg#>>'{root,table}'))[2],cfg#>>'{object,key}',cfg#>>'{object,root_fk}',cfg#>>'{root,key}') INTO n USING root_id;
      IF n<>1 THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='row-level security prevents locking referenced object';END IF;
    END IF;
    IF cfg?'array' THEN EXECUTE format('SELECT data FROM %%I.%%I WHERE _id=$1',TG_TABLE_SCHEMA,TG_TABLE_NAME) USING root_id;END IF;
    expected:=0;IF cfg?'array' THEN EXECUTE format('SELECT count(*) FROM (SELECT %%I FROM %%I.%%I WHERE %%I=$1 ORDER BY %%I FOR UPDATE)s',%L,%L,%L,%L,%L) INTO expected USING root_id;END IF;
    EXECUTE format('SELECT data FROM %%s WHERE _id=$1',%L) USING root_id INTO cur;
    IF cur IS NULL OR cur#>>'{_metadata,etag}' IS DISTINCT FROM OLD.data#>>'{_metadata,etag}' THEN RAISE EXCEPTION USING ERRCODE='PT412',MESSAGE='etag does not match after locking';END IF;
    IF cfg?'array' AND expected<jsonb_array_length(cur->(cfg#>>'{array,name}')) THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='row-level security prevents locking array elements';END IF;
    IF cfg?'array' AND expected>0 THEN IF (cfg#>>'{array,delete}')::boolean THEN EXECUTE format('DELETE FROM %%I.%%I WHERE %%I=$1',%L,%L,%L) USING root_id;ELSE EXECUTE format('UPDATE %%I.%%I SET %%I=NULL WHERE %%I=$1',%L,%L,%L,%L) USING root_id;END IF;GET DIAGNOSTICS n=ROW_COUNT;IF n<>expected THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='row-level security filtered array delete or unlink';END IF;END IF;
    EXECUTE format('DELETE FROM %%I.%%I WHERE %%I=$1',%L,%L,%L) USING root_id;GET DIAGNOSTICS n=ROW_COUNT;IF n<>1 THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='root delete denied';END IF;RETURN OLD;
  END IF;
END
$body$,
 cfg,
	 root_key_type,
	 relation_checks,
 object_key_field,
 root_schema,
 root_table,
 cfg#>>'{root,key}',
 root_schema,
 root_table,
 root_schema,
 root_table,
 cfg#>>'{root,key}',
 array_schema,
 array_table,
 array_schema,
 array_table,
 qview,
 object_key_field,
 object_key_field,
 array_key_field,
 array_key_field,
 array_key_field,
 array_key_field,
 array_key_field,
 array_key_field,
 array_key_field,
 root_schema,
 root_table,
 cfg#>>'{root,key}',
 root_schema,
 root_table,
 cfg#>>'{root,key}',
 cfg#>>'{array,key}',
 array_schema,
 array_table,
 cfg#>>'{array,parent_fk}',
 cfg#>>'{array,key}',
 qview,
 object_lookup,
 object_key_field,
 object_key_field,
	 object_key_field,
	 object_key_field,
 root_schema,
 root_table,
 root_schema,
 root_table,
 cfg#>>'{root,key}',
 root_schema,
 root_table,
	 root_touch_column,
	 root_touch_column,
 cfg#>>'{root,key}',
 qview,
 root_schema,
 root_table,
 cfg#>>'{root,key}',
 root_schema,
 root_table,
 cfg#>>'{root,key}',
 cfg#>>'{array,key}',
 array_schema,
 array_table,
 cfg#>>'{array,parent_fk}',
 cfg#>>'{array,key}',
 qview,
 array_schema,
 array_table,
 cfg#>>'{array,parent_fk}',
 array_schema,
 array_table,
 cfg#>>'{array,parent_fk}',
 cfg#>>'{array,parent_fk}',
 root_schema,
 root_table,
 cfg#>>'{root,key}');
    delete_body:=format($delete_body$
DECLARE cfg constant jsonb:=%1$L::jsonb; cur jsonb; n int; expected int; changed boolean;
BEGIN
  IF current_setting('transaction_isolation')<>'read committed' THEN
    RAISE EXCEPTION USING ERRCODE='0A000',MESSAGE='document writes require READ COMMITTED isolation';END IF;
  %2$s
  %3$s
  IF NOT has_table_privilege(current_user,%4$L,'DELETE') THEN
    RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='delete RPC requires DELETE on the duality view';
  END IF;
  IF expected_etag IS NULL THEN RAISE EXCEPTION USING ERRCODE='PT428',MESSAGE='expected_etag is required';END IF;
  IF NOT (cfg#>>'{root,delete}')::boolean THEN RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='root delete is disabled';END IF;
  n:=NULL;EXECUTE format('SELECT 1 FROM %%I.%%I WHERE %%I=$1 FOR UPDATE',(parse_ident(cfg#>>'{root,table}'))[1],(parse_ident(cfg#>>'{root,table}'))[2],cfg#>>'{root,key}') INTO n USING expected_id;
  IF n IS NULL THEN EXECUTE format('SELECT EXISTS(SELECT 1 FROM %%I.%%I WHERE %%I=$1)',(parse_ident(cfg#>>'{root,table}'))[1],(parse_ident(cfg#>>'{root,table}'))[2],cfg#>>'{root,key}') INTO changed USING expected_id;IF changed THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='row-level security prevents locking root';ELSE RAISE EXCEPTION USING ERRCODE='PT412',MESSAGE='document no longer exists';END IF;END IF;
  IF cfg?'object' AND (cfg#>>'{object,etag}')::boolean THEN
    EXECUTE format('SELECT count(*) FROM (SELECT o.%%I FROM %%I.%%I o JOIN %%I.%%I r ON o.%%I=r.%%I WHERE r.%%I=$1 FOR SHARE OF o)s',cfg#>>'{object,key}',(parse_ident(cfg#>>'{object,table}'))[1],(parse_ident(cfg#>>'{object,table}'))[2],(parse_ident(cfg#>>'{root,table}'))[1],(parse_ident(cfg#>>'{root,table}'))[2],cfg#>>'{object,key}',cfg#>>'{object,root_fk}',cfg#>>'{root,key}') INTO n USING expected_id;
  END IF;
  expected:=0;IF cfg?'array' THEN
    EXECUTE format('SELECT data FROM %%s WHERE _id=$1',%4$L) USING expected_id;
    EXECUTE format('SELECT count(*) FROM (SELECT %%I FROM %%I.%%I WHERE %%I=$1 ORDER BY %%I FOR UPDATE)s',cfg#>>'{array,key}',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],cfg#>>'{array,parent_fk}',cfg#>>'{array,key}') INTO expected USING expected_id;
  END IF;
  EXECUTE format('SELECT data FROM %%s WHERE _id=$1',%4$L) USING expected_id INTO cur;
  IF cur IS NULL OR cur#>>'{_metadata,etag}' IS DISTINCT FROM expected_etag THEN RAISE EXCEPTION USING ERRCODE='PT412',MESSAGE='etag does not match';END IF;
  IF cfg?'object' AND (cfg#>>'{object,etag}')::boolean AND jsonb_typeof(cur->(cfg#>>'{object,name}'))='object' AND n<>1 THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='row-level security prevents locking referenced object';END IF;
  IF cfg?'array' AND expected<jsonb_array_length(cur->(cfg#>>'{array,name}')) THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='row-level security prevents locking array elements';END IF;
  IF cfg?'array' AND expected>0 THEN
    IF (cfg#>>'{array,delete}')::boolean THEN EXECUTE format('DELETE FROM %%I.%%I WHERE %%I=$1',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],cfg#>>'{array,parent_fk}') USING expected_id;ELSE EXECUTE format('UPDATE %%I.%%I SET %%I=NULL WHERE %%I=$1',(parse_ident(cfg#>>'{array,table}'))[1],(parse_ident(cfg#>>'{array,table}'))[2],cfg#>>'{array,parent_fk}',cfg#>>'{array,parent_fk}') USING expected_id;END IF;
    GET DIAGNOSTICS n=ROW_COUNT;IF n<>expected THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='row-level security filtered array delete or unlink';END IF;
  END IF;
  EXECUTE format('DELETE FROM %%I.%%I WHERE %%I=$1',(parse_ident(cfg#>>'{root,table}'))[1],(parse_ident(cfg#>>'{root,table}'))[2],cfg#>>'{root,key}') USING expected_id;GET DIAGNOSTICS n=ROW_COUNT;
  IF n<>1 THEN RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='root delete denied';END IF;
  RETURN cur;
END
$delete_body$,cfg,source_lock,guard_checks,qview);
    ddl:=ddl||E'\n'||format('CREATE FUNCTION %s() RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,pg_temp AS %L;',qinsert,body)||E'\n'||format('CREATE FUNCTION %s() RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,pg_temp AS %L;',qupdate,body)||E'\n'||format('CREATE FUNCTION %s() RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,pg_temp AS %L;',qdelete,body)||E'\n'||format('CREATE FUNCTION %s() RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,pg_temp AS %L;',qguard,guard_body)||E'\n'||format('CREATE FUNCTION %s(expected_id %s,expected_etag text) RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,pg_temp AS %L;',qdelete_document,root_key_type,delete_body)||E'\n'||format('CREATE FUNCTION %s() RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,pg_temp AS %L;',qcheck,check_body)||E'\n'||format('CREATE TRIGGER %I BEFORE INSERT ON %s FOR EACH STATEMENT EXECUTE FUNCTION %s();',vp[2]||'__guard_insert',qview,qguard)||E'\n'||format('CREATE TRIGGER %I BEFORE UPDATE ON %s FOR EACH STATEMENT EXECUTE FUNCTION %s();',vp[2]||'__guard_update',qview,qguard)||E'\n'||format('CREATE TRIGGER %I BEFORE DELETE ON %s FOR EACH STATEMENT EXECUTE FUNCTION %s();',vp[2]||'__guard_delete',qview,qguard)||E'\n'||format('CREATE TRIGGER %I INSTEAD OF INSERT ON %s FOR EACH ROW EXECUTE FUNCTION %s();',vp[2]||'__insert',qview,qinsert)||E'\n'||format('CREATE TRIGGER %I INSTEAD OF UPDATE ON %s FOR EACH ROW EXECUTE FUNCTION %s();',vp[2]||'__update',qview,qupdate)||E'\n'||format('CREATE TRIGGER %I INSTEAD OF DELETE ON %s FOR EACH ROW EXECUTE FUNCTION %s();',vp[2]||'__delete',qview,qdelete)||E'\n'||format('COMMENT ON VIEW %s IS %L;',qview,'pg_jsontailor metadata v1: '||metadata::text);
    -- Clear every non-owner default grant, not merely PostgreSQL's PUBLIC default.
    FOREACH k IN ARRAY array_remove(ARRAY[qinsert||'()',qupdate||'()',qdelete||'()',qguard||'()',
      qcheck||'()',qdelete_document||'('||root_key_type||',text)',qbounded||'(bigint)'],NULL) LOOP
      ddl:=ddl||E'\n'||format($acl$DO $revoke$ DECLARE principal text; BEGIN
        FOR principal IN SELECT DISTINCT CASE WHEN x.grantee=0 THEN 'PUBLIC'
          ELSE quote_ident(pg_get_userbyid(x.grantee)) END
          FROM pg_proc p CROSS JOIN LATERAL aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) x
          WHERE p.oid=%L::regprocedure AND x.grantee<>p.proowner
        LOOP EXECUTE format('REVOKE ALL ON FUNCTION %%s FROM %%s CASCADE',%L,principal);END LOOP;
      END $revoke$; GRANT EXECUTE ON FUNCTION %s TO CURRENT_USER;$acl$,k,k,k);
    END LOOP;
    RETURN ddl;
END
$generator$;

CREATE FUNCTION jsontailor.create_duality_view(view_name text,spec jsonb)
RETURNS void LANGUAGE plpgsql VOLATILE SECURITY INVOKER
SET search_path=pg_catalog,pg_temp
AS $creator$
DECLARE ddl text;
BEGIN
  IF view_name IS NULL OR spec IS NULL THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='view_name and spec must not be SQL NULL';END IF;
  ddl:=jsontailor.duality_view_ddl(view_name,spec);EXECUTE ddl;
END
$creator$;

-- This owner-only review operation is the sole provenance source used to retain
-- capability grants during regeneration. Direct GRANT remains valid until then.
CREATE FUNCTION jsontailor.review_helper_grant(view_name text,role_name text,helper_suffix text,grant_option boolean)
RETURNS void LANGUAGE plpgsql VOLATILE SECURITY INVOKER
SET search_path=pg_catalog,pg_temp
AS $review$
DECLARE target oid; owner_id oid; grantee_id oid; metadata jsonb; entry jsonb;
  vp text[]; signature text; grants jsonb; metadata_key text;
BEGIN
  metadata_key:=CASE helper_suffix WHEN 'delete_document' THEN 'reviewed_rpc_grants'
    WHEN 'bounded_array' THEN 'reviewed_read_grants' ELSE NULL END;
  IF metadata_key IS NULL THEN RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='unsupported reviewed helper';END IF;
  target:=to_regclass(view_name);vp:=parse_ident(view_name,true);
  SELECT relowner INTO owner_id FROM pg_class WHERE oid=target AND relkind='v';
  IF cardinality(vp)<>2 OR owner_id IS NULL THEN
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='review requires a qualified managed view';END IF;
  IF owner_id<>(SELECT oid FROM pg_roles WHERE rolname=current_user) THEN
    RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='only the view owner may review RPC grants';END IF;
  SELECT oid INTO grantee_id FROM pg_roles WHERE rolname=role_name;
  IF grantee_id IS NULL OR grantee_id=owner_id OR grant_option IS NULL THEN
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='review requires a non-owner role and explicit grant option';END IF;
  metadata:=substr(obj_description(target,'pg_class'),length('pg_jsontailor metadata v1: ')+1)::jsonb;
  IF metadata->>'format' IS DISTINCT FROM '1' THEN
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='managed view metadata is required';END IF;
  SELECT format('%I.%I(%s%s)',vp[1],vp[2]||'__'||helper_suffix,
      CASE WHEN helper_suffix='bounded_array' THEN 'bigint' ELSE format_type(a.atttypid,a.atttypmod) END,
      CASE WHEN helper_suffix='delete_document' THEN ',text' ELSE '' END)
    INTO signature FROM pg_attribute a WHERE a.attrelid=target AND a.attname='_id';
  IF (SELECT proowner FROM pg_proc WHERE oid=signature::regprocedure) IS DISTINCT FROM owner_id THEN
    RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='RPC ownership does not match the view';END IF;
  EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO %I%s',signature,role_name,
    CASE WHEN grant_option THEN ' WITH GRANT OPTION' ELSE '' END);
  IF NOT grant_option THEN
    EXECUTE format('REVOKE GRANT OPTION FOR EXECUTE ON FUNCTION %s FROM %I CASCADE',signature,role_name);
  END IF;
  entry:=jsonb_build_object('role',role_name,'grantee',grantee_id,'grantor',owner_id,
    'grant_option',grant_option);
  SELECT coalesce(jsonb_agg(e),'[]'::jsonb) INTO grants
    FROM jsonb_array_elements(coalesce(metadata->metadata_key,'[]'::jsonb)) e
    WHERE e->>'role'<>role_name;
  metadata:=jsonb_set(metadata,ARRAY[metadata_key],grants||jsonb_build_array(entry));
  EXECUTE format('COMMENT ON VIEW %s IS %L',target::regclass,
    'pg_jsontailor metadata v1: '||metadata::text);
END
$review$;

CREATE FUNCTION jsontailor.grant_delete_rpc(view_name text,role_name text,grant_option boolean DEFAULT false)
RETURNS void LANGUAGE sql VOLATILE SECURITY INVOKER SET search_path=pg_catalog,pg_temp
AS 'SELECT jsontailor.review_helper_grant(view_name,role_name,''delete_document'',grant_option)';

CREATE FUNCTION jsontailor.grant_array_reader(view_name text,role_name text,grant_option boolean DEFAULT false)
RETURNS void LANGUAGE sql VOLATILE SECURITY INVOKER SET search_path=pg_catalog,pg_temp
AS 'SELECT jsontailor.review_helper_grant(view_name,role_name,''bounded_array'',grant_option)';

CREATE FUNCTION jsontailor.duality_view_inventory()
RETURNS TABLE(
  view_name text,
  generator_version text,
  generator_hash text,
  current_generator_hash text,
  health_status text,
  health_detail text)
LANGUAGE plpgsql VOLATILE SECURITY INVOKER
SET search_path=pg_catalog,pg_temp
AS $inventory$
DECLARE
  r record; b record; metadata jsonb; check_owner oid; check_function oid;
  validated_ddl text; expected_columns text[]; expected_ordinals integer[];
  derived_columns text[]; expected_roles text[];
  expected_relation oid; binding_relation oid; matching_columns integer;
BEGIN
  SELECT encode(sha256(convert_to(pg_get_functiondef(
    'jsontailor.duality_view_ddl(text,jsonb)'::regprocedure),'UTF8')),'hex')
    INTO current_generator_hash;
  FOR r IN
    SELECT n.nspname,c.relname,c.relowner,
      obj_description(c.oid,'pg_class') description
    FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE c.relkind='v'
      AND obj_description(c.oid,'pg_class') LIKE 'pg_jsontailor metadata v1: %%'
    ORDER BY n.nspname,c.relname
  LOOP
    view_name:=quote_ident(r.nspname)||'.'||quote_ident(r.relname);
    generator_version:=NULL;generator_hash:=NULL;health_status:=NULL;health_detail:=NULL;
    metadata:=NULL;validated_ddl:=NULL;
    BEGIN
      metadata:=substr(r.description,length('pg_jsontailor metadata v1: ')+1)::jsonb;
      generator_version:=metadata#>>'{generator,version}';
      generator_hash:=metadata#>>'{generator,hash}';
      IF r.relowner<>(SELECT oid FROM pg_roles WHERE rolname=current_user) THEN
        health_status:='SKIPPED';
        health_detail:='health check requires the inventory caller to own the managed view';
        RETURN NEXT;
        CONTINUE;
      END IF;
      SELECT p.oid,p.proowner INTO check_function,check_owner
      FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
      WHERE n.nspname=r.nspname AND p.proname=r.relname||'__check'
        AND p.pronargs=0 AND p.prorettype='jsonb'::regtype;
      IF check_function IS NULL OR check_owner<>r.relowner THEN
        health_status:='SKIPPED';
        health_detail:='health check is missing, has an invalid signature or has a different owner';
        RETURN NEXT;
        CONTINUE;
      END IF;
      IF jsonb_typeof(metadata#>'{health,bindings}') IS DISTINCT FROM 'object' THEN
        health_status:='SKIPPED';
        health_detail:='binding provenance is unavailable; regenerate the managed view';
        RETURN NEXT;
        CONTINUE;
      END IF;
      expected_roles:=ARRAY['root']::text[];
      IF metadata->'spec'?'object' THEN expected_roles:=array_append(expected_roles,'object'); END IF;
      IF metadata->'spec'?'array' THEN expected_roles:=array_append(expected_roles,'array'); END IF;
      IF (SELECT count(*) FROM jsonb_object_keys(metadata#>'{health,bindings}'))
           <>cardinality(expected_roles)
         OR EXISTS(SELECT 1 FROM jsonb_object_keys(metadata#>'{health,bindings}') role_name
                   WHERE role_name<>ALL(expected_roles)) THEN
        RAISE EXCEPTION USING ERRCODE='PT422',
          MESSAGE='binding provenance does not match the stored specification';
      END IF;
      validated_ddl:=jsontailor.duality_view_ddl(view_name,metadata->'spec');
      FOR b IN SELECT key,value FROM jsonb_each(metadata#>'{health,bindings}') LOOP
        derived_columns:=ARRAY[metadata#>>ARRAY['spec',b.key,'key']]
          ||ARRAY(SELECT value FROM jsonb_each_text(metadata#>ARRAY['spec',b.key,'fields']));
        IF b.key='root' AND metadata->'spec'?'object' THEN
          derived_columns:=array_append(derived_columns,metadata#>>'{spec,object,root_fk}');
        END IF;
        IF b.key='array' THEN
          derived_columns:=derived_columns||ARRAY[
            metadata#>>'{spec,array,parent_fk}',metadata#>>'{spec,array,order_by}'];
        END IF;
        derived_columns:=ARRAY(SELECT DISTINCT x FROM unnest(derived_columns)x ORDER BY x);
        expected_relation:=to_regclass(b.value->>'table');
        binding_relation:=to_regclass(b.value->>'binding_view');
        SELECT array_agg(value ORDER BY ordinality) INTO expected_columns
        FROM jsonb_array_elements_text(b.value->'columns') WITH ORDINALITY;
        SELECT array_agg(value::integer ORDER BY ordinality) INTO expected_ordinals
        FROM jsonb_array_elements_text(b.value->'ordinals') WITH ORDINALITY;
        IF parse_ident(b.value->>'table',true)
             IS DISTINCT FROM parse_ident(metadata#>>ARRAY['spec',b.key,'table'],true)
           OR parse_ident(b.value->>'binding_view',true)
             IS DISTINCT FROM ARRAY[r.nspname::text,r.relname::text||'__'||b.key||'_binding']
           OR b.value->>'key' IS DISTINCT FROM metadata#>>ARRAY['spec',b.key,'key']
           OR expected_columns IS DISTINCT FROM derived_columns
           OR expected_relation IS NULL OR binding_relation IS NULL
           OR cardinality(expected_columns) IS NULL
           OR cardinality(expected_columns)<>cardinality(expected_ordinals)
           OR NOT EXISTS(
             SELECT 1 FROM pg_constraint c
             JOIN pg_attribute a ON a.attrelid=c.conrelid AND a.attnum=c.conkey[1]
             WHERE c.conrelid=expected_relation AND c.contype='p'
               AND cardinality(c.conkey)=1
               AND c.conname=b.value->>'primary_key'
               AND a.attname=b.value->>'key') THEN
          RAISE EXCEPTION USING ERRCODE='PT422',
            MESSAGE='source relation role changed; regenerate the duality view';
        END IF;
        SELECT count(*) INTO matching_columns
        FROM unnest(expected_columns,expected_ordinals) expected(attname,ordinal)
        JOIN LATERAL (
          SELECT a.attname,row_number() OVER (ORDER BY a.attnum)::integer ordinal
          FROM pg_attribute a
          WHERE a.attrelid=expected_relation AND a.attnum>0 AND NOT a.attisdropped
            AND EXISTS(
              SELECT 1 FROM pg_rewrite rw
              JOIN pg_depend d ON d.classid='pg_rewrite'::regclass
                AND d.objid=rw.oid AND d.refclassid='pg_class'::regclass
              WHERE rw.ev_class=binding_relation
                AND d.refobjid=expected_relation AND d.refobjsubid=a.attnum)) current
          USING(attname,ordinal);
        IF matching_columns<>cardinality(expected_columns) THEN
          RAISE EXCEPTION USING ERRCODE='PT422',
            MESSAGE='source relation or column binding changed; regenerate the duality view';
        END IF;
      END LOOP;
      IF metadata->'spec'?'array' AND EXISTS(
        WITH RECURSIVE sources(rel) AS (
          SELECT to_regclass(metadata#>>'{spec,array,table}')::oid
          UNION ALL SELECT i.inhrelid FROM pg_inherits i JOIN sources s ON s.rel=i.inhparent)
        SELECT 1 FROM sources s WHERE NOT EXISTS(
          SELECT 1 FROM pg_index i JOIN pg_class ic ON ic.oid=i.indexrelid
          JOIN pg_am am ON am.oid=ic.relam
          JOIN pg_attribute fk ON fk.attrelid=s.rel AND fk.attname=metadata#>>'{spec,array,parent_fk}' AND NOT fk.attisdropped
          JOIN pg_attribute ord ON ord.attrelid=s.rel AND ord.attname=metadata#>>'{spec,array,order_by}' AND NOT ord.attisdropped
          JOIN pg_attribute pk ON pk.attrelid=s.rel AND pk.attname=metadata#>>'{spec,array,key}' AND NOT pk.attisdropped
          WHERE i.indrelid=s.rel AND i.indisvalid AND i.indisready AND i.indislive
            AND i.indpred IS NULL AND i.indexprs IS NULL AND am.amname='btree'
            AND i.indnkeyatts>=CASE WHEN ord.attnum IN(fk.attnum,pk.attnum) THEN 2 ELSE 3 END
            AND i.indkey[0]=fk.attnum
            AND i.indkey[1]=CASE WHEN ord.attnum=fk.attnum THEN pk.attnum ELSE ord.attnum END
            AND (ord.attnum IN(fk.attnum,pk.attnum) OR i.indkey[2]=pk.attnum))) THEN
        RAISE EXCEPTION USING ERRCODE='PT422',MESSAGE='valid child parent-FK/order/key index required';
      END IF;
      health_status:='OK';
      health_detail:=CASE WHEN generator_hash=current_generator_hash
        THEN NULL ELSE 'generated objects use a different generator build' END;
    EXCEPTION WHEN OTHERS THEN
      health_status:=CASE WHEN SQLSTATE='22023' THEN 'PT422' ELSE SQLSTATE END;
      health_detail:=SQLERRM;
    END;
    RETURN NEXT;
  END LOOP;
END
$inventory$;

CREATE FUNCTION jsontailor.regenerate_duality_view(view_name text)
RETURNS void LANGUAGE plpgsql VOLATILE SECURITY INVOKER
SET search_path=pg_catalog,pg_temp
AS $regenerator$
DECLARE
  vp text[]; target oid; target_owner oid; description text; metadata jsonb; specification jsonb;
  r record; command text; restore_commands text[]:=ARRAY[]::text[]; revoke_principals text[]:=ARRAY['PUBLIC'];
  generated_names text[]; generated_name text; binding_roles text[]:=ARRAY['root']; binding_role text;
  binding_oid oid; binding_owner oid; binding_kind "char"; source_oid oid;
  dependent text; unmanaged text; ddl text; root_key_oid oid;
BEGIN
  IF view_name IS NULL THEN
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='view_name must not be SQL NULL';
  END IF;
  BEGIN vp:=parse_ident(view_name,true); EXCEPTION WHEN OTHERS THEN
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='view_name must be a qualified schema.name';
  END;
  IF cardinality(vp)<>2 THEN
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='view_name must have exactly two parts';
  END IF;
  SELECT c.oid,c.relowner,obj_description(c.oid,'pg_class')
    INTO target,target_owner,description
  FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname=vp[1] AND c.relname=vp[2] AND c.relkind='v';
  IF target IS NULL THEN
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='duality view does not exist';
  END IF;
  IF target_owner<>(SELECT oid FROM pg_roles WHERE rolname=current_user) THEN
    RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='regeneration must be run by the view owner';
  END IF;
  IF description LIKE 'pg_jsontailor metadata v1: %%' THEN
    BEGIN metadata:=substr(description,length('pg_jsontailor metadata v1: ')+1)::jsonb;
    EXCEPTION WHEN OTHERS THEN
      RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='duality view metadata is invalid';
    END;
    specification:=metadata->'spec';
  ELSIF description LIKE 'pg_jsontailor duality view spec v1: %%' THEN
    BEGIN specification:=substr(description,length('pg_jsontailor duality view spec v1: ')+1)::jsonb;
    EXCEPTION WHEN OTHERS THEN
      RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='legacy duality view metadata is invalid';
    END;
  ELSE
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='view is not a managed pg_jsontailor duality view';
  END IF;
  IF specification IS NULL OR jsonb_typeof(specification)<>'object' THEN
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='duality view specification is missing';
  END IF;
  IF specification?'object' THEN binding_roles:=array_append(binding_roles,'object'); END IF;
  IF specification?'array' THEN binding_roles:=array_append(binding_roles,'array'); END IF;

  FOREACH binding_role IN ARRAY binding_roles LOOP
    generated_name:=vp[2]||'__'||binding_role||'_binding';
    source_oid:=to_regclass(specification#>>ARRAY[binding_role,'table']);
    SELECT c.oid,c.relowner,c.relkind INTO binding_oid,binding_owner,binding_kind
    FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname=vp[1] AND c.relname=generated_name;
    IF binding_oid IS NULL THEN CONTINUE; END IF;
    IF binding_kind<>'v' OR binding_owner<>target_owner OR source_oid IS NULL
       OR NOT EXISTS(
         SELECT 1 FROM pg_rewrite rw JOIN pg_depend d
           ON d.classid='pg_rewrite'::regclass AND d.objid=rw.oid
          AND d.refclassid='pg_class'::regclass
         WHERE rw.ev_class=binding_oid AND d.refobjid=source_oid)
       OR EXISTS(
         SELECT 1 FROM pg_rewrite rw JOIN pg_depend d
           ON d.classid='pg_rewrite'::regclass AND d.objid=rw.oid
          AND d.refclassid='pg_class'::regclass
         WHERE rw.ev_class=binding_oid
           AND d.refobjid<>binding_oid AND d.refobjid<>source_oid)
    THEN
      RAISE EXCEPTION USING ERRCODE='2BP01',
        MESSAGE='binding collision prevents safe regeneration',
        DETAIL=format('%I.%I',vp[1],generated_name);
    END IF;
  END LOOP;
  SELECT a.atttypid INTO root_key_oid
  FROM pg_attribute a
  WHERE a.attrelid=to_regclass(specification#>>'{root,table}')
    AND a.attname=specification#>>'{root,key}' AND a.attnum>0 AND NOT a.attisdropped;

  SELECT string_agg(DISTINCT format('%I.%I',dn.nspname,dc.relname),', ' ORDER BY format('%I.%I',dn.nspname,dc.relname))
    INTO dependent
  FROM pg_depend d JOIN pg_rewrite rw ON rw.oid=d.objid AND d.classid='pg_rewrite'::regclass
  JOIN pg_class dc ON dc.oid=rw.ev_class JOIN pg_namespace dn ON dn.oid=dc.relnamespace
  WHERE d.refclassid='pg_class'::regclass AND d.refobjid=target AND dc.oid<>target;
  IF dependent IS NOT NULL THEN
    RAISE EXCEPTION USING ERRCODE='2BP01',MESSAGE='dependent relations prevent safe regeneration',DETAIL=dependent;
  END IF;

  SELECT string_agg(quote_ident(t.tgname),', ' ORDER BY t.tgname) INTO unmanaged
  FROM pg_trigger t JOIN pg_proc p ON p.oid=t.tgfoid
  JOIN pg_namespace n ON n.oid=p.pronamespace
  WHERE t.tgrelid=target AND NOT t.tgisinternal
    AND NOT (n.nspname=vp[1] AND (
      (t.tgname=vp[2]||'__guard_insert' AND p.proname=vp[2]||'__guard') OR
      (t.tgname=vp[2]||'__guard_update' AND p.proname=vp[2]||'__guard') OR
      (t.tgname=vp[2]||'__guard_delete' AND p.proname=vp[2]||'__guard') OR
      (t.tgname=vp[2]||'__insert' AND p.proname=vp[2]||'__insert') OR
      (t.tgname=vp[2]||'__update' AND p.proname=vp[2]||'__update') OR
      (t.tgname=vp[2]||'__delete' AND p.proname=vp[2]||'__delete')));
  IF unmanaged IS NOT NULL THEN
    RAISE EXCEPTION USING ERRCODE='2BP01',MESSAGE='unmanaged triggers prevent safe regeneration',DETAIL=unmanaged;
  END IF;
  SELECT string_agg(quote_ident(rw.rulename),', ' ORDER BY rw.rulename) INTO unmanaged
  FROM pg_rewrite rw WHERE rw.ev_class=target AND rw.rulename<>'_RETURN';
  IF unmanaged IS NOT NULL THEN
    RAISE EXCEPTION USING ERRCODE='2BP01',MESSAGE='unmanaged rules prevent safe regeneration',DETAIL=unmanaged;
  END IF;

  generated_names:=ARRAY[vp[2]||'__insert',vp[2]||'__update',vp[2]||'__delete',
                         vp[2]||'__guard',vp[2]||'__delete_document',vp[2]||'__check',vp[2]||'__bounded_array'];
  SELECT string_agg(item,', ' ORDER BY item) INTO unmanaged
  FROM (
    SELECT format('table %I.%I',vp[1],vp[2]) item
    FROM pg_class c
    WHERE c.oid=target AND EXISTS(
      (SELECT grantor,grantee,privilege_type,is_grantable
       FROM aclexplode(coalesce(c.relacl,acldefault('r',c.relowner)))
       WHERE grantee=c.relowner
       EXCEPT
       SELECT grantor,grantee,privilege_type,is_grantable
       FROM aclexplode(acldefault('r',c.relowner)) WHERE grantee=c.relowner)
      UNION ALL
      (SELECT grantor,grantee,privilege_type,is_grantable
       FROM aclexplode(acldefault('r',c.relowner)) WHERE grantee=c.relowner
       EXCEPT
       SELECT grantor,grantee,privilege_type,is_grantable
       FROM aclexplode(coalesce(c.relacl,acldefault('r',c.relowner)))
       WHERE grantee=c.relowner))
    UNION ALL
    SELECT format('column %I.%I.%I',vp[1],vp[2],a.attname)
    FROM pg_attribute a
    WHERE a.attrelid=target AND a.attnum>0 AND NOT a.attisdropped AND EXISTS(
      (SELECT grantor,grantee,privilege_type,is_grantable
       FROM aclexplode(coalesce(a.attacl,acldefault('c',target_owner)))
       WHERE grantee=target_owner
       EXCEPT
       SELECT grantor,grantee,privilege_type,is_grantable
       FROM aclexplode(acldefault('c',target_owner)) WHERE grantee=target_owner)
      UNION ALL
      (SELECT grantor,grantee,privilege_type,is_grantable
       FROM aclexplode(acldefault('c',target_owner)) WHERE grantee=target_owner
       EXCEPT
       SELECT grantor,grantee,privilege_type,is_grantable
       FROM aclexplode(coalesce(a.attacl,acldefault('c',target_owner)))
       WHERE grantee=target_owner))
    UNION ALL
    SELECT format('function %I.%I(%s)',n.nspname,p.proname,
                  pg_get_function_identity_arguments(p.oid))
    FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname=vp[1] AND p.proname=ANY(generated_names)
      AND ((p.proname=ANY(ARRAY[vp[2]||'__insert',vp[2]||'__update',vp[2]||'__delete',vp[2]||'__guard'])
            AND p.pronargs=0 AND p.prorettype='trigger'::regtype)
        OR (p.proname=vp[2]||'__check' AND p.pronargs=0 AND p.prorettype='jsonb'::regtype)
        OR (p.proname=vp[2]||'__bounded_array' AND p.pronargs=1
            AND p.proargtypes[0]='bigint'::regtype AND p.prorettype='boolean'::regtype)
        OR (p.proname=vp[2]||'__delete_document' AND p.pronargs=2
            AND p.proargtypes[0]=root_key_oid AND p.proargtypes[1]='text'::regtype
            AND p.prorettype='jsonb'::regtype))
      AND EXISTS(
        (SELECT grantor,grantee,privilege_type,is_grantable
         FROM aclexplode(coalesce(p.proacl,acldefault('f',p.proowner)))
         WHERE grantee=p.proowner
         EXCEPT
         SELECT grantor,grantee,privilege_type,is_grantable
         FROM aclexplode(acldefault('f',p.proowner)) WHERE grantee=p.proowner)
        UNION ALL
        (SELECT grantor,grantee,privilege_type,is_grantable
         FROM aclexplode(acldefault('f',p.proowner)) WHERE grantee=p.proowner
         EXCEPT
         SELECT grantor,grantee,privilege_type,is_grantable
         FROM aclexplode(coalesce(p.proacl,acldefault('f',p.proowner)))
         WHERE grantee=p.proowner))
  ) owner_acl;
  IF unmanaged IS NOT NULL THEN
    RAISE EXCEPTION USING ERRCODE='2BP01',
      MESSAGE='non-default owner privileges prevent safe regeneration',DETAIL=unmanaged;
  END IF;

  SELECT string_agg(item,', ' ORDER BY item) INTO unmanaged
  FROM (
    SELECT DISTINCT format('table %I.%I',vp[1],vp[2]) item
    FROM pg_class c CROSS JOIN LATERAL aclexplode(coalesce(c.relacl,acldefault('r',c.relowner))) x
    WHERE c.oid=target AND x.grantor<>target_owner
    UNION ALL
    SELECT DISTINCT format('column %I.%I.%I',vp[1],vp[2],a.attname)
    FROM pg_attribute a CROSS JOIN LATERAL aclexplode(a.attacl) x
    WHERE a.attrelid=target AND a.attnum>0 AND NOT a.attisdropped
      AND a.attacl IS NOT NULL AND x.grantor<>target_owner
  ) delegated;
  IF unmanaged IS NOT NULL THEN
    RAISE EXCEPTION USING ERRCODE='2BP01',
      MESSAGE='delegated grants prevent safe regeneration',DETAIL=unmanaged;
  END IF;

  SELECT string_agg(item,', ' ORDER BY item) INTO unmanaged
  FROM (
    SELECT DISTINCT format('function %I.%I(%s)',n.nspname,p.proname,
                           pg_get_function_identity_arguments(p.oid)) item
    FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    LEFT JOIN LATERAL aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) x ON true
    WHERE n.nspname=vp[1] AND p.proname=ANY(generated_names)
      AND ((p.proname=ANY(ARRAY[vp[2]||'__insert',vp[2]||'__update',vp[2]||'__delete',vp[2]||'__guard'])
            AND p.pronargs=0 AND p.prorettype='trigger'::regtype)
        OR (p.proname=vp[2]||'__check' AND p.pronargs=0 AND p.prorettype='jsonb'::regtype)
        OR (p.proname=vp[2]||'__delete_document' AND p.pronargs=2
            AND p.proargtypes[0]=root_key_oid AND p.proargtypes[1]='text'::regtype
            AND p.prorettype='jsonb'::regtype)
        OR (p.proname=vp[2]||'__bounded_array' AND p.pronargs=1
            AND p.proargtypes[0]='bigint'::regtype
            AND p.prorettype='boolean'::regtype))
      AND (p.proowner<>target_owner OR x.grantor<>target_owner)
  ) delegated;
  IF unmanaged IS NOT NULL THEN
    RAISE EXCEPTION USING ERRCODE='2BP01',
      MESSAGE='delegated grants prevent safe regeneration',DETAIL=unmanaged;
  END IF;

  FOR r IN
    SELECT CASE WHEN x.grantee=0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(x.grantee)) END principal,
           x.privilege_type,x.is_grantable
    FROM pg_class c CROSS JOIN LATERAL aclexplode(coalesce(c.relacl,acldefault('r',c.relowner))) x
    WHERE c.oid=target AND x.grantee<>target_owner
  LOOP
    restore_commands:=array_append(restore_commands,format('GRANT %s ON TABLE %I.%I TO %s%s',
      r.privilege_type,vp[1],vp[2],r.principal,CASE WHEN r.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END));
    revoke_principals:=array_append(revoke_principals,r.principal);
  END LOOP;

  FOR r IN
    SELECT quote_ident(a.attname) column_name,
           CASE WHEN x.grantee=0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(x.grantee)) END principal,
           x.privilege_type,x.is_grantable
    FROM pg_attribute a CROSS JOIN LATERAL aclexplode(a.attacl) x
    WHERE a.attrelid=target AND a.attnum>0 AND NOT a.attisdropped
      AND a.attacl IS NOT NULL AND x.grantee<>target_owner
  LOOP
    restore_commands:=array_append(restore_commands,
      format('GRANT %s (%s) ON TABLE %I.%I TO %s%s',r.privilege_type,r.column_name,
        vp[1],vp[2],r.principal,CASE WHEN r.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END));
    revoke_principals:=array_append(revoke_principals,r.principal);
  END LOOP;

  FOR r IN
    SELECT p.oid,n.nspname,p.proname,pg_get_function_identity_arguments(p.oid) args,
           p.proowner,obj_description(p.oid,'pg_proc') description
    FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname=vp[1] AND p.proname=ANY(generated_names)
      AND ((p.proname=ANY(ARRAY[vp[2]||'__insert',vp[2]||'__update',vp[2]||'__delete',vp[2]||'__guard'])
            AND p.pronargs=0 AND p.prorettype='trigger'::regtype)
        OR (p.proname=vp[2]||'__check' AND p.pronargs=0 AND p.prorettype='jsonb'::regtype)
        OR (p.proname=vp[2]||'__delete_document' AND p.pronargs=2
            AND p.proargtypes[0]=root_key_oid AND p.proargtypes[1]='text'::regtype
            AND p.prorettype='jsonb'::regtype)
        OR (p.proname=vp[2]||'__bounded_array' AND p.pronargs=1
            AND p.proargtypes[0]='bigint'::regtype
            AND p.prorettype='boolean'::regtype))
  LOOP
    FOR command IN
      SELECT format('GRANT %s ON FUNCTION %I.%I(%s) TO %s%s',x.privilege_type,
                    r.nspname,r.proname,r.args,
                    CASE WHEN x.grantee=0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(x.grantee)) END,
                    CASE WHEN x.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END)
      FROM aclexplode(coalesce((SELECT proacl FROM pg_proc WHERE oid=r.oid),
                               acldefault('f',r.proowner))) x
      WHERE x.grantee<>r.proowner AND r.proname=ANY(ARRAY[vp[2]||'__delete_document',vp[2]||'__bounded_array'])
        AND EXISTS(SELECT 1 FROM jsonb_array_elements(coalesce(metadata->
          CASE WHEN r.proname=vp[2]||'__delete_document' THEN 'reviewed_rpc_grants' ELSE 'reviewed_read_grants' END,'[]'::jsonb)) e
          WHERE e->>'role'=pg_get_userbyid(x.grantee)
            AND (e->>'grantee')::oid=x.grantee AND (e->>'grantor')::oid=x.grantor
            AND (e->>'grant_option')::boolean=x.is_grantable)
    LOOP restore_commands:=array_append(restore_commands,command);END LOOP;
    IF r.description IS NOT NULL THEN
      restore_commands:=array_append(restore_commands,
        format('COMMENT ON FUNCTION %I.%I(%s) IS %L',r.nspname,r.proname,r.args,r.description));
    END IF;
  END LOOP;

  ddl:=jsontailor.duality_view_ddl(format('%I.%I',vp[1],vp[2]),specification);
  EXECUTE format('DROP VIEW %I.%I',vp[1],vp[2]);
  FOREACH binding_role IN ARRAY binding_roles LOOP
    generated_name:=vp[2]||'__'||binding_role||'_binding';
    EXECUTE format('DROP VIEW IF EXISTS %I.%I',vp[1],generated_name);
  END LOOP;
  FOR r IN
    SELECT p.oid::regprocedure identity
    FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname=vp[1] AND p.proname=ANY(generated_names)
      AND ((p.proname=ANY(ARRAY[vp[2]||'__insert',vp[2]||'__update',vp[2]||'__delete',vp[2]||'__guard'])
            AND p.pronargs=0 AND p.prorettype='trigger'::regtype)
        OR (p.proname=vp[2]||'__check' AND p.pronargs=0 AND p.prorettype='jsonb'::regtype)
        OR (p.proname=vp[2]||'__delete_document' AND p.pronargs=2
            AND p.proargtypes[0]=root_key_oid AND p.proargtypes[1]='text'::regtype
            AND p.prorettype='jsonb'::regtype)
        OR (p.proname=vp[2]||'__bounded_array' AND p.pronargs=1
            AND p.proargtypes[0]='bigint'::regtype
            AND p.prorettype='boolean'::regtype))
  LOOP EXECUTE format('DROP FUNCTION %s',r.identity);END LOOP;
  EXECUTE ddl;

  IF metadata?'reviewed_rpc_grants' OR metadata?'reviewed_read_grants' THEN
    SELECT substr(obj_description(format('%I.%I',vp[1],vp[2])::regclass,'pg_class'),
      length('pg_jsontailor metadata v1: ')+1)::jsonb ||
      jsonb_build_object('reviewed_rpc_grants',coalesce(metadata->'reviewed_rpc_grants','[]'::jsonb),
        'reviewed_read_grants',coalesce(metadata->'reviewed_read_grants','[]'::jsonb)) INTO metadata;
    EXECUTE format('COMMENT ON VIEW %I.%I IS %L',vp[1],vp[2],
      'pg_jsontailor metadata v1: '||metadata::text);
  END IF;

  FOR command IN
    SELECT DISTINCT CASE WHEN x.grantee=0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(x.grantee)) END
    FROM pg_class c CROSS JOIN LATERAL aclexplode(coalesce(c.relacl,acldefault('r',c.relowner))) x
    WHERE c.oid=format('%I.%I',vp[1],vp[2])::regclass AND x.grantee<>c.relowner
    UNION SELECT DISTINCT x FROM unnest(revoke_principals)x
  LOOP
    EXECUTE format('REVOKE ALL ON TABLE %I.%I FROM %s',vp[1],vp[2],command);
  END LOOP;
  FOR r IN
    SELECT p.oid::regprocedure identity
    FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname=vp[1] AND p.proname=ANY(generated_names)
      AND ((p.proname=ANY(ARRAY[vp[2]||'__insert',vp[2]||'__update',vp[2]||'__delete',vp[2]||'__guard'])
            AND p.pronargs=0 AND p.prorettype='trigger'::regtype)
        OR (p.proname=vp[2]||'__check' AND p.pronargs=0 AND p.prorettype='jsonb'::regtype)
        OR (p.proname=vp[2]||'__delete_document' AND p.pronargs=2
            AND p.proargtypes[0]=root_key_oid AND p.proargtypes[1]='text'::regtype
            AND p.prorettype='jsonb'::regtype)
        OR (p.proname=vp[2]||'__bounded_array' AND p.pronargs=1
            AND p.proargtypes[0]='bigint'::regtype
            AND p.prorettype='boolean'::regtype))
  LOOP
    FOR command IN
      SELECT DISTINCT CASE WHEN x.grantee=0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(x.grantee)) END
      FROM pg_proc p CROSS JOIN LATERAL aclexplode(coalesce(p.proacl,acldefault('f',p.proowner))) x
      WHERE p.oid=r.identity::oid AND x.grantee<>p.proowner
    LOOP EXECUTE format('REVOKE ALL ON FUNCTION %s FROM %s',r.identity,command);END LOOP;
  END LOOP;
  FOREACH command IN ARRAY restore_commands LOOP EXECUTE command;END LOOP;
END
$regenerator$;

GRANT USAGE ON SCHEMA jsontailor TO PUBLIC;

--
-- PostgreSQL database dump
--

-- Dumped from database version 15.13 (Debian 15.13-0+deb12u1)
-- Dumped by pg_dump version 15.13 (Debian 15.13-0+deb12u1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: app; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA app;


ALTER SCHEMA app OWNER TO xrad_user;

--
-- Name: button; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA button;


ALTER SCHEMA button OWNER TO xrad_user;

--
-- Name: cmp; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA cmp;


ALTER SCHEMA cmp OWNER TO xrad_user;

--
-- Name: da; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA da;


ALTER SCHEMA da OWNER TO xrad_user;

--
-- Name: debug; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA debug;


ALTER SCHEMA debug OWNER TO xrad_user;

--
-- Name: dg; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA dg;


ALTER SCHEMA dg OWNER TO xrad_user;

--
-- Name: dict; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA dict;


ALTER SCHEMA dict OWNER TO xrad_user;

--
-- Name: ds; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA ds;


ALTER SCHEMA ds OWNER TO xrad_user;

--
-- Name: export; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA export;


ALTER SCHEMA export OWNER TO xrad_user;

--
-- Name: item; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA item;


ALTER SCHEMA item OWNER TO xrad_user;

--
-- Name: list; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA list;


ALTER SCHEMA list OWNER TO xrad_user;

--
-- Name: page; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA page;


ALTER SCHEMA page OWNER TO xrad_user;

--
-- Name: pgaudit; Type: SCHEMA; Schema: -; Owner: pgaudit_owner
--

CREATE SCHEMA pgaudit;


ALTER SCHEMA pgaudit OWNER TO pgaudit_owner;

--
-- Name: region; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA region;


ALTER SCHEMA region OWNER TO xrad_user;

--
-- Name: utils; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA utils;


ALTER SCHEMA utils OWNER TO xrad_user;

--
-- Name: ver; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA ver;


ALTER SCHEMA ver OWNER TO xrad_user;

--
-- Name: xlog; Type: SCHEMA; Schema: -; Owner: xrad_user
--

CREATE SCHEMA xlog;


ALTER SCHEMA xlog OWNER TO xrad_user;

--
-- Name: hstore; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS hstore WITH SCHEMA public;


--
-- Name: EXTENSION hstore; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION hstore IS 'data type for storing sets of (key, value) pairs';


--
-- Name: pgaudit; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgaudit WITH SCHEMA public;


--
-- Name: EXTENSION pgaudit; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgaudit IS 'provides auditing functionality';


--
-- Name: pgcmp; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcmp WITH SCHEMA public;


--
-- Name: EXTENSION pgcmp; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcmp IS 'pg_comparator extension';


--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- Name: uuid-ossp; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA public;


--
-- Name: EXTENSION "uuid-ossp"; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION "uuid-ossp" IS 'generate universally unique identifiers (UUIDs)';


--
-- Name: component; Type: TYPE; Schema: export; Owner: xrad_user
--

CREATE TYPE export.component AS (
	comp_type character varying(50),
	id character varying(500)
);


ALTER TYPE export.component OWNER TO xrad_user;

--
-- Name: check_session(character varying); Type: FUNCTION; Schema: app; Owner: xrad_user
--

CREATE FUNCTION app.check_session(p_session character varying) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id BIGINT;
  l_user varchar;
  l_idle interval;
BEGIN

  SELECT s.id,s.user_name
  INTO l_id, l_user
  FROM app.t_sessions s
  WHERE s.cookie_value = p_session
  AND CURRENT_TIMESTAMP < s.idle_timeout_on
  AND CURRENT_TIMESTAMP < s.life_timeout_on;

  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;


  SELECT S."value"::interval INTO l_idle FROM app.t_settings s where s."key" = 'IDLE_TIMEOUT';

  UPDATE app.t_sessions s set idle_timeout_on = CURRENT_TIMESTAMP + l_idle where s.id = l_id;

  return true;
END;
$$;


ALTER FUNCTION app.check_session(p_session character varying) OWNER TO xrad_user;

--
-- Name: f_create_session(character varying); Type: FUNCTION; Schema: app; Owner: xrad_user
--

CREATE FUNCTION app.f_create_session(p_username character varying) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
DECLARE 
  L_UID VARCHAR;
  L_SESSION VARCHAR;
  L_IDLE    INTERVAL;
  L_LIFE    INTERVAL;
BEGIN	
  SELECT S."value"::interval INTO L_IDLE FROM app.t_settings s where s."key" = 'IDLE_TIMEOUT';
  
  SELECT S."value"::interval INTO L_LIFE FROM app.t_settings s where s."key" = 'LIFE_TIMEOUT';
  
  SELECT uuid_generate_v4()::text INTO L_UID; 
  
  SELECT encode(digest(L_UID||P_USERNAME, 'sha256'), 'hex') INTO L_SESSION;
  
  INSERT INTO app.t_sessions(cookie_value,created_on,idle_timeout_on,life_timeout_on,user_name)
  VALUES (L_SESSION,CURRENT_TIMESTAMP,CURRENT_TIMESTAMP + L_IDLE,CURRENT_TIMESTAMP + L_LIFE,p_username);
		
  return L_SESSION;
END
$$;


ALTER FUNCTION app.f_create_session(p_username character varying) OWNER TO xrad_user;

--
-- Name: f_login_user(character varying, character varying); Type: FUNCTION; Schema: app; Owner: xrad_user
--

CREATE FUNCTION app.f_login_user(p_login character varying, p_password character varying) RETURNS TABLE(success boolean, result text)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec record;
BEGIN
  select u.id_user, 
         u.password,
         u.failed_access_attempts,
         u.account_locked 
  into strict l_rec
  from app.t_app_users u 
  where upper(u.user_name) = upper(p_login);
  
  if l_rec.account_locked then
    success := false;
    result  := 'Account is locked';
    
	return next;
    return;
  end if;
  
  if l_rec.password != crypt(p_password,l_rec.password) then      
    update app.t_app_users u 
       set last_failed_login = current_timestamp,
           failed_access_attempts = failed_access_attempts+1,
           account_locked = failed_access_attempts >= 9
    where  u.id_user = l_rec.id_user;
    
    success := false;
    result  := 'Invalid Login Credential';
    
	return next;
    return; 
  end if;   
  
  update app.t_app_users u 
     set last_login = current_timestamp,
         failed_access_attempts = 0,
         builder_login_count = builder_login_count+1
   where u.id_user = l_rec.id_user;
  
  success := true;
  result  := app.f_create_session(upper(p_login));
  
  return next;
  return;
  
EXCEPTION
WHEN NO_DATA_FOUND THEN
  success := false;
  result  := 'Invalid Login Credential';
  return next;
  return;
END;
$$;


ALTER FUNCTION app.f_login_user(p_login character varying, p_password character varying) OWNER TO xrad_user;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: t_app_processing; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE TABLE app.t_app_processing (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    process_seq integer NOT NULL,
    process_name character varying(500) NOT NULL,
    process_type character varying(50) DEFAULT 'SHOW'::character varying NOT NULL,
    request_name character varying(500),
    error_message character varying(1000),
    process_code text NOT NULL,
    input_parameters character varying(100)[],
    output_parameters character varying(100)[],
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    commit_tx boolean DEFAULT false NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    id_source integer NOT NULL,
    CONSTRAINT chk_processing_type CHECK (((process_type)::text = ANY (ARRAY[('SHOW'::character varying)::text, ('PROCESS'::character varying)::text, ('AJAX'::character varying)::text])))
);


ALTER TABLE app.t_app_processing OWNER TO xrad_user;

--
-- Name: get_processings(character varying, character varying); Type: FUNCTION; Schema: app; Owner: xrad_user
--

CREATE FUNCTION app.get_processings(p_type character varying, p_request character varying DEFAULT NULL::character varying) RETURNS SETOF app.t_app_processing
    LANGUAGE plpgsql
    AS $_$
DECLARE
  l_query text;
BEGIN
  l_query := $q$
  	SELECT *
    FROM app.t_app_processing p
    WHERE p.process_type = $1
  $q$;
  
  if p_request is not null THEN
    l_query := l_query|| 'and (p.request_name = $2 or p.request_name is null)';
  else
    l_query := l_query|| 'and p.request_name is null';
  end if;
  
  l_query := l_query|| ' order by p.process_seq';
  
  RETURN QUERY EXECUTE l_query USING p_type, p_request;
    
  RETURN;
END;
$_$;


ALTER FUNCTION app.get_processings(p_type character varying, p_request character varying) OWNER TO xrad_user;

--
-- Name: t_session_values; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE UNLOGGED TABLE app.t_session_values (
    id_session bigint NOT NULL,
    item_name character varying(500),
    item_value text,
    session_state_status character(1),
    id_item uuid,
    CONSTRAINT t_session_values_chk CHECK ((session_state_status = ANY (ARRAY['U'::bpchar, 'I'::bpchar, 'R'::bpchar])))
);


ALTER TABLE app.t_session_values OWNER TO xrad_user;

--
-- Name: COLUMN t_session_values.id_session; Type: COMMENT; Schema: app; Owner: xrad_user
--

COMMENT ON COLUMN app.t_session_values.id_session IS 'ИД сессии';


--
-- Name: COLUMN t_session_values.item_name; Type: COMMENT; Schema: app; Owner: xrad_user
--

COMMENT ON COLUMN app.t_session_values.item_name IS 'Название итема';


--
-- Name: COLUMN t_session_values.item_value; Type: COMMENT; Schema: app; Owner: xrad_user
--

COMMENT ON COLUMN app.t_session_values.item_value IS 'Значение итема';


--
-- Name: COLUMN t_session_values.session_state_status; Type: COMMENT; Schema: app; Owner: xrad_user
--

COMMENT ON COLUMN app.t_session_values.session_state_status IS 'Обновлено(U), Вставлено(I), Удалено(R)';


--
-- Name: COLUMN t_session_values.id_item; Type: COMMENT; Schema: app; Owner: xrad_user
--

COMMENT ON COLUMN app.t_session_values.id_item IS 'ИД элемента';


--
-- Name: get_set_session_vals(json, character varying); Type: FUNCTION; Schema: app; Owner: xrad_user
--

CREATE FUNCTION app.get_set_session_vals(p_values json, p_session character varying) RETURNS SETOF app.t_session_values
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id_session bigint;
  l_rec        record;
  l_ret        app.t_session_values%rowtype;
  l_json       json := p_values;
BEGIN
  select s.id into l_id_session from app.t_sessions s where s.cookie_value = p_session;  
  
  for l_rec in 
  select v.key from json_each_text(l_json) v
  where not exists (select from item.t_page_items i where i.name = v.key
                    union all 
                    select from item.t_global_items g where g.item_name = v.key)
  loop
     raise 'Undefined item %',l_rec.key;
  end loop;
  
  
  INSERT INTO app.t_session_values(id_session,id_item,item_name,item_value,session_state_status)
  SELECT l_id_session,t.id,v.key, trim(v.value), 'I' FROM json_each_text(l_json) v
  LEFT OUTER JOIN item.t_page_items t on (t.name = v.key and t.is_temp = false)
  LEFT OUTER JOIN item.t_global_items g on (g.item_name = v.key and g.is_temp = false)
  where t.name is not null or g.item_name is not null
  ON CONFLICT (id_session,item_name)
  DO UPDATE SET
    item_value = excluded.item_value,
    session_state_status = 'U';
    
  FOR l_ret IN SELECT * FROM app.t_session_values v where v.id_session = l_id_session
  LOOP
    RETURN NEXT l_ret;
  END LOOP;           
  return; 
END;
$$;


ALTER FUNCTION app.get_set_session_vals(p_values json, p_session character varying) OWNER TO xrad_user;

--
-- Name: get_setting(character varying); Type: FUNCTION; Schema: app; Owner: xrad_user
--

CREATE FUNCTION app.get_setting(p_key character varying) RETURNS text
    LANGUAGE plpgsql STRICT
    AS $$
declare
 l_ret text;
begin
 select s.value into strict l_ret from app.t_settings s where s.key = p_key;
 return l_ret;
end;
$$;


ALTER FUNCTION app.get_setting(p_key character varying) OWNER TO xrad_user;

--
-- Name: job_delete_sessions(); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.job_delete_sessions()
    LANGUAGE plpgsql
    AS $$
DECLARE
  i record;
  j record;
  l_id uuid;
BEGIN
  for i in select s.id, s.cookie_value from app.t_sessions s where s.idle_timeout_on < CURRENT_TIMESTAMP or s.life_timeout_on < CURRENT_TIMESTAMP
  loop
    delete from cmp.t_report_conditions c where c.id_report in 
    	(select r.id from cmp.t_saved_reports r 
      where r.id_session = i.id);
      
    delete from cmp.t_saved_reports r where r.id_session = i.id;
    delete from app.t_session_values v where v.id_session = i.id;
    delete from app.t_sessions s where s.id = i.id;
    
    for j in 
      select r.id from dg.t_dg_reports r where r.id_session = i.id
    loop
      delete from dg.t_dg_report_columns c where c.id_report = j.id;    
	    delete from dg.t_dg_report_filters f where f.id_report = j.id;
      delete from dg.t_dg_report_highlights h where h.id_report = j.id;
  	  delete from dg.t_dg_reports r where r.id = j.id;
    end loop;    
    
  end loop;  
 
END;
$$;


ALTER PROCEDURE app.job_delete_sessions() OWNER TO xrad_user;

--
-- Name: p_create_app_processing(integer, integer, character varying, character varying, text, character varying, character varying, character varying[], character varying[], character varying, text, character varying[], text, character varying[], boolean, uuid, character varying); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_create_app_processing(IN p_process_seq integer, IN p_id_source integer, IN p_process_name character varying, IN p_process_type character varying, IN p_process_code text, IN p_request_name character varying DEFAULT NULL::character varying, IN p_error_message character varying DEFAULT NULL::character varying, IN p_input_parameters character varying[] DEFAULT NULL::character varying[], IN p_output_parameters character varying[] DEFAULT NULL::character varying[], IN p_condition_type character varying DEFAULT NULL::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_commit_tx boolean DEFAULT false, IN p_id uuid DEFAULT NULL::uuid, IN p_created_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
  l_export boolean := coalesce(nullif(current_setting('xrad.export',true),'')::BOOLEAN,false);  
BEGIN
  if l_export then
    delete from app.t_app_processing p where p.id = p_id;
  end if;
  
  INSERT INTO app.t_app_processing
		(id, process_seq, process_name, process_type,request_name,error_message, process_code,
	   input_parameters, output_parameters, condition_type, condition_first, condition_first_input,
  	 condition_second, condition_second_input, commit_tx, id_source, created_by, created_on)
	VALUES 
    (l_id,p_process_seq, p_process_name, p_process_type, p_request_name, p_error_message, p_process_code,
     p_input_parameters, p_output_parameters, p_condition_type, p_condition_first, p_condition_first_input,
     p_condition_second, p_condition_second_input, p_commit_tx, p_id_source, p_created_by, CURRENT_TIMESTAMP);
END;
$$;


ALTER PROCEDURE app.p_create_app_processing(IN p_process_seq integer, IN p_id_source integer, IN p_process_name character varying, IN p_process_type character varying, IN p_process_code text, IN p_request_name character varying, IN p_error_message character varying, IN p_input_parameters character varying[], IN p_output_parameters character varying[], IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_commit_tx boolean, IN p_id uuid, IN p_created_by character varying) OWNER TO xrad_user;

--
-- Name: p_create_auth(uuid, character varying, integer, uuid, integer, character varying, text, character varying[], text, character varying[], character varying[], character varying, character varying, character varying, text, character varying[], text, character varying[]); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_create_auth(IN p_id_page uuid, IN p_auth_name character varying, IN p_id_source integer, IN p_id uuid DEFAULT NULL::uuid, IN p_auth_seq integer DEFAULT 0, IN p_auth_type character varying DEFAULT 'CUSTOM'::character varying, IN p_auth_code text DEFAULT NULL::text, IN p_auth_code_input character varying[] DEFAULT NULL::character varying[], IN p_post_login_func text DEFAULT NULL::text, IN p_input_params character varying[] DEFAULT NULL::character varying[], IN p_output_params character varying[] DEFAULT NULL::character varying[], IN p_ldap_user_item character varying DEFAULT NULL::character varying, IN p_ldap_pass_item character varying DEFAULT NULL::character varying, IN p_condition_type character varying DEFAULT 'ALWAYS'::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[])
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id   uuid := coalesce(p_id, uuid_generate_v4());
BEGIN  
  INSERT INTO app.t_authentications
   (id,id_page,auth_seq,auth_name,auth_type,id_source,auth_code,auth_code_input, post_login_func,
    input_params, output_params,condition_type, condition_first, condition_first_input, condition_second,
    condition_second_input,ldap_user_item, ldap_pass_item)
  VALUES 
   (l_id,p_id_page,p_auth_seq,p_auth_name,p_auth_type,p_id_source,p_auth_code,p_auth_code_input,
    p_post_login_func,p_input_params,p_output_params,p_condition_type,p_condition_first,
    p_condition_first_input,p_condition_second,p_condition_second_input,p_ldap_user_item,
    p_ldap_pass_item);
END;
$$;


ALTER PROCEDURE app.p_create_auth(IN p_id_page uuid, IN p_auth_name character varying, IN p_id_source integer, IN p_id uuid, IN p_auth_seq integer, IN p_auth_type character varying, IN p_auth_code text, IN p_auth_code_input character varying[], IN p_post_login_func text, IN p_input_params character varying[], IN p_output_params character varying[], IN p_ldap_user_item character varying, IN p_ldap_pass_item character varying, IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[]) OWNER TO xrad_user;

--
-- Name: p_create_auth_list(character varying, character varying, integer); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_create_auth_list(IN p_auth_name character varying, IN p_auth_type character varying, IN p_id integer DEFAULT NULL::integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id int ;
  l_last int;
  l_export boolean := coalesce(nullif(current_setting('xrad.export',true),'')::BOOLEAN,false);
BEGIN
  if l_export then 
    delete from app.t_auth_list l where l.id = p_id;
  end if;
  
  if p_id is not null then
    l_id := p_id;
    select last_value into l_last from app.t_auth_list_id_seq;
    if l_last <= p_id then
      perform setval('app.t_auth_list_id_seq', p_id+1);
    end if;
  else
    l_id := nextval('app.t_auth_list_id_seq');
  end if;

  insert into app.t_auth_list(id,auth_name,auth_type) 
  values (l_id,p_auth_name,p_auth_type);

END;
$$;


ALTER PROCEDURE app.p_create_auth_list(IN p_auth_name character varying, IN p_auth_type character varying, IN p_id integer) OWNER TO xrad_user;

--
-- Name: p_create_authorization(character varying, text, text, integer, character varying[], bigint, character varying); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_create_authorization(IN p_name character varying, IN p_source text, IN p_error text, IN p_id_source integer, IN p_input character varying[] DEFAULT NULL::character varying[], IN p_id bigint DEFAULT NULL::bigint, IN p_created_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
declare
  l_id   int;
  l_last int;
  l_export boolean := coalesce(nullif(current_setting('xrad.export',true),'')::BOOLEAN,false);
begin

 if l_export then
   delete from app.t_authorization_schemes a where a.id = p_id;
 end if;
 
 if p_id is not null then
    l_id := p_id;
    select last_value into l_last from app.t_authorization_schemes_id_seq;
    if l_last <= p_id then
      perform setval('app.t_authorization_schemes_id_seq', p_id+1);
    end if;
  else
    l_id := nextval('app.t_authorization_schemes_id_seq');
 end if;
      
 INSERT INTO app.t_authorization_schemes
  (name, source, input, error_message,id_source,id,created_by,created_on)
 VALUES 
  (p_name,p_source,p_input,p_error,p_id_source,l_id,p_created_by,current_timestamp);

 
end;
$$;


ALTER PROCEDURE app.p_create_authorization(IN p_name character varying, IN p_source text, IN p_error text, IN p_id_source integer, IN p_input character varying[], IN p_id bigint, IN p_created_by character varying) OWNER TO xrad_user;

--
-- Name: p_create_data_source(character varying, integer); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_create_data_source(IN p_source_name character varying, IN p_id integer DEFAULT NULL::integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id   int;
  l_last int;
  l_export boolean := coalesce(nullif(current_setting('xrad.export',true),'')::BOOLEAN,false);
BEGIN
  
  if l_export then
    delete from app.t_data_sources s where s.id = p_id;
  end if;

  if p_id is not null then
    l_id := p_id;
    select last_value into l_last from app.t_data_sources_id_seq;
      
    if l_last <= p_id then
      perform setval('app.t_data_sources_id_seq', p_id+1);
    end if;
  else
    l_id := nextval('app.t_data_sources_id_seq');
  end if;
    
  insert into app.t_data_sources(id,source_name)
  values(l_id,p_source_name);  
END;
$$;


ALTER PROCEDURE app.p_create_data_source(IN p_source_name character varying, IN p_id integer) OWNER TO xrad_user;

--
-- Name: p_create_user(character varying, character varying, character varying, character varying, character varying, character varying, boolean, character varying); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_create_user(IN p_username character varying, IN p_first_name character varying, IN p_last_name character varying, IN p_email character varying, IN p_password character varying, IN p_role character varying, IN p_locked boolean DEFAULT false, IN p_created_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
 
 INSERT INTO app.t_app_users
	(user_name, first_name,last_name,creation_date,created_by,last_update_date,
	 last_updated_by, email_address, password, builder_login_count, account_locked,
	 account_expiry, failed_access_attempts,user_role)
 VALUES
    (upper(p_username), nullif(p_first_name,''), nullif(p_last_name,''), CURRENT_TIMESTAMP, p_created_by,
     current_timestamp, p_created_by, nullif(p_email,''), crypt(p_password, gen_salt('md5')), 0, 
     p_locked, current_timestamp +interval '30' day, 0,p_role);
END;
$$;


ALTER PROCEDURE app.p_create_user(IN p_username character varying, IN p_first_name character varying, IN p_last_name character varying, IN p_email character varying, IN p_password character varying, IN p_role character varying, IN p_locked boolean, IN p_created_by character varying) OWNER TO xrad_user;

--
-- Name: p_delete_application(); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_delete_application()
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec record;
BEGIN
  SET CONSTRAINTS ALL DEFERRED;

	delete from app.t_authentications s;  
  delete from app.t_data_sources;
  delete from app.t_authorization_schemes;  
  delete from app.t_app_processing;
  delete from list.t_list_items;
  delete from list.t_lists;
  delete from item.t_global_items where not built_in;
  delete from page.t_page_locks;  
  
  for l_rec in 
   select id from page.t_pages
  loop
    call page.p_delete_page(l_rec.id);
  end loop;  
  delete from app.t_auth_list;
  delete from page.t_folders;
  
END;
$$;


ALTER PROCEDURE app.p_delete_application() OWNER TO xrad_user;

--
-- Name: p_delete_session(character varying); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_delete_session(IN p_cookie character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id bigint;
  l_rec record;
BEGIN
   select s.id into l_id from app.t_sessions s where s.cookie_value = p_cookie;
   for l_rec in 
     select r.id from cmp.t_saved_reports r where r.id_session = l_id and not r.is_default
   loop
     delete from cmp.t_report_conditions c where c.id_report = l_rec.id;
   end loop;
   
 	 delete from cmp.t_saved_reports r where r.id_session = l_id and not r.is_default;     
   delete from app.t_session_values v where v.id_session = l_id;
   delete from app.t_sessions s where s.id = l_id;
END;
$$;


ALTER PROCEDURE app.p_delete_session(IN p_cookie character varying) OWNER TO xrad_user;

--
-- Name: p_set_session_items(public.hstore, bigint); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_set_session_items(IN p_values public.hstore, IN p_session_id bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec record;
BEGIN	  
  for l_rec in 
  select * from skeys(p_values) skey
  where not exists (select from item.t_page_items i where i.name = skey
                    union all 
                    select from item.t_global_items g where g.item_name = skey)
  loop     
     raise 'Undefined item %',l_rec.skey;
  end loop;
  
  for l_rec in 
    select coalesce(t.id,g.id) id, vals.key, vals.value val
    from each(p_values) vals
    left outer join item.t_page_items t on (t.name = vals.key and t.is_temp = false)
    left outer join item.t_global_items g on (g.item_name = vals.key and g.is_temp = false)
    where t.name is not null or g.item_name is not null
  loop
  	CALL app.p_set_session_value(
    					p_id_session => p_session_id, 
              p_item_value => l_rec.val, 
              p_item_name  => l_rec.key, 
              p_id_item    => l_rec.id
         );
  end loop;
        
END;
$$;


ALTER PROCEDURE app.p_set_session_items(IN p_values public.hstore, IN p_session_id bigint) OWNER TO xrad_user;

--
-- Name: p_set_session_value(bigint, uuid, character varying, character varying); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_set_session_value(IN p_id_session bigint, IN p_id_item uuid, IN p_item_value character varying, IN p_item_name character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN	  
  if p_item_name is null and p_id_item is null then
  	raise 'Error setting session state for undefined item.';
  end if;

  
  INSERT INTO app.t_session_values
		(id_session,item_name,item_value, session_state_status, id_item)
	VALUES 
  	(p_id_session,p_item_name,p_item_value,'I',p_id_item)
  ON CONFLICT (id_session,id_item)
  DO UPDATE SET
    item_value = excluded.item_value,
    session_state_status = 'U';

END;
$$;


ALTER PROCEDURE app.p_set_session_value(IN p_id_session bigint, IN p_id_item uuid, IN p_item_value character varying, IN p_item_name character varying) OWNER TO xrad_user;

--
-- Name: p_update_app_processing(uuid, integer, integer, character varying, character varying, text, character varying, character varying, character varying[], character varying[], character varying, text, character varying[], text, character varying[], boolean, character varying); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_update_app_processing(IN p_id uuid, IN p_id_source integer, IN p_process_seq integer, IN p_process_name character varying, IN p_process_type character varying, IN p_process_code text, IN p_request_name character varying DEFAULT NULL::character varying, IN p_error_message character varying DEFAULT NULL::character varying, IN p_input_parameters character varying[] DEFAULT NULL::character varying[], IN p_output_parameters character varying[] DEFAULT NULL::character varying[], IN p_condition_type character varying DEFAULT NULL::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_commit_tx boolean DEFAULT false, IN p_updated_by character varying DEFAULT false)
    LANGUAGE plpgsql
    AS $$
BEGIN
  UPDATE app.t_app_processing 
  SET  process_seq = p_process_seq,
       process_name = p_process_name,
       process_type = p_process_type,
       request_name = p_request_name,
       error_message = p_error_message,
       process_code = p_process_code,
       input_parameters = p_input_parameters,
       output_parameters = p_output_parameters,
       condition_type = p_condition_type,
       condition_first = p_condition_first,
       condition_first_input = p_condition_first_input,
       condition_second = p_condition_second,
       condition_second_input = p_condition_second_input,
       commit_tx = p_commit_tx,
       id_source = p_id_source,
       last_updated_by = p_updated_by,
       last_updated_on = current_timestamp
	WHERE  id = p_id
;
END;
$$;


ALTER PROCEDURE app.p_update_app_processing(IN p_id uuid, IN p_id_source integer, IN p_process_seq integer, IN p_process_name character varying, IN p_process_type character varying, IN p_process_code text, IN p_request_name character varying, IN p_error_message character varying, IN p_input_parameters character varying[], IN p_output_parameters character varying[], IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_commit_tx boolean, IN p_updated_by character varying) OWNER TO xrad_user;

--
-- Name: p_update_user(integer, character varying, character varying, character varying, character varying, boolean, character varying); Type: PROCEDURE; Schema: app; Owner: xrad_user
--

CREATE PROCEDURE app.p_update_user(IN p_id integer, IN p_first_name character varying, IN p_last_name character varying, IN p_email character varying, IN p_password character varying, IN p_locked boolean DEFAULT false, IN p_role character varying DEFAULT 'VIEW'::character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
  UPDATE 
    app.t_app_users s
  SET   
    first_name = p_first_name,
    last_name = p_last_name,  
    last_update_date = CURRENT_TIMESTAMP,
    email_address = p_email,
    password = case  
                when p_password is null then s.password 
    				    else crypt(p_password, gen_salt('md5')) 
               end,
    account_locked = p_locked,
    user_role = p_role
  WHERE 
    id_user = p_id;
END;
$$;


ALTER PROCEDURE app.p_update_user(IN p_id integer, IN p_first_name character varying, IN p_last_name character varying, IN p_email character varying, IN p_password character varying, IN p_locked boolean, IN p_role character varying) OWNER TO xrad_user;

--
-- Name: f_create_button(uuid, uuid, character varying, integer, uuid, integer, character varying, character varying, character varying, text, character varying[], text, character varying[], character varying, character varying, character varying, uuid, character varying, bigint, character varying, integer, boolean, character varying, character varying, text, text); Type: FUNCTION; Schema: button; Owner: xrad_user
--

CREATE FUNCTION button.f_create_button(p_id_page uuid, p_id_region uuid, p_name character varying, p_id_source integer, p_id uuid DEFAULT NULL::uuid, p_sequence integer DEFAULT NULL::integer, p_static_id character varying DEFAULT NULL::character varying, p_alias character varying DEFAULT NULL::character varying, p_condition_type character varying DEFAULT NULL::character varying, p_condition_first text DEFAULT NULL::text, p_condition_first_input character varying[] DEFAULT NULL::character varying[], p_condition_second text DEFAULT NULL::text, p_condition_second_input character varying[] DEFAULT NULL::character varying[], p_redirect_url character varying DEFAULT NULL::character varying, p_position character varying DEFAULT NULL::character varying, p_class character varying DEFAULT NULL::character varying, p_id_item uuid DEFAULT NULL::uuid, p_location character varying DEFAULT NULL::character varying, p_id_list bigint DEFAULT NULL::bigint, p_button_action character varying DEFAULT NULL::character varying, p_col_span integer DEFAULT NULL::integer, p_start_new_row boolean DEFAULT NULL::boolean, p_created_by character varying DEFAULT NULL::character varying, p_link_target character varying DEFAULT NULL::character varying, p_link_title text DEFAULT NULL::character varying, p_link_class text DEFAULT NULL::character varying) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := COALESCE(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO button.t_buttons
    (id, id_page, id_region, SEQUENCE, NAME, static_id, alias, condition_type, 
    condition_first, condition_first_input,condition_second, condition_second_input, 
    redirect_url, position, class, id_item, LOCATION, id_list, button_action, 
    col_span, start_new_row, created_by,created_on, last_updated_by,last_updated_on,
    id_source,link_target,link_title,link_class)
  VALUES 
    (l_id, p_id_page, p_id_region, p_sequence, p_name, p_static_id, p_alias, 
    p_condition_type, p_condition_first, p_condition_first_input,
    p_condition_second, p_condition_second_input, p_redirect_url, p_position, 
    p_class, p_id_item, p_location, p_id_list, p_button_action, p_col_span,
    p_start_new_row,p_created_by,current_timestamp, p_created_by,current_timestamp,
    p_id_source,p_link_target,p_link_title,p_link_class);
  RETURN l_id;
END;
$$;


ALTER FUNCTION button.f_create_button(p_id_page uuid, p_id_region uuid, p_name character varying, p_id_source integer, p_id uuid, p_sequence integer, p_static_id character varying, p_alias character varying, p_condition_type character varying, p_condition_first text, p_condition_first_input character varying[], p_condition_second text, p_condition_second_input character varying[], p_redirect_url character varying, p_position character varying, p_class character varying, p_id_item uuid, p_location character varying, p_id_list bigint, p_button_action character varying, p_col_span integer, p_start_new_row boolean, p_created_by character varying, p_link_target character varying, p_link_title text, p_link_class text) OWNER TO xrad_user;

--
-- Name: f_create_report(bigint, uuid, boolean, boolean, uuid); Type: FUNCTION; Schema: cmp; Owner: xrad_user
--

CREATE FUNCTION cmp.f_create_report(p_id_session bigint, p_id_region uuid, p_is_private boolean DEFAULT false, p_is_default boolean DEFAULT false, p_id_base uuid DEFAULT NULL::uuid) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_ret     uuid;
  l_id_page uuid;
  l_user    varchar;
  l_app_user varchar;
  l_session bigint := p_id_session;
  l_id_base uuid    := p_id_base;
  l_columns varchar[];
BEGIN
  select r.id_page into l_id_page from region.t_regions r where r.id = p_id_region;
  select s.user_name into l_app_user from app.t_sessions s where s.id = l_session;
    
	if p_is_default then
  	l_user := 'XRAD_DEFAULT';
    l_session := null;
    l_id_base := null;
  end if;
  
  if l_id_base is not null then
  	select r.report_columns into l_columns from cmp.t_saved_reports r where r.id = l_id_base;
  else
  	l_columns := array(select rc.column_alias from cmp.t_report_columns rc 
    									 where rc.id_region = p_id_region order by rc.column_display_seq);
  end if;

	INSERT INTO cmp.t_saved_reports
		(id_session,id_region,id_page,app_user,report_seq,is_private, 
     is_default,created_by,created_on,id_base,report_columns)
	VALUES 
  	(l_session,p_id_region,l_id_page,coalesce(l_user,l_app_user),10,p_is_private,
     p_is_default,l_app_user,current_timestamp,l_id_base,l_columns)
  returning id into l_ret;   
  
  if l_id_base is not null then
  	INSERT INTO cmp.t_report_conditions
			(id_page,id_region, name, condition_type, column_name,
  		 operator,value1,value2,highlight_seq,condition_sql, highlight_type,
  		 bg_color, font_color, active, id_report)
		select c.id_page, c.id_region, c.name, c.condition_type, c.column_name,
           c.operator, c.value1,c.value2, c.highlight_seq, c.condition_sql, c.highlight_type,
           c.bg_color, c.font_color, c.active, l_ret
    from cmp.t_report_conditions c where c.id_report = l_id_base;
  end if;
  
  return l_ret;
END;
$$;


ALTER FUNCTION cmp.f_create_report(p_id_session bigint, p_id_region uuid, p_is_private boolean, p_is_default boolean, p_id_base uuid) OWNER TO xrad_user;

--
-- Name: f_get_saved_report(uuid, bigint); Type: FUNCTION; Schema: cmp; Owner: xrad_user
--

CREATE FUNCTION cmp.f_get_saved_report(p_id_region uuid, p_id_session bigint) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id_page uuid;
  l_user    varchar;
  l_rep_id  uuid;
BEGIN 

  select nullif(v.item_value,'')::uuid into l_rep_id 
  from app.t_session_values v where v.id_item = p_id_region 
  and v.id_session = p_id_session;
  
  if l_rep_id is not null and exists (select from cmp.t_saved_reports where id = l_rep_id) then    
    return l_rep_id;
  else
  	select s.id into l_rep_id from cmp.t_saved_reports s where s.id_region = p_id_region and s.is_default;
    
    if not found then
      l_rep_id := cmp.f_create_report(p_id_session, p_id_region, false, true);
    end if;
    
     call cmp.p_set_current_report(p_id_session,p_id_region,l_rep_id);  
  end if;  
  
  return l_rep_id;
END;
$$;


ALTER FUNCTION cmp.f_get_saved_report(p_id_region uuid, p_id_session bigint) OWNER TO xrad_user;

--
-- Name: f_prepare_condition(character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: cmp; Owner: xrad_user
--

CREATE FUNCTION cmp.f_prepare_condition(p_data_type character varying, p_operator character varying, p_column character varying, p_value character varying) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_cond_sql text;
  l_expr1 varchar;
  l_expr2 varchar;
  l_cast  varchar;
  l_arr   text[];
BEGIN
 case p_data_type 
    when 'STRING' then    	
      l_cond_sql := format('%I::varchar',p_column);
      l_cast := '::varchar';
    when 'DATE' then
      l_cond_sql := format('%I',p_column);
      l_cast := '::date';
    when 'NUMBER' then
      l_cond_sql := format('%I',p_column);
      l_cast := '::numeric';
  end case;
    
  if p_operator in ('IN','NOT IN') then
    l_expr1 := '';
    l_arr := string_to_array(p_value,',');
    for i in 1..array_length(l_arr,1)
    loop
      l_expr1 := l_expr1||'#XRAD_EXPR_VAL'||i||'#'||l_cast||',';
    end loop;
    l_expr1 := rtrim(l_expr1,',');
  elsif p_operator in ('IS IN THE LAST','IS NOT IN THE LAST','IS IN THE NEXT','IS NOT IN THE NEXT','REGEXP LIKE') then
    l_expr1 := '#XRAD_EXPR#::text';
    l_expr2 := '#XRAD_EXPR2#::text';
  elsif p_operator = 'BETWEEN' then
    l_expr1 := '#XRAD_EXPR#'||l_cast;  
    l_expr2 := '#XRAD_EXPR2#'||l_cast;  
  else
    l_expr1 := '#XRAD_EXPR#'||l_cast;  
  end if; 
    
  case p_operator
    when 'EQUAL' then l_cond_sql := format('%s = %s',l_cond_sql,l_expr1);
    when 'NOT EQUAL' then l_cond_sql := format('%s != %s',l_cond_sql,l_expr1);
    when 'IS NULL' then l_cond_sql := format('%s is null',l_cond_sql);
    when 'IS NOT NULL' then l_cond_sql := format('%s is not null',l_cond_sql);
    when 'LIKE' then l_cond_sql := format('%s like %s',l_cond_sql,l_expr1);
    when 'NOT LIKE' then l_cond_sql := format('%s not like %s',l_cond_sql,l_expr1);
    when 'IN' then l_cond_sql := format('%s in (%s)',l_cond_sql,l_expr1);
    when 'NOT IN' then l_cond_sql := format('%s not in (%s)',l_cond_sql,l_expr1);
    when 'CONTAINS' then l_cond_sql := format('upper(%s) like ''%%''||upper(%s)||''%%''',l_cond_sql,l_expr1);
    when 'DOES NOT CONTAIN' then l_cond_sql := format('upper(%s) not like ''%%''||upper(%s)||''%%''',l_cond_sql,l_expr1);
    when 'REGEXP LIKE' then l_cond_sql := format('%s ~ %s',l_cond_sql,l_expr1);
    when 'MORE' then l_cond_sql := format('%s > %s',l_cond_sql,l_expr1);
    when 'MORE OR EQUAL' then l_cond_sql := format('%s >= %s',l_cond_sql,l_expr1);
    when 'LESS' then l_cond_sql := format('%s < %s',l_cond_sql,l_expr1);
    when 'LESS OR EQUAL' then l_cond_sql := format('%s <= %s',l_cond_sql,l_expr1);
    when 'IS IN THE LAST' then l_cond_sql := format('%s between now() - (%s||'' ''||%s)::interval and now()',l_cond_sql,l_expr1,l_expr2);
    when 'IS NOT IN THE LAST' then l_cond_sql := format('%s not between now() - (%s||'' ''||%s)::interval and now()',l_cond_sql,l_expr1,l_expr2);
    when 'IS IN THE NEXT' then l_cond_sql := format('%s between now() and now() + (%s||'' ''||%s)::interval',l_cond_sql,l_expr1,l_expr2);
    when 'IS NOT IN THE NEXT' then l_cond_sql := format('%s not between now() and now() + (%s||'' ''||%s)::interval',l_cond_sql,l_expr1,l_expr2);
    when 'BETWEEN' then l_cond_sql := format('%s between %s and %s',l_cond_sql,l_expr1,l_expr2);
  end case;
  
  return l_cond_sql;

END;
$$;


ALTER FUNCTION cmp.f_prepare_condition(p_data_type character varying, p_operator character varying, p_column character varying, p_value character varying) OWNER TO xrad_user;

--
-- Name: f_report_column_sync(); Type: FUNCTION; Schema: cmp; Owner: xrad_user
--

CREATE FUNCTION cmp.f_report_column_sync() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id_base uuid;
BEGIN
  IF TG_OP = 'INSERT' then
    select r.id into l_id_base from cmp.t_saved_reports r 
    where r.id_region = new.id_region  and r.is_default;
    
    if not found then
    	return new;
    end if;
    
  	update cmp.t_saved_reports r 
       set report_columns = array_append(report_columns,new.column_alias)			
    where  r.id_region = new.id_region
    and   (r.is_default or r.id_base = l_id_base);
    
    return new;
  ELSIF TG_OP = 'DELETE' THEN
  
    update cmp.t_saved_reports r 
      set  report_columns = array_remove(r.report_columns,old.column_alias)			
    where r.id_region = old.id_region;
    
    return old;
    
  end if;  
END;
$$;


ALTER FUNCTION cmp.f_report_column_sync() OWNER TO xrad_user;

--
-- Name: f_saved_report_delete(); Type: FUNCTION; Schema: cmp; Owner: xrad_user
--

CREATE FUNCTION cmp.f_saved_report_delete() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  delete from cmp.t_report_conditions c where c.id_region = old.id;
	delete from cmp.t_saved_reports r where r.id_region = old.id;    
  return old;    
END;
$$;


ALTER FUNCTION cmp.f_saved_report_delete() OWNER TO xrad_user;

--
-- Name: p_create_calendar(uuid, uuid, character varying, character varying, character varying, character varying, integer, character varying[], boolean, boolean, boolean, text, character varying, boolean); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_calendar(IN p_id uuid, IN p_id_page uuid, IN p_display_column character varying, IN p_start_column character varying, IN p_end_column character varying DEFAULT NULL::character varying, IN p_pkey_column character varying DEFAULT NULL::character varying, IN p_height integer DEFAULT NULL::integer, IN p_views character varying[] DEFAULT NULL::character varying[], IN p_show_time boolean DEFAULT false, IN p_drag_drop boolean DEFAULT false, IN p_show_tooltip boolean DEFAULT false, IN p_view_link text DEFAULT NULL::text, IN p_css_column character varying DEFAULT NULL::character varying, IN p_show_weekend boolean DEFAULT false)
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO cmp.t_calendars
		(id,display_column,start_column,end_column,pkey_column,height,views,show_time,
	   drag_drop,show_tooltip,show_weekend,view_link,id_page,css_column)
	VALUES 
  	(p_id,p_display_column,p_start_column,p_end_column,p_pkey_column,p_height, p_views,
  	 p_show_time,p_drag_drop,p_show_tooltip,p_show_weekend,p_view_link,p_id_page,p_css_column);
END;
$$;


ALTER PROCEDURE cmp.p_create_calendar(IN p_id uuid, IN p_id_page uuid, IN p_display_column character varying, IN p_start_column character varying, IN p_end_column character varying, IN p_pkey_column character varying, IN p_height integer, IN p_views character varying[], IN p_show_time boolean, IN p_drag_drop boolean, IN p_show_tooltip boolean, IN p_view_link text, IN p_css_column character varying, IN p_show_weekend boolean) OWNER TO xrad_user;

--
-- Name: p_create_card(uuid, uuid, character varying, character varying); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_card(IN p_id uuid, IN p_id_page uuid, IN p_theme character varying DEFAULT NULL::character varying, IN p_columns character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO cmp.t_cards(id, id_page, theme, columns)
  VALUES (p_id, p_id_page, p_theme, p_columns);
END;
$$;


ALTER PROCEDURE cmp.p_create_card(IN p_id uuid, IN p_id_page uuid, IN p_theme character varying, IN p_columns character varying) OWNER TO xrad_user;

--
-- Name: p_create_chart(uuid, uuid, character varying, character varying, boolean, integer, integer); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_chart(IN p_id uuid, IN p_id_page uuid, IN p_chart_type character varying DEFAULT NULL::character varying, IN p_category_column character varying DEFAULT NULL::character varying, IN p_dynamic_load boolean DEFAULT NULL::boolean, IN p_width integer DEFAULT NULL::integer, IN p_height integer DEFAULT NULL::integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO cmp.t_charts
    (id, id_page, chart_type, category_column, dynamic_load, width, height)
  VALUES 
    (p_id, p_id_page, p_chart_type, p_category_column, p_dynamic_load, p_width, p_height);
END;
$$;


ALTER PROCEDURE cmp.p_create_chart(IN p_id uuid, IN p_id_page uuid, IN p_chart_type character varying, IN p_category_column character varying, IN p_dynamic_load boolean, IN p_width integer, IN p_height integer) OWNER TO xrad_user;

--
-- Name: p_create_chart_series(uuid, uuid, character varying, integer, character varying, character varying, text, character varying[], text, character varying[], uuid); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_chart_series(IN p_id_region uuid, IN p_id_page uuid, IN p_name character varying, IN p_seq integer, IN p_value_column character varying, IN p_condition_type character varying DEFAULT NULL::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_id_series uuid DEFAULT NULL::uuid)
    LANGUAGE plpgsql
    AS $$
declare
 l_id uuid := coalesce(p_id_series,uuid_generate_v4());
BEGIN
  INSERT INTO cmp.t_chart_series
  (id_series,id_page,id_region, NAME, seq, value_column, condition_type, 
  condition_first, condition_first_input, condition_second, condition_second_input)
  VALUES 
  (l_id,p_id_page,p_id_region, p_name, p_seq, p_value_column, p_condition_type, 
  p_condition_first, p_condition_first_input, p_condition_second, p_condition_second_input);
END;
$$;


ALTER PROCEDURE cmp.p_create_chart_series(IN p_id_region uuid, IN p_id_page uuid, IN p_name character varying, IN p_seq integer, IN p_value_column character varying, IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_id_series uuid) OWNER TO xrad_user;

--
-- Name: p_create_chat(uuid, uuid, character varying, character varying, boolean); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_chat(IN p_id uuid, IN p_id_page uuid, IN p_height character varying DEFAULT NULL::character varying, IN p_max_height character varying DEFAULT NULL::character varying, IN p_scroll_bottom boolean DEFAULT false)
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO cmp.t_chat
		(id,id_page,height,max_height,scroll_bottom)
	VALUES 
    (p_id,p_id_page,p_height,p_max_height,p_scroll_bottom);
END;
$$;


ALTER PROCEDURE cmp.p_create_chat(IN p_id uuid, IN p_id_page uuid, IN p_height character varying, IN p_max_height character varying, IN p_scroll_bottom boolean) OWNER TO xrad_user;

--
-- Name: p_create_report(uuid, uuid, boolean, boolean, boolean, integer, character varying, text, boolean, boolean, boolean, boolean, boolean, boolean, boolean, boolean, character, character varying, character varying, character varying[], boolean, boolean, bigint); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_report(IN p_id uuid, IN p_id_page uuid, IN p_enable_search boolean DEFAULT true, IN p_enable_pagination boolean DEFAULT true, IN p_enable_heading boolean DEFAULT true, IN p_row_limit integer DEFAULT 15, IN p_appearance character varying DEFAULT 'STANDART'::character varying, IN p_no_data_message text DEFAULT NULL::text, IN p_enable_actions boolean DEFAULT true, IN p_stripes boolean DEFAULT true, IN p_hover boolean DEFAULT true, IN p_cell_padding boolean DEFAULT true, IN p_row_border boolean DEFAULT true, IN p_head_wrap boolean DEFAULT true, IN p_cell_wrap boolean DEFAULT true, IN p_enable_download boolean DEFAULT false, IN p_csv_separator character DEFAULT NULL::bpchar, IN p_download_name character varying DEFAULT NULL::character varying, IN p_csv_encoding character varying DEFAULT NULL::character varying, IN p_download_formats character varying[] DEFAULT NULL::character varying[], IN p_enable_save_report boolean DEFAULT NULL::boolean, IN p_enable_save_public_report boolean DEFAULT NULL::boolean, IN p_save_public_auth bigint DEFAULT NULL::bigint)
    LANGUAGE plpgsql
    AS $$
begin
insert into cmp.t_report
   (id,id_page,enable_search,enable_pagination,enable_heading,
    row_limit,appearance,no_data_message,enable_actions,stripes,
	  hover, cell_padding, row_border, head_wrap, cell_wrap, enable_download,
    csv_separator, download_name, csv_encoding,download_formats,
    enable_save_report, enable_save_public_report, save_public_auth)
VALUES 
   (p_id,p_id_page,p_enable_search,p_enable_pagination,p_enable_heading,
    p_row_limit,p_appearance,p_no_data_message,p_enable_actions,p_stripes,
	  p_hover, p_cell_padding, p_row_border, p_head_wrap, p_cell_wrap, p_enable_download,
    p_csv_separator, p_download_name, p_csv_encoding,p_download_formats,
    p_enable_save_report,p_enable_save_public_report,p_save_public_auth);
end;
$$;


ALTER PROCEDURE cmp.p_create_report(IN p_id uuid, IN p_id_page uuid, IN p_enable_search boolean, IN p_enable_pagination boolean, IN p_enable_heading boolean, IN p_row_limit integer, IN p_appearance character varying, IN p_no_data_message text, IN p_enable_actions boolean, IN p_stripes boolean, IN p_hover boolean, IN p_cell_padding boolean, IN p_row_border boolean, IN p_head_wrap boolean, IN p_cell_wrap boolean, IN p_enable_download boolean, IN p_csv_separator character, IN p_download_name character varying, IN p_csv_encoding character varying, IN p_download_formats character varying[], IN p_enable_save_report boolean, IN p_enable_save_public_report boolean, IN p_save_public_auth bigint) OWNER TO xrad_user;

--
-- Name: p_create_report_column(uuid, integer, integer, character varying, uuid, character varying, character varying, text, character varying, boolean, boolean, character varying, character varying, character varying, character varying, text, character varying[], text, character varying[], text, character varying, uuid, boolean, character varying, text, text, text); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_report_column(IN p_id_region uuid, IN p_query_column_id integer, IN p_column_display_seq integer, IN p_column_type character varying, IN p_id_page uuid, IN p_column_alias character varying DEFAULT NULL::character varying, IN p_column_heading character varying DEFAULT NULL::character varying, IN p_column_link text DEFAULT NULL::text, IN p_column_icon character varying DEFAULT NULL::character varying, IN p_sortable boolean DEFAULT true, IN p_searchable boolean DEFAULT true, IN p_align character varying DEFAULT 'left'::character varying, IN p_format_mask character varying DEFAULT NULL::character varying, IN p_column_width character varying DEFAULT NULL::character varying, IN p_condition_type character varying DEFAULT NULL::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_column_formating text DEFAULT NULL::text, IN p_associated_item character varying DEFAULT NULL::character varying, IN p_id uuid DEFAULT NULL::uuid, IN p_generic boolean DEFAULT false, IN p_data_type character varying DEFAULT NULL::character varying, IN p_link_target text DEFAULT NULL::text, IN p_link_title text DEFAULT NULL::text, IN p_link_class text DEFAULT NULL::text)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO cmp.t_report_columns
  	(id,id_region,query_column_id,column_alias,column_display_seq,column_heading,
     column_type,column_link,column_icon,sortable,searchable,align,format_mask,
     column_width,condition_type,condition_first,condition_first_input,condition_second,
     condition_second_input,column_formating,associated_item,id_page,generic,data_type,
     link_target,link_title,link_class)
  VALUES 
    (l_id,p_id_region,p_query_column_id,p_column_alias, p_column_display_seq,p_column_heading,
     p_column_type,p_column_link,p_column_icon,p_sortable,p_searchable,p_align,p_format_mask,
     p_column_width,p_condition_type,p_condition_first,p_condition_first_input,
     p_condition_second,p_condition_second_input,p_column_formating,p_associated_item,
     p_id_page, p_generic, p_data_type, p_link_target, p_link_title, p_link_class);
END;
$$;


ALTER PROCEDURE cmp.p_create_report_column(IN p_id_region uuid, IN p_query_column_id integer, IN p_column_display_seq integer, IN p_column_type character varying, IN p_id_page uuid, IN p_column_alias character varying, IN p_column_heading character varying, IN p_column_link text, IN p_column_icon character varying, IN p_sortable boolean, IN p_searchable boolean, IN p_align character varying, IN p_format_mask character varying, IN p_column_width character varying, IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_column_formating text, IN p_associated_item character varying, IN p_id uuid, IN p_generic boolean, IN p_data_type character varying, IN p_link_target text, IN p_link_title text, IN p_link_class text) OWNER TO xrad_user;

--
-- Name: p_create_report_condition(uuid, uuid, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying, integer, character varying, boolean); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_report_condition(IN p_id_report uuid, IN p_id_region uuid, IN p_condition character varying, IN p_column character varying, IN p_operator character varying, IN p_value1 character varying DEFAULT NULL::character varying, IN p_value2 character varying DEFAULT NULL::character varying, IN p_hl_type character varying DEFAULT NULL::character varying, IN p_bg_color character varying DEFAULT NULL::character varying, IN p_font_color character varying DEFAULT NULL::character varying, IN p_hl_seq integer DEFAULT NULL::integer, IN p_name character varying DEFAULT NULL::character varying, IN p_active boolean DEFAULT NULL::boolean)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_operator varchar := p_operator;
  l_cnt      integer;
  l_name     text := nullif(p_name,'');
  l_value    varchar := p_value1;
  l_dt       varchar;
  l_cond_sql text;
  l_format   varchar;
  l_user     varchar;  
  l_id_page  uuid;
BEGIN
                          
   
  if p_condition IN ('FILTER','HIGHLIGHT') THEN
    if l_name is null then
      select coalesce(s.column_heading,s.column_alias)||' '||p_operator||' '||coalesce(''''||p_value1||'''','')
      into l_name from cmp.t_report_columns s 
      where s.id_region = p_id_region and s.column_alias = p_column;      
    end if;
    
  	select s.data_type into l_dt from cmp.t_report_columns s
    where s.id_region = p_id_region and s.column_alias = p_column;
    
    l_cond_sql := cmp.f_prepare_condition(l_dt,p_operator,p_column,p_value1);        
    
    if p_condition = 'HIGHLIGHT' then
    	l_cond_sql := format('case when %s then true else false end',l_cond_sql);
    end if;
    
  elsif p_condition = 'QUICK_SEARCH' then  
    select 'Колонка '||coalesce(s.column_heading,s.column_alias)||' содержит '||
    				coalesce(''''||p_value1||'''',''),
            s.format_mask
    into l_name, l_format 
    from cmp.t_report_columns s 
    where s.id_region = p_id_region and s.column_alias = p_column;      
    
    if l_format is not null then
    	l_cond_sql := format('lower(to_char("%s",''%s'')) like ''%%''||lower(%s)||''%%''',p_column,l_format,'#XRAD_EXPR#');
    else
      l_cond_sql := format('lower("%s"::text) like ''%%''||lower(%s)||''%%''',p_column,'#XRAD_EXPR#');
    end if;
       
  elsif p_condition = 'SEARCH' THEN
    l_name := 'Текст строки содержит '''||p_value1||'''';         
  end if;
  
  l_value := replace(replace(p_value1,'%','\%'),'_','\_');
  
  select r.id_page into l_id_page from cmp.t_report r where r.id = p_id_region;

  INSERT INTO cmp.t_report_conditions
    (id_report,id_page,id_region,condition_type,COLUMN_NAME,operator,value1,value2,name,
     highlight_type,bg_color,font_color,condition_sql,highlight_seq,active)
  values
    (p_id_report,l_id_page,p_id_region,p_condition,p_column,p_operator,p_value1,p_value2,l_name,
     p_hl_type,p_bg_color,p_font_color,l_cond_sql,p_hl_seq,p_active);

END;
$$;


ALTER PROCEDURE cmp.p_create_report_condition(IN p_id_report uuid, IN p_id_region uuid, IN p_condition character varying, IN p_column character varying, IN p_operator character varying, IN p_value1 character varying, IN p_value2 character varying, IN p_hl_type character varying, IN p_bg_color character varying, IN p_font_color character varying, IN p_hl_seq integer, IN p_name character varying, IN p_active boolean) OWNER TO xrad_user;

--
-- Name: p_create_table(uuid, uuid, boolean, boolean, integer, character varying, text, boolean, boolean, boolean, boolean, boolean, boolean); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_table(IN p_id uuid, IN p_id_page uuid, IN p_enable_pagination boolean DEFAULT true, IN p_enable_heading boolean DEFAULT true, IN p_row_limit integer DEFAULT 15, IN p_appearance character varying DEFAULT 'STANDART'::character varying, IN p_no_data_message text DEFAULT NULL::text, IN p_stripes boolean DEFAULT true, IN p_hover boolean DEFAULT true, IN p_cell_padding boolean DEFAULT true, IN p_row_border boolean DEFAULT true, IN p_head_wrap boolean DEFAULT true, IN p_cell_wrap boolean DEFAULT true)
    LANGUAGE plpgsql
    AS $$
begin
insert into cmp.t_tables
   (id,id_page,enable_pagination,enable_heading,row_limit,appearance,no_data_message,
    stripes, hover, cell_padding, row_border, head_wrap, cell_wrap)
VALUES 
   (p_id,p_id_page,p_enable_pagination,p_enable_heading,p_row_limit,p_appearance,p_no_data_message,
    p_stripes, p_hover, p_cell_padding, p_row_border, p_head_wrap, p_cell_wrap);
end;
$$;


ALTER PROCEDURE cmp.p_create_table(IN p_id uuid, IN p_id_page uuid, IN p_enable_pagination boolean, IN p_enable_heading boolean, IN p_row_limit integer, IN p_appearance character varying, IN p_no_data_message text, IN p_stripes boolean, IN p_hover boolean, IN p_cell_padding boolean, IN p_row_border boolean, IN p_head_wrap boolean, IN p_cell_wrap boolean) OWNER TO xrad_user;

--
-- Name: p_create_table_column(uuid, integer, integer, character varying, uuid, character varying, character varying, text, character varying, boolean, character varying, character varying, character varying, character varying, text, character varying[], text, character varying[], text, character varying, uuid, boolean, text, text, text); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_table_column(IN p_id_region uuid, IN p_query_column_id integer, IN p_column_display_seq integer, IN p_column_type character varying, IN p_id_page uuid, IN p_column_alias character varying DEFAULT NULL::character varying, IN p_column_heading character varying DEFAULT NULL::character varying, IN p_column_link text DEFAULT NULL::text, IN p_column_icon character varying DEFAULT NULL::character varying, IN p_sortable boolean DEFAULT true, IN p_align character varying DEFAULT 'left'::character varying, IN p_format_mask character varying DEFAULT NULL::character varying, IN p_column_width character varying DEFAULT NULL::character varying, IN p_condition_type character varying DEFAULT NULL::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_column_formating text DEFAULT NULL::text, IN p_associated_item character varying DEFAULT NULL::character varying, IN p_id uuid DEFAULT NULL::uuid, IN p_generic boolean DEFAULT false, IN p_link_target text DEFAULT NULL::text, IN p_link_title text DEFAULT NULL::text, IN p_link_class text DEFAULT NULL::text)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO cmp.t_table_columns
  	(id,id_region,query_column_id,column_alias,column_display_seq,column_heading,
     column_type,column_link,column_icon,sortable,align,format_mask,
     column_width,condition_type,condition_first,condition_first_input,condition_second,
     condition_second_input,column_formating,associated_item,id_page,generic,
     link_target,link_title,link_class)
  VALUES 
    (l_id,p_id_region,p_query_column_id,p_column_alias, p_column_display_seq,p_column_heading,
     p_column_type,p_column_link,p_column_icon,p_sortable,p_align,p_format_mask,
     p_column_width,p_condition_type,p_condition_first,p_condition_first_input,
     p_condition_second,p_condition_second_input,p_column_formating,p_associated_item,
     p_id_page, p_generic,  p_link_target, p_link_title, p_link_class);
END;
$$;


ALTER PROCEDURE cmp.p_create_table_column(IN p_id_region uuid, IN p_query_column_id integer, IN p_column_display_seq integer, IN p_column_type character varying, IN p_id_page uuid, IN p_column_alias character varying, IN p_column_heading character varying, IN p_column_link text, IN p_column_icon character varying, IN p_sortable boolean, IN p_align character varying, IN p_format_mask character varying, IN p_column_width character varying, IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_column_formating text, IN p_associated_item character varying, IN p_id uuid, IN p_generic boolean, IN p_link_target text, IN p_link_title text, IN p_link_class text) OWNER TO xrad_user;

--
-- Name: p_create_tiles(uuid, uuid, character varying, character varying, character varying, character varying, character varying, boolean, character varying, character varying, character varying, character varying); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_tiles(IN p_id uuid, IN p_id_page uuid, IN p_title_column character varying, IN p_theme character varying DEFAULT 'CLASSIC'::character varying, IN p_columns character varying DEFAULT '2'::character varying, IN p_view character varying DEFAULT 'GRID'::character varying, IN p_align character varying DEFAULT 'center'::character varying, IN p_icon_contrast boolean DEFAULT false, IN p_text_column character varying DEFAULT NULL::character varying, IN p_desc_column character varying DEFAULT NULL::character varying, IN p_icon_column character varying DEFAULT NULL::character varying, IN p_color_column character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
begin
  INSERT INTO cmp.t_tiles
   (id,id_page,theme,columns,view,align,icon_contrast,title_column,
    text_column,desc_column,icon_column,color_column)
  VALUES 
   (p_id,p_id_page,p_theme,p_columns,p_view,p_align, p_icon_contrast,p_title_column,
    p_text_column,p_desc_column,p_icon_column, p_color_column);
end;
$$;


ALTER PROCEDURE cmp.p_create_tiles(IN p_id uuid, IN p_id_page uuid, IN p_title_column character varying, IN p_theme character varying, IN p_columns character varying, IN p_view character varying, IN p_align character varying, IN p_icon_contrast boolean, IN p_text_column character varying, IN p_desc_column character varying, IN p_icon_column character varying, IN p_color_column character varying) OWNER TO xrad_user;

--
-- Name: p_create_tree(uuid, character varying, character varying, character varying, uuid, text, character varying); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_tree(IN p_id uuid, IN p_pkey_col character varying, IN p_fkey_col character varying, IN p_label_col character varying, IN p_id_page uuid DEFAULT NULL::uuid, IN p_link text DEFAULT NULL::text, IN p_link_column character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
begin

insert into cmp.t_tree(id,pkey_col,fkey_col,label_col,id_page,link,link_column)
VALUES (p_id,p_pkey_col,p_fkey_col,p_label_col,p_id_page,p_link,p_link_column);

end;
$$;


ALTER PROCEDURE cmp.p_create_tree(IN p_id uuid, IN p_pkey_col character varying, IN p_fkey_col character varying, IN p_label_col character varying, IN p_id_page uuid, IN p_link text, IN p_link_column character varying) OWNER TO xrad_user;

--
-- Name: p_create_wizard(uuid, uuid, boolean, character varying, character varying); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_create_wizard(IN p_id uuid, IN p_id_page uuid, IN p_clickable boolean, IN p_label_display character varying, IN p_orientation character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO cmp.t_wizard(id, id_page, clickable, label_display, orientation)
  VALUES (p_id, p_id_page, p_clickable, p_label_display, p_orientation);
END;
$$;


ALTER PROCEDURE cmp.p_create_wizard(IN p_id uuid, IN p_id_page uuid, IN p_clickable boolean, IN p_label_display character varying, IN p_orientation character varying) OWNER TO xrad_user;

--
-- Name: p_delete_report_condition(uuid, uuid, uuid); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_delete_report_condition(IN p_id_region uuid, IN p_id_report uuid, IN p_uuid uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE 
 l_type varchar;
BEGIN

  DELETE FROM cmp.t_report_conditions c 
  where c.id_report = p_id_report
  and   c.id_region = p_id_region
  and   c.id = p_uuid 
  returning c.condition_type into l_type;  
  
  IF NOT FOUND THEN
		RAISE 'Вы не можете удалить данный фильтр';  
  END IF; 
  
  IF l_type in ('FILTER','SEARCH') THEN
    UPDATE cmp.t_saved_reports r
       set pagination_row = NULL
     where r.id_region = p_id_region
       and r.id = p_id_report;
  END IF;
  
END;
$$;


ALTER PROCEDURE cmp.p_delete_report_condition(IN p_id_region uuid, IN p_id_report uuid, IN p_uuid uuid) OWNER TO xrad_user;

--
-- Name: p_delete_saved_report(uuid); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_delete_saved_report(IN p_id_report uuid)
    LANGUAGE plpgsql
    AS $$
BEGIN
  delete from cmp.t_report_conditions c
  where c.id_report in (select s.id from cmp.t_saved_reports s where s.id_base = p_id_report) ;
  delete from cmp.t_saved_reports r where r.id_base = p_id_report;  
  delete from cmp.t_report_conditions c where c.id_report = p_id_report;
  delete from cmp.t_saved_reports r where r.id = p_id_report;
END;
$$;


ALTER PROCEDURE cmp.p_delete_saved_report(IN p_id_report uuid) OWNER TO xrad_user;

--
-- Name: p_insert_report_condition(uuid, uuid, uuid, character varying, character varying, uuid, character varying, character varying, character varying, character varying, integer, character varying, character varying, text, boolean, character varying); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_insert_report_condition(IN p_id_page uuid, IN p_id_region uuid, IN p_id_report uuid, IN p_condition_type character varying, IN p_operator character varying, IN p_id uuid DEFAULT NULL::uuid, IN p_name character varying DEFAULT NULL::character varying, IN p_column_name character varying DEFAULT NULL::character varying, IN p_value1 character varying DEFAULT NULL::character varying, IN p_highlight_type character varying DEFAULT NULL::character varying, IN p_highlight_seq integer DEFAULT NULL::integer, IN p_bg_color character varying DEFAULT NULL::character varying, IN p_font_color character varying DEFAULT NULL::character varying, IN p_condition_sql text DEFAULT NULL::text, IN p_active boolean DEFAULT NULL::boolean, IN p_value2 character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO cmp.t_report_conditions
    (id,id_report,id_page,id_region,condition_type,column_name,operator,value1,value2,name,
     highlight_type,bg_color,font_color,condition_sql,highlight_seq,active)
  values
    (l_id,p_id_report,p_id_page,p_id_region,p_condition_type,p_column_name,
     p_operator,p_value1,p_value2,p_name,p_highlight_type,p_bg_color,p_font_color,
     p_condition_sql,p_highlight_seq,p_active);
END;
$$;


ALTER PROCEDURE cmp.p_insert_report_condition(IN p_id_page uuid, IN p_id_region uuid, IN p_id_report uuid, IN p_condition_type character varying, IN p_operator character varying, IN p_id uuid, IN p_name character varying, IN p_column_name character varying, IN p_value1 character varying, IN p_highlight_type character varying, IN p_highlight_seq integer, IN p_bg_color character varying, IN p_font_color character varying, IN p_condition_sql text, IN p_active boolean, IN p_value2 character varying) OWNER TO xrad_user;

--
-- Name: p_insert_saved_report(uuid, uuid, character varying, integer, boolean, boolean, character varying, character varying, character varying, integer, uuid, character varying[], uuid, bigint); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_insert_saved_report(IN p_id_region uuid, IN p_id_page uuid, IN p_app_user character varying, IN p_report_seq integer, IN p_is_private boolean, IN p_is_default boolean, IN p_report_name character varying DEFAULT NULL::character varying, IN p_sort_column character varying DEFAULT NULL::character varying, IN p_sort_order character varying DEFAULT NULL::character varying, IN p_pagination_row integer DEFAULT NULL::integer, IN p_id_base uuid DEFAULT NULL::uuid, IN p_report_columns character varying[] DEFAULT NULL::character varying[], IN p_id uuid DEFAULT NULL::uuid, IN p_id_session bigint DEFAULT NULL::bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO cmp.t_saved_reports
		(id,id_session,id_region,id_page,app_user, report_name, report_seq,is_private,is_default,
  	 sort_column, sort_order, pagination_row, id_base, report_columns)
	VALUES 
    (l_id,p_id_session,p_id_region,p_id_page,p_app_user,p_report_name,p_report_seq,
     p_is_private,p_is_default, p_sort_column,p_sort_order,p_pagination_row,p_id_base,
     p_report_columns);	
END;
$$;


ALTER PROCEDURE cmp.p_insert_saved_report(IN p_id_region uuid, IN p_id_page uuid, IN p_app_user character varying, IN p_report_seq integer, IN p_is_private boolean, IN p_is_default boolean, IN p_report_name character varying, IN p_sort_column character varying, IN p_sort_order character varying, IN p_pagination_row integer, IN p_id_base uuid, IN p_report_columns character varying[], IN p_id uuid, IN p_id_session bigint) OWNER TO xrad_user;

--
-- Name: p_set_current_report(bigint, uuid, uuid); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_set_current_report(IN p_id_session bigint, IN p_id_region uuid, IN p_id_report uuid)
    LANGUAGE plpgsql
    AS $$
BEGIN
  call app.p_set_session_value(
  					p_id_session => p_id_session, 
            p_id_item => p_id_region,
            p_item_value => p_id_report::text
            );
END;
$$;


ALTER PROCEDURE cmp.p_set_current_report(IN p_id_session bigint, IN p_id_region uuid, IN p_id_report uuid) OWNER TO xrad_user;

--
-- Name: p_set_default_report(uuid, uuid); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_set_default_report(IN p_id_region uuid, IN p_id_report uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_old uuid;
BEGIN
  select r.id into l_old from cmp.t_saved_reports r 
  where r.id_region = p_id_region and r.is_default;
  
  if l_old = p_id_report then
  	return;
  end if;
  
  delete from cmp.t_report_conditions c where c.id_report = l_old;
  delete from cmp.t_saved_reports r where r.id = l_old;
  
  update cmp.t_saved_reports r 
     set is_default = true, 
         id_session = null, 
         is_private = false,
         id_base = null,
         pagination_row = null,
         app_user = 'XRAD_DEFAULT'
   where r.id = p_id_report;         

END;
$$;


ALTER PROCEDURE cmp.p_set_default_report(IN p_id_region uuid, IN p_id_report uuid) OWNER TO xrad_user;

--
-- Name: p_set_report_columns(character varying, uuid, uuid, character varying[]); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_set_report_columns(IN p_id_session character varying, IN p_id_page uuid, IN p_id_region uuid, IN p_columns character varying[])
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rpt   cmp.t_saved_reports%rowtype;
  l_user  varchar;
  l_session_id bigint;
BEGIN
  select s.user_name, s.id into l_user, l_session_id from app.t_sessions s where s.cookie_value = p_id_session;  
  l_rpt := cmp.f_get_saved_report(p_id_region,p_id_session);
  	
  if l_rpt.id_base is null then
   	l_rpt.id := cmp.f_create_report(p_id_session,p_id_region,true,false,l_rpt.id);
  end if;
  
  update cmp.t_saved_reports r 
     set report_columns = p_columns,
         last_updated_by = l_user,
         last_updated_on = current_timestamp
  where r.id = l_rpt.id;     
  
  
  call cmp.p_set_current_report(
        p_id_session => l_session_id,
        p_id_region => p_id_region,
        p_id_report => l_rpt.id
        );
  
END;
$$;


ALTER PROCEDURE cmp.p_set_report_columns(IN p_id_session character varying, IN p_id_page uuid, IN p_id_region uuid, IN p_columns character varying[]) OWNER TO xrad_user;

--
-- Name: p_set_report_pagination(character varying, uuid, uuid, integer); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_set_report_pagination(IN p_id_session character varying, IN p_id_page uuid, IN p_id_region uuid, IN p_value integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rpt   cmp.t_saved_reports%rowtype;
  l_user  varchar;
  l_session_id bigint;
BEGIN
  select s.user_name, s.id into l_user, l_session_id from app.t_sessions s where s.cookie_value = p_id_session;  
  l_rpt := cmp.f_get_saved_report(p_id_region,p_id_session);
  	
  if l_rpt.id_base is null then
   	l_rpt.id := cmp.f_create_report(p_id_session,p_id_region,true,false,l_rpt.id);
    
     call cmp.p_set_current_report(
        p_id_session => l_session_id,
        p_id_region => p_id_region,
        p_id_report => l_rpt.id
      );
  end if;
  
  update cmp.t_saved_reports r 
     set pagination_row = p_value,
         last_updated_by = l_user,
         last_updated_on = current_timestamp
  where r.id = l_rpt.id;         
  
  
END;
$$;


ALTER PROCEDURE cmp.p_set_report_pagination(IN p_id_session character varying, IN p_id_page uuid, IN p_id_region uuid, IN p_value integer) OWNER TO xrad_user;

--
-- Name: p_set_report_sort(character varying, uuid, uuid, character varying, character varying); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_set_report_sort(IN p_id_session character varying, IN p_id_page uuid, IN p_id_region uuid, IN p_order character varying, IN p_column character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rpt   cmp.t_saved_reports%rowtype;
  l_user  varchar;
  l_session_id bigint;
BEGIN
  select s.user_name into l_user, l_session_id
  from app.t_sessions s where s.cookie_value = p_id_session;  
  
  l_rpt := cmp.f_get_saved_report(p_id_region,p_id_session);
  	
  if l_rpt.is_default then
   	l_rpt.id := cmp.f_create_report(p_id_session,p_id_region,true,false,l_rpt.id);
    
    call cmp.p_set_current_report(
        p_id_session => l_session_id,
        p_id_region => p_id_region,
        p_id_report => l_rpt.id
      );   
  end if;
  
  update cmp.t_saved_reports r 
     set sort_column = p_column,
         sort_order  = p_order,
         last_updated_by = l_user,
         last_updated_on = current_timestamp
   where r.id = l_rpt.id; 
          
END;
$$;


ALTER PROCEDURE cmp.p_set_report_sort(IN p_id_session character varying, IN p_id_page uuid, IN p_id_region uuid, IN p_order character varying, IN p_column character varying) OWNER TO xrad_user;

--
-- Name: p_set_table_pagination(uuid, bigint, integer); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_set_table_pagination(IN p_id_region uuid, IN p_id_session bigint, IN p_value integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_state hstore;
BEGIN
  select v.item_value::hstore
  into  l_state
  from app.t_session_values v 
  where v.id_session = p_id_session 
    and v.id_item = p_id_region;
  
  if not found then
    l_state := '';
  end if;  
  
  l_state := l_state||hstore('pagination',p_value::text);  
    
  call app.p_set_session_value(
            p_id_session => p_id_session, 
            p_id_item => p_id_region,
            p_item_value => l_state::text
            ); 
END;
$$;


ALTER PROCEDURE cmp.p_set_table_pagination(IN p_id_region uuid, IN p_id_session bigint, IN p_value integer) OWNER TO xrad_user;

--
-- Name: p_set_table_sort(uuid, bigint, character varying, character varying); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_set_table_sort(IN p_id_region uuid, IN p_id_session bigint, IN p_column character varying, IN p_order character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_state hstore;
BEGIN
  select v.item_value::hstore
  into  l_state
  from app.t_session_values v 
  where v.id_session = p_id_session 
    and v.id_item = p_id_region;
  
  if not found then
    l_state := '';
  end if;  
  
  l_state := l_state||hstore('sort',p_column||':'||p_order);  
    
  call app.p_set_session_value(
            p_id_session => p_id_session, 
            p_id_item => p_id_region,
            p_item_value => l_state::text
            ); 
END;
$$;


ALTER PROCEDURE cmp.p_set_table_sort(IN p_id_region uuid, IN p_id_session bigint, IN p_column character varying, IN p_order character varying) OWNER TO xrad_user;

--
-- Name: p_update_report_condition(uuid, uuid, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying, integer, character varying, boolean); Type: PROCEDURE; Schema: cmp; Owner: xrad_user
--

CREATE PROCEDURE cmp.p_update_report_condition(IN p_id_report uuid, IN p_uid uuid, IN p_condition character varying, IN p_column character varying, IN p_operator character varying, IN p_value1 character varying DEFAULT NULL::character varying, IN p_value2 character varying DEFAULT NULL::character varying, IN p_hl_type character varying DEFAULT NULL::character varying, IN p_bg_color character varying DEFAULT NULL::character varying, IN p_font_color character varying DEFAULT NULL::character varying, IN p_hl_seq integer DEFAULT NULL::integer, IN p_name character varying DEFAULT NULL::character varying, IN p_active boolean DEFAULT NULL::boolean)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_operator varchar := p_operator;
  l_name     text := nullif(p_name,'');
  l_value    varchar;
  l_cond_sql text;
  l_dt       varchar;
BEGIN
 
  if l_name is null then
    select s.column_heading||' '||p_operator||' '||coalesce(''''||p_value1||'''','')
    into l_name from cmp.t_report_columns s, cmp.t_report_conditions c 
    where s.column_alias = p_column and c.id_region = s.id_region and c.id = p_uid;      
  end if;
    
  select s.data_type into l_dt from cmp.t_report_columns s, cmp.t_report_conditions c
  where s.column_alias = p_column and c.id_region = s.id_region and c.id = p_uid;
    
  l_cond_sql := cmp.f_prepare_condition(l_dt,p_operator,p_column,p_value1);        
    
  if p_condition = 'HIGHLIGHT' then
    l_cond_sql := format('case when %s then true else false end',l_cond_sql);
  end if;
       
  l_value := replace(replace(p_value1,'%','\%'),'_','\_');

  UPDATE cmp.t_report_conditions 
     SET name = l_name,
         column_name = p_column,
         operator = p_operator,
         value1 = p_value1,
         value2 = p_value2,
         highlight_seq = p_hl_seq,
         condition_sql = l_cond_sql,
         highlight_type = p_hl_type,
         bg_color = p_bg_color,
         font_color = p_font_color,
         active = p_active
  WHERE id = p_uid
  and   id_report = p_id_report;

END;
$$;


ALTER PROCEDURE cmp.p_update_report_condition(IN p_id_report uuid, IN p_uid uuid, IN p_condition character varying, IN p_column character varying, IN p_operator character varying, IN p_value1 character varying, IN p_value2 character varying, IN p_hl_type character varying, IN p_bg_color character varying, IN p_font_color character varying, IN p_hl_seq integer, IN p_name character varying, IN p_active boolean) OWNER TO xrad_user;

--
-- Name: f_create_action(uuid, uuid, text, integer, uuid, boolean, character varying); Type: FUNCTION; Schema: da; Owner: xrad_user
--

CREATE FUNCTION da.f_create_action(p_id_event uuid, p_id_page uuid, p_code text, p_sequence integer, p_id uuid DEFAULT NULL::uuid, p_init_on_load boolean DEFAULT NULL::boolean, p_created_by character varying DEFAULT NULL::character varying) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO da.t_actions(id, id_event, id_page, init_on_load, code, SEQUENCE,
  			created_by,created_on, last_updated_by,last_updated_on)
  VALUES (l_id, p_id_event, p_id_page, p_init_on_load, p_code, p_sequence,
        p_created_by,current_timestamp, p_created_by,current_timestamp);
  
  return l_id;
END;
$$;


ALTER FUNCTION da.f_create_action(p_id_event uuid, p_id_page uuid, p_code text, p_sequence integer, p_id uuid, p_init_on_load boolean, p_created_by character varying) OWNER TO xrad_user;

--
-- Name: f_create_event(uuid, integer, character varying, integer, character varying, character varying, uuid, character varying, uuid, uuid, character varying, character varying, text, character varying[], text, character varying[], character varying); Type: FUNCTION; Schema: da; Owner: xrad_user
--

CREATE FUNCTION da.f_create_event(p_id_page uuid, p_id_source integer, p_event_name character varying, p_event_sequence integer, p_triggering_element_type character varying, p_bind_event_type character varying, p_id uuid DEFAULT NULL::uuid, p_triggering_element character varying DEFAULT NULL::character varying, p_triggering_region_id uuid DEFAULT NULL::uuid, p_triggering_button_id uuid DEFAULT NULL::uuid, p_bind_event_type_custom character varying DEFAULT NULL::character varying, p_condition_type character varying DEFAULT NULL::character varying, p_condition_first text DEFAULT NULL::text, p_condition_first_input character varying[] DEFAULT NULL::character varying[], p_condition_second text DEFAULT NULL::text, p_condition_second_input character varying[] DEFAULT NULL::character varying[], p_created_by character varying DEFAULT NULL::character varying) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO da.t_events(id, id_page, event_name, event_sequence, triggering_element_type, triggering_element, triggering_region_id,
  triggering_button_id, bind_event_type, bind_event_type_custom, condition_type, condition_first, condition_first_input, condition_second,
  condition_second_input,created_by,created_on, last_updated_by,last_updated_on,id_source)
  VALUES (l_id, p_id_page, p_event_name, p_event_sequence, p_triggering_element_type, p_triggering_element, p_triggering_region_id,
  p_triggering_button_id, p_bind_event_type, p_bind_event_type_custom, p_condition_type, p_condition_first, p_condition_first_input,
  p_condition_second, p_condition_second_input,p_created_by,current_timestamp, p_created_by,current_timestamp,p_id_source);
  RETURN l_id;
END;
$$;


ALTER FUNCTION da.f_create_event(p_id_page uuid, p_id_source integer, p_event_name character varying, p_event_sequence integer, p_triggering_element_type character varying, p_bind_event_type character varying, p_id uuid, p_triggering_element character varying, p_triggering_region_id uuid, p_triggering_button_id uuid, p_bind_event_type_custom character varying, p_condition_type character varying, p_condition_first text, p_condition_first_input character varying[], p_condition_second text, p_condition_second_input character varying[], p_created_by character varying) OWNER TO xrad_user;

--
-- Name: write(bigint, timestamp without time zone, text, numeric, integer, character varying); Type: PROCEDURE; Schema: debug; Owner: xrad_user
--

CREATE PROCEDURE debug.write(IN p_id_view bigint, IN p_date timestamp without time zone, IN p_message text, IN p_elapsed numeric, IN p_page_num integer DEFAULT NULL::integer, IN p_session character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id_session bigint;
  l_name       varchar;
BEGIN
  if p_session is not null then
    select s.id, s.user_name into l_id_session, l_name
    from app.t_sessions s where s.cookie_value = p_session;
  end if;  

  INSERT INTO debug.t_messages
   (id_view,date_created,message,page_num,id_session,user_name,elapsed)
  VALUES 
   (p_id_view,p_date,p_message,p_page_num,l_id_session,l_name,p_elapsed);
END;
$$;


ALTER PROCEDURE debug.write(IN p_id_view bigint, IN p_date timestamp without time zone, IN p_message text, IN p_elapsed numeric, IN p_page_num integer, IN p_session character varying) OWNER TO xrad_user;

--
-- Name: f_create_report(uuid, bigint, character varying, character varying, uuid, integer, boolean); Type: FUNCTION; Schema: dg; Owner: xrad_user
--

CREATE FUNCTION dg.f_create_report(p_id_region uuid, p_id_session bigint DEFAULT NULL::bigint, p_name character varying DEFAULT NULL::character varying, p_report_type character varying DEFAULT 'PRIMARY'::character varying, p_id_base uuid DEFAULT NULL::uuid, p_rows_per_page integer DEFAULT NULL::integer, p_show_row_numbers boolean DEFAULT true) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id     uuid;
  l_id_page uuid;
  l_user_name varchar;
BEGIN
	select r.id_page into l_id_page from dg.t_data_grids r where r.id = p_id_region;
  select s.user_name into l_user_name from app.t_sessions s where s.id = p_id_session;

	l_id := uuid_generate_v4();
  
  CALL dg.p_create_report(
  			p_id => l_id, 
        p_id_page => l_id_page, 
        p_id_region => p_id_region, 
        p_report_type => p_report_type,
        p_name => p_name, 
        p_app_user => l_user_name, 
        p_id_session => p_id_session, 
        p_id_base => p_id_base, 
        p_rows_per_page => p_rows_per_page, 
        p_last_updated_by => l_user_name,  
        p_version => 1, 
        p_show_row_numbers => p_show_row_numbers
  	);    
  
  return l_id;
END;
$$;


ALTER FUNCTION dg.f_create_report(p_id_region uuid, p_id_session bigint, p_name character varying, p_report_type character varying, p_id_base uuid, p_rows_per_page integer, p_show_row_numbers boolean) OWNER TO xrad_user;

--
-- Name: f_create_report_column(uuid, uuid, integer, boolean, boolean, numeric, integer, character varying, character varying); Type: FUNCTION; Schema: dg; Owner: xrad_user
--

CREATE FUNCTION dg.f_create_report_column(p_id_report uuid, p_id_column uuid, p_display_seq integer, p_visible boolean DEFAULT true, p_frozen boolean DEFAULT false, p_width numeric DEFAULT NULL::integer, p_sort_order integer DEFAULT NULL::integer, p_sort_direction character varying DEFAULT NULL::character varying, p_sort_nulls character varying DEFAULT NULL::character varying) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_ret uuid;
BEGIN
  IF NOT exists(SELECT FROM dg.t_dg_columns c, dg.t_dg_reports r
    						WHERE c.id = p_id_column and c.id_region = r.id_region)
  THEN
  	raise 'Error while creating report column. Column doesnt belong to this report' 
    using ERRCODE = 'APP01';
  END IF;      
	
  l_ret := uuid_generate_v4();
    
  CALL dg.p_create_report_column(
  			p_id => l_ret, 
        p_id_report => p_id_report,
        p_id_column => p_id_column, 
        p_display_seq => p_display_seq, 
        p_visible => p_visible, 
        p_frozen => p_frozen, 
        p_width => p_width, 
        p_sort_order => p_sort_order, 
        p_sort_direction => p_sort_direction, 
        p_sort_nulls => p_sort_nulls);         
  
  RETURN l_ret;
END;
$$;


ALTER FUNCTION dg.f_create_report_column(p_id_report uuid, p_id_column uuid, p_display_seq integer, p_visible boolean, p_frozen boolean, p_width numeric, p_sort_order integer, p_sort_direction character varying, p_sort_nulls character varying) OWNER TO xrad_user;

--
-- Name: f_create_report_filter(uuid, character varying, character varying, boolean, boolean, character varying, character varying, uuid, uuid); Type: FUNCTION; Schema: dg; Owner: xrad_user
--

CREATE FUNCTION dg.f_create_report_filter(p_id_report uuid, p_filter_type character varying, p_operator character varying DEFAULT NULL::character varying, p_enabled boolean DEFAULT NULL::boolean, p_case_sensetive boolean DEFAULT NULL::boolean, p_filter_name character varying DEFAULT NULL::character varying, p_expression character varying DEFAULT NULL::character varying, p_id_column uuid DEFAULT NULL::uuid, p_id uuid DEFAULT NULL::uuid) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_name varchar := p_filter_name;
  l_id  uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  if l_name is null then
    select coalesce(c.column_heading,c.column_name)
    into l_name      
  	from dg.t_dg_columns c
    where c.id = p_id_column;
  end if;
  
  INSERT INTO dg.t_dg_report_filters
		(id,id_report,filter_type,filter_name,id_column,operator,expression,
    	enabled,case_sensetive)
	VALUES 
  	(l_id,p_id_report,p_filter_type,l_name,p_id_column,p_operator,
     p_expression,p_enabled,p_case_sensetive);
	
  return l_id;
END;
$$;


ALTER FUNCTION dg.f_create_report_filter(p_id_report uuid, p_filter_type character varying, p_operator character varying, p_enabled boolean, p_case_sensetive boolean, p_filter_name character varying, p_expression character varying, p_id_column uuid, p_id uuid) OWNER TO xrad_user;

--
-- Name: f_create_report_highlight(uuid, integer, character varying, character varying, boolean, uuid, character varying, character varying, uuid, character varying, character varying, boolean, uuid); Type: FUNCTION; Schema: dg; Owner: xrad_user
--

CREATE FUNCTION dg.f_create_report_highlight(p_id_report uuid, p_seq integer, p_name character varying, p_cond_type character varying, p_enabled boolean DEFAULT true, p_id_column uuid DEFAULT NULL::uuid, p_background_color character varying DEFAULT NULL::character varying, p_text_color character varying DEFAULT NULL::character varying, p_cond_id_column uuid DEFAULT NULL::uuid, p_cond_operator character varying DEFAULT NULL::character varying, p_condition_expression character varying DEFAULT NULL::character varying, p_cond_case_sensitive boolean DEFAULT false, p_id uuid DEFAULT NULL::uuid) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO dg.t_dg_report_highlights
  (id,id_report, seq, name, id_column, background_color, text_color,
   cond_type, cond_id_column, cond_operator, cond_case_sensitive,
   condition_expression, enabled)
	VALUES 
  (l_id,p_id_report,p_seq,p_name,p_id_column,p_background_color,p_text_color,
   p_cond_type,p_cond_id_column,p_cond_operator,p_cond_case_sensitive,
   p_condition_expression,p_enabled);
  
  return l_id;
END;
$$;


ALTER FUNCTION dg.f_create_report_highlight(p_id_report uuid, p_seq integer, p_name character varying, p_cond_type character varying, p_enabled boolean, p_id_column uuid, p_background_color character varying, p_text_color character varying, p_cond_id_column uuid, p_cond_operator character varying, p_condition_expression character varying, p_cond_case_sensitive boolean, p_id uuid) OWNER TO xrad_user;

--
-- Name: f_get_current_report(uuid, bigint); Type: FUNCTION; Schema: dg; Owner: xrad_user
--

CREATE FUNCTION dg.f_get_current_report(p_id_region uuid, p_id_session bigint) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_value uuid;
BEGIN
  --Текущий шаблон хранится в сессиии 
	select nullif(v.item_value,'')::uuid into l_value from app.t_session_values v
  where v.id_session = p_id_session and v.id_item = p_id_region;
  
  --Если не указан текущий, то берем шаблоно по умолчанию
  if not found or l_value is null then
  	select r.id into l_value from dg.t_dg_reports r 
    where r.id_region = p_id_region 
    and ((r.id_session is null and r.report_type = 'PRIMARY') 
         or r.id_session = p_id_session);
    
    call app.p_set_session_value(
  					p_id_session => p_id_session, 
            p_id_item => p_id_region,
            p_item_value => l_value::text
            );
  end if;
  
  return l_value;  
END;
$$;


ALTER FUNCTION dg.f_get_current_report(p_id_region uuid, p_id_session bigint) OWNER TO xrad_user;

--
-- Name: f_report_column_sync(); Type: FUNCTION; Schema: dg; Owner: xrad_user
--

CREATE FUNCTION dg.f_report_column_sync() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
 l_export boolean := coalesce(nullif(current_setting('xrad.export',true),'')::BOOLEAN,false);
 l_rec    record;
 l_seq    int;
BEGIN
  IF TG_OP = 'INSERT' and not l_export then
  
  	for l_rec in (select r.id
                  from dg.t_dg_reports r 
                  where r.id_region = new.id_region
                  and   (r.report_type in ('PRIMARY')
                         or new.column_type = 'ROW_ACTION'))
    loop
    
      select case 
        			 when new.column_type = 'ROW_ACTION' then 0
               else coalesce(max(c.display_seq),0) +1
             end
      into l_seq
      from dg.t_dg_report_columns c 
      where c.id_report = l_rec.id;
      
      perform dg.f_create_report_column(
      						p_id_report => l_rec.id, 
                  p_id_column => new.id, 
                  p_display_seq => l_seq,
                  p_visible => true, 
                  p_frozen => false); 
    end loop;  
    
    return new;
    
  elseif TG_OP = 'INSERT' and l_export then 
    return new;
  elsif TG_OP = 'DELETE' then
  
  	for l_rec in 
      select r.id from dg.t_dg_reports r where r.id_region = old.id_region	
    loop
    	delete from dg.t_dg_report_filters f where f.id_column = old.id and f.id_report = l_rec.id;
      delete from dg.t_dg_report_highlights h where h.id_column = old.id and h.id_report = l_rec.id;
      delete from dg.t_dg_report_columns c where c.id_column = old.id and c.id_report = l_rec.id;
    end loop;  
    
    return old;
  end if;
END;
$$;


ALTER FUNCTION dg.f_report_column_sync() OWNER TO xrad_user;

--
-- Name: f_trg_dg_dml(); Type: FUNCTION; Schema: dg; Owner: xrad_user
--

CREATE FUNCTION dg.f_trg_dg_dml() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_export boolean := coalesce(nullif(current_setting('xrad.export',true),'')::BOOLEAN,false);
  l_rec record;
BEGIN
	if TG_OP = 'INSERT' and not l_export then
  
  	perform dg.f_create_report(p_id_region => new.id, p_report_type => 'PRIMARY');    
    return new;
    
  elsif TG_OP = 'INSERT' and l_export then
    return new;
    	
  elsif TG_OP = 'DELETE' then
  
    for l_rec in 
      select r.id from dg.t_dg_reports r where r.id_region = old.id
    loop
      delete from dg.t_dg_report_highlights h where h.id_report = l_rec.id;
      delete from dg.t_dg_report_filters f where f.id_report = l_rec.id;
      delete from dg.t_dg_report_columns c where c.id_report = l_rec.id;
      delete from dg.t_dg_reports r where r.id = l_rec.id;
    end loop;
    
    return old;    
  end if;
  

END;
$$;


ALTER FUNCTION dg.f_trg_dg_dml() OWNER TO xrad_user;

--
-- Name: p_create_data_grid(uuid, uuid, character varying[], character varying, character varying, character varying, bigint, bigint, bigint, text, character varying[], character, character varying, character varying, character varying, boolean, boolean, boolean, boolean, boolean, boolean, character varying[]); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_create_data_grid(IN p_id uuid, IN p_id_page uuid, IN p_edit_operations character varying[] DEFAULT NULL::character varying[], IN p_edit_row_column character varying DEFAULT NULL::character varying, IN p_lost_update_type character varying DEFAULT NULL::character varying, IN p_row_version_column character varying DEFAULT NULL::character varying, IN p_insert_auth bigint DEFAULT NULL::bigint, IN p_delete_auth bigint DEFAULT NULL::bigint, IN p_update_auth bigint DEFAULT NULL::bigint, IN p_no_data_message text DEFAULT NULL::text, IN p_toolbar_buttons character varying[] DEFAULT NULL::character varying[], IN p_csv_separator character DEFAULT NULL::bpchar, IN p_download_name character varying DEFAULT NULL::character varying, IN p_csv_encoding character varying DEFAULT NULL::character varying, IN p_show_null_values character varying DEFAULT NULL::character varying, IN p_editable boolean DEFAULT false, IN p_lazy_loading boolean DEFAULT false, IN p_fixed_row_height boolean DEFAULT true, IN p_select_first_row boolean DEFAULT true, IN p_show_toolbar boolean DEFAULT true, IN p_enable_download boolean DEFAULT false, IN p_download_formats character varying[] DEFAULT NULL::character varying[])
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO dg.t_data_grids
		(id,id_page,editable,edit_operations,edit_row_column,lost_update_type,row_version_column,
     insert_auth,delete_auth,update_auth,lazy_loading,fixed_row_height,
  	 select_first_row,no_data_message,show_toolbar,toolbar_buttons,enable_download,
  	 csv_separator,download_name,csv_encoding,show_null_values,download_formats)
	VALUES 
  	(p_id,p_id_page,p_editable,p_edit_operations,p_edit_row_column,p_lost_update_type,
  	 p_row_version_column, p_insert_auth, p_delete_auth, p_update_auth,
  	 p_lazy_loading, p_fixed_row_height, p_select_first_row, p_no_data_message, p_show_toolbar,
  	 p_toolbar_buttons, p_enable_download, p_csv_separator, p_download_name, p_csv_encoding,
  	 p_show_null_values,p_download_formats);
END;
$$;


ALTER PROCEDURE dg.p_create_data_grid(IN p_id uuid, IN p_id_page uuid, IN p_edit_operations character varying[], IN p_edit_row_column character varying, IN p_lost_update_type character varying, IN p_row_version_column character varying, IN p_insert_auth bigint, IN p_delete_auth bigint, IN p_update_auth bigint, IN p_no_data_message text, IN p_toolbar_buttons character varying[], IN p_csv_separator character, IN p_download_name character varying, IN p_csv_encoding character varying, IN p_show_null_values character varying, IN p_editable boolean, IN p_lazy_loading boolean, IN p_fixed_row_height boolean, IN p_select_first_row boolean, IN p_show_toolbar boolean, IN p_enable_download boolean, IN p_download_formats character varying[]) OWNER TO xrad_user;

--
-- Name: p_create_dg_column(uuid, uuid, integer, character varying, character varying, character varying, character varying, uuid, text, character varying, text, text, character varying, boolean, boolean, character varying, character varying, character varying, boolean, boolean, character varying, text, character varying[], text, character varying[], character varying, text, character varying[], character varying, character varying, text, character varying[], text, character varying[], character varying, integer, json, boolean, character varying, character varying, character varying, character varying, character varying, character varying, text, character varying[]); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_create_dg_column(IN p_id_region uuid, IN p_id_page uuid, IN p_column_display_seq integer, IN p_column_type character varying, IN p_data_type character varying DEFAULT NULL::character varying, IN p_column_name character varying DEFAULT NULL::character varying, IN p_column_heading character varying DEFAULT NULL::character varying, IN p_id uuid DEFAULT NULL::uuid, IN p_link text DEFAULT NULL::text, IN p_link_target character varying DEFAULT NULL::character varying, IN p_link_title text DEFAULT NULL::text, IN p_link_class text DEFAULT NULL::text, IN p_link_icon character varying DEFAULT NULL::character varying, IN p_sort_enabled boolean DEFAULT true, IN p_hide_enabled boolean DEFAULT true, IN p_align character varying DEFAULT 'left'::character varying, IN p_format_mask character varying DEFAULT NULL::character varying, IN p_source_column character varying DEFAULT NULL::character varying, IN p_query_only boolean DEFAULT false, IN p_primary_key boolean DEFAULT false, IN p_condition_type character varying DEFAULT 'ALWAYS'::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_static_id character varying DEFAULT NULL::character varying, IN p_lov text DEFAULT NULL::text, IN p_lov_input character varying[] DEFAULT NULL::character varying[], IN p_heading_align character varying DEFAULT 'left'::character varying, IN p_read_only_type character varying DEFAULT 'NEVER'::character varying, IN p_read_only_first text DEFAULT NULL::text, IN p_read_only_first_input character varying[] DEFAULT NULL::character varying[], IN p_read_only_second text DEFAULT NULL::text, IN p_read_only_second_input character varying[] DEFAULT NULL::character varying[], IN p_mask character varying DEFAULT NULL::character varying, IN p_max_length integer DEFAULT NULL::integer, IN p_js_settings json DEFAULT NULL::json, IN p_required boolean DEFAULT false, IN p_link_text character varying DEFAULT NULL::character varying, IN p_property_01 character varying DEFAULT NULL::character varying, IN p_property_02 character varying DEFAULT NULL::character varying, IN p_property_03 character varying DEFAULT NULL::character varying, IN p_property_04 character varying DEFAULT NULL::character varying, IN p_default_value_type character varying DEFAULT NULL::character varying, IN p_default_source text DEFAULT NULL::text, IN p_default_input character varying[] DEFAULT NULL::character varying[])
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO dg.t_dg_columns
    (
      id,
      id_region,
      id_page,
      column_name,
      column_display_seq,
      column_heading,
      column_type,
      link,
      link_target,
      link_title,
      link_class,
      link_icon,
      sort_enabled,
      hide_enabled,
      align,
      format_mask,
      source_column,
      data_type,
      query_only,
      primary_key,
      condition_type,
      condition_first,
      condition_first_input,
      condition_second,
      condition_second_input,
      static_id,
      lov,
      lov_input,
      heading_align,
      read_only_type,
      read_only_first,
      read_only_first_input,
      read_only_second,
      read_only_second_input,
      mask,
      max_length,
      js_settings,
      required,
      link_text,
      property_01,
      property_02,
      property_03,
      property_04,
      default_value_type,
      default_source,
      default_input
    )
    VALUES (
      l_id,
      p_id_region,
      p_id_page,
      p_column_name,
      p_column_display_seq,
      p_column_heading,
      p_column_type,
      p_link,
      p_link_target,
      p_link_title,
      p_link_class,
      p_link_icon,
      p_sort_enabled,
      p_hide_enabled,
      p_align,
      p_format_mask,
      p_source_column,
      p_data_type,
      p_query_only,
      p_primary_key,
      p_condition_type,
      p_condition_first,
      p_condition_first_input,
      p_condition_second,
      p_condition_second_input,
      p_static_id,
      p_lov,
      p_lov_input,
      p_heading_align,
      p_read_only_type,
      p_read_only_first,
      p_read_only_first_input,
      p_read_only_second,
      p_read_only_second_input,
      p_mask,
      p_max_length,
      p_js_settings,
      p_required,
      p_link_text,
      p_property_01,
      p_property_02,
      p_property_03,
      p_property_04,
      p_default_value_type,
      p_default_source,
      p_default_input
    );

END;
$$;


ALTER PROCEDURE dg.p_create_dg_column(IN p_id_region uuid, IN p_id_page uuid, IN p_column_display_seq integer, IN p_column_type character varying, IN p_data_type character varying, IN p_column_name character varying, IN p_column_heading character varying, IN p_id uuid, IN p_link text, IN p_link_target character varying, IN p_link_title text, IN p_link_class text, IN p_link_icon character varying, IN p_sort_enabled boolean, IN p_hide_enabled boolean, IN p_align character varying, IN p_format_mask character varying, IN p_source_column character varying, IN p_query_only boolean, IN p_primary_key boolean, IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_static_id character varying, IN p_lov text, IN p_lov_input character varying[], IN p_heading_align character varying, IN p_read_only_type character varying, IN p_read_only_first text, IN p_read_only_first_input character varying[], IN p_read_only_second text, IN p_read_only_second_input character varying[], IN p_mask character varying, IN p_max_length integer, IN p_js_settings json, IN p_required boolean, IN p_link_text character varying, IN p_property_01 character varying, IN p_property_02 character varying, IN p_property_03 character varying, IN p_property_04 character varying, IN p_default_value_type character varying, IN p_default_source text, IN p_default_input character varying[]) OWNER TO xrad_user;

--
-- Name: p_create_process(uuid, integer, character varying, uuid, uuid, character varying, character varying, character varying, text, character varying[], character varying[], text, character varying[], character varying[], text, character varying[], character varying[], boolean, boolean, boolean, boolean, character varying, text, character varying[], text, character varying[], character varying, timestamp without time zone, character varying, timestamp without time zone, character varying); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_create_process(IN p_id_page uuid, IN p_process_seq integer, IN p_process_name character varying, IN p_id_region uuid DEFAULT NULL::uuid, IN p_id uuid DEFAULT NULL::uuid, IN p_process_type character varying DEFAULT 'SHOW'::character varying, IN p_success_message character varying DEFAULT NULL::character varying, IN p_error_message character varying DEFAULT NULL::character varying, IN p_delete_code text DEFAULT NULL::text, IN p_delete_input character varying[] DEFAULT NULL::character varying[], IN p_delete_output character varying[] DEFAULT NULL::character varying[], IN p_insert_code text DEFAULT NULL::text, IN p_insert_input character varying[] DEFAULT NULL::character varying[], IN p_insert_output character varying[] DEFAULT NULL::character varying[], IN p_update_code text DEFAULT NULL::text, IN p_update_input character varying[] DEFAULT NULL::character varying[], IN p_update_output character varying[] DEFAULT NULL::character varying[], IN p_lost_update boolean DEFAULT true, IN p_lock_row boolean DEFAULT true, IN p_accept_modal boolean DEFAULT false, IN p_commit_tx boolean DEFAULT false, IN p_condition_type character varying DEFAULT 'ALWAYS'::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_created_by character varying DEFAULT NULL::character varying, IN p_created_on timestamp without time zone DEFAULT NULL::timestamp without time zone, IN p_last_updated_by character varying DEFAULT NULL::character varying, IN p_last_updated_on timestamp without time zone DEFAULT NULL::timestamp without time zone, IN p_condition_scope character varying DEFAULT 'ONCE'::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO 
  dg.t_dg_processing
(
  id,
  id_page,
  id_region,
  process_seq,
  process_name,
  process_type,
  success_message,
  error_message,
  delete_code,
  delete_input,
  delete_output,
  insert_code,
  insert_input,
  insert_output,
  update_code,
  update_input,
  update_output,
  lost_update,
  lock_row,
  accept_modal,
  commit_tx,
  condition_type,
  condition_first,
  condition_first_input,
  condition_second,
  condition_second_input,
  created_by,
  created_on,
  last_updated_by,
  last_updated_on,
  condition_scope
)
VALUES (
  l_id,
  p_id_page,
  p_id_region,
  p_process_seq,
  p_process_name,
  p_process_type,
  p_success_message,
  p_error_message,
  p_delete_code,
  p_delete_input,
  p_delete_output,
  p_insert_code,
  p_insert_input,
  p_insert_output,
  p_update_code,
  p_update_input,
  p_update_output,
  p_lost_update,
  p_lock_row,
  p_accept_modal,
  p_commit_tx,
  p_condition_type,
  p_condition_first,
  p_condition_first_input,
  p_condition_second,
  p_condition_second_input,
  p_created_by,
  p_created_on,
  p_last_updated_by,
  p_last_updated_on,
  p_condition_scope
);

END;
$$;


ALTER PROCEDURE dg.p_create_process(IN p_id_page uuid, IN p_process_seq integer, IN p_process_name character varying, IN p_id_region uuid, IN p_id uuid, IN p_process_type character varying, IN p_success_message character varying, IN p_error_message character varying, IN p_delete_code text, IN p_delete_input character varying[], IN p_delete_output character varying[], IN p_insert_code text, IN p_insert_input character varying[], IN p_insert_output character varying[], IN p_update_code text, IN p_update_input character varying[], IN p_update_output character varying[], IN p_lost_update boolean, IN p_lock_row boolean, IN p_accept_modal boolean, IN p_commit_tx boolean, IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_created_by character varying, IN p_created_on timestamp without time zone, IN p_last_updated_by character varying, IN p_last_updated_on timestamp without time zone, IN p_condition_scope character varying) OWNER TO xrad_user;

--
-- Name: p_create_report(uuid, uuid, uuid, character varying, character varying, character varying, bigint, uuid, integer, character varying, timestamp without time zone, integer, boolean); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_create_report(IN p_id uuid, IN p_id_page uuid, IN p_id_region uuid, IN p_report_type character varying, IN p_name character varying DEFAULT NULL::character varying, IN p_app_user character varying DEFAULT NULL::character varying, IN p_id_session bigint DEFAULT NULL::bigint, IN p_id_base uuid DEFAULT NULL::uuid, IN p_rows_per_page integer DEFAULT NULL::integer, IN p_last_updated_by character varying DEFAULT NULL::character varying, IN p_last_updated_on timestamp without time zone DEFAULT NULL::timestamp without time zone, IN p_version integer DEFAULT 1, IN p_show_row_numbers boolean DEFAULT NULL::boolean)
    LANGUAGE plpgsql
    AS $$
declare
	l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
   INSERT INTO dg.t_dg_reports
  	(id, id_page,id_region,name,report_type,app_user,id_session,
     id_base,rows_per_page,last_updated_by, last_updated_on, version,show_row_numbers)
  VALUES 
    (l_id, p_id_page,p_id_region,p_name,p_report_type,p_app_user,p_id_session,
     p_id_base,p_rows_per_page,p_last_updated_by,p_last_updated_on,p_version,p_show_row_numbers);
END;
$$;


ALTER PROCEDURE dg.p_create_report(IN p_id uuid, IN p_id_page uuid, IN p_id_region uuid, IN p_report_type character varying, IN p_name character varying, IN p_app_user character varying, IN p_id_session bigint, IN p_id_base uuid, IN p_rows_per_page integer, IN p_last_updated_by character varying, IN p_last_updated_on timestamp without time zone, IN p_version integer, IN p_show_row_numbers boolean) OWNER TO xrad_user;

--
-- Name: p_create_report_column(uuid, uuid, uuid, integer, boolean, boolean, numeric, integer, character varying, character varying); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_create_report_column(IN p_id uuid, IN p_id_report uuid, IN p_id_column uuid, IN p_display_seq integer, IN p_visible boolean DEFAULT true, IN p_frozen boolean DEFAULT false, IN p_width numeric DEFAULT NULL::numeric, IN p_sort_order integer DEFAULT NULL::integer, IN p_sort_direction character varying DEFAULT NULL::character varying, IN p_sort_nulls character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
   l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
   INSERT INTO dg.t_dg_report_columns
		(id,id_report,id_column,display_seq,visible,frozen,width,sort_order,
    sort_direction,sort_nulls)
	VALUES 
  	(l_id,p_id_report,p_id_column,p_display_seq,p_visible,p_frozen,p_width,
  	 p_sort_order,p_sort_direction,p_sort_nulls);
END;
$$;


ALTER PROCEDURE dg.p_create_report_column(IN p_id uuid, IN p_id_report uuid, IN p_id_column uuid, IN p_display_seq integer, IN p_visible boolean, IN p_frozen boolean, IN p_width numeric, IN p_sort_order integer, IN p_sort_direction character varying, IN p_sort_nulls character varying) OWNER TO xrad_user;

--
-- Name: p_delete_grid(uuid); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_delete_grid(IN p_id uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec record;
BEGIN

  for l_rec in 
    select r.id from dg.t_dg_reports r where r.id_region = p_id
  loop
  	call dg.p_delete_report(l_rec.id);
  end loop;
  
  delete from dg.t_dg_columns c where c.id_region = p_id;
  delete from dg.t_data_grids g where g.id = p_id;
END;
$$;


ALTER PROCEDURE dg.p_delete_grid(IN p_id uuid) OWNER TO xrad_user;

--
-- Name: p_delete_report(uuid); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_delete_report(IN p_id uuid)
    LANGUAGE plpgsql
    AS $$
begin 
 	delete from dg.t_dg_report_filters f where f.id_report = p_id;
  delete from dg.t_dg_report_highlights h where h.id_report = p_id;
  delete from dg.t_dg_report_columns c where c.id_report = p_id;
  delete from dg.t_dg_reports r where r.id = p_id; 
end;
$$;


ALTER PROCEDURE dg.p_delete_report(IN p_id uuid) OWNER TO xrad_user;

--
-- Name: p_set_current_report(bigint, uuid, uuid); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_set_current_report(IN p_id_session bigint, IN p_id_region uuid, IN p_id_report uuid)
    LANGUAGE plpgsql
    AS $$
BEGIN
  call app.p_set_session_value(
  					p_id_session => p_id_session, 
            p_id_item => p_id_region,
            p_item_value => p_id_report::text
            );
END;
$$;


ALTER PROCEDURE dg.p_set_current_report(IN p_id_session bigint, IN p_id_region uuid, IN p_id_report uuid) OWNER TO xrad_user;

--
-- Name: p_set_default_report(uuid, uuid); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_set_default_report(IN p_id uuid, IN p_id_region uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_old uuid;
  l_rec record;
BEGIN
  select r.id into l_old 
  from dg.t_dg_reports r 
  where r.id_region = p_id_region 
  and r.report_type = 'PRIMARY'
  and r.id_base is null;
  
  if l_old = p_id then
    return;
  end if;
  
  for l_rec in
    select s.id from dg.t_dg_reports s where s.id_region = p_id_region  and s.report_type = 'PRIMARY'
  loop
    call dg.p_delete_report(l_rec.id);
  end loop;
    
  update dg.t_dg_reports r 
     set report_type = 'PRIMARY', 
         id_session = null, 
         app_user = null,
         id_base = null
   where r.id = p_id;         

END;
$$;


ALTER PROCEDURE dg.p_set_default_report(IN p_id uuid, IN p_id_region uuid) OWNER TO xrad_user;

--
-- Name: p_update_filter(uuid, character varying, uuid, character varying, character varying, character varying, boolean, boolean); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_update_filter(IN p_id_filter uuid, IN p_filter_type character varying, IN p_id_column uuid, IN p_filter_name character varying DEFAULT NULL::character varying, IN p_operator character varying DEFAULT NULL::character varying, IN p_expression character varying DEFAULT NULL::character varying, IN p_enabled boolean DEFAULT true, IN p_case_sensetive boolean DEFAULT false)
    LANGUAGE plpgsql
    AS $$
BEGIN
  UPDATE dg.t_dg_report_filters f 
     set filter_type = p_filter_type,
    		 id_column = p_id_column,
         filter_name = p_filter_name,
         operator = p_operator,
         expression = p_expression,
         enabled = p_enabled,
         case_sensetive = p_case_sensetive
   where id = p_id_filter;
END;
$$;


ALTER PROCEDURE dg.p_update_filter(IN p_id_filter uuid, IN p_filter_type character varying, IN p_id_column uuid, IN p_filter_name character varying, IN p_operator character varying, IN p_expression character varying, IN p_enabled boolean, IN p_case_sensetive boolean) OWNER TO xrad_user;

--
-- Name: p_update_highlight(uuid, integer, character varying, character varying, boolean, uuid, character varying, character varying, uuid, character varying, character varying, boolean); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_update_highlight(IN p_id uuid, IN p_seq integer, IN p_name character varying, IN p_cond_type character varying, IN p_enabled boolean DEFAULT true, IN p_id_column uuid DEFAULT NULL::uuid, IN p_background_color character varying DEFAULT NULL::character varying, IN p_text_color character varying DEFAULT NULL::character varying, IN p_cond_id_column uuid DEFAULT NULL::uuid, IN p_cond_operator character varying DEFAULT NULL::character varying, IN p_condition_expression character varying DEFAULT NULL::character varying, IN p_cond_case_sensitive boolean DEFAULT false)
    LANGUAGE plpgsql
    AS $$
begin
  UPDATE 
    dg.t_dg_report_highlights 
  SET 
    seq = p_seq,
    name = p_name,
    id_column = p_id_column,
    background_color = p_background_color,
    text_color = p_text_color,
    cond_type = p_cond_type,
    cond_id_column = p_cond_id_column,
    cond_operator = p_cond_operator,
    cond_case_sensitive = p_cond_case_sensitive,
    condition_expression = p_condition_expression,
    enabled = p_enabled
  WHERE 
    id = p_id;
end;
$$;


ALTER PROCEDURE dg.p_update_highlight(IN p_id uuid, IN p_seq integer, IN p_name character varying, IN p_cond_type character varying, IN p_enabled boolean, IN p_id_column uuid, IN p_background_color character varying, IN p_text_color character varying, IN p_cond_id_column uuid, IN p_cond_operator character varying, IN p_condition_expression character varying, IN p_cond_case_sensitive boolean) OWNER TO xrad_user;

--
-- Name: p_update_report_column(uuid, uuid, integer, boolean, boolean, numeric, integer, character varying, character varying); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_update_report_column(IN p_id uuid, IN p_id_column uuid, IN p_display_seq integer, IN p_visible boolean, IN p_frozen boolean, IN p_width numeric, IN p_sort_order integer, IN p_sort_direction character varying, IN p_sort_nulls character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
  UPDATE dg.t_dg_report_columns 
     SET  display_seq = p_display_seq,
          visible = p_visible,
  				frozen = p_frozen,
  				width = p_width,
  				sort_order = p_sort_order,
          sort_direction = p_sort_direction,
          sort_nulls = p_sort_nulls,
          id_column = p_id_column
	WHERE id = p_id;

END;
$$;


ALTER PROCEDURE dg.p_update_report_column(IN p_id uuid, IN p_id_column uuid, IN p_display_seq integer, IN p_visible boolean, IN p_frozen boolean, IN p_width numeric, IN p_sort_order integer, IN p_sort_direction character varying, IN p_sort_nulls character varying) OWNER TO xrad_user;

--
-- Name: p_update_saved_report(uuid, character varying, bigint, integer, boolean, character varying, character varying, uuid); Type: PROCEDURE; Schema: dg; Owner: xrad_user
--

CREATE PROCEDURE dg.p_update_saved_report(IN p_id uuid, IN p_name character varying, IN p_id_session bigint, IN p_rows_per_page integer, IN p_show_row_number boolean, IN p_report_type character varying, IN p_app_user character varying, IN p_id_base uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rep dg.t_dg_reports;
  l_user varchar;
  l_id uuid := p_id;
  l_id_region uuid;
  l_sess_id bigint;
BEGIN
  select s.user_name into l_user from app.t_sessions s where s.id = p_id_session;
         
  UPDATE dg.t_dg_reports s
     SET name = p_name,
         id_session = p_id_session,
         report_type = p_report_type,
         app_user = case when p_report_type = 'PRIVATE' then p_app_user else app_user end,
         id_base = p_id_base,         
         rows_per_page = p_rows_per_page,
         last_updated_by = l_user,
         last_updated_on = current_timestamp,
         "version" = s.version+1,
         show_row_numbers = p_show_row_number       
  WHERE s.id = l_id; 
    
    
END;
$$;


ALTER PROCEDURE dg.p_update_saved_report(IN p_id uuid, IN p_name character varying, IN p_id_session bigint, IN p_rows_per_page integer, IN p_show_row_number boolean, IN p_report_type character varying, IN p_app_user character varying, IN p_id_base uuid) OWNER TO xrad_user;

--
-- Name: f_get_list_entries(integer); Type: FUNCTION; Schema: ds; Owner: xrad_user
--

CREATE FUNCTION ds.f_get_list_entries(p_id integer) RETURNS TABLE(id bigint, id_parent bigint, display_sequence integer, name character varying, parent_name text, target character varying, lvl integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
  return query 
  with recursive x  as 
  ( select i.id, i.id_parent, i.display_sequence, i.name, null::text parent_name, i.target, 1 lvl
    from list.t_list_items i where i.id_list = p_id and i.id_parent is null
    union all
    select l.id, l.id_parent, l.display_sequence, l.name, x.name parent_name, l.target, x.lvl + 1 
    from list.t_list_items l, x
    where l.id_parent = x.id)
  select * from x;   
  
  return;
END;
$$;


ALTER FUNCTION ds.f_get_list_entries(p_id integer) OWNER TO xrad_user;

--
-- Name: add_page_to_folder(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.add_page_to_folder(p_id_page uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec record;
  l_script text;
BEGIN
  select p.*,s.page_num  into l_rec 
  from page.t_folder_page p, page.t_pages s
  where p.id_page = p_id_page and p.id_page = s.id;  
  
  l_script := concat(
        'if exists(select from page.t_folders where id = ',
         l_rec.id_folder,') then',chr(10),
         export.write_call('page.p_add_page_to_folder'),
         export.write_param('p_id_folder',l_rec.id_folder,false),
         export.write_param('p_page_num',l_rec.page_num),
         export.write_param('p_seq',l_rec.disp_seq),
         export.write_call_end(),chr(10),
         'end if;'
         );
                      
  return l_script;
  
END;
$$;


ALTER FUNCTION export.add_page_to_folder(p_id_page uuid) OWNER TO xrad_user;

--
-- Name: app_settings(); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.app_settings() RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN
  l_script := 'INSERT INTO app.t_settings(key,value) VALUES';
  for l_rec in 
  	select key, value from app.t_settings   
  loop
  	l_script := l_script||chr(10)||format('(%L,%L),',l_rec.key,l_rec.value);
  end loop;
  l_script := rtrim(l_script,',');
  l_script := l_script||chr(10)||'ON CONFLICT (key) DO';
  l_script := l_script||chr(10)||'UPDATE SET value = excluded.value;';
  return l_script;
END;
$$;


ALTER FUNCTION export.app_settings() OWNER TO xrad_user;

--
-- Name: application(); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.application() RETURNS text
    LANGUAGE plpgsql
    AS $_$
DECLARE
  l_script text;
  l_rec    record;
BEGIN
  l_script := 'do'||CHR(10)||'$xrad_exp$'||CHR(10);
  l_script := l_script||'BEGIN'||CHR(10);
  l_script := l_script||'call app.p_delete_application();'||CHR(10);
  
  --SETTINGS
  l_script := l_script||export.app_settings()||CHR(10);
  
  --DATA SOURCES
  for l_rec in
    select id from app.t_data_sources 
  loop
  	l_script := l_script||export.create_data_source(l_rec.id)||CHR(10);
  end loop;
  
  for l_rec in 
    select id from app.t_auth_list
  loop
    l_script := l_script||export.create_auth_list(l_rec.id)||CHR(10); 
  end loop;
    
  --AUTHORIZATION
  for l_rec in 
    select id from app.t_authorization_schemes 
  loop
  	l_script := l_script||export.create_authorization(l_rec.id)||CHR(10); 
  end loop;
  
  --GLOBALS
  for l_rec in 
    select id from item.t_global_items where not built_in
  loop
  	l_script := l_script||export.create_global_item(l_rec.id)||CHR(10);
  end loop;
  
  --GLOBAL PROCESSING
  for l_rec in 
    select id from app.t_app_processing
  loop
    l_script := l_script||export.create_app_processing(l_rec.id)||CHR(10);
  end loop;
  
  --LISTS
  for l_rec in 
    select id from list.t_lists 
  loop
    l_script := l_script||export.create_list(l_rec.id)||CHR(10);
  end loop;    

	--LIST ITEMS  
  for l_rec in 
    select id from list.t_list_items 
  loop
    l_script := l_script||export.create_list_item(l_rec.id)||CHR(10);
  end loop;    
  
  --FOLDERS
  for l_rec in
    select id from page.t_folders
  loop
    l_script := l_script||export.create_folder(l_rec.id)||CHR(10);
  end loop;
  
  --PAGES
  for l_rec in 
    select id from page.t_pages 
  loop
    l_script := l_script||export.page(l_rec.id,false)||CHR(10);
  end loop;
  
  l_script := l_script||chr(10)||'END;'||chr(10)||'$xrad_exp$';    
  
  return l_script;
END;
$_$;


ALTER FUNCTION export.application() OWNER TO xrad_user;

--
-- Name: components(export.component[]); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.components(p_comps export.component[]) RETURNS text
    LANGUAGE plpgsql
    AS $_$
DECLARE
  l_rec    record;
  l_rec2   record;
  l_script text := '';
BEGIN
   
  l_script := l_script|| 'do'||CHR(10)||'$xrad_exp$'||CHR(10);
  l_script := l_script||'BEGIN'||CHR(10);
  l_script := l_script||'SET CONSTRAINTS ALL DEFERRED ;'||CHR(10);  
  l_script := l_script||'perform set_config(''xrad.export'',''true'',true);'||CHR(10);

  for l_rec in 
    select cmp.comp_type, cmp.id
    from app.v_export_components s, unnest(p_comps) as cmp
    where cmp.comp_type = s.type_name
    and cmp.id = s.id
    order by s.weight desc
  loop     
    
    if l_rec.comp_type = 'DATA_SOURCE' then
      l_script := l_script || export.create_data_source(l_rec.id::int);
    elsif l_rec.comp_type = 'AUTHORIZATION' then
      l_script := l_script || export.create_authorization(l_rec.id::bigint);
    elsif l_rec.comp_type = 'AUTHENTICATION' then
      l_script := l_script || export.create_auth_list(l_rec.id::int);
    elsif l_rec.comp_type = 'APP_PROCESS' then
      l_script := l_script || export.create_app_processing(l_rec.id::uuid);    
    elsif l_rec.comp_type = 'APP_ITEM' then
      l_script := l_script || export.create_global_item(l_rec.id::uuid);    
    elsif l_rec.comp_type = 'LIST' then
      l_script := l_script || export.create_list(l_rec.id::bigint);    
      for l_rec2 in 
        select i.id from list.t_list_items i where i.id_list = l_rec.id::bigint
      loop
        l_script := l_script || export.create_list_item(l_rec2.id::bigint);    
      end loop;
      
    elsif l_rec.comp_type = 'LIST_ITEM' then
      l_script := l_script || export.create_list_item(l_rec.id::bigint);    
    elsif l_rec.comp_type = 'PAGE' then
      l_script := l_script || export.page(l_rec.id::uuid,false);    
    end if;
        
  end loop;
  
  l_script := l_script||chr(10)||'END;'||chr(10)||'$xrad_exp$'||CHR(10);
  
  return l_script;    
END;
$_$;


ALTER FUNCTION export.components(p_comps export.component[]) OWNER TO xrad_user;

--
-- Name: create_app_processing(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_app_processing(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from app.t_app_processing p where p.id = p_id;
  l_script := concat(
          export.write_call('app.p_create_app_processing'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_process_seq',l_rec.process_seq),
          export.write_param('p_process_name',l_rec.process_name),
          export.write_param('p_process_type',l_rec.process_type),
          export.write_param('p_request_name',l_rec.request_name),
          export.write_param('p_error_message',l_rec.error_message),
          export.write_param('p_process_code',l_rec.process_code),
          export.write_param('p_input_parameters',l_rec.input_parameters),
          export.write_param('p_output_parameters',l_rec.output_parameters),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_condition_first',l_rec.condition_first),
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),
          export.write_param('p_condition_second_input',l_rec.condition_second_input),
          export.write_param('p_commit_tx',l_rec.commit_tx),
          export.write_param('p_id_source',l_rec.id_source),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_app_processing(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_auth(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_auth(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from app.t_authentications s where s.id = p_id;
  l_script := concat(
          export.write_call('app.p_create_auth'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_auth_seq',l_rec.auth_seq),
          export.write_param('p_auth_name',l_rec.auth_name),
          export.write_param('p_id_source',l_rec.id_source),
          export.write_param('p_auth_type',l_rec.auth_type),
          export.write_param('p_auth_code',l_rec.auth_code),
          export.write_param('p_auth_code_input',l_rec.auth_code_input),
          export.write_param('p_post_login_func',l_rec.post_login_func),
          export.write_param('p_input_params',l_rec.input_params),
          export.write_param('p_output_params',l_rec.output_params),          
          export.write_param('p_ldap_user_item',l_rec.ldap_user_item),          
          export.write_param('p_ldap_pass_item',l_rec.ldap_pass_item),          
          export.write_param('p_condition_type',l_rec.condition_type),          
          export.write_param('p_condition_first',l_rec.condition_first),                    
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),          
          export.write_param('p_condition_second_input',l_rec.condition_second_input),                    
          export.write_call_end()
         );         
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_auth(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_auth_list(integer); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_auth_list(p_id integer) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from app.t_auth_list s where s.id = p_id;
  l_script := concat(
          export.write_call('app.p_create_auth_list'),
          export.write_param('p_id',l_rec.id,false),
          export.write_param('p_auth_name',l_rec.auth_name),
          export.write_param('p_auth_type',l_rec.auth_type),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_auth_list(p_id integer) OWNER TO xrad_user;

--
-- Name: create_authorization(bigint); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_authorization(p_id bigint) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from app.t_authorization_schemes s where s.id = p_id;
  l_script := concat(
          export.write_call('app.p_create_authorization'),
          export.write_param('p_name',l_rec.name,false),
          export.write_param('p_source',l_rec.source),
          export.write_param('p_input',l_rec.input),
          export.write_param('p_error',l_rec.error_message),
          export.write_param('p_id_source',l_rec.id_source),
          export.write_param('p_id',l_rec.id),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_authorization(p_id bigint) OWNER TO xrad_user;

--
-- Name: create_button(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_button(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from button.t_buttons b where b.id = p_id;
  l_script := concat(
          export.write_perform('button.f_create_button'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_id_region',l_rec.id_region::varchar),
          export.write_param('p_sequence',l_rec.sequence),
          export.write_param('p_name',l_rec.name),
          export.write_param('p_static_id',l_rec.static_id),
          export.write_param('p_alias',l_rec.alias),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_condition_first',l_rec.condition_first),
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),
          export.write_param('p_condition_second_input',l_rec.condition_second_input),
          export.write_param('p_redirect_url',l_rec.redirect_url),
          export.write_param('p_position',l_rec.position),
          export.write_param('p_class',l_rec.class),
          export.write_param('p_id_item',l_rec.id_item::varchar),
          export.write_param('p_location',l_rec.location),
          export.write_param('p_id_list',l_rec.id_list),
          export.write_param('p_button_action',l_rec.button_action),
          export.write_param('p_col_span',l_rec.col_span),
          export.write_param('p_start_new_row',l_rec.start_new_row),
          export.write_param('p_id_source',l_rec.id_source),
          export.write_param('p_link_target',l_rec.link_target),
          export.write_param('p_link_title',l_rec.link_title),
          export.write_param('p_link_class',l_rec.link_class),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_button(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_calendar(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_calendar(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_calendars r where r.id = p_id;
  
  l_script := concat(
          export.write_call('cmp.p_create_calendar'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_display_column',l_rec.display_column),
          export.write_param('p_start_column',l_rec.start_column),
          export.write_param('p_end_column',l_rec.end_column),
          export.write_param('p_pkey_column',l_rec.pkey_column),
          export.write_param('p_height',l_rec.height),
          export.write_param('p_views',l_rec.views),
          export.write_param('p_show_time',l_rec.show_time),
          export.write_param('p_drag_drop',l_rec.drag_drop),
          export.write_param('p_show_tooltip',l_rec.show_tooltip),
          export.write_param('p_view_link',l_rec.view_link),
          export.write_param('p_css_column',l_rec.css_column),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_calendar(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_card(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_card(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_cards r where r.id = p_id;
  l_script := concat(
          export.write_call('cmp.p_create_card'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_theme',l_rec.theme),
          export.write_param('p_columns',l_rec.columns),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_card(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_chart(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_chart(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_charts r where r.id = p_id;
  l_script := concat(
          export.write_call('cmp.p_create_chart'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_chart_type',l_rec.chart_type),
          export.write_param('p_category_column',l_rec.category_column),
          export.write_param('p_dynamic_load',l_rec.dynamic_load),
          export.write_param('p_width',l_rec.width),
          export.write_param('p_height',l_rec.height),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_chart(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_chart_series(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_chart_series(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_chart_series r where r.id_series = p_id;
  l_script := concat(
          export.write_call('cmp.p_create_chart_series'),
          export.write_param('p_id_series',l_rec.id_series::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_id_region',l_rec.id_region::varchar),
          export.write_param('p_name',l_rec.name),
          export.write_param('p_seq',l_rec.seq),
          export.write_param('p_value_column',l_rec.value_column),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_condition_first',l_rec.condition_first),
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),
          export.write_param('p_condition_second_input',l_rec.condition_second_input),
          export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_chart_series(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_chat(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_chat(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_chat r where r.id = p_id;
  l_script := concat(
          export.write_call('cmp.p_create_chat'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_height',l_rec.height),
          export.write_param('p_max_height',l_rec.max_height),
          export.write_param('p_scroll_bottom',l_rec.scroll_bottom),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_chat(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_da_action(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_da_action(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from da.t_actions a where a.id = p_id;
  l_script := concat(
          export.write_perform('da.f_create_action'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_event',l_rec.id_event::varchar),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_init_on_load',l_rec.init_on_load),
          export.write_param('p_code',l_rec.code),
          export.write_param('p_sequence',l_rec.sequence),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_da_action(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_da_event(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_da_event(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from da.t_events e where e.id = p_id;
  l_script := concat(
          export.write_perform('da.f_create_event'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_event_name',l_rec.event_name),
          export.write_param('p_event_sequence',l_rec.event_sequence),
          export.write_param('p_triggering_element_type',l_rec.triggering_element_type),
          export.write_param('p_triggering_element',l_rec.triggering_element),
          export.write_param('p_triggering_region_id',l_rec.triggering_region_id::varchar),
          export.write_param('p_triggering_button_id',l_rec.triggering_button_id::varchar),
          export.write_param('p_bind_event_type',l_rec.bind_event_type),
          export.write_param('p_bind_event_type_custom',l_rec.bind_event_type_custom),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_condition_first',l_rec.condition_first),
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),
          export.write_param('p_condition_second_input',l_rec.condition_second_input),
          export.write_param('p_id_source',l_rec.id_source),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_da_event(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_data_grid(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_data_grid(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from dg.t_data_grids r where r.id = p_id;
  l_script := concat(
        export.write_call('dg.p_create_data_grid'),
        export.write_param('p_id',l_rec.id::varchar,false), 
        export.write_param('p_id_page',l_rec.id_page::varchar), 
        export.write_param('p_edit_operations',l_rec.edit_operations), 
        export.write_param('p_edit_row_column',l_rec.edit_row_column), 
        export.write_param('p_lost_update_type',l_rec.lost_update_type), 
        export.write_param('p_row_version_column',l_rec.row_version_column), 
        export.write_param('p_insert_auth',l_rec.insert_auth), 
        export.write_param('p_delete_auth',l_rec.delete_auth), 
        export.write_param('p_update_auth',l_rec.update_auth), 
        export.write_param('p_no_data_message',l_rec.no_data_message), 
        export.write_param('p_toolbar_buttons',l_rec.toolbar_buttons),
        export.write_param('p_csv_separator',l_rec.csv_separator), 
        export.write_param('p_download_name',l_rec.download_name), 
        export.write_param('p_csv_encoding',l_rec.csv_encoding), 
        export.write_param('p_show_null_values',l_rec.show_null_values), 
        export.write_param('p_editable',l_rec.editable), 
        export.write_param('p_lazy_loading',l_rec.lazy_loading), 
        export.write_param('p_fixed_row_height',l_rec.fixed_row_height), 
        export.write_param('p_select_first_row',l_rec.select_first_row), 
        export.write_param('p_show_toolbar',l_rec.show_toolbar),  
        export.write_param('p_enable_download',l_rec.enable_download), 
        export.write_param('p_download_formats',l_rec.download_formats), 
        export.write_call_end()
        );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_data_grid(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_data_source(integer); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_data_source(p_id integer) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from app.t_data_sources s where s.id = p_id;
  l_script := concat(
          export.write_call('app.p_create_data_source'),
          export.write_param('p_id',l_rec.id,false),
          export.write_param('p_source_name',l_rec.source_name),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_data_source(p_id integer) OWNER TO xrad_user;

--
-- Name: create_dg_column(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_dg_column(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from dg.t_dg_columns r where r.id = p_id;
  l_script := concat(
          export.write_call('dg.p_create_dg_column'),
          export.write_param('p_id', l_rec.id::varchar,false),
          export.write_param('p_id_region', l_rec.id_region::varchar),
          export.write_param('p_id_page', l_rec.id_page::varchar),
          export.write_param('p_column_name', l_rec.column_name),
          export.write_param('p_column_display_seq', l_rec.column_display_seq),
          export.write_param('p_column_heading', l_rec.column_heading),
          export.write_param('p_column_type', l_rec.column_type),
          export.write_param('p_link', l_rec.link),
          export.write_param('p_link_target', l_rec.link_target),
          export.write_param('p_link_title', l_rec.link_title),
          export.write_param('p_link_class', l_rec.link_class),
          export.write_param('p_link_icon', l_rec.link_icon),
          export.write_param('p_sort_enabled', l_rec.sort_enabled),
          export.write_param('p_hide_enabled', l_rec.hide_enabled),
          export.write_param('p_align', l_rec.align),
          export.write_param('p_format_mask', l_rec.format_mask),
          export.write_param('p_source_column', l_rec.source_column),
          export.write_param('p_data_type', l_rec.data_type),
          export.write_param('p_query_only', l_rec.query_only),
          export.write_param('p_primary_key', l_rec.primary_key),
          export.write_param('p_condition_type', l_rec.condition_type),
          export.write_param('p_condition_first', l_rec.condition_first),
          export.write_param('p_condition_first_input', l_rec.condition_first_input),
          export.write_param('p_condition_second', l_rec.condition_second),
          export.write_param('p_condition_second_input', l_rec.condition_second_input),
          export.write_param('p_static_id', l_rec.static_id),
          export.write_param('p_lov', l_rec.lov),
          export.write_param('p_lov_input', l_rec.lov_input),
          export.write_param('p_heading_align', l_rec.heading_align),
          export.write_param('p_read_only_type', l_rec.read_only_type),
          export.write_param('p_read_only_first', l_rec.read_only_first),
          export.write_param('p_read_only_first_input', l_rec.read_only_first_input),
          export.write_param('p_read_only_second', l_rec.read_only_second),
          export.write_param('p_read_only_second_input', l_rec.read_only_second_input),
          export.write_param('p_mask', l_rec.mask),
          export.write_param('p_max_length', l_rec.max_length),
          export.write_param('p_js_settings', l_rec.js_settings::varchar),
          export.write_param('p_required', l_rec.required),
          export.write_param('p_link_text', l_rec.link_text),                    
          export.write_param('p_property_01',l_rec.property_01),
          export.write_param('p_property_02',l_rec.property_02),
          export.write_param('p_property_03',l_rec.property_03),
          export.write_param('p_property_04',l_rec.property_04),
          export.write_param('p_default_value_type',l_rec.default_value_type),
          export.write_param('p_default_source',l_rec.default_source),
          export.write_param('p_default_input',l_rec.default_input),
          export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_dg_column(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_dg_process(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_dg_process(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from dg.t_dg_processing p where p.id = p_id;
  l_script := concat(
        export.write_call('dg.p_create_process'),
        export.write_param('p_id',l_rec.id::varchar,false),
        export.write_param('p_id_page',l_rec.id_page::varchar),
        export.write_param('p_id_region',l_rec.id_region::varchar),
        export.write_param('p_process_seq',l_rec.process_seq),
        export.write_param('p_process_name',l_rec.process_name),
        export.write_param('p_process_type',l_rec.process_type),
        export.write_param('p_success_message',l_rec.success_message),
        export.write_param('p_error_message',l_rec.error_message),
        export.write_param('p_delete_code',l_rec.delete_code),
        export.write_param('p_delete_input',l_rec.delete_input),
        export.write_param('p_delete_output',l_rec.delete_output),
        export.write_param('p_insert_code',l_rec.insert_code),
        export.write_param('p_insert_input',l_rec.insert_input),
        export.write_param('p_insert_output',l_rec.insert_output),
        export.write_param('p_update_code',l_rec.update_code),
        export.write_param('p_update_input',l_rec.update_input),
        export.write_param('p_update_output',l_rec.update_output),
        export.write_param('p_lost_update',l_rec.lost_update),
        export.write_param('p_lock_row',l_rec.lock_row),
        export.write_param('p_accept_modal',l_rec.accept_modal),
        export.write_param('p_commit_tx',l_rec.commit_tx),
        export.write_param('p_condition_type',l_rec.condition_type),
        export.write_param('p_condition_first',l_rec.condition_first),
        export.write_param('p_condition_first_input',l_rec.condition_first_input),
        export.write_param('p_condition_second',l_rec.condition_second),
        export.write_param('p_condition_second_input',l_rec.condition_second_input),
        export.write_param('p_created_by',l_rec.created_by),
        export.write_param('p_created_on',l_rec.created_on),
        export.write_param('p_last_updated_by',l_rec.last_updated_by),
        export.write_param('p_last_updated_on',l_rec.last_updated_on),
        export.write_param('p_condition_scope',l_rec.condition_scope),
        export.write_call_end()
        );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_dg_process(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_dg_report(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_dg_report(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from dg.t_dg_reports r where r.id = p_id;
  l_script := concat(
        export.write_call('dg.p_create_report'),
        export.write_param('p_id',l_rec.id::varchar,false),
        export.write_param('p_id_page',l_rec.id_page::varchar),
        export.write_param('p_id_region',l_rec.id_region::varchar),
        export.write_param('p_report_type',l_rec.report_type),
        export.write_param('p_name',l_rec.name),
        export.write_param('p_app_user',l_rec.app_user),
        export.write_param('p_id_session',l_rec.id_session),
        export.write_param('p_id_base',l_rec.id_base::varchar),
        export.write_param('p_rows_per_page',l_rec.rows_per_page),
        export.write_param('p_last_updated_by',l_rec.last_updated_by),
        export.write_param('p_last_updated_on',l_rec.last_updated_on),
        export.write_param('p_version',l_rec.version),
        export.write_param('p_show_row_numbers',l_rec.show_row_numbers),
        export.write_call_end()
        );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_dg_report(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_dg_report_column(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_dg_report_column(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from dg.t_dg_report_columns r where r.id = p_id;
  l_script := concat(
        export.write_call('dg.p_create_report_column'),
        export.write_param('p_id',l_rec.id::varchar,false),
        export.write_param('p_id_report',l_rec.id_report::varchar),
        export.write_param('p_id_column',l_rec.id_column::varchar),
        export.write_param('p_display_seq',l_rec.display_seq),
        export.write_param('p_visible',l_rec.visible),
        export.write_param('p_frozen',l_rec.frozen),
        export.write_param_numeric('p_width',l_rec.width::numeric),
        export.write_param('p_sort_order',l_rec.sort_order),
        export.write_param('p_sort_direction',l_rec.sort_direction),
        export.write_param('p_sort_nulls',l_rec.sort_nulls),
        export.write_call_end()
        );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_dg_report_column(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_dg_report_filter(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_dg_report_filter(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from dg.t_dg_report_filters r where r.id = p_id;
  l_script := concat(
        export.write_perform('dg.f_create_report_filter'),
        export.write_param('p_id',l_rec.id::varchar,false),
        export.write_param('p_id_report',l_rec.id_report::varchar),
        export.write_param('p_filter_type',l_rec.filter_type),
        export.write_param('p_id_column',l_rec.id_column::varchar),
        export.write_param('p_operator',l_rec.operator),
        export.write_param('p_expression',l_rec.expression),
        export.write_param('p_enabled',l_rec.enabled),
        export.write_param('p_case_sensetive',l_rec.case_sensetive),
        export.write_param('p_filter_name',l_rec.filter_name),
        export.write_call_end()
        );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_dg_report_filter(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_dg_report_highlight(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_dg_report_highlight(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from dg.t_dg_report_highlights r where r.id = p_id;
  l_script := concat(
        export.write_perform('dg.f_create_report_highlight'),
       	export.write_param('p_id',l_rec.id::varchar,false),
        export.write_param('p_id_report',l_rec.id_report::varchar),
        export.write_param('p_seq',l_rec.seq),
        export.write_param('p_name',l_rec.name),
        export.write_param('p_cond_type',l_rec.cond_type),
        export.write_param('p_enabled',l_rec.enabled),
        export.write_param('p_id_column',l_rec.id_column::varchar),
        export.write_param('p_background_color',l_rec.background_color),
        export.write_param('p_text_color',l_rec.text_color),
        export.write_param('p_cond_id_column',l_rec.cond_id_column::varchar),
        export.write_param('p_cond_operator',l_rec.cond_operator),
        export.write_param('p_condition_expression',l_rec.condition_expression),
        export.write_param('p_cond_case_sensitive',l_rec.cond_case_sensitive),
        export.write_call_end()
        );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_dg_report_highlight(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_folder(integer); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_folder(p_id integer) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from page.t_folders s where s.id = p_id;
  l_script := concat(
         export.write_call('page.p_create_folder'),
         export.write_param('p_id',l_rec.id,false),
         export.write_param('p_id_parent',l_rec.id_parent),
         export.write_param('p_folder_name',l_rec.folder_name),
         export.write_param('p_created_by',l_rec.created_by),
         export.write_param('p_folder_seq',l_rec.folder_seq),
         export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_folder(p_id integer) OWNER TO xrad_user;

--
-- Name: create_global_item(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_global_item(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from item.t_global_items s where s.id = p_id and not s.built_in;
  l_script := concat(
          export.write_call('item.p_create_global_item'),
          export.write_param('p_item_name',l_rec.item_name,false),
          export.write_param('p_is_temp',l_rec.is_temp),
          export.write_param('p_commentary',l_rec.commentary),
          export.write_param('p_id',l_rec.id::varchar),
          export.write_param('p_protection_level',l_rec.protection_level),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_global_item(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_list(bigint); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_list(p_id bigint) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from list.t_lists l where l.id = p_id;
  l_script := concat(
         export.write_perform('list.f_create_list'),
         export.write_param('p_name',l_rec.name,false),
         export.write_param('p_list_type',l_rec.list_type),
         export.write_param('p_id',l_rec.id),
         export.write_param('p_list_query',l_rec.list_query),
         export.write_param('p_list_input',l_rec.list_input),
         export.write_param('p_breadcrumb',l_rec.breadcrumb),
         export.write_param('p_id_source',l_rec.id_source),
         export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_list(p_id bigint) OWNER TO xrad_user;

--
-- Name: create_list_item(bigint); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_list_item(p_id bigint) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from list.t_list_items l where l.id = p_id;
  l_script := concat(
         export.write_call('list.p_create_list_item'),
         export.write_param('p_id',l_rec.id,false),
         export.write_param('p_id_list',l_rec.id_list),
         export.write_param('p_id_source',l_rec.id_source),
         export.write_param('p_id_parent',l_rec.id_parent),
         export.write_param('p_name',l_rec.name),
         export.write_param('p_target',l_rec.target),
         export.write_param('p_icon',l_rec.icon),
         export.write_param('p_display_sequence',l_rec.display_sequence),
         export.write_param('p_attribute_01',l_rec.attribute_01),
         export.write_param('p_attribute_02',l_rec.attribute_02),
         export.write_param('p_current_for_pages',l_rec.current_for_pages),
         export.write_param('p_separated',l_rec.separated),
         export.write_param('p_condition_type',l_rec.condition_type),
         export.write_param('p_condition_first',l_rec.condition_first),
         export.write_param('p_condition_first_input',l_rec.condition_first_input),
         export.write_param('p_condition_second',l_rec.condition_second),
         export.write_param('p_condition_second_input',l_rec.condition_second_input),
         export.write_param('p_target_page',l_rec.target_page),
         export.write_param('p_tooltip',l_rec.tooltip),
         export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_list_item(p_id bigint) OWNER TO xrad_user;

--
-- Name: create_page(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_page(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from page.t_pages s where s.id = p_id;
  l_script := concat(
         export.write_perform('page.f_create_page'),
         export.write_param('p_id',l_rec.id::varchar,false),
         export.write_param('p_page_name',l_rec.page_name),
         export.write_param('p_page_num',l_rec.page_num),
         export.write_param('p_page_mode',l_rec.page_mode),
         export.write_param('p_id_auth',l_rec.id_auth),
         export.write_param('p_javascript_code',l_rec.javascript_code),
         export.write_param('p_javascript_file_urls',l_rec.javascript_file_urls),
         export.write_param('p_inline_css',l_rec.inline_css),
         export.write_param('p_css_file_urls',l_rec.css_file_urls),
         export.write_param('p_is_public',l_rec.is_public),
         export.write_param('p_created_by',l_rec.created_by),
         export.write_param('p_modal_width',l_rec.modal_width),
         export.write_param('p_page_protection',l_rec.page_protection),
         export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_page(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_page_branch(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_page_branch(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from page.t_page_branches r where r.id = p_id;
  l_script := concat(
          export.write_call('page.p_create_page_branch'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_branch_name',l_rec.branch_name),
          export.write_param('p_branch_type',l_rec.branch_type),
          export.write_param('p_branch_action',l_rec.branch_action),
          export.write_param('p_branch_seq',l_rec.branch_seq),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_condition_first',l_rec.condition_first),
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),
          export.write_param('p_condition_second_input',l_rec.condition_second_input),
          export.write_param('p_branch_point',l_rec.branch_point),
          export.write_param('p_id_source',l_rec.id_source),
          export.write_param('p_action_input',l_rec.action_input),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_page_branch(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_page_download(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_page_download(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from page.t_page_downloads d where d.id = p_id;
  l_script := concat(
          export.write_call('page.p_create_page_download'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_source',l_rec.source),
          export.write_param('p_source_input',l_rec.source_input),
          export.write_param('p_file_name_column',l_rec.file_name_column),
          export.write_param('p_file_content_column',l_rec.file_content_column),
          export.write_param('p_mime_type_column',l_rec.mime_type_column),
          export.write_param('p_content_disposition',l_rec.content_disposition),
          export.write_param('p_request_name',l_rec.request_name),
          export.write_param('p_download_name',l_rec.download_name),
          export.write_param('p_download_seq',l_rec.download_seq),
          export.write_param('p_id_source',l_rec.id_source),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_page_download(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_page_group(integer); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_page_group(p_id integer) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from page.t_page_groups s where s.id = p_id;
  l_script := concat(
          export.write_call('page.p_create_group'),
          export.write_param('p_name',l_rec.group_name,false),
          export.write_param('p_desc',l_rec.group_desc),
          export.write_param('p_color',l_rec.color),
          export.write_param('p_id',l_rec.id),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_page_group(p_id integer) OWNER TO xrad_user;

--
-- Name: create_page_item(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_page_item(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN 
  select * into strict l_rec from item.t_page_items i where i.id = p_id;
  l_script := concat(
          export.write_perform('item.f_create_page_item'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_id_region',l_rec.id_region::varchar),
          export.write_param('p_name',l_rec.name),
          export.write_param('p_type',l_rec.type),
          export.write_param('p_label',l_rec.label),
          export.write_param('p_placeholder',l_rec.placeholder),
          export.write_param('p_required',l_rec.required),
          export.write_param('p_lov',l_rec.lov),
          export.write_param('p_lov_input',l_rec.lov_input),
          export.write_param('p_is_temp',l_rec.is_temp),
          export.write_param('p_default_value_type',l_rec.default_value_type),
          export.write_param('p_default_value',l_rec.default_value),
          export.write_param('p_default_input',l_rec.default_input),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_condition_first',l_rec.condition_first),
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),
          export.write_param('p_condition_second_input',l_rec.condition_second_input),
          export.write_param('p_col_span',l_rec.col_span),
          export.write_param('p_seq',l_rec.seq),
          export.write_param('p_mask',l_rec.mask),
          export.write_param('p_js_settings',l_rec.js_settings::varchar),
          export.write_param('p_max_length',l_rec.max_length),
          export.write_param('p_start_new_row',l_rec.start_new_row),
          export.write_param('p_read_only_type',l_rec.read_only_type),
          export.write_param('p_read_only_first',l_rec.read_only_first),
          export.write_param('p_read_only_first_input',l_rec.read_only_first_input),
          export.write_param('p_read_only_second',l_rec.read_only_second),
          export.write_param('p_read_only_second_input',l_rec.read_only_second_input),
          export.write_param('p_id_source',l_rec.id_source),
          export.write_param('p_upload_sources',l_rec.upload_sources),
          export.write_param('p_tooltip',l_rec.tooltip),
          export.write_param('p_protection_level',l_rec.protection_level),
          export.write_param('p_trim_spaces',l_rec.trim_spaces),
          export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_page_item(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_page_processing(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_page_processing(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from page.t_page_processing p where p.id = p_id;
  l_script := concat(
          export.write_call('page.p_create_page_processing'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_process_seq',l_rec.process_seq),
          export.write_param('p_process_name',l_rec.process_name),
          export.write_param('p_process_type',l_rec.process_type),
          export.write_param('p_request_name',l_rec.request_name),
          export.write_param('p_success_message',l_rec.success_message),
          export.write_param('p_error_message',l_rec.error_message),
          export.write_param('p_process_code',l_rec.process_code),
          export.write_param('p_input_parameters',l_rec.input_parameters),
          export.write_param('p_output_parameters',l_rec.output_parameters),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_condition_first',l_rec.condition_first),
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),
          export.write_param('p_condition_second_input',l_rec.condition_second_input),
          export.write_param('p_accept_modal',l_rec.accept_modal),
          export.write_param('p_commit_tx',l_rec.commit_tx),
          export.write_param('p_id_source',l_rec.id_source),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_page_processing(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_page_validation(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_page_validation(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from page.t_page_validations s where s.id = p_id;
  l_script := concat(
         export.write_call('page.p_create_page_validation'),
         export.write_param('p_id',l_rec.id::varchar,false),
         export.write_param('p_id_page',l_rec.id_page::varchar),
         export.write_param('p_id_region',l_rec.id_region::varchar),
         export.write_param('p_validation_name',l_rec.validation_name),
         export.write_param('p_validation_sequence',l_rec.validation_sequence),
         export.write_param('p_validation_first',l_rec.validation_first),
         export.write_param('p_validation_first_input',l_rec.validation_first_input),
         export.write_param('p_validation_second',l_rec.validation_second),
         export.write_param('p_validation_second_input',l_rec.validation_second_input),
         export.write_param('p_validation_type',l_rec.validation_type),
         export.write_param('p_associated_item',l_rec.associated_item::varchar),
         export.write_param('p_associated_column',l_rec.associated_column::varchar),
         export.write_param('p_error_message',l_rec.error_message),
         export.write_param('p_condition_type',l_rec.condition_type),
         export.write_param('p_condition_first',l_rec.condition_first),
         export.write_param('p_condition_first_input',l_rec.condition_first_input),
         export.write_param('p_condition_second',l_rec.condition_second),
         export.write_param('p_condition_second_input',l_rec.condition_second_input),
         export.write_param('p_condition_scope',l_rec.condition_scope),
         export.write_param('p_id_source',l_rec.id_source),
         export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_page_validation(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_region(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_region(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from region.t_regions r where r.id = p_id;
  l_script := concat(
         export.write_perform('region.f_create_region'),
         export.write_param('p_id',l_rec.id::varchar,false),
         export.write_param('p_id_page',l_rec.id_page::varchar),
         export.write_param('p_id_parent',l_rec.id_parent::varchar),
         export.write_param('p_position',l_rec.position),
         export.write_param('p_seq',l_rec.seq),
         export.write_param('p_static_id',l_rec.static_id),
         export.write_param('p_title',l_rec.title),
         export.write_param('p_toggle',l_rec.toggle),
         export.write_param('p_active',l_rec.active),
         export.write_param('p_comp_type',l_rec.comp_type),
         export.write_param('p_condition_type',l_rec.condition_type),
         export.write_param('p_condition_first',l_rec.condition_first),
         export.write_param('p_condition_first_input',l_rec.condition_first_input),
         export.write_param('p_condition_second',l_rec.condition_second),
         export.write_param('p_condition_second_input',l_rec.condition_second_input),
         export.write_param('p_col_span',l_rec.col_span),
         export.write_param('p_source_type',l_rec.source_type),
         export.write_param('p_source_text',l_rec.source_text),
         export.write_param('p_source_input',l_rec.source_input),
         export.write_param('p_id_list',l_rec.id_list),
         export.write_param('p_class',l_rec.class),
         export.write_param('p_component_classes',l_rec.component_classes),
         export.write_param('p_show_header',l_rec.show_header),
         export.write_param('p_start_new_row',l_rec.start_new_row),
         export.write_param('p_settings',l_rec.settings::varchar),
         export.write_param('p_id_source',l_rec.id_source),
         export.write_param('p_generic_columns',l_rec.generic_columns),
         export.write_param('p_generic_cols_count',l_rec.generic_cols_count),
         export.write_param('p_store_state',l_rec.store_state),
         export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_region(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_report(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_report(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_report r where r.id = p_id;
  l_script := concat(
         export.write_call('cmp.p_create_report'),
         export.write_param('p_id',l_rec.id::varchar,false),
         export.write_param('p_id_page',l_rec.id_page::varchar),
         export.write_param('p_enable_search',l_rec.enable_search),
         export.write_param('p_enable_heading',l_rec.enable_heading),
         export.write_param('p_enable_pagination',l_rec.enable_pagination),
         export.write_param('p_row_limit',l_rec.row_limit),
         export.write_param('p_appearance',l_rec.appearance),
         export.write_param('p_no_data_message',l_rec.no_data_message),
         export.write_param('p_enable_actions',l_rec.enable_actions),
         export.write_param('p_stripes',l_rec.stripes),
         export.write_param('p_hover',l_rec.hover),
         export.write_param('p_cell_padding',l_rec.cell_padding),
         export.write_param('p_row_border',l_rec.row_border),
         export.write_param('p_head_wrap',l_rec.head_wrap),
         export.write_param('p_cell_wrap',l_rec.cell_wrap),
         export.write_param('p_enable_download',l_rec.enable_download),
         export.write_param('p_csv_separator',l_rec.csv_separator),
         export.write_param('p_download_name',l_rec.download_name),
         export.write_param('p_csv_encoding',l_rec.csv_encoding),
         export.write_param('p_download_formats',l_rec.download_formats),
         export.write_param('p_enable_save_report',l_rec.enable_save_report),
         export.write_param('p_enable_save_public_report',l_rec.enable_save_public_report),
         export.write_param('p_save_public_auth',l_rec.save_public_auth),
         export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_report(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_report_column(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_report_column(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_report_columns r where r.id = p_id;
  l_script := concat(
          export.write_call('cmp.p_create_report_column'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_region',l_rec.id_region::varchar),
          export.write_param('p_query_column_id',l_rec.query_column_id),
          export.write_param('p_column_alias',l_rec.column_alias),
          export.write_param('p_column_display_seq',l_rec.column_display_seq),
          export.write_param('p_column_heading',l_rec.column_heading),
          export.write_param('p_column_type',l_rec.column_type),
          export.write_param('p_column_link',l_rec.column_link),
          export.write_param('p_column_icon',l_rec.column_icon),
          export.write_param('p_sortable',l_rec.sortable),
          export.write_param('p_searchable',l_rec.searchable),
          export.write_param('p_align',l_rec.align),
          export.write_param('p_format_mask',l_rec.format_mask),
          export.write_param('p_column_width',l_rec.column_width),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_condition_first',l_rec.condition_first),
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),
          export.write_param('p_condition_second_input',l_rec.condition_second_input),
          export.write_param('p_column_formating',l_rec.column_formating),
          export.write_param('p_associated_item',l_rec.associated_item),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_generic',l_rec.generic),          
          export.write_param('p_data_type',l_rec.data_type),  
          export.write_param('p_link_target',l_rec.link_target),  
          export.write_param('p_link_title',l_rec.link_title),  
          export.write_param('p_link_class',l_rec.link_class),  
          export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_report_column(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_report_condition(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_report_condition(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_report_conditions r where r.id = p_id;
  l_script := concat(
          export.write_call('cmp.p_insert_report_condition'),
          export.write_param('p_id_page',l_rec.id_page::varchar,false),
          export.write_param('p_id_region',l_rec.id_region::varchar),
          export.write_param('p_id_report',l_rec.id_report::varchar),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_operator',l_rec.operator),
          export.write_param('p_id',l_rec.id::varchar),
          export.write_param('p_name',l_rec.name),
          export.write_param('p_column_name',l_rec.column_name),
          export.write_param('p_value1',l_rec.value1),
          export.write_param('p_highlight_type',l_rec.highlight_type),
          export.write_param('p_highlight_seq',l_rec.highlight_seq),
          export.write_param('p_bg_color',l_rec.bg_color),
          export.write_param('p_font_color',l_rec.font_color),
          export.write_param('p_condition_sql',l_rec.condition_sql),
          export.write_param('p_active',l_rec.active),
          export.write_param('p_value2',l_rec.value2),
          export.write_call_end()
         );

  return l_script;
END;
$$;


ALTER FUNCTION export.create_report_condition(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_rest_call(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_rest_call(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from page.t_rest_calls c where c.id = p_id;
  l_script := concat(
          export.write_call('page.p_create_rest_call'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_id_source',l_rec.id_source),
          export.write_param('p_rest_seq',l_rec.rest_seq),
          export.write_param('p_rest_name',l_rec.rest_name),
          export.write_param('p_rest_type',l_rec.rest_type),
          export.write_param('p_url_address',l_rec.url_address),
          export.write_param('p_http_method',l_rec.http_method),
          export.write_param('p_http_headers',l_rec.http_headers::varchar),
          export.write_param('p_query_params',l_rec.query_params::varchar),
          export.write_param('p_payload_type',l_rec.payload_type),
          export.write_param('p_payload_params',l_rec.payload_params::varchar),
          export.write_param('p_payload_source',l_rec.payload_source),
          export.write_param('p_payload_source_input',l_rec.payload_source_input::varchar),
          export.write_param('p_resp_type',l_rec.resp_type),
          export.write_param('p_resp_params',l_rec.resp_params::varchar),
          export.write_param('p_resp_source',l_rec.resp_source),
          export.write_param('p_resp_source_input',l_rec.resp_source_input::varchar),
          export.write_param('p_resp_output',l_rec.resp_output),
          export.write_param('p_request_name',l_rec.request_name),
          export.write_param('p_success_message',l_rec.success_message),
          export.write_param('p_error_message',l_rec.error_message),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_condition_first',l_rec.condition_first),
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),
          export.write_param('p_condition_second_input',l_rec.condition_second_input),
          export.write_param('p_accept_modal',l_rec.accept_modal),
          export.write_param('p_commit_tx',l_rec.commit_tx),
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_rest_call(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_saved_report(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_saved_report(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_saved_reports r where r.id = p_id;
  l_script := concat(
          export.write_call('cmp.p_insert_saved_report'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_id_region',l_rec.id_region::varchar),
          export.write_param('p_app_user',l_rec.app_user),
          export.write_param('p_report_seq',l_rec.report_seq),
          export.write_param('p_is_private',l_rec.is_private),
          export.write_param('p_is_default',l_rec.is_default),
          export.write_param('p_report_name',l_rec.report_name),
          export.write_param('p_sort_column',l_rec.sort_column),
          export.write_param('p_sort_order',l_rec.sort_order),
          export.write_param('p_pagination_row',l_rec.pagination_row),
          export.write_param('p_id_base',l_rec.id_base::varchar),
          export.write_param('p_report_columns',l_rec.report_columns),
          export.write_param('p_id_session',l_rec.id_session),          
          export.write_call_end()
         );
  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_saved_report(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_table(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_table(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_tables r where r.id = p_id;
  l_script := concat(
         export.write_call('cmp.p_create_table'),
         export.write_param('p_id',l_rec.id::varchar,false),
         export.write_param('p_id_page',l_rec.id_page::varchar),
         export.write_param('p_enable_heading',l_rec.enable_heading),
         export.write_param('p_enable_pagination',l_rec.enable_pagination),
         export.write_param('p_row_limit',l_rec.row_limit),
         export.write_param('p_appearance',l_rec.appearance),
         export.write_param('p_no_data_message',l_rec.no_data_message),
         export.write_param('p_stripes',l_rec.stripes),
         export.write_param('p_hover',l_rec.hover),
         export.write_param('p_cell_padding',l_rec.cell_padding),
         export.write_param('p_row_border',l_rec.row_border),
         export.write_param('p_head_wrap',l_rec.head_wrap),
         export.write_param('p_cell_wrap',l_rec.cell_wrap),
         export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_table(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_table_column(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_table_column(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_table_columns r where r.id = p_id;
  l_script := concat(
          export.write_call('cmp.p_create_table_column'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_region',l_rec.id_region::varchar),
          export.write_param('p_query_column_id',l_rec.query_column_id),
          export.write_param('p_column_alias',l_rec.column_alias),
          export.write_param('p_column_display_seq',l_rec.column_display_seq),
          export.write_param('p_column_heading',l_rec.column_heading),
          export.write_param('p_column_type',l_rec.column_type),
          export.write_param('p_column_link',l_rec.column_link),
          export.write_param('p_column_icon',l_rec.column_icon),
          export.write_param('p_sortable',l_rec.sortable),
          export.write_param('p_align',l_rec.align),
          export.write_param('p_format_mask',l_rec.format_mask),
          export.write_param('p_column_width',l_rec.column_width),
          export.write_param('p_condition_type',l_rec.condition_type),
          export.write_param('p_condition_first',l_rec.condition_first),
          export.write_param('p_condition_first_input',l_rec.condition_first_input),
          export.write_param('p_condition_second',l_rec.condition_second),
          export.write_param('p_condition_second_input',l_rec.condition_second_input),
          export.write_param('p_column_formating',l_rec.column_formating),
          export.write_param('p_associated_item',l_rec.associated_item),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_generic',l_rec.generic),          
          export.write_param('p_link_target',l_rec.link_target),  
          export.write_param('p_link_title',l_rec.link_title),  
          export.write_param('p_link_class',l_rec.link_class),  
          export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_table_column(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_tiles(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_tiles(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN
 select * into strict l_rec from cmp.t_tiles r where r.id = p_id;
  l_script := concat(
          export.write_call('cmp.p_create_tiles'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_theme',l_rec.theme),
          export.write_param('p_columns',l_rec.columns),
          export.write_param('p_view',l_rec.view),
          export.write_param('p_align',l_rec.align),
          export.write_param('p_icon_contrast',l_rec.icon_contrast),
          export.write_param('p_title_column',l_rec.title_column),
          export.write_param('p_text_column',l_rec.text_column),
          export.write_param('p_desc_column',l_rec.desc_column),
          export.write_param('p_icon_column',l_rec.icon_column),
          export.write_param('p_color_column',l_rec.color_column),
          export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_tiles(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_tree(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_tree(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_tree r where r.id = p_id;
  l_script := concat(
          export.write_call('cmp.p_create_tree'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_pkey_col',l_rec.pkey_col),
          export.write_param('p_fkey_col',l_rec.fkey_col),
          export.write_param('p_label_col',l_rec.label_col),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_link',l_rec.link),
          export.write_param('p_link_column',l_rec.link_column),
          export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_tree(p_id uuid) OWNER TO xrad_user;

--
-- Name: create_wizard(uuid); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.create_wizard(p_id uuid) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_script text;
  l_rec    record;
BEGIN  
  select * into strict l_rec from cmp.t_wizard r where r.id = p_id;
  l_script := concat(
          export.write_call('cmp.p_create_wizard'),
          export.write_param('p_id',l_rec.id::varchar,false),
          export.write_param('p_id_page',l_rec.id_page::varchar),
          export.write_param('p_clickable',l_rec.clickable),
          export.write_param('p_label_display',l_rec.label_display),
          export.write_param('p_orientation',l_rec.orientation),
          export.write_call_end()
         );

  
  return l_script;
END;
$$;


ALTER FUNCTION export.create_wizard(p_id uuid) OWNER TO xrad_user;

--
-- Name: page(uuid, boolean); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.page(p_id uuid, p_pl_block boolean DEFAULT true) RETURNS text
    LANGUAGE plpgsql
    AS $_$
DECLARE
  l_script text := '';
  l_rec    record;
  l_sub    record;
BEGIN
  --PAGE CREATEION
  if p_pl_block then
    l_script := 'do'||CHR(10)||'$page_exp$'||CHR(10);
    l_script := l_script||'BEGIN'||CHR(10);
  end if;
  l_script := l_script||'perform set_config(''xrad.export'',''true'',true);'||CHR(10);
  l_script := l_script||'call page.p_delete_page('''||p_id||''');'||CHR(10);
  l_script := l_script||export.create_page(p_id); 
  
  --REGION CREATION
  for l_rec in
   select r.id, r.comp_type from region.t_regions r where r.id_page = p_id
  loop
  	l_script := l_script||chr(10)||export.create_region(l_rec.id);
    
    if l_rec.comp_type = 'REPORT' then    
      l_script := l_script||chr(10)||export.create_report(l_rec.id);      
      for l_sub in 
        select c.id from cmp.t_report_columns c where c.id_region = l_rec.id
      loop
        l_script := l_script||chr(10)||export.create_report_column(l_sub.id);
      end loop;        
      
    elsif l_rec.comp_type = 'TABLE' then    
      l_script := l_script||chr(10)||export.create_table(l_rec.id);      
      for l_sub in 
        select c.id from cmp.t_table_columns c where c.id_region = l_rec.id
      loop
        l_script := l_script||chr(10)||export.create_table_column(l_sub.id);
      end loop;                 
      
    elsif l_rec.comp_type = 'CHART' then    
      l_script := l_script||chr(10)||export.create_chart(l_rec.id);      
      for l_sub in 
        select s.id_series from cmp.t_chart_series s where s.id_region = l_rec.id
      loop
        l_script := l_script||chr(10)||export.create_chart_series(l_sub.id_series);
      end loop;      
      
    elseif l_rec.comp_type = 'TREE' then      
      l_script := l_script||chr(10)||export.create_tree(l_rec.id);    
      
    elseif l_rec.comp_type = 'CARDS' then  	      
      l_script := l_script||chr(10)||export.create_card(l_rec.id);      
      
    elseif l_rec.comp_type = 'TILES' then  	      
      l_script := l_script||chr(10)||export.create_tiles(l_rec.id);        
      
    elseif l_rec.comp_type = 'WIZARD' then        
      l_script := l_script||chr(10)||export.create_wizard(l_rec.id);    
    
    elseif l_rec.comp_type = 'CALENDAR' then        
      l_script := l_script||chr(10)||export.create_calendar(l_rec.id);    
    
    elseif l_rec.comp_type = 'CHAT' then                
      l_script := l_script||chr(10)||export.create_chat(l_rec.id);
      
    elseif l_rec.comp_type = 'DATA_GRID' then                
      l_script := l_script||chr(10)||export.create_data_grid(l_rec.id);
      for l_sub in
        select c.id from dg.t_dg_columns c where c.id_region = l_rec.id
      loop
      	l_script := l_script||chr(10)||export.create_dg_column(l_sub.id);
      end loop;  
      
    end if;        
  end loop;
  
  --REPORT TEMPLATES
  for l_rec in 
    select r.id from cmp.t_saved_reports r where r.id_page = p_id and r.id_base is null and r.id_session is null
  loop
  	l_script := l_script||chr(10)||export.create_saved_report(l_rec.id);
    
    for l_sub in 
      select c.id from cmp.t_report_conditions c where c.id_report = l_rec.id
    loop
    	l_script := l_script||chr(10)||export.create_report_condition(l_sub.id);
    end loop;
  end loop;
  
  --DATA_GRID REPORTS
  for l_rec in
    select r.id from dg.t_dg_reports r where r.id_session is null 
    and r.report_type in ('PRIMARY','PRIVATE') and r.id_page = p_id
  loop
  	l_script := l_script||chr(10)||export.create_dg_report(l_rec.id);
    
    for l_sub in
      select c.id from dg.t_dg_report_columns c where c.id_report = l_rec.id
    loop
    	l_script := l_script||chr(10)||export.create_dg_report_column(l_sub.id);
    end loop;
    
    for l_sub in
      select f.id from dg.t_dg_report_filters f where f.id_report = l_rec.id
    loop
    	l_script := l_script||chr(10)||export.create_dg_report_filter(l_sub.id);
    end loop;
    
    for l_sub in
      select h.id from dg.t_dg_report_highlights h where h.id_report = l_rec.id
    loop
    	l_script := l_script||chr(10)||export.create_dg_report_highlight(l_sub.id);
    end loop;
  end loop;
  
  --PAGE ITEMS
  for l_rec in 
    select i.id from item.t_page_items i where i.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_page_item(l_rec.id);
  end loop;
  
  --BUTTONS
  for l_rec in 
    select b.id from button.t_buttons b where b.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_button(l_rec.id);
  end loop;
  
  --BRANCHES
  for l_rec in 
    select b.id from page.t_page_branches b where b.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_page_branch(l_rec.id);
  end loop;
  
  --DOWNLOADS
  for l_rec in 
    select d.id from page.t_page_downloads d where d.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_page_download(l_rec.id);
  end loop;
  
  --VALIDATIONS
  for l_rec in 
    select v.id from page.t_page_validations v where v.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_page_validation(l_rec.id);
  end loop;
  
  --PROCESSING  
  for l_rec in 
    select p.id from page.t_page_processing p where p.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_page_processing(l_rec.id);
  end loop;
  
  --REST
  for l_rec in 
    select p.id from page.t_rest_calls p where p.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_rest_call(l_rec.id);
  end loop;
  
  --DATA_GRID PROCESSING
  for l_rec in 
    select p.id from dg.t_dg_processing p where p.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_dg_process(l_rec.id);
  end loop;
    
  --DA EVENTS
  for l_rec in 
    select e.id from da.t_events e where e.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_da_event(l_rec.id);
  end loop;
  
  --DA ACTIONS
  for l_rec in 
    select a.id from da.t_actions a where a.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_da_action(l_rec.id);
  end loop;
  
    --AUTHENTICATIONS
  for l_rec in
    select a.id from app.t_authentications a where a.id_page = p_id
  loop
    l_script := l_script||chr(10)||export.create_auth(l_rec.id);
  end loop;
  
  --ADD TO FOLDER
  l_script := l_script||chr(10)||export.add_page_to_folder(p_id);
  
  --END EXPORT
  if p_pl_block then
    l_script := l_script||chr(10)||'END;'||chr(10)||'$page_exp$';
  end if;  
    
  return l_script;
END;
$_$;


ALTER FUNCTION export.page(p_id uuid, p_pl_block boolean) OWNER TO xrad_user;

--
-- Name: write_call(character varying); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.write_call(p_proc_name character varying) RETURNS text
    LANGUAGE plpgsql
    AS $$
begin  
  return 'call '||p_proc_name||'(';
END;
$$;


ALTER FUNCTION export.write_call(p_proc_name character varying) OWNER TO xrad_user;

--
-- Name: write_call_end(); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.write_call_end() RETURNS text
    LANGUAGE plpgsql
    AS $$
BEGIN
  return chr(10)||');';
END;
$$;


ALTER FUNCTION export.write_call_end() OWNER TO xrad_user;

--
-- Name: write_param(character varying, integer[], boolean); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.write_param(p_param character varying, p_value integer[], p_comma boolean DEFAULT true) RETURNS text
    LANGUAGE plpgsql
    AS $$
BEGIN  
  if p_value is null then
    return '';
  end if;
  
  return chr(10)||case when p_comma then ',' else '' end ||p_param||' => ''{'||array_to_string(p_value,',')||'}''';  
END;
$$;


ALTER FUNCTION export.write_param(p_param character varying, p_value integer[], p_comma boolean) OWNER TO xrad_user;

--
-- Name: write_param(character varying, character varying[], boolean); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.write_param(p_param character varying, p_value character varying[], p_comma boolean DEFAULT true) RETURNS text
    LANGUAGE plpgsql
    AS $$
BEGIN  
  if p_value is null then
    return '';
  end if;
  
  return chr(10)||case when p_comma then ',' else '' end ||p_param||' => ''{'||array_to_string(p_value,',')||'}''';  
END;
$$;


ALTER FUNCTION export.write_param(p_param character varying, p_value character varying[], p_comma boolean) OWNER TO xrad_user;

--
-- Name: write_param(character varying, boolean, boolean); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.write_param(p_param character varying, p_value boolean, p_comma boolean DEFAULT true) RETURNS text
    LANGUAGE plpgsql
    AS $$
BEGIN  
  if p_value is null then
    return '';
  end if;
  
  return chr(10)||case when p_comma then ',' else '' end ||p_param||' => '||p_value::varchar;  
END;
$$;


ALTER FUNCTION export.write_param(p_param character varying, p_value boolean, p_comma boolean) OWNER TO xrad_user;

--
-- Name: write_param(character varying, bigint, boolean); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.write_param(p_param character varying, p_value bigint, p_comma boolean DEFAULT true) RETURNS text
    LANGUAGE plpgsql
    AS $$
BEGIN  
  if p_value is null then
    return '';
  end if;
  
  return chr(10)||case when p_comma then ',' else '' end ||p_param||' => '||p_value;  
END;
$$;


ALTER FUNCTION export.write_param(p_param character varying, p_value bigint, p_comma boolean) OWNER TO xrad_user;

--
-- Name: write_param(character varying, timestamp without time zone, boolean); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.write_param(p_param character varying, p_value timestamp without time zone, p_comma boolean DEFAULT true) RETURNS text
    LANGUAGE plpgsql
    AS $$
BEGIN  
  if p_value is null then
    return '';
  end if;
  
  return chr(10)||case when p_comma then ',' else '' end ||p_param||' => '||
         'to_timestamp('''||to_char(p_value,'dd.mm.yyyy hh24:mi:ss')||''', ''dd.mm.yyyy hh24:mi:ss'')::timestamp';  
END;
$$;


ALTER FUNCTION export.write_param(p_param character varying, p_value timestamp without time zone, p_comma boolean) OWNER TO xrad_user;

--
-- Name: write_param(character varying, character varying, boolean); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.write_param(p_param character varying, p_value character varying, p_comma boolean DEFAULT true) RETURNS text
    LANGUAGE plpgsql
    AS $_$
BEGIN  
  if p_value is null then
    return '';
  end if;
  
  return chr(10)||case when p_comma then ',' else '' end ||
  		p_param||' => '''||REPLACE(p_value,$$'$$,$$''$$)||'''';  
END;
$_$;


ALTER FUNCTION export.write_param(p_param character varying, p_value character varying, p_comma boolean) OWNER TO xrad_user;

--
-- Name: write_param_numeric(character varying, numeric, boolean); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.write_param_numeric(p_param character varying, p_value numeric, p_comma boolean DEFAULT true) RETURNS text
    LANGUAGE plpgsql
    AS $$
BEGIN  
  if p_value is null then
    return '';
  end if;
  
  return chr(10)||case when p_comma then ',' else '' end ||p_param||' => '||p_value;  
END;
$$;


ALTER FUNCTION export.write_param_numeric(p_param character varying, p_value numeric, p_comma boolean) OWNER TO xrad_user;

--
-- Name: write_perform(character varying); Type: FUNCTION; Schema: export; Owner: xrad_user
--

CREATE FUNCTION export.write_perform(p_func_name character varying) RETURNS text
    LANGUAGE plpgsql
    AS $$
begin  
  return 'perform '||p_func_name||'(';
END;
$$;


ALTER FUNCTION export.write_perform(p_func_name character varying) OWNER TO xrad_user;

--
-- Name: f_create_page_item(uuid, character varying, character varying, integer, integer, boolean, uuid, uuid, text, text, boolean, text, character varying[], boolean, character varying, text, character varying[], character varying, text, character varying[], text, character varying[], integer, character varying, json, integer, character varying, text, character varying[], text, character varying[], character varying, integer[], character varying, character, character varying); Type: FUNCTION; Schema: item; Owner: xrad_user
--

CREATE FUNCTION item.f_create_page_item(p_id_page uuid, p_name character varying, p_type character varying, p_id_source integer, p_col_span integer DEFAULT 0, p_start_new_row boolean DEFAULT false, p_id uuid DEFAULT NULL::uuid, p_id_region uuid DEFAULT NULL::uuid, p_label text DEFAULT NULL::text, p_placeholder text DEFAULT NULL::text, p_required boolean DEFAULT NULL::boolean, p_lov text DEFAULT NULL::text, p_lov_input character varying[] DEFAULT NULL::character varying[], p_is_temp boolean DEFAULT NULL::boolean, p_default_value_type character varying DEFAULT NULL::character varying, p_default_value text DEFAULT NULL::text, p_default_input character varying[] DEFAULT NULL::character varying[], p_condition_type character varying DEFAULT NULL::character varying, p_condition_first text DEFAULT NULL::text, p_condition_first_input character varying[] DEFAULT NULL::character varying[], p_condition_second text DEFAULT NULL::text, p_condition_second_input character varying[] DEFAULT NULL::character varying[], p_seq integer DEFAULT NULL::integer, p_mask character varying DEFAULT NULL::character varying, p_js_settings json DEFAULT NULL::json, p_max_length integer DEFAULT NULL::integer, p_read_only_type character varying DEFAULT NULL::character varying, p_read_only_first text DEFAULT NULL::text, p_read_only_first_input character varying[] DEFAULT NULL::character varying[], p_read_only_second text DEFAULT NULL::text, p_read_only_second_input character varying[] DEFAULT NULL::character varying[], p_created_by character varying DEFAULT NULL::character varying, p_upload_sources integer[] DEFAULT NULL::integer[], p_tooltip character varying DEFAULT NULL::character varying, p_protection_level character DEFAULT 'N'::bpchar, p_trim_spaces character varying DEFAULT NULL::character varying) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO item.t_page_items
    (id, id_page, id_region, NAME, TYPE, label, placeholder, required, lov, lov_input, 
    is_temp, default_value_type, default_value, default_input, condition_type, condition_first,
    condition_first_input, condition_second, condition_second_input, col_span, seq, mask,
    js_settings, max_length, start_new_row, read_only_type, read_only_first, 
    read_only_first_input, read_only_second, read_only_second_input,created_by,created_on,
    last_updated_by,last_updated_on,id_source,upload_sources,tooltip,protection_level,
    trim_spaces)
  VALUES 
   (l_id, p_id_page, p_id_region, p_name, p_type, p_label, p_placeholder, p_required, p_lov,
    p_lov_input, p_is_temp, p_default_value_type, p_default_value, p_default_input, 
    p_condition_type, p_condition_first, p_condition_first_input, p_condition_second, 
    p_condition_second_input, p_col_span, p_seq, p_mask, p_js_settings, p_max_length, 
    p_start_new_row, p_read_only_type, p_read_only_first, p_read_only_first_input,
    p_read_only_second, p_read_only_second_input,p_created_by,current_timestamp,
    p_created_by,current_timestamp,p_id_source,p_upload_sources,p_tooltip,p_protection_level,
    p_trim_spaces);
  RETURN l_id;
END;
$$;


ALTER FUNCTION item.f_create_page_item(p_id_page uuid, p_name character varying, p_type character varying, p_id_source integer, p_col_span integer, p_start_new_row boolean, p_id uuid, p_id_region uuid, p_label text, p_placeholder text, p_required boolean, p_lov text, p_lov_input character varying[], p_is_temp boolean, p_default_value_type character varying, p_default_value text, p_default_input character varying[], p_condition_type character varying, p_condition_first text, p_condition_first_input character varying[], p_condition_second text, p_condition_second_input character varying[], p_seq integer, p_mask character varying, p_js_settings json, p_max_length integer, p_read_only_type character varying, p_read_only_first text, p_read_only_first_input character varying[], p_read_only_second text, p_read_only_second_input character varying[], p_created_by character varying, p_upload_sources integer[], p_tooltip character varying, p_protection_level character, p_trim_spaces character varying) OWNER TO xrad_user;

--
-- Name: p_create_global_item(character varying, boolean, text, uuid, character, character varying); Type: PROCEDURE; Schema: item; Owner: xrad_user
--

CREATE PROCEDURE item.p_create_global_item(IN p_item_name character varying, IN p_is_temp boolean, IN p_commentary text DEFAULT NULL::text, IN p_id uuid DEFAULT NULL::uuid, IN p_protection_level character DEFAULT 'N'::bpchar, IN p_created_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id   uuid := coalesce(p_id,uuid_generate_v4());
  l_export boolean := coalesce(nullif(current_setting('xrad.export',true),'')::BOOLEAN,false);
BEGIN
  if l_export then
    delete from item.t_global_items i where i.id = p_id;
  end if;
    
  INSERT INTO item.t_global_items
		(item_name,is_temp, commentary, id, protection_level,created_by,created_on)
	VALUES 
    (p_item_name,p_is_temp,p_commentary,l_id,p_protection_level,p_created_by,current_timestamp);
END;
$$;


ALTER PROCEDURE item.p_create_global_item(IN p_item_name character varying, IN p_is_temp boolean, IN p_commentary text, IN p_id uuid, IN p_protection_level character, IN p_created_by character varying) OWNER TO xrad_user;

--
-- Name: f_create_list(character varying, character varying, integer, bigint, text, character varying[], boolean, character varying); Type: FUNCTION; Schema: list; Owner: xrad_user
--

CREATE FUNCTION list.f_create_list(p_name character varying, p_list_type character varying, p_id_source integer, p_id bigint DEFAULT NULL::bigint, p_list_query text DEFAULT NULL::text, p_list_input character varying[] DEFAULT NULL::character varying[], p_breadcrumb boolean DEFAULT false, p_created_by character varying DEFAULT NULL::character varying) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
declare 
 l_id bigint;
 l_last bigint;
 l_export boolean := coalesce(nullif(current_setting('xrad.export',true),'')::BOOLEAN,false);
begin

 if l_export then
   delete from list.t_list_items i where i.id_list = p_id;
   delete from list.t_lists l where l.id = p_id;
 end if;

 if p_id is not null then
    l_id := p_id;
    select last_value into l_last from list.t_app_lists_id_seq;
    if l_last <= p_id then
    	perform setval('list.t_app_lists_id_seq', p_id+1);
    end if;
  else
  	l_id := nextval('list.t_app_lists_id_seq');
 end if;
  
 insert into list.t_lists
  (id,name,list_type,list_query,list_input,breadcrumb,id_source,created_by,created_on)
 VALUES 
  (l_id,p_name,p_list_type,p_list_query,p_list_input,p_breadcrumb,p_id_source,
   p_created_by,current_timestamp);

return l_id;

end;
$$;


ALTER FUNCTION list.f_create_list(p_name character varying, p_list_type character varying, p_id_source integer, p_id bigint, p_list_query text, p_list_input character varying[], p_breadcrumb boolean, p_created_by character varying) OWNER TO xrad_user;

--
-- Name: get_breadcrumb(bigint, integer, character varying); Type: FUNCTION; Schema: list; Owner: xrad_user
--

CREATE FUNCTION list.get_breadcrumb(p_id_list bigint, p_page_num integer, p_selector character varying) RETURNS TABLE(id bigint, id_parent bigint, name character varying, target text, flg_current boolean, condition_type character varying, condition_first text, condition_first_input character varying[], condition_second text, condition_second_input character varying[])
    LANGUAGE plpgsql
    AS $$
BEGIN
  RETURN query
  WITH RECURSIVE BRC AS
    (
  SELECT i.id,
         i.id_parent,
         i.name,
         i.target,
         TRUE flg_current,
         1 as level,
         i.condition_type,
         i.condition_first,
         i.condition_first_input,
         i.condition_second,
         i.condition_second_input
  FROM list.t_list_items i
  WHERE i.target_page = p_page_num
  and   i.id_list = p_id_list
  UNION ALL
  SELECT i.id,
         i.id_parent,
         i.name,
         i.target,
         FALSE,
         brc.level +1,
         i.condition_type,
         i.condition_first,
         i.condition_first_input,
         i.condition_second,
         i.condition_second_input 
  FROM list.t_list_items i,
       BRC
  WHERE i.id = BRC.id_parent)
  SELECT b.id,
         b.id_parent,
         b.name,
         utils.f_get_link(b.target,p_selector) target,
         b.flg_current,
         b.condition_type,
         b.condition_first,
         b.condition_first_input,
         b.condition_second,
         b.condition_second_input         
  FROM BRC b
  order by b.level desc ;
END;
$$;


ALTER FUNCTION list.get_breadcrumb(p_id_list bigint, p_page_num integer, p_selector character varying) OWNER TO xrad_user;

--
-- Name: get_list(bigint, integer, character varying); Type: FUNCTION; Schema: list; Owner: xrad_user
--

CREATE FUNCTION list.get_list(p_id_list bigint, p_page_num integer, p_selector character varying) RETURNS TABLE(id bigint, id_parent bigint, name character varying, target text, icon character varying, display_sequence integer, condition_type character varying, condition_first text, condition_first_input character varying[], condition_second text, condition_second_input character varying[], attribute_01 text, attribute_02 text, current boolean, separated boolean, id_source integer, tooltip text)
    LANGUAGE plpgsql
    AS $$
BEGIN
  RETURN QUERY
  WITH RECURSIVE TREE AS
    (
  SELECT li.id,
         li.id_parent,
         li.name,
         li.target,
         li.icon,
         li.display_sequence,
         li.condition_type,
         li.condition_first,
         li.condition_first_input,
         li.condition_second,
         li.condition_second_input,
         li.attribute_01,
         li.attribute_02,
         li.current_for_pages,
         li.separated,
         li.id_source,
         li.tooltip         
  FROM list.T_LIST_ITEMS LI
  WHERE li.id_list = p_id_list
    AND li.id_parent IS NULL
  UNION ALL
  SELECT l.id,
         l.id_parent,
         l.name,
         l.target,
         l.icon,
         l.display_sequence,
         l.condition_type,
         l.condition_first,
         l.condition_first_input,
         l.condition_second,
         l.condition_second_input,
         l.attribute_01,
         l.attribute_02,
         l.current_for_pages,
         l.separated,
         l.id_source,
         l.tooltip         
  FROM list.T_LIST_ITEMS L
  JOIN TREE ON L.ID_PARENT = TREE.ID and l.id_list = p_id_list)
  SELECT t.id,
         t.id_parent,
         t.name,
         utils.f_get_link(t.target,p_selector) target,
         t.icon,
         t.display_sequence,         
         t.condition_type,
         t.condition_first,
         t.condition_first_input,
         t.condition_second,
         t.condition_second_input,
         t.attribute_01,
         t.attribute_02,
         coalesce(p_page_num = any(t.current_for_pages),false),
         t.separated,
         t.id_source,
         t.tooltip
  FROM TREE t
  ORDER BY t.id_parent NULLS FIRST,t.display_sequence;
END;
$$;


ALTER FUNCTION list.get_list(p_id_list bigint, p_page_num integer, p_selector character varying) OWNER TO xrad_user;

--
-- Name: p_create_list_item(bigint, integer, bigint, character varying, character varying, character varying, integer, text, text, integer[], boolean, character varying, text, character varying[], text, character varying[], integer, bigint, text, character varying); Type: PROCEDURE; Schema: list; Owner: xrad_user
--

CREATE PROCEDURE list.p_create_list_item(IN p_id_list bigint, IN p_id_source integer, IN p_id_parent bigint DEFAULT NULL::bigint, IN p_name character varying DEFAULT NULL::character varying, IN p_target character varying DEFAULT NULL::character varying, IN p_icon character varying DEFAULT NULL::character varying, IN p_display_sequence integer DEFAULT NULL::integer, IN p_attribute_01 text DEFAULT NULL::text, IN p_attribute_02 text DEFAULT NULL::text, IN p_current_for_pages integer[] DEFAULT NULL::integer[], IN p_separated boolean DEFAULT false, IN p_condition_type character varying DEFAULT 'ALWAYS'::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_target_page integer DEFAULT NULL::integer, IN p_id bigint DEFAULT NULL::bigint, IN p_tooltip text DEFAULT NULL::text, IN p_created_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
declare
  l_id bigint;
  l_last bigint;
  l_export boolean := coalesce(nullif(current_setting('xrad.export',true),'')::BOOLEAN,false);
begin
  if l_export then
   delete from list.t_list_items i where i.id = p_id;
  end if;
 
  if p_id is not null then
    l_id := p_id;
    select last_value into l_last from list.t_app_list_items_id_seq;
    if l_last <= p_id then
    	perform setval('list.t_app_list_items_id_seq', p_id+1);
    end if;
  else
  	l_id := nextval('list.t_app_list_items_id_seq');
  end if;
  
insert into list.t_list_items
  (id,id_list,id_parent,name,target,icon,condition_type,condition_first,
   display_sequence,condition_second,condition_first_input,condition_second_input,
   attribute_01,attribute_02,current_for_pages,separated,target_page,id_source,tooltip,
   created_by, created_on)
VALUES 
  (l_id,p_id_list,p_id_parent,p_name,p_target,p_icon,p_condition_type,p_condition_first,
   p_display_sequence,p_condition_second,p_condition_first_input,p_condition_second_input,
   p_attribute_01,p_attribute_02,p_current_for_pages,p_separated,p_target_page,p_id_source,
   p_tooltip, p_created_by, current_timestamp);
end;
$$;


ALTER PROCEDURE list.p_create_list_item(IN p_id_list bigint, IN p_id_source integer, IN p_id_parent bigint, IN p_name character varying, IN p_target character varying, IN p_icon character varying, IN p_display_sequence integer, IN p_attribute_01 text, IN p_attribute_02 text, IN p_current_for_pages integer[], IN p_separated boolean, IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_target_page integer, IN p_id bigint, IN p_tooltip text, IN p_created_by character varying) OWNER TO xrad_user;

--
-- Name: p_delete_list(bigint); Type: PROCEDURE; Schema: list; Owner: xrad_user
--

CREATE PROCEDURE list.p_delete_list(IN p_id bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
  set constraints list.fk_id_list_parent deferred;
  
  delete from list.t_list_items i where i.id_list = p_id;
  delete from list.t_lists l where l.id = p_id;  
END;
$$;


ALTER PROCEDURE list.p_delete_list(IN p_id bigint) OWNER TO xrad_user;

--
-- Name: p_delete_list_item(bigint); Type: PROCEDURE; Schema: list; Owner: xrad_user
--

CREATE PROCEDURE list.p_delete_list_item(IN p_id bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
  delete from list.t_list_items i where i.id_parent = p_id;
  delete from list.t_list_items i where i.id = p_id;
END;
$$;


ALTER PROCEDURE list.p_delete_list_item(IN p_id bigint) OWNER TO xrad_user;

--
-- Name: p_save_list_item(bigint, integer, bigint, character varying, character varying, character varying, integer, text, text, integer[], character varying, text, character varying[], text, character varying[], boolean, integer, text, character varying); Type: PROCEDURE; Schema: list; Owner: xrad_user
--

CREATE PROCEDURE list.p_save_list_item(IN p_id bigint, IN p_id_source integer, IN p_id_parent bigint, IN p_name character varying, IN p_target character varying, IN p_icon character varying, IN p_display_sequence integer, IN p_attribute_01 text, IN p_attribute_02 text, IN p_current_for_pages integer[], IN p_condition_type character varying DEFAULT 'ALWAYS'::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_separated boolean DEFAULT false, IN p_target_page integer DEFAULT NULL::integer, IN p_tooltip text DEFAULT NULL::text, IN p_updated_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN  
  UPDATE 
  list.t_list_items 
SET 
  id_parent = p_id_parent,
  name = p_name,
  target = p_target,
  icon = p_icon,
  condition_type = p_condition_type,
  condition_first = p_condition_first,
  display_sequence = p_display_sequence,
  condition_second = p_condition_second,
  condition_first_input = p_condition_first_input,
  condition_second_input = p_condition_second_input,
  attribute_01 = p_attribute_01,
  attribute_02 = p_attribute_02,
  current_for_pages = p_current_for_pages,
  separated = p_separated,
  target_page = p_target_page,
  id_source = p_id_source,
  tooltip   = p_tooltip,
  last_updated_by = p_updated_by,
  last_updated_on = current_timestamp
WHERE 
  id = p_id;
end;
$$;


ALTER PROCEDURE list.p_save_list_item(IN p_id bigint, IN p_id_source integer, IN p_id_parent bigint, IN p_name character varying, IN p_target character varying, IN p_icon character varying, IN p_display_sequence integer, IN p_attribute_01 text, IN p_attribute_02 text, IN p_current_for_pages integer[], IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_separated boolean, IN p_target_page integer, IN p_tooltip text, IN p_updated_by character varying) OWNER TO xrad_user;

--
-- Name: p_update_list(bigint, character varying, integer, text, character varying[], character varying); Type: PROCEDURE; Schema: list; Owner: xrad_user
--

CREATE PROCEDURE list.p_update_list(IN p_id bigint, IN p_name character varying, IN p_id_source integer, IN p_list_query text DEFAULT NULL::text, IN p_list_input character varying[] DEFAULT NULL::character varying[], IN p_updated_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
begin
	update list.t_lists s 
     set "name" = p_name,
     		 list_query = p_list_query,
         list_input = p_list_input,
         id_source  = p_id_source,
         last_updated_by = p_updated_by,
         last_updated_on = CURRENT_TIMESTAMP
  where  s.id = p_id;
end;
$$;


ALTER PROCEDURE list.p_update_list(IN p_id bigint, IN p_name character varying, IN p_id_source integer, IN p_list_query text, IN p_list_input character varying[], IN p_updated_by character varying) OWNER TO xrad_user;

--
-- Name: f_check_lock(uuid, character varying); Type: FUNCTION; Schema: page; Owner: xrad_user
--

CREATE FUNCTION page.f_check_lock(p_id_page uuid, p_user character varying) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec record;
  l_role varchar; 
BEGIN
  select * into l_rec from page.t_page_locks l where l.id_page = p_id_page;
  if NOT FOUND then
  	return false;
  end if;
  
  select a.user_role into l_role from app.t_app_users a where a.user_name = p_user;
  
  if l_rec.locked_by = p_user or l_role = 'ADMIN' then
  	return false;
  end if;
  
  return true;
END;
$$;


ALTER FUNCTION page.f_check_lock(p_id_page uuid, p_user character varying) OWNER TO xrad_user;

--
-- Name: f_copy(uuid, character varying, integer, character varying); Type: FUNCTION; Schema: page; Owner: xrad_user
--

CREATE FUNCTION page.f_copy(p_id uuid, p_name character varying, p_num integer, p_created_by character varying DEFAULT NULL::character varying) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_page_id uuid := uuid_generate_v4();
  l_id      uuid;
  l_old_num varchar;
  l_new_num varchar := p_num::varchar;
  l_rec record;
  l_sub record;
  l_reg_map hstore := ''; --Старый => новый id региона
  l_itm_map hstore := ''; --Старый => новый id item
  l_btn_map hstore := ''; --Старый => новый id button
  l_clm_map hstore := ''; --Старый => новый id колонки
BEGIN

  --Копирование страницы
  SELECT * INTO STRICT l_rec FROM page.t_pages s where s.id = p_id;
  
  l_old_num := l_rec.page_num::varchar;
  
  perform page.f_create_page(
  	p_page_num 		     => p_num, 
    p_page_mode 	     => l_rec.page_mode, 
    p_id 			         => l_page_id, 
    p_page_name 	     => p_name, 
    p_id_auth 		  	 => l_rec.id_auth, 
    p_javascript_code  => l_rec.javascript_code, 
    p_javascript_file_urls => l_rec.javascript_file_urls, 
    p_inline_css 	  	=> l_rec.inline_css, 
    p_css_file_urls   => l_rec.css_file_urls, 
    p_is_public 	  	=> l_rec.is_public, 
    p_modal_width 	  => l_rec.modal_width, 
    p_page_protection => l_rec.page_protection,
    p_created_by      => p_created_by
  );
  
  --Регионы
  for l_rec in
   with recursive x as (
      select * from region.t_regions r where r.id_page = p_id and r.id_parent is null
      union all
      select r.* from region.t_regions r, x where r.id_parent = x.id
      )
   select * from x   
  loop
  	 l_id := region.f_create_region(
             p_id_page                => l_page_id      
            ,p_seq                    => l_rec.seq  
            ,p_static_id              => l_rec.static_id          
            ,p_comp_type              => l_rec.comp_type          
            ,p_condition_type         => l_rec.condition_type              
            ,p_start_new_row          => l_rec.start_new_row              
            ,p_id_parent			  			=> (l_reg_map -> l_rec.id_parent::text)::uuid
            ,p_position               => l_rec.position          
            ,p_title                  => l_rec.title      
            ,p_toggle                 => l_rec.toggle      
            ,p_active                 => l_rec.active      
            ,p_condition_first        => l_rec.condition_first              
            ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)       
            ,p_condition_second       => l_rec.condition_second                  
            ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)                      
            ,p_col_span               => l_rec.col_span          
            ,p_source_type            => l_rec.source_type          
            ,p_source_text            => l_rec.source_text          
            ,p_source_input           => utils.f_replace_array_names(l_rec.source_input,l_new_num,l_old_num)
            ,p_id_list                => l_rec.id_list      
            ,p_class                  => l_rec.class         
            ,p_component_classes      => l_rec.component_classes                  
            ,p_show_header            => l_rec.show_header          
            ,p_settings               => l_rec.settings     
            ,p_created_by             => p_created_by 
            ,p_id_source              => l_rec.id_source    
            ,p_generic_columns        => l_rec.generic_columns
            ,p_generic_cols_count     => l_rec.generic_cols_count
            ,p_store_state            => l_rec.store_state
     );
     
    l_reg_map := l_reg_map|| hstore(l_rec.id::text,l_id::text);  
    
  end loop;
  
  --Items
  for l_rec in 
    select * from item.t_page_items i where i.id_page = p_id
  loop
  	l_id := item.f_create_page_item(
       p_id_page                => l_page_id        
      ,p_name                   => utils.f_replace_item_name(l_rec.name,l_new_num,l_old_num)    
      ,p_type                   => l_rec.type    
      ,p_col_span               => l_rec.col_span        
      ,p_start_new_row          => l_rec.start_new_row            
      ,p_id_region              => (l_reg_map -> l_rec.id_region::text)::uuid       
      ,p_label                  => l_rec.label    
      ,p_placeholder            => l_rec.placeholder            
      ,p_required               => l_rec.required        
      ,p_lov                    => l_rec.lov    
      ,p_lov_input              => utils.f_replace_array_names(l_rec.lov_input,l_new_num,l_old_num)        
      ,p_is_temp                => l_rec.is_temp        
      ,p_default_value_type     => l_rec.default_value_type                    
      ,p_default_value          => l_rec.default_value            
      ,p_default_input          => utils.f_replace_array_names(l_rec.default_input,l_new_num,l_old_num)            
      ,p_condition_type         => l_rec.condition_type                
      ,p_condition_first        => l_rec.condition_first                
      ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)                    
      ,p_condition_second       => l_rec.condition_second                
      ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)                        
      ,p_seq                    => l_rec.seq    
      ,p_mask                   => l_rec.mask    
      ,p_js_settings            => l_rec.js_settings            
      ,p_max_length             => l_rec.max_length            
      ,p_read_only_type         => l_rec.read_only_type                
      ,p_read_only_first        => l_rec.read_only_first                
      ,p_read_only_first_input  => utils.f_replace_array_names(l_rec.read_only_first_input,l_new_num,l_old_num)                    
      ,p_read_only_second       => l_rec.read_only_second                
      ,p_read_only_second_input => utils.f_replace_array_names(l_rec.read_only_second_input,l_new_num,l_old_num)
      ,p_created_by             => p_created_by 
      ,p_id_source              => l_rec.id_source
      ,p_upload_sources         => l_rec.upload_sources
      ,p_tooltip								=> l_rec.tooltip
      ,p_protection_level       => l_rec.protection_level  
      ,p_trim_spaces            => l_rec.trim_spaces    
    );  
    l_itm_map := l_itm_map|| hstore(l_rec.id::text,l_id::text);                      
  end loop;
  
  --Buttons
  for l_rec in
    select * from button.t_buttons b where b.id_page = p_id
  loop
    l_id := button.f_create_button(
       p_id_page                => l_page_id   
      ,p_id_region              => (l_reg_map -> l_rec.id_region::text)::uuid   
      ,p_name                   => l_rec.name   
      ,p_sequence               => l_rec.sequence       
      ,p_static_id              => l_rec.static_id       
      ,p_alias                  => l_rec.alias   
      ,p_condition_type         => l_rec.condition_type           
      ,p_condition_first        => l_rec.condition_first           
      ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)                   
      ,p_condition_second       => l_rec.condition_second               
      ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)                   
      ,p_redirect_url           => l_rec.redirect_url           
      ,p_position               => l_rec.position       
      ,p_class                  => l_rec.class   
      ,p_id_item                => (l_itm_map -> l_rec.id_item::text)::uuid      
      ,p_location               => l_rec.location       
      ,p_id_list                => l_rec.id_list   
      ,p_button_action          => l_rec.button_action           
      ,p_col_span               => l_rec.col_span       
      ,p_start_new_row          => l_rec.start_new_row  
      ,p_created_by						  => p_created_by         
      ,p_id_source              => l_rec.id_source
      ,p_link_title             => l_rec.link_title
      ,p_link_target            => l_rec.link_target
      ,p_link_class             => l_rec.link_class
    );
    
    l_btn_map := l_btn_map|| hstore(l_rec.id::text,l_id::text);
  end loop;
  
  --Components
  
  --GRID
  for l_rec in 
    select * from dg.t_data_grids g where g.id_page = p_id
  loop
  	call dg.p_create_data_grid(
    	 p_id                 => (l_reg_map -> l_rec.id::text)::uuid
      ,p_id_page            => l_page_id 
      ,p_edit_operations    => l_rec.edit_operations
      ,p_edit_row_column    => l_rec.edit_row_column
      ,p_lost_update_type   => l_rec.lost_update_type 
      ,p_row_version_column => l_rec.row_version_column
      ,p_insert_auth        => l_rec.insert_auth
      ,p_delete_auth        => l_rec.delete_auth
      ,p_update_auth        => l_rec.update_auth
      ,p_no_data_message    => l_rec.no_data_message 
      ,p_toolbar_buttons    => l_rec.toolbar_buttons 
      ,p_csv_separator      => l_rec.csv_separator 
      ,p_download_name      => l_rec.download_name
      ,p_csv_encoding       => l_rec.csv_encoding 
      ,p_show_null_values   => l_rec.show_null_values 
      ,p_editable           => l_rec.editable 
      ,p_lazy_loading       => l_rec.lazy_loading 
      ,p_fixed_row_height   => l_rec.fixed_row_height 
      ,p_select_first_row   => l_rec.select_first_row 
      ,p_show_toolbar       => l_rec.show_toolbar 
      ,p_enable_download    => l_rec.enable_download
      ,p_download_formats   => l_rec.download_formats
      );              
  end loop;     
  
  --GRID COLUMNS
  for l_rec in 
    select * from dg.t_dg_columns c where c.id_page = p_id
  loop
    l_id := uuid_generate_v4();
    
    CALL dg.p_create_dg_column(
       p_id_region              => (l_reg_map -> l_rec.id_region::text)::uuid   
      ,p_id                     => l_id        
      ,p_id_page                => l_page_id          
      ,p_column_name            => l_rec.column_name              
      ,p_column_display_seq     => l_rec.column_display_seq                      
      ,p_column_type            => l_rec.column_type              
      ,p_data_type              => l_rec.data_type            
      ,p_column_heading         => l_rec.column_heading                      
      ,p_link                   => l_rec.link        
      ,p_link_target            => l_rec.link_target              
      ,p_link_title             => l_rec.link_title              
      ,p_link_class             => l_rec.link_class              
      ,p_link_icon              => l_rec.link_icon            
      ,p_sort_enabled           => l_rec.sort_enabled                
      ,p_hide_enabled           => l_rec.hide_enabled                
      ,p_align                  => l_rec.align        
      ,p_format_mask            => l_rec.format_mask              
      ,p_source_column          => l_rec.source_column                
      ,p_query_only             => l_rec.query_only              
      ,p_primary_key            => l_rec.primary_key              
      ,p_condition_type         => l_rec.condition_type                  
      ,p_condition_first        => l_rec.condition_first                  
      ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)                        
      ,p_condition_second       => l_rec.condition_second                    
      ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)                          
      ,p_static_id              => l_rec.static_id            
      ,p_lov                    => l_rec.lov      
      ,p_lov_input              => utils.f_replace_array_names(l_rec.lov_input,l_new_num,l_old_num)            
      ,p_heading_align          => l_rec.heading_align                
      ,p_read_only_type         => l_rec.read_only_type                  
      ,p_read_only_first        => l_rec.read_only_first                  
      ,p_read_only_first_input  => utils.f_replace_array_names(l_rec.read_only_first_input,l_new_num,l_old_num)                        
      ,p_read_only_second       => l_rec.read_only_second                    
      ,p_read_only_second_input => utils.f_replace_array_names(l_rec.read_only_second_input,l_new_num,l_old_num)                          
      ,p_mask                   => l_rec.mask        
      ,p_max_length             => l_rec.max_length                           
      ,p_js_settings            => l_rec.js_settings              
      ,p_required               => l_rec.required            
      ,p_link_text              => l_rec.link_text
      ,p_property_01					 	=> l_rec.property_01
      ,p_property_02						=> l_rec.property_02
      ,p_property_03						=> l_rec.property_03
      ,p_property_04						=> l_rec.property_04
      ,p_default_value_type			=> l_rec.default_value_type
      ,p_default_source					=> l_rec.default_source
      ,p_default_input         	=> utils.f_replace_array_names(l_rec.default_input,l_new_num,l_old_num)
      );
                
    l_clm_map := l_clm_map|| hstore(l_rec.id::text,l_id::text);    
  end loop;          
  
  --REPORTS
  for l_rec in
    select * from cmp.t_report r where r.id_page = p_id
  loop
    CALL cmp.p_create_report(
       p_id_page           => l_page_id
      ,p_id                => (l_reg_map -> l_rec.id::text)::uuid
      ,p_enable_search     => l_rec.enable_search
      ,p_enable_pagination => l_rec.enable_pagination
      ,p_enable_heading    => l_rec.enable_heading
      ,p_row_limit         => l_rec.row_limit
      ,p_appearance        => l_rec.appearance
      ,p_no_data_message   => l_rec.no_data_message
      ,p_enable_actions    => l_rec.enable_actions
      ,p_stripes           => l_rec.stripes
      ,p_hover 						 => l_rec.hover
      ,p_cell_padding      => l_rec.cell_padding
      ,p_row_border        => l_rec.row_border
      ,p_head_wrap         => l_rec.head_wrap
      ,p_cell_wrap         => l_rec.cell_wrap
      ,p_enable_download   => l_rec.enable_download
      ,p_csv_separator     => l_rec.csv_separator
      ,p_download_name     => l_rec.download_name
      ,p_csv_encoding      => l_rec.csv_encoding
      ,p_download_formats  => l_rec.download_formats
      ,p_enable_save_report => l_rec.enable_save_report
      ,p_enable_save_public_report => l_rec.enable_save_public_report
      ,p_save_public_auth => l_rec.save_public_auth
      );
  end loop;
  
  for l_rec in 
    select * from cmp.t_report_columns c where c.id_page = p_id
  loop   
    CALL cmp.p_create_report_column(
       p_id_region              => (l_reg_map -> l_rec.id_region::text)::uuid
      ,p_query_column_id        => l_rec.query_column_id
      ,p_column_display_seq     => l_rec.column_display_seq
      ,p_column_type            => l_rec.column_type
      ,p_id_page                => l_page_id
      ,p_column_alias           => l_rec.column_alias
      ,p_column_heading         => l_rec.column_heading
      ,p_column_link            => l_rec.column_link
      ,p_column_icon            => l_rec.column_icon
      ,p_sortable               => l_rec.sortable
      ,p_searchable             => l_rec.searchable
      ,p_align                  => l_rec.align
      ,p_format_mask            => l_rec.format_mask
      ,p_column_width           => l_rec.column_width
      ,p_condition_type         => l_rec.condition_type
      ,p_condition_first        => l_rec.condition_first
      ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)
      ,p_condition_second       => l_rec.condition_second
      ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)
      ,p_column_formating       => l_rec.column_formating
      ,p_associated_item        => utils.f_replace_item_name(l_rec.associated_item,l_new_num,l_old_num)
      ,p_generic                => l_rec.generic
      ,p_data_type              => l_rec.data_type
      ,p_link_target            => l_rec.link_target
      ,p_link_title             => l_rec.link_title
      ,p_link_class             => l_rec.link_class
    );
  end loop;
  
  --TABLES
  for l_rec in
    select * from cmp.t_tables t where t.id_page = p_id
  loop
    CALL cmp.p_create_table(
       p_id_page           => l_page_id
      ,p_id                => (l_reg_map -> l_rec.id::text)::uuid
      ,p_enable_pagination => l_rec.enable_pagination
      ,p_enable_heading    => l_rec.enable_heading
      ,p_row_limit         => l_rec.row_limit
      ,p_appearance        => l_rec.appearance
      ,p_no_data_message   => l_rec.no_data_message
      ,p_stripes           => l_rec.stripes
      ,p_hover 						 => l_rec.hover
      ,p_cell_padding      => l_rec.cell_padding
      ,p_row_border        => l_rec.row_border
      ,p_head_wrap         => l_rec.head_wrap
      ,p_cell_wrap         => l_rec.cell_wrap
      );
  end loop;
  
  for l_rec in 
    select * from cmp.t_table_columns c where c.id_page = p_id
  loop   
    CALL cmp.p_create_table_column(
       p_id_region              => (l_reg_map -> l_rec.id_region::text)::uuid
      ,p_query_column_id        => l_rec.query_column_id
      ,p_column_display_seq     => l_rec.column_display_seq
      ,p_column_type            => l_rec.column_type
      ,p_id_page                => l_page_id
      ,p_column_alias           => l_rec.column_alias
      ,p_column_heading         => l_rec.column_heading
      ,p_column_link            => l_rec.column_link
      ,p_column_icon            => l_rec.column_icon
      ,p_sortable               => l_rec.sortable
      ,p_align                  => l_rec.align
      ,p_format_mask            => l_rec.format_mask
      ,p_column_width           => l_rec.column_width
      ,p_condition_type         => l_rec.condition_type
      ,p_condition_first        => l_rec.condition_first
      ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)
      ,p_condition_second       => l_rec.condition_second
      ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)
      ,p_column_formating       => l_rec.column_formating
      ,p_associated_item        => utils.f_replace_item_name(l_rec.associated_item,l_new_num,l_old_num)
      ,p_generic                => l_rec.generic
      ,p_link_target            => l_rec.link_target
      ,p_link_title             => l_rec.link_title
      ,p_link_class             => l_rec.link_class
    );
  end loop;
  
  for l_rec in 
    select * from cmp.t_tree t where t.id_page = p_id
  loop
    CALL cmp.p_create_tree(
       p_id          => (l_reg_map -> l_rec.id::text)::uuid
      ,p_pkey_col    => l_rec.pkey_col
      ,p_fkey_col    => l_rec.fkey_col
      ,p_label_col   => l_rec.label_col
      ,p_id_page     => l_page_id
      ,p_link        => l_rec.link
      ,p_link_column => l_rec.link_column
	);
  end loop;
  
  
  for l_rec in 
    select * from cmp.t_tiles t where t.id_page = p_id
  loop
    CALL cmp.p_create_tiles(
       p_id            => (l_reg_map -> l_rec.id::text)::uuid
      ,p_id_page       => l_page_id
      ,p_theme    		 => l_rec.theme
      ,p_columns    	 => l_rec.columns
      ,p_view   			 => l_rec.view
      ,p_align         => l_rec.align
      ,p_icon_contrast => l_rec.icon_contrast
      ,p_title_column  => l_rec.title_column
      ,p_text_column   => l_rec.text_column
      ,p_desc_column   => l_rec.desc_column
      ,p_icon_column   => l_rec.icon_column
      ,p_color_column  => l_rec.color_column
	);
  end loop;
  
  for l_rec IN
    select * from cmp.t_cards c where c.id_page = p_id
  loop
    CALL cmp.p_create_card(
        p_id      => (l_reg_map -> l_rec.id::text)::uuid        
       ,p_id_page => l_page_id
       ,p_theme   => l_rec.theme
       ,p_columns => l_rec.columns
    );
  end loop;
  
  for l_rec in 
    select * from cmp.t_charts c where c.id_page = p_id
  loop
    CALL cmp.p_create_chart(
         p_id              => (l_reg_map -> l_rec.id::text)::uuid
        ,p_id_page         => l_page_id
        ,p_chart_type      => l_rec.chart_type
        ,p_category_column => l_rec.category_column
        ,p_dynamic_load    => l_rec.dynamic_load
        ,p_width           => l_rec.width
        ,p_height          => l_rec.height
    );
  end loop;  
  
  for l_rec in 
    select * from cmp.t_chart_series s where s.id_page = p_id
  loop
    CALL cmp.p_create_chart_series(
         p_id_region              => (l_reg_map -> l_rec.id_region::text)::uuid
        ,p_id_page                => l_page_id
        ,p_name                   => l_rec.name
        ,p_seq                    => l_rec.seq
        ,p_value_column           => l_rec.value_column
        ,p_condition_type         => l_rec.condition_type
        ,p_condition_first        => l_rec.condition_first
        ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)
        ,p_condition_second       => l_rec.condition_second
        ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)
    );
  end loop;
  
  for l_rec in 
    select * from cmp.t_wizard w where w.id_page = p_id
  loop
    CALL cmp.p_create_wizard(
        p_id            => (l_reg_map -> l_rec.id::text)::uuid   
       ,p_id_page       => l_page_id
       ,p_clickable     => l_rec.clickable          
       ,p_label_display => l_rec.label_display              
       ,p_orientation   => l_rec.orientation           
    );
  end loop;
    
  for l_rec in 
    select * from cmp.t_calendars c where c.id_page = p_id
  loop
    CALL cmp.p_create_calendar(
        p_id            => (l_reg_map -> l_rec.id::text)::uuid   
       ,p_id_page       => l_page_id
       ,p_display_column =>  l_rec.display_column
       ,p_start_column   =>  l_rec.start_column
       ,p_end_column     =>  l_rec.end_column
       ,p_pkey_column    =>  l_rec.pkey_column
       ,p_height         =>  l_rec.height
       ,p_views          =>  l_rec.views
       ,p_show_time      =>  l_rec.show_time
       ,p_drag_drop      =>  l_rec.drag_drop
       ,p_show_tooltip   =>  l_rec.show_tooltip
       ,p_view_link      =>  l_rec.view_link
       ,p_css_column     =>  l_rec.css_column          
    );    
  end loop;
  
  for l_rec in 
    select * from cmp.t_chat c where c.id_page = p_id
  loop
    CALL cmp.p_create_chat(
         p_id              => (l_reg_map -> l_rec.id::text)::uuid
        ,p_id_page         => l_page_id
        ,p_height          => l_rec.height
        ,p_max_height      => l_rec.max_height
    );
  end loop;
    
  --Dynamic actions
  for l_rec in
    select * from da.t_events e where e.id_page = p_id    
  loop
    l_id := da.f_create_event(
         p_id_page                 => l_page_id
        ,p_event_name              => l_rec.event_name
        ,p_event_sequence          => l_rec.event_sequence
        ,p_triggering_element_type => l_rec.triggering_element_type
        ,p_bind_event_type         => l_rec.bind_event_type
        ,p_triggering_element      => l_rec.triggering_element
        ,p_triggering_region_id    => (l_reg_map -> l_rec.triggering_region_id::text)::uuid
        ,p_triggering_button_id    => (l_btn_map -> l_rec.triggering_button_id::text)::uuid
        ,p_bind_event_type_custom  => l_rec.bind_event_type_custom
        ,p_condition_type          => l_rec.condition_type
        ,p_condition_first         => l_rec.condition_first
        ,p_condition_first_input   => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)
        ,p_condition_second        => l_rec.condition_second
        ,p_condition_second_input  => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)
        ,p_created_by							 => p_created_by
        ,p_id_source               => l_rec.id_source
    );
    
    for l_rec in 
      select * from da.t_actions a where a.id_event = l_rec.id
    loop
      perform da.f_create_action(
           p_id_event     => l_id
          ,p_id_page      => l_page_id
          ,p_code         => l_rec.code
          ,p_sequence     => l_rec.sequence
          ,p_init_on_load => l_rec.init_on_load
          ,p_created_by		=> p_created_by
      );
    end loop;    
  end loop;
  
  --Branches
  for l_rec in 
    select * from page.t_page_branches s where s.id_page = p_id
  loop
    CALL page.p_create_page_branch(
       p_id_page                => l_page_id  
      ,p_branch_name            => l_rec.branch_name      
      ,p_branch_type            => l_rec.branch_type      
      ,p_branch_action          => l_rec.branch_action        
      ,p_branch_seq             => l_rec.branch_seq     
      ,p_condition_type         => l_rec.condition_type         
      ,p_condition_first        => l_rec.condition_first          
      ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)
      ,p_condition_second       => l_rec.condition_second           
      ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)
      ,p_created_by							=> p_created_by
      ,p_id_source              => l_rec.id_source
      ,p_action_input           => utils.f_replace_array_names(l_rec.action_input,l_new_num,l_old_num)
    );
  end loop;
  
  --Downloads
  for l_rec in 
    select * from page.t_page_downloads d where d.id_page = p_id
  loop
    CALL page.p_create_page_download(
       p_id_page             => l_page_id
      ,p_source              => l_rec.source       
      ,p_file_content_column => l_rec.file_content_column                    
      ,p_content_disposition => l_rec.content_disposition                    
      ,p_request_name        => l_rec.request_name             
      ,p_source_input        => utils.f_replace_array_names(l_rec.source_input,l_new_num,l_old_num)            
      ,p_file_name_column    => l_rec.file_name_column                 
      ,p_mime_type_column    => l_rec.mime_type_column  
      ,p_download_name       => l_rec.download_name
      ,p_download_seq        => l_rec.download_seq
      ,p_created_by					 => p_created_by      
      ,p_id_source           => l_rec.id_source         
    );
  end loop;
  
  --Processing
  for l_rec in 
    select * from page.t_page_processing p where p.id_page = p_id
  loop
    CALL page.p_create_page_processing(
       p_id_page                => l_page_id
      ,p_process_seq            => l_rec.process_seq             
      ,p_process_name           => l_rec.process_name              
      ,p_process_type           => l_rec.process_type              
      ,p_process_code           => l_rec.process_code              
      ,p_request_name           => l_rec.request_name              
      ,p_success_message        => l_rec.success_message                 
      ,p_error_message          => l_rec.error_message               
      ,p_input_parameters       => utils.f_replace_array_names(l_rec.input_parameters,l_new_num,l_old_num)
      ,p_output_parameters      => utils.f_replace_array_names(l_rec.output_parameters,l_new_num,l_old_num)
      ,p_condition_type         => l_rec.condition_type                
      ,p_condition_first        => l_rec.condition_first                 
      ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)                      
      ,p_condition_second       => l_rec.condition_second                  
      ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)
      ,p_accept_modal           => l_rec.accept_modal    
      ,p_commit_tx              => l_rec.commit_tx       
      ,p_created_by							=> p_created_by   
      ,p_id_source              => l_rec.id_source
    );
  end loop;
  
  --REST
  for l_rec in 
    select * from page.t_rest_calls p where p.id_page = p_id
  loop
    CALL page.p_create_rest_call(
       p_id_page                => l_page_id
      ,p_id_source              => l_rec.id_source     
      ,p_rest_name              => l_rec.rest_name     
      ,p_rest_seq               => l_rec.rest_seq     
      ,p_rest_type              => l_rec.rest_type     
      ,p_url_address            => l_rec.url_address       
      ,p_http_method            => l_rec.http_method       
      ,p_http_headers           => utils.f_replace_json_names(l_rec.http_headers,l_new_num,l_old_num)         
      ,p_query_params           => utils.f_replace_json_names(l_rec.query_params,l_new_num,l_old_num)         
      ,p_payload_type           => l_rec.payload_type         
      ,p_payload_params         => utils.f_replace_json_names(l_rec.payload_params,l_new_num,l_old_num)
      ,p_payload_source         => l_rec.payload_source           
      ,p_payload_source_input   => utils.f_replace_array_names(l_rec.payload_source_input,l_new_num,l_old_num)                 
      ,p_resp_type              => l_rec.resp_type     
      ,p_resp_params            => utils.f_replace_json_names(l_rec.resp_params,l_new_num,l_old_num)       
      ,p_resp_source            => l_rec.resp_source       
      ,p_resp_source_input      => utils.f_replace_json_names(l_rec.resp_source_input,l_new_num,l_old_num)             
      ,p_resp_output            => utils.f_replace_array_names(l_rec.resp_output,l_new_num,l_old_num)       
      ,p_request_name           => l_rec.request_name         
      ,p_success_message        => l_rec.success_message           
      ,p_error_message          => l_rec.error_message         
      ,p_condition_type         => l_rec.condition_type           
      ,p_condition_first        => l_rec.condition_first           
      ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)                  
      ,p_condition_second       => l_rec.condition_second             
      ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)                 
      ,p_accept_modal           => l_rec.accept_modal         
      ,p_commit_tx              => l_rec.commit_tx     
      ,p_created_by             => l_rec.created_by               
    );
  end loop;
    
   --GRID PROC
  for l_rec in 
    select * from dg.t_dg_processing p where p.id_page = p_id
  loop    
    CALL dg.p_create_process(
       p_id_page                => l_page_id     
      ,p_id_region              => (l_reg_map -> l_rec.id_region::text)::uuid       
      ,p_process_seq            => l_rec.process_seq         
      ,p_process_name           => l_rec.process_name           
      ,p_process_type           => l_rec.process_type           
      ,p_success_message        => l_rec.success_message             
      ,p_error_message          => l_rec.error_message           
      ,p_delete_code            => l_rec.delete_code         
      ,p_delete_input           => utils.f_replace_array_names(l_rec.delete_input,l_new_num,l_old_num)           
      ,p_delete_output          => utils.f_replace_array_names(l_rec.delete_output,l_new_num,l_old_num)           
      ,p_insert_code            => l_rec.insert_code         
      ,p_insert_input           => utils.f_replace_array_names(l_rec.insert_input,l_new_num,l_old_num)           
      ,p_insert_output          => utils.f_replace_array_names(l_rec.insert_output,l_new_num,l_old_num)           
      ,p_update_code            => l_rec.update_code         
      ,p_update_input           => utils.f_replace_array_names(l_rec.update_input,l_new_num,l_old_num)           
      ,p_update_output          => utils.f_replace_array_names(l_rec.update_output,l_new_num,l_old_num)           
      ,p_lost_update            => l_rec.lost_update         
      ,p_lock_row               => l_rec.lock_row       
      ,p_accept_modal           => l_rec.accept_modal           
      ,p_commit_tx              => l_rec.commit_tx       
      ,p_condition_type         => l_rec.condition_type             
      ,p_condition_first        => l_rec.condition_first             
      ,p_condition_first_input  => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)                   
      ,p_condition_second       => l_rec.condition_second               
      ,p_condition_second_input => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)                     
      ,p_created_by             => l_rec.created_by         
      ,p_created_on             => l_rec.created_on         
      ,p_last_updated_by        => l_rec.last_updated_by             
      ,p_last_updated_on        => l_rec.last_updated_on             
      ,p_condition_scope        => l_rec.condition_scope             
      );
  end loop;
  
  --Validation
  for l_rec in
    select * from page.t_page_validations v where v.id_page = p_id 
  loop
    CALL page.p_create_page_validation(
       p_id_page                 => l_page_id 
      ,p_id_region               => (l_reg_map -> l_rec.id_region::text)::uuid   
      ,p_validation_name         => l_rec.validation_name                           
      ,p_validation_sequence     => l_rec.validation_sequence                               
      ,p_validation_first        => l_rec.validation_first                            
      ,p_validation_type         => l_rec.validation_type                                        
      ,p_validation_first_input  => utils.f_replace_array_names(l_rec.validation_first_input,l_new_num,l_old_num)
      ,p_validation_second       => l_rec.validation_second                             
      ,p_validation_second_input => utils.f_replace_array_names(l_rec.validation_second_input,l_new_num,l_old_num)
      ,p_associated_item         => (l_itm_map -> l_rec.associated_item::text)
      ,p_associated_column       => (l_clm_map -> l_rec.associated_column::text)::uuid                           
      ,p_error_message           => l_rec.error_message                         
      ,p_condition_type          => l_rec.condition_type                          
      ,p_condition_first         => l_rec.condition_first                           
      ,p_condition_first_input   => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)
      ,p_condition_second        => l_rec.condition_second                            
      ,p_condition_second_input  => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)
      ,p_condition_scope         => l_rec.condition_scope
      ,p_created_by							 => p_created_by
      ,p_id_source               => l_rec.id_source
    );
  end loop;
  
  for l_rec in
    select * from app.t_authentications a where a.id_page = p_id
  loop
    call app.p_create_auth(
           p_id_page               => l_page_id
          ,p_auth_seq              => l_rec.auth_seq
          ,p_auth_name             => l_rec.auth_name
          ,p_id_source             => l_rec.id_source
          ,p_auth_type             => l_rec.auth_type
          ,p_auth_code             => l_rec.auth_code
          ,p_auth_code_input       => utils.f_replace_array_names(l_rec.auth_code_input,l_new_num,l_old_num)
          ,p_post_login_func       => l_rec.post_login_func
          ,p_input_params          => utils.f_replace_array_names(l_rec.input_params,l_new_num,l_old_num)
          ,p_output_params         => utils.f_replace_array_names(l_rec.output_params,l_new_num,l_old_num)
          ,p_ldap_user_item        => l_rec.ldap_user_item
          ,p_ldap_pass_item        => l_rec.ldap_pass_item
          ,p_condition_type        => l_rec.condition_type
          ,p_condition_first       => l_rec.condition_first
          ,p_condition_first_input   => utils.f_replace_array_names(l_rec.condition_first_input,l_new_num,l_old_num)
          ,p_condition_second        => l_rec.condition_second
          ,p_condition_second_input  => utils.f_replace_array_names(l_rec.condition_second_input,l_new_num,l_old_num)
          );
  end loop;
    
  return l_page_id;
END;
$$;


ALTER FUNCTION page.f_copy(p_id uuid, p_name character varying, p_num integer, p_created_by character varying) OWNER TO xrad_user;

--
-- Name: f_create_page(integer, character varying, uuid, character varying, bigint, text, character varying[], text, character varying[], boolean, integer, boolean, character varying); Type: FUNCTION; Schema: page; Owner: xrad_user
--

CREATE FUNCTION page.f_create_page(p_page_num integer, p_page_mode character varying, p_id uuid DEFAULT NULL::uuid, p_page_name character varying DEFAULT NULL::character varying, p_id_auth bigint DEFAULT NULL::bigint, p_javascript_code text DEFAULT NULL::text, p_javascript_file_urls character varying[] DEFAULT NULL::character varying[], p_inline_css text DEFAULT NULL::text, p_css_file_urls character varying[] DEFAULT NULL::character varying[], p_is_public boolean DEFAULT NULL::boolean, p_modal_width integer DEFAULT NULL::integer, p_page_protection boolean DEFAULT false, p_created_by character varying DEFAULT NULL::character varying) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO page.t_pages(id, page_name, page_num, page_mode, id_auth, javascript_code, javascript_file_urls, inline_css, css_file_urls, is_public,
  created_on, created_by, last_updated_by, last_updated_on, modal_width,page_protection)
  VALUES (l_id, p_page_name, p_page_num, p_page_mode, p_id_auth, p_javascript_code, p_javascript_file_urls, p_inline_css, p_css_file_urls,
  p_is_public, current_timestamp, p_created_by, p_created_by, current_timestamp,  p_modal_width,p_page_protection);
  
  call page.p_add_page_to_folder(-1,p_page_num);
  
  RETURN l_id;
END;
$$;


ALTER FUNCTION page.f_create_page(p_page_num integer, p_page_mode character varying, p_id uuid, p_page_name character varying, p_id_auth bigint, p_javascript_code text, p_javascript_file_urls character varying[], p_inline_css text, p_css_file_urls character varying[], p_is_public boolean, p_modal_width integer, p_page_protection boolean, p_created_by character varying) OWNER TO xrad_user;

--
-- Name: t_page_processing; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_page_processing (
    id_page uuid NOT NULL,
    process_seq integer NOT NULL,
    process_name character varying(500) NOT NULL,
    process_type character varying(50) DEFAULT 'SHOW'::character varying NOT NULL,
    request_name character varying(500),
    success_message character varying(1000),
    error_message character varying(1000),
    process_code text NOT NULL,
    input_parameters character varying(100)[],
    output_parameters character varying(100)[],
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    accept_modal boolean DEFAULT false,
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    commit_tx boolean DEFAULT false NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    id_source integer NOT NULL,
    CONSTRAINT chk_processing_type CHECK (((process_type)::text = ANY (ARRAY[('SHOW'::character varying)::text, ('PROCESS'::character varying)::text, ('AJAX'::character varying)::text])))
);


ALTER TABLE page.t_page_processing OWNER TO xrad_user;

--
-- Name: COLUMN t_page_processing.process_type; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_processing.process_type IS 'Тип процессинга';


--
-- Name: COLUMN t_page_processing.request_name; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_processing.request_name IS 'Наименование запроса (WHEN_BUTTON_PRESSED)';


--
-- Name: COLUMN t_page_processing.success_message; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_processing.success_message IS 'Сообщение в случае успешного выполнения';


--
-- Name: COLUMN t_page_processing.error_message; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_processing.error_message IS 'Сообщение в случае неуспешного выполнения';


--
-- Name: COLUMN t_page_processing.condition_type; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_processing.condition_type IS 'Тип условия';


--
-- Name: COLUMN t_page_processing.condition_first; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_processing.condition_first IS 'Условие 1';


--
-- Name: COLUMN t_page_processing.condition_second; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_processing.condition_second IS 'Условие 2';


--
-- Name: get_processings(uuid, character varying, character varying); Type: FUNCTION; Schema: page; Owner: xrad_user
--

CREATE FUNCTION page.get_processings(p_id_page uuid, p_type character varying, p_request character varying DEFAULT NULL::character varying) RETURNS SETOF page.t_page_processing
    LANGUAGE plpgsql
    AS $_$
DECLARE
 -- l_ret page.t_page_processing%rowtype;
  l_query text;
BEGIN
  l_query := $q$
  	SELECT *
    FROM page.t_page_processing p
    WHERE p.id_page = $1
    AND p.process_type = $2
  $q$;
  
  if p_request is not null THEN
    l_query := l_query|| 'and (p.request_name = $3 or p.request_name is null)';
  else
    l_query := l_query|| 'and p.request_name is null';
  end if;
  
  l_query := l_query|| ' order by p.process_seq';
  
  RETURN QUERY EXECUTE l_query USING p_id_page, p_type, p_request;
  
/*  FOR l_ret IN
    SELECT *
    FROM page.t_page_processing p
    WHERE p.id_page = p_id_page
    AND p.process_type = p_type
    AND CASE WHEN p_request is not null then p.request_name = p_request or p.request_name is null else true end
    ORDER BY p.process_seq
  LOOP
    RETURN NEXT l_ret;
  END LOOP;*/
  
  RETURN;
END;
$_$;


ALTER FUNCTION page.get_processings(p_id_page uuid, p_type character varying, p_request character varying) OWNER TO xrad_user;

--
-- Name: t_rest_calls; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_rest_calls (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_page uuid NOT NULL,
    id_source integer NOT NULL,
    rest_name character varying(500) NOT NULL,
    rest_seq integer NOT NULL,
    rest_type character varying(50) DEFAULT 'SHOW'::character varying NOT NULL,
    url_address text NOT NULL,
    http_method character varying(50) DEFAULT 'GET'::character varying NOT NULL,
    http_headers json,
    query_params json,
    payload_type character varying(50) DEFAULT 'NONE'::character varying NOT NULL,
    payload_params json,
    payload_source text,
    payload_source_input character varying(100)[],
    resp_type character varying(50) DEFAULT 'NONE'::character varying NOT NULL,
    resp_params json,
    resp_source text,
    resp_source_input json,
    resp_output character varying(50)[],
    request_name character varying(500),
    success_message character varying(1000),
    error_message character varying(1000),
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    accept_modal boolean DEFAULT false NOT NULL,
    commit_tx boolean DEFAULT false NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone
);


ALTER TABLE page.t_rest_calls OWNER TO xrad_user;

--
-- Name: get_rest_calls(uuid, character varying, character varying); Type: FUNCTION; Schema: page; Owner: xrad_user
--

CREATE FUNCTION page.get_rest_calls(p_id_page uuid, p_type character varying, p_request character varying DEFAULT NULL::character varying) RETURNS SETOF page.t_rest_calls
    LANGUAGE plpgsql
    AS $_$
DECLARE
  l_query text;
BEGIN
  l_query := $q$
  	SELECT *
    FROM page.t_rest_calls c
    WHERE c.id_page = $1
    AND c.rest_type = $2
  $q$;
  
  if p_request is not null THEN
    l_query := l_query|| 'and (c.request_name = $3 or c.request_name is null)';
  else
    l_query := l_query|| 'and c.request_name is null';
  end if;
  
  l_query := l_query|| ' order by c.rest_seq';
  
  RETURN QUERY EXECUTE l_query USING p_id_page, p_type, p_request;
  
  
  RETURN;
END;
$_$;


ALTER FUNCTION page.get_rest_calls(p_id_page uuid, p_type character varying, p_request character varying) OWNER TO xrad_user;

--
-- Name: p_add_page_to_folder(integer, integer, character varying, integer); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_add_page_to_folder(IN p_id_folder integer, IN p_page_num integer, IN p_user character varying DEFAULT NULL::character varying, IN p_seq integer DEFAULT NULL::integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_page_id uuid;
  l_seq int := p_seq;
BEGIN
  l_page_id := utils.f_page_id(p_page_num);
  
  if l_seq is null then
    select max(p.disp_seq)+10 into l_seq
    from page.t_folder_page p where p.id_folder = p_id_folder;
  end if;
  
  INSERT INTO page.t_folder_page
		(id_folder,id_page,created_by,date_created,disp_seq)
	VALUES 
  	(p_id_folder,l_page_id,p_user,current_timestamp,l_seq)
  on conflict (id_page) do
  update set id_folder    = excluded.id_folder,
             created_by   = excluded.created_by,
             date_created = excluded.date_created;   
  
END;
$$;


ALTER PROCEDURE page.p_add_page_to_folder(IN p_id_folder integer, IN p_page_num integer, IN p_user character varying, IN p_seq integer) OWNER TO xrad_user;

--
-- Name: p_clear_regions(uuid, bigint); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_clear_regions(IN p_id_page uuid, IN p_id_session bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec 		record;
  l_cookie varchar;
BEGIN
  select s.cookie_value into l_cookie from app.t_sessions s where s.id = p_id_session;
  
	for l_rec in 
  	select id from cmp.t_saved_reports where id_page = p_id_page 
    and id_session = p_id_session
  loop
  	 delete from cmp.t_report_conditions where id_report = l_rec.id;
     delete from cmp.t_saved_reports where id = l_rec.id;
  end loop;
   
  for l_rec in 
    select id from dg.t_dg_reports where id_session = p_id_session and id_page = p_id_page
  loop
    delete from dg.t_dg_report_columns where id_report = l_rec.id;    
    delete from dg.t_dg_report_filters where id_report = l_rec.id;
    delete from dg.t_dg_report_highlights where id_report = l_rec.id;
    delete from dg.t_dg_reports where id = l_rec.id;
  end loop;    

END;
$$;


ALTER PROCEDURE page.p_clear_regions(IN p_id_page uuid, IN p_id_session bigint) OWNER TO xrad_user;

--
-- Name: p_create_folder(integer, character varying, integer, integer, character varying); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_create_folder(IN p_id integer, IN p_folder_name character varying, IN p_folder_seq integer DEFAULT 0, IN p_id_parent integer DEFAULT NULL::integer, IN p_created_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id int := coalesce(p_id, nextval('page.t_folders_id_seq'));
BEGIN
  INSERT INTO page.t_folders
    (id,id_parent,folder_name,created_by,date_created,folder_seq)
  VALUES 
    (l_id,p_id_parent,p_folder_name,p_created_by,current_timestamp,p_folder_seq);

END;
$$;


ALTER PROCEDURE page.p_create_folder(IN p_id integer, IN p_folder_name character varying, IN p_folder_seq integer, IN p_id_parent integer, IN p_created_by character varying) OWNER TO xrad_user;

--
-- Name: p_create_group(character varying, text, character varying, integer); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_create_group(IN p_name character varying, IN p_desc text DEFAULT NULL::text, IN p_color character varying DEFAULT NULL::character varying, IN p_id integer DEFAULT NULL::integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id   int;
  l_last int;
BEGIN
  if p_id is not null then
    l_id := p_id;
    select last_value into l_last from page.t_page_groups_id_seq;
    if l_last <= p_id then
    	perform setval('page.t_page_groups_id_seq', p_id+1);
    end if;
  else
  	l_id := nextval('page.t_page_groups_id_seq');
  end if;
  
  INSERT INTO page.t_page_groups
		(group_name,group_desc,color,id)
	VALUES 
    (p_name,p_desc,p_color,l_id);
END;
$$;


ALTER PROCEDURE page.p_create_group(IN p_name character varying, IN p_desc text, IN p_color character varying, IN p_id integer) OWNER TO xrad_user;

--
-- Name: p_create_page_branch(uuid, integer, character varying, character varying, text, integer, character varying, text, character varying[], text, character varying[], uuid, character varying, character varying, character varying[]); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_create_page_branch(IN p_id_page uuid, IN p_id_source integer, IN p_branch_name character varying, IN p_branch_type character varying, IN p_branch_action text, IN p_branch_seq integer, IN p_condition_type character varying DEFAULT NULL::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_id uuid DEFAULT NULL::uuid, IN p_branch_point character varying DEFAULT 'PROCESS'::character varying, IN p_created_by character varying DEFAULT NULL::character varying, IN p_action_input character varying[] DEFAULT NULL::character varying[])
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id UUID := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO page.t_page_branches(id, id_page, branch_name, branch_type, branch_action, branch_seq, condition_type, condition_first,
  condition_first_input, condition_second, condition_second_input,branch_point,
  created_by,created_on,last_updated_by,last_updated_on,id_source,action_input)
  VALUES (l_id, p_id_page, p_branch_name, p_branch_type, p_branch_action, p_branch_seq, p_condition_type, p_condition_first, p_condition_first_input,
  p_condition_second, p_condition_second_input,p_branch_point,
  p_created_by,current_timestamp, p_created_by,current_timestamp,p_id_source,p_action_input);
END;
$$;


ALTER PROCEDURE page.p_create_page_branch(IN p_id_page uuid, IN p_id_source integer, IN p_branch_name character varying, IN p_branch_type character varying, IN p_branch_action text, IN p_branch_seq integer, IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_id uuid, IN p_branch_point character varying, IN p_created_by character varying, IN p_action_input character varying[]) OWNER TO xrad_user;

--
-- Name: p_create_page_download(uuid, integer, text, character varying, character varying, character varying, character varying[], character varying, character varying, uuid, character varying, integer, character varying); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_create_page_download(IN p_id_page uuid, IN p_id_source integer, IN p_source text, IN p_file_content_column character varying, IN p_content_disposition character varying, IN p_request_name character varying, IN p_source_input character varying[] DEFAULT NULL::character varying[], IN p_file_name_column character varying DEFAULT NULL::character varying, IN p_mime_type_column character varying DEFAULT NULL::character varying, IN p_id uuid DEFAULT NULL::uuid, IN p_download_name character varying DEFAULT NULL::character varying, IN p_download_seq integer DEFAULT NULL::integer, IN p_created_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO page.t_page_downloads
    (id, id_page, source, source_input, file_name_column, file_content_column, 
     mime_type_column, content_disposition, request_name, download_name, download_seq,
     created_by,created_on,last_updated_by,last_updated_on,id_source)
  VALUES 
  	(l_id, p_id_page, p_source, p_source_input, p_file_name_column, p_file_content_column, 
     p_mime_type_column, p_content_disposition, p_request_name,p_download_name, p_download_seq,
     p_created_by,current_timestamp, p_created_by,current_timestamp,p_id_source);
END;
$$;


ALTER PROCEDURE page.p_create_page_download(IN p_id_page uuid, IN p_id_source integer, IN p_source text, IN p_file_content_column character varying, IN p_content_disposition character varying, IN p_request_name character varying, IN p_source_input character varying[], IN p_file_name_column character varying, IN p_mime_type_column character varying, IN p_id uuid, IN p_download_name character varying, IN p_download_seq integer, IN p_created_by character varying) OWNER TO xrad_user;

--
-- Name: p_create_page_processing(uuid, integer, integer, character varying, character varying, text, character varying, character varying, character varying, character varying[], character varying[], character varying, text, character varying[], text, character varying[], boolean, uuid, boolean, character varying); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_create_page_processing(IN p_id_page uuid, IN p_id_source integer, IN p_process_seq integer, IN p_process_name character varying, IN p_process_type character varying, IN p_process_code text, IN p_request_name character varying DEFAULT NULL::character varying, IN p_success_message character varying DEFAULT NULL::character varying, IN p_error_message character varying DEFAULT NULL::character varying, IN p_input_parameters character varying[] DEFAULT NULL::character varying[], IN p_output_parameters character varying[] DEFAULT NULL::character varying[], IN p_condition_type character varying DEFAULT NULL::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_accept_modal boolean DEFAULT NULL::boolean, IN p_id uuid DEFAULT NULL::uuid, IN p_commit_tx boolean DEFAULT false, IN p_created_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO page.t_page_processing
    (id, id_page, process_seq, process_name, process_type, request_name, success_message, 
     error_message, process_code, input_parameters, output_parameters, condition_type, 
     condition_first, condition_first_input, condition_second, condition_second_input, 
     accept_modal, commit_tx,created_by,created_on, last_updated_by,last_updated_on,id_source)
  VALUES 
    (l_id, p_id_page, p_process_seq, p_process_name, p_process_type, p_request_name, p_success_message, p_error_message, p_process_code,
     p_input_parameters, p_output_parameters, p_condition_type, p_condition_first, p_condition_first_input, p_condition_second, p_condition_second_input,
     p_accept_modal, p_commit_tx,p_created_by,current_timestamp, p_created_by,current_timestamp,p_id_source);
END;
$$;


ALTER PROCEDURE page.p_create_page_processing(IN p_id_page uuid, IN p_id_source integer, IN p_process_seq integer, IN p_process_name character varying, IN p_process_type character varying, IN p_process_code text, IN p_request_name character varying, IN p_success_message character varying, IN p_error_message character varying, IN p_input_parameters character varying[], IN p_output_parameters character varying[], IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_accept_modal boolean, IN p_id uuid, IN p_commit_tx boolean, IN p_created_by character varying) OWNER TO xrad_user;

--
-- Name: p_create_page_validation(uuid, character varying, integer, text, character varying, uuid, uuid, integer, character varying[], text, character varying[], character varying, uuid, text, character varying, text, character varying[], text, character varying[], character varying, character varying); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_create_page_validation(IN p_id_page uuid, IN p_validation_name character varying, IN p_validation_sequence integer, IN p_validation_first text, IN p_validation_type character varying, IN p_id uuid DEFAULT NULL::uuid, IN p_id_region uuid DEFAULT NULL::uuid, IN p_id_source integer DEFAULT NULL::integer, IN p_validation_first_input character varying[] DEFAULT NULL::character varying[], IN p_validation_second text DEFAULT NULL::text, IN p_validation_second_input character varying[] DEFAULT NULL::character varying[], IN p_associated_item character varying DEFAULT NULL::character varying, IN p_associated_column uuid DEFAULT NULL::uuid, IN p_error_message text DEFAULT NULL::text, IN p_condition_type character varying DEFAULT NULL::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_condition_scope character varying DEFAULT 'ONCE'::character varying, IN p_created_by character varying DEFAULT NULL::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN
  INSERT INTO page.t_page_validations(id,
      id_page,
      id_region,
      validation_name,
      validation_sequence,
      validation_first,
      validation_first_input,
      validation_second,
      validation_second_input,
      validation_type,
      associated_item,
      associated_column,
      error_message,
      condition_type,
      condition_first,
      condition_first_input,
      condition_second,
      condition_second_input,
      condition_scope,
      created_by,
      created_on,
      last_updated_by,
      last_updated_on,
      id_source)
  VALUES (l_id,
      p_id_page,
      p_id_region,
      p_validation_name,
      p_validation_sequence,
      p_validation_first,
      p_validation_first_input,
      p_validation_second,
      p_validation_second_input,
      p_validation_type,
      p_associated_item,
      p_associated_column,
      p_error_message,
      p_condition_type,
      p_condition_first,
      p_condition_first_input,
      p_condition_second,
      p_condition_second_input,
      p_condition_scope,
      p_created_by,
      CURRENT_TIMESTAMP,
      p_created_by,
      CURRENT_TIMESTAMP,
      p_id_source);
END;
$$;


ALTER PROCEDURE page.p_create_page_validation(IN p_id_page uuid, IN p_validation_name character varying, IN p_validation_sequence integer, IN p_validation_first text, IN p_validation_type character varying, IN p_id uuid, IN p_id_region uuid, IN p_id_source integer, IN p_validation_first_input character varying[], IN p_validation_second text, IN p_validation_second_input character varying[], IN p_associated_item character varying, IN p_associated_column uuid, IN p_error_message text, IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_condition_scope character varying, IN p_created_by character varying) OWNER TO xrad_user;

--
-- Name: p_create_rest_call(uuid, integer, integer, character varying, character varying, text, character varying, json, json, character varying, json, text, character varying[], character varying, json, text, json, character varying[], character varying, character varying, character varying, character varying, text, character varying[], text, character varying[], boolean, boolean, character varying, uuid); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_create_rest_call(IN p_id_page uuid, IN p_id_source integer, IN p_rest_seq integer, IN p_rest_name character varying, IN p_rest_type character varying, IN p_url_address text, IN p_http_method character varying, IN p_http_headers json DEFAULT NULL::json, IN p_query_params json DEFAULT NULL::json, IN p_payload_type character varying DEFAULT 'NONE'::character varying, IN p_payload_params json DEFAULT NULL::json, IN p_payload_source text DEFAULT NULL::text, IN p_payload_source_input character varying[] DEFAULT NULL::character varying[], IN p_resp_type character varying DEFAULT 'NONE'::character varying, IN p_resp_params json DEFAULT NULL::json, IN p_resp_source text DEFAULT NULL::text, IN p_resp_source_input json DEFAULT NULL::json, IN p_resp_output character varying[] DEFAULT NULL::character varying[], IN p_request_name character varying DEFAULT NULL::character varying, IN p_success_message character varying DEFAULT NULL::character varying, IN p_error_message character varying DEFAULT NULL::character varying, IN p_condition_type character varying DEFAULT 'ALWAYS'::character varying, IN p_condition_first text DEFAULT NULL::text, IN p_condition_first_input character varying[] DEFAULT NULL::character varying[], IN p_condition_second text DEFAULT NULL::text, IN p_condition_second_input character varying[] DEFAULT NULL::character varying[], IN p_accept_modal boolean DEFAULT NULL::boolean, IN p_commit_tx boolean DEFAULT false, IN p_created_by character varying DEFAULT NULL::character varying, IN p_id uuid DEFAULT NULL::uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id uuid := coalesce(p_id,uuid_generate_v4());
BEGIN

	INSERT INTO page.t_rest_calls
		(id,id_page,id_source,rest_name,rest_seq,rest_type, url_address, http_method, http_headers,
	   query_params, payload_type, payload_params, payload_source, payload_source_input,
	   resp_type, resp_params, resp_source, resp_source_input, resp_output, request_name,
  	 success_message, error_message, condition_type, condition_first, condition_first_input,
  	 condition_second, condition_second_input, accept_modal, commit_tx, created_by, created_on,
  	 last_updated_by, last_updated_on)
	VALUES 
  	(l_id,p_id_page,p_id_source,p_rest_name,p_rest_seq,p_rest_type,p_url_address,p_http_method
		,p_http_headers,p_query_params,p_payload_type,p_payload_params,p_payload_source,p_payload_source_input
	  ,p_resp_type,p_resp_params,p_resp_source,p_resp_source_input,p_resp_output,p_request_name,p_success_message
		,p_error_message,p_condition_type,p_condition_first,p_condition_first_input,p_condition_second
		,p_condition_second_input,p_accept_modal,p_commit_tx,p_created_by,current_timestamp,p_created_by
		,current_timestamp);
      
END;
$$;


ALTER PROCEDURE page.p_create_rest_call(IN p_id_page uuid, IN p_id_source integer, IN p_rest_seq integer, IN p_rest_name character varying, IN p_rest_type character varying, IN p_url_address text, IN p_http_method character varying, IN p_http_headers json, IN p_query_params json, IN p_payload_type character varying, IN p_payload_params json, IN p_payload_source text, IN p_payload_source_input character varying[], IN p_resp_type character varying, IN p_resp_params json, IN p_resp_source text, IN p_resp_source_input json, IN p_resp_output character varying[], IN p_request_name character varying, IN p_success_message character varying, IN p_error_message character varying, IN p_condition_type character varying, IN p_condition_first text, IN p_condition_first_input character varying[], IN p_condition_second text, IN p_condition_second_input character varying[], IN p_accept_modal boolean, IN p_commit_tx boolean, IN p_created_by character varying, IN p_id uuid) OWNER TO xrad_user;

--
-- Name: p_delete_folder(integer); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_delete_folder(IN p_id integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec record;
BEGIN
  if p_id = -1 then
  	raise 'Can''t delete root folder';
  end if;
  
  for l_rec in 
    with recursive x as 
     (select t.id, t.id_parent from page.t_folders t where t.id = p_id
      union all
      select f.id, f.id_parent from page.t_folders f, x where f.id_parent = x.id)
    select * from x
  loop  
    update page.t_folder_page set id_folder = -1 where id_folder = l_rec.id;
    delete from page.t_folder_groups g where g.id_folder = l_rec.id;
    delete from page.t_folder_users u where u.id_folder = l_rec.id;
    delete from page.t_folders f where f.id = l_rec.id;
  end loop;
      
END;
$$;


ALTER PROCEDURE page.p_delete_folder(IN p_id integer) OWNER TO xrad_user;

--
-- Name: p_delete_group(integer); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_delete_group(IN p_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
	update page.t_pages s set id_group = null where s.id_group = p_id;  
  delete from page.t_page_groups g where g.id = p_id;  
END;
$$;


ALTER PROCEDURE page.p_delete_group(IN p_id integer) OWNER TO xrad_user;

--
-- Name: p_delete_page(uuid); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_delete_page(IN p_id uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_reg_id uuid;
BEGIN
  delete from page.t_page_branches b where b.id_page = p_id;
  delete from page.t_page_processing p where p.id_page = p_id;  
  delete from dg.t_dg_processing p where p.id_page = p_id;
  delete from page.t_rest_calls p where p.id_page = p_id;
  delete from page.t_page_validations v where v.id_page = p_id;
  delete from page.t_page_downloads d where d.id_page = p_id;
  delete from da.t_actions a where a.id_page = p_id;
  delete from da.t_events e where e.id_page = p_id;
  delete from button.t_buttons b where b.id_page = p_id;
  
  delete from app.t_authentications a where a.id_page = p_id;
  
  delete from app.t_session_values v where exists
  (select 1 from item.t_page_items i where i.id_page = p_id and i.id = v.id_item);
  
  delete from item.t_page_items i where i.id_page = p_id;
  
  for l_reg_id in
    select r.id from region.t_regions r where r.id_page = p_id
  loop
    delete from cmp.t_calendars c where c.id = l_reg_id;
    delete from cmp.t_cards c where c.id = l_reg_id;
    delete from cmp.t_tree t where t.id = l_reg_id;
    delete from cmp.t_tiles t where t.id = l_reg_id;
    delete from cmp.t_chart_series s where s.id_region = l_reg_id;
    delete from cmp.t_charts c where c.id = l_reg_id;
    delete from cmp.t_chat c where c.id = l_reg_id;
    
    delete from cmp.t_report_conditions c where c.id_region = l_reg_id;
    delete from cmp.t_saved_reports c where c.id_region = l_reg_id;
    delete from cmp.t_report_columns c where c.id_region = l_reg_id;
    delete from cmp.t_report c where c.id = l_reg_id;
    
    delete from cmp.t_table_columns c where c.id_region = l_reg_id;
    delete from cmp.t_tables s where s.id = l_reg_id;
    
    delete from cmp.t_wizard w where w.id = l_reg_id;
    call dg.p_delete_grid(l_reg_id);
  end loop;  
  
  delete from region.t_regions r where r.id_page = p_id;    
  
  delete from page.t_folder_page p where p.id_page = p_id;
  delete from page.t_pages p where p.id = p_id;           
END;
$$;


ALTER PROCEDURE page.p_delete_page(IN p_id uuid) OWNER TO xrad_user;

--
-- Name: p_lock(character varying, uuid, text); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_lock(IN p_user character varying, IN p_id_page uuid, IN p_comment text)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec record;
BEGIN
  select * into l_rec from page.t_page_locks l where l.id_page = p_id_page;
  if FOUND then
  	raise 'Page is already locked by %', l_rec.locked_by;
  end if;
  
  INSERT INTO page.t_page_locks
	  (id_page,locked_by,locked_on,lock_comment)
	VALUES 
    (p_id_page,p_user,current_timestamp,p_comment); 
  
END;
$$;


ALTER PROCEDURE page.p_lock(IN p_user character varying, IN p_id_page uuid, IN p_comment text) OWNER TO xrad_user;

--
-- Name: p_move_folder(integer, integer, integer); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_move_folder(IN p_id integer, IN p_id_parent integer, IN p_seq integer DEFAULT NULL::integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_seq int := p_seq;
BEGIN
	if p_id = p_id_parent then
  	raise 'Can''t put folder into itself';
  end if;
  
  if l_seq is null then
    select max(s.folder_seq)+10 into l_seq
    from page.t_folders s where s.id_parent = p_id_parent;
  end if;
  
  update page.t_folders s 
  	 set id_parent = p_id_parent,
     		 folder_seq = p_seq
   where s.id = p_id;
  
END;
$$;


ALTER PROCEDURE page.p_move_folder(IN p_id integer, IN p_id_parent integer, IN p_seq integer) OWNER TO xrad_user;

--
-- Name: p_unlock(character varying, uuid); Type: PROCEDURE; Schema: page; Owner: xrad_user
--

CREATE PROCEDURE page.p_unlock(IN p_user character varying, IN p_id_page uuid)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec record;
  l_role varchar; 
BEGIN
  select * into l_rec from page.t_page_locks l where l.id_page = p_id_page;
  if NOT FOUND then
  	return;
  end if;
  
  select a.user_role into l_role from app.t_app_users a where a.user_name = p_user;
  
  if l_rec.locked_by != p_user and l_role != 'ADMIN' then
  	raise 'You can not unlock this page.';
  end if;
  
  delete from page.t_page_locks l where l.id = l_rec.id;  
  
END;
$$;


ALTER PROCEDURE page.p_unlock(IN p_user character varying, IN p_id_page uuid) OWNER TO xrad_user;

--
-- Name: logon_info(); Type: FUNCTION; Schema: pgaudit; Owner: pgaudit_owner
--

CREATE FUNCTION pgaudit.logon_info() RETURNS TABLE(last_success timestamp with time zone, last_failure timestamp with time zone, failures_since_last_success integer)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
begin
    return query
    (
        select logon.last_success,
               logon.last_failure,
               logon.failures_since_last_success
          from pgaudit.logon
         where logon.user_name = session_user
    );
end
$$;


ALTER FUNCTION pgaudit.logon_info() OWNER TO pgaudit_owner;

--
-- Name: diff_tables(); Type: FUNCTION; Schema: public; Owner: app_user
--

CREATE FUNCTION public.diff_tables() RETURNS TABLE(table_name text, change_type text, change_count bigint, change_details text)
    LANGUAGE plpgsql
    AS $$
                    BEGIN
                        -- Пример реализации функции diff_tables
                        -- Здесь должна быть логика сравнения таблиц
                        RETURN QUERY
                        SELECT 
                            t.table_name::text,
                            'INFO'::text as change_type,
                            t.table_rows::bigint as change_count,
                            ('Таблица содержит ' || COALESCE(t.table_rows::text, '0') || ' строк')::text as change_details
                        FROM (
                            SELECT 
                                schemaname || '.' || tablename as table_name,
                                n_tup_ins + n_tup_upd + n_tup_del as table_rows
                            FROM pg_stat_user_tables 
                            WHERE schemaname NOT IN ('information_schema', 'pg_catalog')
                            LIMIT 10
                        ) t;
                    END;
                    $$;


ALTER FUNCTION public.diff_tables() OWNER TO app_user;

--
-- Name: f_create_region(uuid, integer, character varying, character varying, character varying, boolean, integer, uuid, uuid, character varying, character varying, boolean, boolean, text, character varying[], text, character varying[], integer, character varying, text, character varying[], bigint, character varying, text, boolean, jsonb, character varying, boolean, integer, boolean); Type: FUNCTION; Schema: region; Owner: xrad_user
--

CREATE FUNCTION region.f_create_region(p_id_page uuid, p_seq integer, p_static_id character varying, p_comp_type character varying, p_condition_type character varying, p_start_new_row boolean, p_id_source integer, p_id uuid DEFAULT NULL::uuid, p_id_parent uuid DEFAULT NULL::uuid, p_position character varying DEFAULT NULL::character varying, p_title character varying DEFAULT NULL::character varying, p_toggle boolean DEFAULT NULL::boolean, p_active boolean DEFAULT NULL::boolean, p_condition_first text DEFAULT NULL::text, p_condition_first_input character varying[] DEFAULT NULL::character varying[], p_condition_second text DEFAULT NULL::text, p_condition_second_input character varying[] DEFAULT NULL::character varying[], p_col_span integer DEFAULT NULL::integer, p_source_type character varying DEFAULT NULL::character varying, p_source_text text DEFAULT NULL::text, p_source_input character varying[] DEFAULT NULL::character varying[], p_id_list bigint DEFAULT NULL::bigint, p_class character varying DEFAULT NULL::character varying, p_component_classes text DEFAULT NULL::text, p_show_header boolean DEFAULT NULL::boolean, p_settings jsonb DEFAULT NULL::jsonb, p_created_by character varying DEFAULT NULL::character varying, p_generic_columns boolean DEFAULT false, p_generic_cols_count integer DEFAULT NULL::integer, p_store_state boolean DEFAULT false) RETURNS uuid
    LANGUAGE plpgsql
    AS $$
declare
  l_id uuid := coalesce(p_id,uuid_generate_v4());
begin
insert into region.t_regions
  (id,id_page,id_parent,position,seq,static_id,title,toggle,active,comp_type,
   condition_type,condition_first,condition_first_input,condition_second,
   condition_second_input,col_span,source_type,source_text,source_input,
   id_list,class,component_classes,show_header,start_new_row,
   settings,created_by,created_on,last_updated_by,last_updated_on,id_source,
   generic_columns,generic_cols_count,store_state)
VALUES (l_id,p_id_page,p_id_parent,p_position,p_seq,p_static_id,p_title,
			  p_toggle,p_active,p_comp_type,p_condition_type,p_condition_first,
        p_condition_first_input,p_condition_second,p_condition_second_input,
        p_col_span,p_source_type,p_source_text,p_source_input,p_id_list,
        p_class,p_component_classes,p_show_header,p_start_new_row,
        p_settings,p_created_by,current_timestamp,p_created_by,current_timestamp,p_id_source,
        p_generic_columns,p_generic_cols_count,p_store_state);
return l_id;
end;
$$;


ALTER FUNCTION region.f_create_region(p_id_page uuid, p_seq integer, p_static_id character varying, p_comp_type character varying, p_condition_type character varying, p_start_new_row boolean, p_id_source integer, p_id uuid, p_id_parent uuid, p_position character varying, p_title character varying, p_toggle boolean, p_active boolean, p_condition_first text, p_condition_first_input character varying[], p_condition_second text, p_condition_second_input character varying[], p_col_span integer, p_source_type character varying, p_source_text text, p_source_input character varying[], p_id_list bigint, p_class character varying, p_component_classes text, p_show_header boolean, p_settings jsonb, p_created_by character varying, p_generic_columns boolean, p_generic_cols_count integer, p_store_state boolean) OWNER TO xrad_user;

--
-- Name: f_get_link(text, character varying); Type: FUNCTION; Schema: utils; Owner: xrad_user
--

CREATE FUNCTION utils.f_get_link(p_link text, p_selector character varying DEFAULT NULL::character varying) RETURNS text
    LANGUAGE plpgsql
    AS $_$
DECLARE
  l_page_num varchar;
  l_rec   record;
  l_tpl   text := $q$javascript:jsAPI.modal.open({page:'#LINK#',title:'#TITLE#',selector:'#SELECTOR#'#WIDTH#});$q$;
BEGIN
  if p_link ~* '^\/content\/\d*.*' then
  	l_page_num := replace(substring(p_link from '\/\d{1,}'),'/','');
    
    select s.page_mode, s.page_name, s.modal_width into l_rec
    from page.t_pages s where s.page_num = l_page_num::int; 
    
    if l_rec.page_mode = 'MODAL' then
      l_tpl := replace(l_tpl,'#LINK#',p_link);
      l_tpl := replace(l_tpl,'#TITLE#',l_rec.page_name);
      l_tpl := replace(l_tpl,'#SELECTOR#',coalesce(p_selector,'main'));            
	  if l_rec.modal_width is not null then
      	 l_tpl := replace(l_tpl,'#WIDTH#',',width:'||l_rec.modal_width);
      else
         l_tpl := replace(l_tpl,'#WIDTH#','');
      end if;          
                
      return l_tpl;
    else
      return p_link;  
    end if;        
  else
  	return p_link;
  end if;

END;
$_$;


ALTER FUNCTION utils.f_get_link(p_link text, p_selector character varying) OWNER TO xrad_user;

--
-- Name: f_page_id(integer); Type: FUNCTION; Schema: utils; Owner: xrad_user
--

CREATE FUNCTION utils.f_page_id(p_num integer) RETURNS uuid
    LANGUAGE sql
    AS $$
select s.id from page.t_pages s where s.page_num = p_num;
$$;


ALTER FUNCTION utils.f_page_id(p_num integer) OWNER TO xrad_user;

--
-- Name: f_page_num(uuid); Type: FUNCTION; Schema: utils; Owner: xrad_user
--

CREATE FUNCTION utils.f_page_num(p_id_page uuid) RETURNS integer
    LANGUAGE sql
    AS $$
select s.page_num from page.t_pages s where s.id = p_id_page;
$$;


ALTER FUNCTION utils.f_page_num(p_id_page uuid) OWNER TO xrad_user;

--
-- Name: f_replace_array_names(character varying[], character varying, character varying); Type: FUNCTION; Schema: utils; Owner: xrad_user
--

CREATE FUNCTION utils.f_replace_array_names(p_array character varying[], p_new_num character varying, p_old_num character varying) RETURNS character varying[]
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_ret varchar[];
  l_var varchar;
BEGIN
  if cardinality(p_array) = 0 or p_array is null then
    return null;
  end if;

  FOREACH l_var IN ARRAY p_array LOOP
  	l_ret := l_ret||utils.f_replace_item_name(l_var,p_new_num,p_old_num);
  END LOOP;
  
  RETURN l_ret;
END;
$$;


ALTER FUNCTION utils.f_replace_array_names(p_array character varying[], p_new_num character varying, p_old_num character varying) OWNER TO xrad_user;

--
-- Name: f_replace_item_name(character varying, character varying, character varying); Type: FUNCTION; Schema: utils; Owner: xrad_user
--

CREATE FUNCTION utils.f_replace_item_name(p_item_name character varying, p_new_num character varying, p_old_num character varying) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
declare
 l_global boolean;
 l_is_item boolean;
BEGIN
  SELECT EXISTS (SELECT FROM item.t_global_items i where i.item_name = p_item_name) into l_global;
  
  if l_global then
    return p_item_name;
  end if; 	
  
  l_is_item := exists(select from item.t_page_items i where i.name = p_item_name);

  if p_item_name ~* '^P[\d]*' then
  	if p_item_name ~* ('^P'||p_old_num) then
    	return substring(p_item_name,1,1)||p_new_num||substring(p_item_name,length(p_old_num)+2);
    else
      return p_item_name;
    end if;
  end if;
  
  if l_is_item then
    return p_new_num||'_'||p_item_name; 
  end if;
  
  return p_item_name;
  		
END;
$$;


ALTER FUNCTION utils.f_replace_item_name(p_item_name character varying, p_new_num character varying, p_old_num character varying) OWNER TO xrad_user;

--
-- Name: f_replace_json_names(json, character varying, character varying); Type: FUNCTION; Schema: utils; Owner: xrad_user
--

CREATE FUNCTION utils.f_replace_json_names(p_json json, p_new_num character varying, p_old_num character varying) RETURNS json
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_rec record;
  l_new varchar;
  l_ret text := p_json::text;
BEGIN
  for l_rec in
    select distinct entries from regexp_matches(p_json::text,'"(P[\d].*?)"','g') entries
  loop
  	l_new := utils.f_replace_item_name(l_rec.entries[1],p_new_num,p_old_num);
    l_ret := replace(l_ret,l_rec.entries[1],l_new);
  end loop;
  
  
  return l_ret::json;
END;
$$;


ALTER FUNCTION utils.f_replace_json_names(p_json json, p_new_num character varying, p_old_num character varying) OWNER TO xrad_user;

--
-- Name: p_end_patching(); Type: PROCEDURE; Schema: ver; Owner: xrad_user
--

CREATE PROCEDURE ver.p_end_patching()
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_ver varchar;
  l_cnt int;
BEGIN
  l_ver := current_setting('xrad.patch_number');
  
  update ver.t_patches set end_install_time = clock_timestamp() where patch_number = l_ver;
  
  if not found then
    raise 'Current patch not found. Please retry again.';  
  end if;
  
  update ver.xrad_release set version_number = l_ver;
END;
$$;


ALTER PROCEDURE ver.p_end_patching() OWNER TO xrad_user;

--
-- Name: p_start_patching(character varying, character varying, character varying, character varying); Type: PROCEDURE; Schema: ver; Owner: xrad_user
--

CREATE PROCEDURE ver.p_start_patching(IN p_number character varying, IN p_pref character varying, IN p_name character varying, IN p_version character varying DEFAULT '1'::character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_ver varchar;  
BEGIN
  select version_number into l_ver from ver.xrad_release;
  
  if l_ver != p_pref then
    raise 'The current version of the application does not meet the patch requirements. Want %; have %',p_pref, l_ver;
  end if;

  INSERT INTO ver.t_patches
    (patch_number,patch_version,patch_name,start_install_time)
  VALUES 
    (p_number,p_version,p_name,CURRENT_TIMESTAMP);
    
  perform set_config('xrad.patch_number',p_number,true);
  
END;
$$;


ALTER PROCEDURE ver.p_start_patching(IN p_number character varying, IN p_pref character varying, IN p_name character varying, IN p_version character varying) OWNER TO xrad_user;

--
-- Name: t_sessions; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE UNLOGGED TABLE app.t_sessions (
    id bigint NOT NULL,
    cookie_value character varying(255),
    created_on timestamp(0) without time zone,
    idle_timeout_on timestamp(0) without time zone,
    life_timeout_on timestamp(0) without time zone,
    user_name character varying(255),
    salt bytea DEFAULT public.gen_random_bytes(10)
);


ALTER TABLE app.t_sessions OWNER TO xrad_user;

--
-- Name: t_app_sessions_id_seq; Type: SEQUENCE; Schema: app; Owner: xrad_user
--

CREATE SEQUENCE app.t_app_sessions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE app.t_app_sessions_id_seq OWNER TO xrad_user;

--
-- Name: t_app_sessions_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: xrad_user
--

ALTER SEQUENCE app.t_app_sessions_id_seq OWNED BY app.t_sessions.id;


--
-- Name: t_app_user_group_access; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE TABLE app.t_app_user_group_access (
    id integer NOT NULL,
    id_user integer,
    id_group integer,
    created_by character varying(500),
    date_created timestamp without time zone
);


ALTER TABLE app.t_app_user_group_access OWNER TO xrad_user;

--
-- Name: t_app_user_group_access_id_seq; Type: SEQUENCE; Schema: app; Owner: xrad_user
--

CREATE SEQUENCE app.t_app_user_group_access_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 2147483647
    CACHE 1;


ALTER TABLE app.t_app_user_group_access_id_seq OWNER TO xrad_user;

--
-- Name: t_app_user_group_access_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: xrad_user
--

ALTER SEQUENCE app.t_app_user_group_access_id_seq OWNED BY app.t_app_user_group_access.id;


--
-- Name: t_app_user_groups; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE TABLE app.t_app_user_groups (
    id integer NOT NULL,
    group_name character varying(500),
    created_by character varying(500),
    date_created timestamp without time zone
);


ALTER TABLE app.t_app_user_groups OWNER TO xrad_user;

--
-- Name: t_app_user_groups_id_seq; Type: SEQUENCE; Schema: app; Owner: xrad_user
--

CREATE SEQUENCE app.t_app_user_groups_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 2147483647
    CACHE 1;


ALTER TABLE app.t_app_user_groups_id_seq OWNER TO xrad_user;

--
-- Name: t_app_user_groups_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: xrad_user
--

ALTER SEQUENCE app.t_app_user_groups_id_seq OWNED BY app.t_app_user_groups.id;


--
-- Name: t_app_users; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE TABLE app.t_app_users (
    id_user integer NOT NULL,
    user_name character varying(100) NOT NULL,
    first_name character varying(255),
    last_name character varying(255),
    creation_date timestamp without time zone NOT NULL,
    created_by character varying(255),
    last_update_date timestamp without time zone NOT NULL,
    last_updated_by character varying(255),
    email_address character varying(240),
    password text NOT NULL,
    last_login timestamp without time zone,
    builder_login_count integer DEFAULT 0,
    account_locked boolean DEFAULT false,
    account_expiry timestamp without time zone,
    failed_access_attempts integer DEFAULT 0,
    last_failed_login timestamp without time zone,
    user_role character varying(50) DEFAULT 'VIEW'::character varying NOT NULL,
    interface_lang character varying(10) DEFAULT 'en'::character varying NOT NULL,
    CONSTRAINT chk_app_users_role CHECK (((user_role)::text = ANY (ARRAY[('ADMIN'::character varying)::text, ('DEVELOPER'::character varying)::text, ('VIEW'::character varying)::text])))
);


ALTER TABLE app.t_app_users OWNER TO xrad_user;

--
-- Name: t_app_users_id_user_seq; Type: SEQUENCE; Schema: app; Owner: xrad_user
--

CREATE SEQUENCE app.t_app_users_id_user_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE app.t_app_users_id_user_seq OWNER TO xrad_user;

--
-- Name: t_app_users_id_user_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: xrad_user
--

ALTER SEQUENCE app.t_app_users_id_user_seq OWNED BY app.t_app_users.id_user;


--
-- Name: t_auth_list; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE TABLE app.t_auth_list (
    id integer NOT NULL,
    auth_name character varying(500),
    auth_type character varying(50),
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone
);


ALTER TABLE app.t_auth_list OWNER TO xrad_user;

--
-- Name: t_auth_list_id_seq; Type: SEQUENCE; Schema: app; Owner: xrad_user
--

CREATE SEQUENCE app.t_auth_list_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 2147483647
    CACHE 1;


ALTER TABLE app.t_auth_list_id_seq OWNER TO xrad_user;

--
-- Name: t_auth_list_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: xrad_user
--

ALTER SEQUENCE app.t_auth_list_id_seq OWNED BY app.t_auth_list.id;


--
-- Name: t_authentications; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE TABLE app.t_authentications (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_page uuid NOT NULL,
    auth_seq integer,
    auth_name character varying(500) NOT NULL,
    auth_type character varying(50) DEFAULT 'CUSTOM'::character varying,
    id_source integer NOT NULL,
    auth_code text,
    auth_code_input character varying(100)[],
    post_login_func text,
    input_params character varying(100)[],
    output_params character varying(100)[],
    condition_type character varying(500) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    ldap_user_item character varying(500),
    ldap_pass_item character varying(500),
    CONSTRAINT check_auth_type CHECK (((auth_type)::text = ANY (ARRAY[('CUSTOM'::character varying)::text, ('LDAP'::character varying)::text, ('MICROSOFT_LDAP'::character varying)::text, ('KERBEROS_SSO'::character varying)::text, ('MICROSOFT_KERBEROS_SSO'::character varying)::text, ('OIDC'::character varying)::text])))
);


ALTER TABLE app.t_authentications OWNER TO xrad_user;

--
-- Name: t_authorization_schemes; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE TABLE app.t_authorization_schemes (
    id bigint DEFAULT nextval(('app.t_authorization_schemes_id_seq'::text)::regclass) NOT NULL,
    name character varying(500) NOT NULL,
    source text NOT NULL,
    input character varying(100)[],
    error_message text NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    id_source integer NOT NULL
);


ALTER TABLE app.t_authorization_schemes OWNER TO xrad_user;

--
-- Name: COLUMN t_authorization_schemes.id; Type: COMMENT; Schema: app; Owner: xrad_user
--

COMMENT ON COLUMN app.t_authorization_schemes.id IS 'Идентификатор';


--
-- Name: COLUMN t_authorization_schemes.name; Type: COMMENT; Schema: app; Owner: xrad_user
--

COMMENT ON COLUMN app.t_authorization_schemes.name IS 'Название';


--
-- Name: COLUMN t_authorization_schemes.source; Type: COMMENT; Schema: app; Owner: xrad_user
--

COMMENT ON COLUMN app.t_authorization_schemes.source IS 'Код';


--
-- Name: COLUMN t_authorization_schemes.input; Type: COMMENT; Schema: app; Owner: xrad_user
--

COMMENT ON COLUMN app.t_authorization_schemes.input IS 'Входящие параметры';


--
-- Name: COLUMN t_authorization_schemes.error_message; Type: COMMENT; Schema: app; Owner: xrad_user
--

COMMENT ON COLUMN app.t_authorization_schemes.error_message IS 'Текст ошибки';


--
-- Name: t_authorization_schemes_id_seq; Type: SEQUENCE; Schema: app; Owner: xrad_user
--

CREATE SEQUENCE app.t_authorization_schemes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE app.t_authorization_schemes_id_seq OWNER TO xrad_user;

--
-- Name: t_data_sources; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE TABLE app.t_data_sources (
    id integer NOT NULL,
    source_name character varying(500) NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone
);


ALTER TABLE app.t_data_sources OWNER TO xrad_user;

--
-- Name: t_data_sources_id_seq; Type: SEQUENCE; Schema: app; Owner: xrad_user
--

CREATE SEQUENCE app.t_data_sources_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE app.t_data_sources_id_seq OWNER TO xrad_user;

--
-- Name: t_data_sources_id_seq; Type: SEQUENCE OWNED BY; Schema: app; Owner: xrad_user
--

ALTER SEQUENCE app.t_data_sources_id_seq OWNED BY app.t_data_sources.id;


--
-- Name: t_settings; Type: TABLE; Schema: app; Owner: xrad_user
--

CREATE TABLE app.t_settings (
    key character varying(1000),
    value text
);


ALTER TABLE app.t_settings OWNER TO xrad_user;

--
-- Name: t_global_items; Type: TABLE; Schema: item; Owner: xrad_user
--

CREATE TABLE item.t_global_items (
    item_name character varying(100) NOT NULL,
    is_temp boolean DEFAULT true,
    built_in boolean DEFAULT false NOT NULL,
    commentary text,
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    protection_level character(1) DEFAULT 'N'::bpchar NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone
);


ALTER TABLE item.t_global_items OWNER TO xrad_user;

--
-- Name: t_lists; Type: TABLE; Schema: list; Owner: xrad_user
--

CREATE TABLE list.t_lists (
    id bigint NOT NULL,
    name character varying(500) NOT NULL,
    list_type character varying(50) NOT NULL,
    list_query text,
    list_input character varying(100)[],
    breadcrumb boolean DEFAULT false,
    id_source integer NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    CONSTRAINT chk_list_type CHECK (((list_type)::text = ANY (ARRAY[('SQL_QUERY'::character varying)::text, ('STATIC'::character varying)::text, ('FUNCTION'::character varying)::text])))
);


ALTER TABLE list.t_lists OWNER TO xrad_user;

--
-- Name: t_pages; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_pages (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    page_name character varying(500),
    page_num integer NOT NULL,
    page_mode character varying(50) DEFAULT 'SIDEBAR'::character varying NOT NULL,
    id_auth bigint,
    javascript_code text,
    javascript_file_urls character varying(1000)[],
    inline_css text,
    css_file_urls character varying(1000)[],
    is_public boolean DEFAULT false,
    modal_width integer,
    page_protection boolean DEFAULT false,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    CONSTRAINT chk_page_mod CHECK (((page_mode)::text = ANY (ARRAY[('SIDEBAR'::character varying)::text, ('MODAL'::character varying)::text, ('MINIMAL'::character varying)::text, ('LOGIN'::character varying)::text])))
);


ALTER TABLE page.t_pages OWNER TO xrad_user;

--
-- Name: COLUMN t_pages.id; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_pages.id IS 'Идентификатор страницы';


--
-- Name: COLUMN t_pages.page_name; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_pages.page_name IS 'Наименование страницы';


--
-- Name: COLUMN t_pages.page_num; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_pages.page_num IS 'Номер страницы';


--
-- Name: COLUMN t_pages.page_mode; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_pages.page_mode IS 'Модальная или обычная';


--
-- Name: COLUMN t_pages.id_auth; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_pages.id_auth IS 'Схема авторизации';


--
-- Name: COLUMN t_pages.javascript_code; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_pages.javascript_code IS 'Функции js, загружаемые на страницу';


--
-- Name: COLUMN t_pages.javascript_file_urls; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_pages.javascript_file_urls IS 'Перечень внешних файлов js';


--
-- Name: COLUMN t_pages.inline_css; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_pages.inline_css IS 'Встраиваемый css';


--
-- Name: COLUMN t_pages.css_file_urls; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_pages.css_file_urls IS 'Перечень внешних файлов css';


--
-- Name: COLUMN t_pages.page_protection; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_pages.page_protection IS 'Включить защиту страницы (чексумма)';


--
-- Name: v_export_components; Type: VIEW; Schema: app; Owner: xrad_user
--

CREATE VIEW app.v_export_components AS
 SELECT 'PAGE'::text AS type_name,
    (s.id)::character varying AS id,
    ((s.page_num || '. '::text) || (s.page_name)::text) AS comp_name,
    s.last_updated_by,
    s.last_updated_on,
    1 AS weight
   FROM page.t_pages s
UNION ALL
 SELECT 'DATA_SOURCE'::text AS type_name,
    (s.id)::character varying AS id,
    s.source_name AS comp_name,
    COALESCE(s.last_updated_by, s.created_by) AS last_updated_by,
    COALESCE(s.last_updated_on, s.created_on) AS last_updated_on,
    100 AS weight
   FROM app.t_data_sources s
UNION ALL
 SELECT 'AUTHORIZATION'::text AS type_name,
    (s.id)::character varying AS id,
    s.name AS comp_name,
    COALESCE(s.last_updated_by, s.created_by) AS last_updated_by,
    COALESCE(s.last_updated_on, s.created_on) AS last_updated_on,
    90 AS weight
   FROM app.t_authorization_schemes s
UNION ALL
 SELECT 'AUTHENTICATION'::text AS type_name,
    (s.id)::character varying AS id,
    s.auth_name AS comp_name,
    COALESCE(s.last_updated_by, s.created_by) AS last_updated_by,
    COALESCE(s.last_updated_on, s.created_on) AS last_updated_on,
    90 AS weight
   FROM app.t_auth_list s
UNION ALL
 SELECT 'APP_PROCESS'::text AS type_name,
    (p.id)::character varying AS id,
    p.process_name AS comp_name,
    COALESCE(p.last_updated_by, p.created_by) AS last_updated_by,
    COALESCE(p.last_updated_on, p.created_on) AS last_updated_on,
    80 AS weight
   FROM app.t_app_processing p
UNION ALL
 SELECT 'APP_ITEM'::text AS type_name,
    (i.id)::character varying AS id,
    i.item_name AS comp_name,
    COALESCE(i.last_updated_by, i.created_by) AS last_updated_by,
    COALESCE(i.last_updated_on, i.created_on) AS last_updated_on,
    70 AS weight
   FROM item.t_global_items i
  WHERE (NOT i.built_in)
UNION ALL
 SELECT 'LIST'::text AS type_name,
    (s.id)::character varying AS id,
    s.name AS comp_name,
    COALESCE(s.last_updated_by, s.created_by) AS last_updated_by,
    COALESCE(s.last_updated_on, s.created_on) AS last_updated_on,
    60 AS weight
   FROM list.t_lists s;


ALTER TABLE app.v_export_components OWNER TO xrad_user;

--
-- Name: t_buttons; Type: TABLE; Schema: button; Owner: xrad_user
--

CREATE TABLE button.t_buttons (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_page uuid NOT NULL,
    id_region uuid NOT NULL,
    sequence integer,
    name character varying(1000) NOT NULL,
    static_id character varying(1000),
    alias character varying(1000),
    condition_type character varying(100),
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    redirect_url character varying,
    "position" character varying(50),
    class character varying(500),
    id_item uuid,
    location character varying(50) DEFAULT 'REGION'::character varying,
    id_list bigint,
    button_action character varying(100) DEFAULT 'SUBMIT'::character varying,
    col_span integer,
    start_new_row boolean,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    id_source integer NOT NULL,
    link_target character varying(500),
    link_title text,
    link_class text
);


ALTER TABLE button.t_buttons OWNER TO xrad_user;

--
-- Name: COLUMN t_buttons.location; Type: COMMENT; Schema: button; Owner: xrad_user
--

COMMENT ON COLUMN button.t_buttons.location IS 'Расположение кнопки';


--
-- Name: v_buttons; Type: VIEW; Schema: button; Owner: xrad_user
--

CREATE VIEW button.v_buttons AS
 SELECT COALESCE(s.static_id, (('btn_'::text || ((s.id)::character varying)::text))::character varying) AS id,
    s.static_id,
    s.alias,
        CASE
            WHEN ((s.button_action)::text = 'DYNAMIC'::text) THEN 'javascript:void(0)'::text
            ELSE utils.f_get_link((s.redirect_url)::text, (('#'::text || (COALESCE(s.static_id, (('btn_'::text || ((s.id)::character varying)::text))::character varying))::text))::character varying)
        END AS redirect_url,
    s."position",
    s.class,
    s.id_item,
    s.condition_type,
    s.condition_first,
    s.condition_first_input,
    s.condition_second,
    s.condition_second_input,
    s.id_list,
    s.button_action,
    s.id_region,
    s.location,
    s.sequence,
    s.col_span,
    s.start_new_row,
    s.id_source,
    s.link_target,
    s.link_class,
    s.link_title
   FROM button.t_buttons s;


ALTER TABLE button.v_buttons OWNER TO xrad_user;

--
-- Name: t_calendars; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_calendars (
    id uuid NOT NULL,
    display_column character varying(100) NOT NULL,
    start_column character varying(100) NOT NULL,
    end_column character varying(100),
    pkey_column character varying(100),
    height integer,
    views character varying(100)[],
    show_time boolean DEFAULT false NOT NULL,
    drag_drop boolean DEFAULT false NOT NULL,
    show_tooltip boolean DEFAULT false NOT NULL,
    show_weekend boolean DEFAULT false NOT NULL,
    view_link text,
    id_page uuid NOT NULL,
    css_column character varying(100)
);


ALTER TABLE cmp.t_calendars OWNER TO xrad_user;

--
-- Name: t_cards; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_cards (
    id uuid NOT NULL,
    theme character varying(100),
    columns character varying(100),
    id_page uuid NOT NULL,
    CONSTRAINT chk_cards_theme CHECK (((theme)::text = ANY (ARRAY[('basic'::character varying)::text, ('featured'::character varying)::text, ('block'::character varying)::text])))
);


ALTER TABLE cmp.t_cards OWNER TO xrad_user;

--
-- Name: COLUMN t_cards.id; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_cards.id IS 'ИД компонента';


--
-- Name: COLUMN t_cards.theme; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_cards.theme IS 'Тип стиля';


--
-- Name: COLUMN t_cards.columns; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_cards.columns IS 'Расположение';


--
-- Name: t_chart_series; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_chart_series (
    id_series uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_region uuid NOT NULL,
    name character varying(1000) NOT NULL,
    seq integer NOT NULL,
    value_column character varying(50) NOT NULL,
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    id_page uuid NOT NULL
);


ALTER TABLE cmp.t_chart_series OWNER TO xrad_user;

--
-- Name: t_charts; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_charts (
    id uuid NOT NULL,
    chart_type character varying(50),
    category_column character varying(100),
    dynamic_load boolean DEFAULT false,
    width integer,
    height integer,
    id_page uuid NOT NULL
);


ALTER TABLE cmp.t_charts OWNER TO xrad_user;

--
-- Name: t_chat; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_chat (
    id uuid NOT NULL,
    id_page uuid NOT NULL,
    height character varying(50),
    max_height character varying(50),
    scroll_bottom boolean DEFAULT false
);


ALTER TABLE cmp.t_chat OWNER TO xrad_user;

--
-- Name: t_report; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_report (
    id uuid NOT NULL,
    enable_search boolean DEFAULT true NOT NULL,
    enable_pagination boolean DEFAULT true NOT NULL,
    enable_heading boolean DEFAULT true NOT NULL,
    row_limit integer DEFAULT 15 NOT NULL,
    appearance character varying(50) DEFAULT 'STANDART'::character varying NOT NULL,
    no_data_message text,
    id_page uuid NOT NULL,
    enable_actions boolean DEFAULT true NOT NULL,
    stripes boolean DEFAULT true NOT NULL,
    hover boolean DEFAULT true NOT NULL,
    cell_padding boolean DEFAULT true NOT NULL,
    row_border boolean DEFAULT true NOT NULL,
    head_wrap boolean DEFAULT true NOT NULL,
    cell_wrap boolean DEFAULT true NOT NULL,
    enable_download boolean DEFAULT false NOT NULL,
    csv_separator character(1),
    download_name character varying,
    csv_encoding character varying(50),
    download_formats character varying(50)[],
    enable_save_report boolean,
    enable_save_public_report boolean,
    save_public_auth bigint
);


ALTER TABLE cmp.t_report OWNER TO xrad_user;

--
-- Name: COLUMN t_report.id; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report.id IS 'ИД региона';


--
-- Name: COLUMN t_report.enable_search; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report.enable_search IS 'Включить поиск по таблице';


--
-- Name: COLUMN t_report.enable_pagination; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report.enable_pagination IS 'Включить пагинацию';


--
-- Name: COLUMN t_report.enable_heading; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report.enable_heading IS 'Включить заголовки колонок таблицы';


--
-- Name: COLUMN t_report.row_limit; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report.row_limit IS 'Ограничение строк на вывод';


--
-- Name: COLUMN t_report.no_data_message; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report.no_data_message IS 'Собщение для случаев когда нет данных';


--
-- Name: COLUMN t_report.enable_actions; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report.enable_actions IS 'Включить действия с репортом';


--
-- Name: t_report_columns; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_report_columns (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_region uuid NOT NULL,
    query_column_id integer NOT NULL,
    column_alias character varying(4000),
    column_display_seq integer NOT NULL,
    column_heading character varying(4000),
    column_type character varying(100) NOT NULL,
    column_link text,
    column_icon character varying(500),
    sortable boolean DEFAULT true NOT NULL,
    searchable boolean DEFAULT true NOT NULL,
    align character varying(10) DEFAULT 'left'::character varying NOT NULL,
    format_mask character varying(100),
    column_width character varying(50),
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    column_formating text,
    associated_item character varying(100),
    id_page uuid NOT NULL,
    generic boolean DEFAULT false NOT NULL,
    data_type character varying(50),
    link_target character varying(500),
    link_title text,
    link_class text,
    CONSTRAINT chk_column_align CHECK (((align)::text = ANY (ARRAY[('left'::character varying)::text, ('right'::character varying)::text, ('center'::character varying)::text])))
);


ALTER TABLE cmp.t_report_columns OWNER TO xrad_user;

--
-- Name: COLUMN t_report_columns.id; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.id IS 'ИД колонки';


--
-- Name: COLUMN t_report_columns.id_region; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.id_region IS 'ИД региона';


--
-- Name: COLUMN t_report_columns.query_column_id; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.query_column_id IS 'Позиция колонки в запросе';


--
-- Name: COLUMN t_report_columns.column_alias; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.column_alias IS 'Псевдоним колонки';


--
-- Name: COLUMN t_report_columns.column_display_seq; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.column_display_seq IS 'Позиция для отображения';


--
-- Name: COLUMN t_report_columns.column_heading; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.column_heading IS 'Название колонки для отображения';


--
-- Name: COLUMN t_report_columns.column_type; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.column_type IS 'Тип колонки';


--
-- Name: COLUMN t_report_columns.column_link; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.column_link IS 'Ссылка в колонке';


--
-- Name: COLUMN t_report_columns.column_icon; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.column_icon IS 'Иконка';


--
-- Name: COLUMN t_report_columns.sortable; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.sortable IS 'Возможна ли сортировка';


--
-- Name: COLUMN t_report_columns.searchable; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.searchable IS 'Возможен ли поиск';


--
-- Name: COLUMN t_report_columns.format_mask; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.format_mask IS 'Форматирование колонки';


--
-- Name: COLUMN t_report_columns.column_formating; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.column_formating IS 'Формат колонки';


--
-- Name: COLUMN t_report_columns.associated_item; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_columns.associated_item IS 'Связанный item name';


--
-- Name: t_report_conditions; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_report_conditions (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_page uuid NOT NULL,
    id_region uuid NOT NULL,
    name text,
    condition_type character varying(50) NOT NULL,
    column_name character varying(500),
    operator character varying(100) NOT NULL,
    value1 character varying(500),
    highlight_seq integer,
    condition_sql text,
    highlight_type character varying(50),
    bg_color character varying(10),
    font_color character varying(10),
    active boolean,
    id_report uuid NOT NULL,
    value2 character varying(500),
    CONSTRAINT chk_report_conditions_hl_type CHECK (((highlight_type)::text = ANY (ARRAY[('ROW'::character varying)::text, ('COLUMN'::character varying)::text])))
);


ALTER TABLE cmp.t_report_conditions OWNER TO xrad_user;

--
-- Name: TABLE t_report_conditions; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON TABLE cmp.t_report_conditions IS 'Пользовательские условия фильтрации отчета';


--
-- Name: COLUMN t_report_conditions.id_page; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_conditions.id_page IS 'ИД страницы';


--
-- Name: COLUMN t_report_conditions.id_region; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_conditions.id_region IS 'ИД региона';


--
-- Name: COLUMN t_report_conditions.name; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_conditions.name IS 'Название условия';


--
-- Name: COLUMN t_report_conditions.condition_type; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_conditions.condition_type IS 'Тип условия';


--
-- Name: COLUMN t_report_conditions.column_name; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_conditions.column_name IS 'Название колонки';


--
-- Name: COLUMN t_report_conditions.operator; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_conditions.operator IS 'Оператор';


--
-- Name: COLUMN t_report_conditions.value1; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_report_conditions.value1 IS 'Значение';


--
-- Name: t_saved_reports; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_saved_reports (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_session bigint,
    id_region uuid NOT NULL,
    id_page uuid NOT NULL,
    app_user character varying(500) NOT NULL,
    report_name character varying(1000),
    report_seq integer NOT NULL,
    is_private boolean DEFAULT false NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    sort_column character varying(4000),
    sort_order character varying(4),
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    pagination_row integer,
    id_base uuid,
    report_columns character varying[]
);


ALTER TABLE cmp.t_saved_reports OWNER TO xrad_user;

--
-- Name: t_table_columns; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_table_columns (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_region uuid NOT NULL,
    query_column_id integer NOT NULL,
    column_alias character varying(4000),
    column_display_seq integer NOT NULL,
    column_heading character varying(4000),
    column_type character varying(100) NOT NULL,
    column_link text,
    column_icon character varying(500),
    sortable boolean DEFAULT true NOT NULL,
    align character varying(10) DEFAULT 'left'::character varying NOT NULL,
    format_mask character varying(100),
    column_width character varying(50),
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    column_formating text,
    associated_item character varying(100),
    id_page uuid NOT NULL,
    generic boolean DEFAULT false NOT NULL,
    link_target character varying(500),
    link_title text,
    link_class text,
    CONSTRAINT chk_table_column_align CHECK (((align)::text = ANY (ARRAY[('left'::character varying)::text, ('right'::character varying)::text, ('center'::character varying)::text])))
);


ALTER TABLE cmp.t_table_columns OWNER TO xrad_user;

--
-- Name: t_tables; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_tables (
    id uuid NOT NULL,
    enable_pagination boolean DEFAULT true NOT NULL,
    enable_heading boolean DEFAULT true NOT NULL,
    row_limit integer DEFAULT 15 NOT NULL,
    appearance character varying(50) DEFAULT 'STANDART'::character varying NOT NULL,
    no_data_message text,
    id_page uuid NOT NULL,
    stripes boolean DEFAULT true NOT NULL,
    hover boolean DEFAULT true NOT NULL,
    cell_padding boolean DEFAULT true NOT NULL,
    row_border boolean DEFAULT true NOT NULL,
    head_wrap boolean DEFAULT true NOT NULL,
    cell_wrap boolean DEFAULT true NOT NULL
);


ALTER TABLE cmp.t_tables OWNER TO xrad_user;

--
-- Name: t_tiles; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_tiles (
    id uuid NOT NULL,
    id_page uuid NOT NULL,
    theme character varying(100) DEFAULT 'CLASSIC'::character varying NOT NULL,
    columns character varying(100) DEFAULT '2'::character varying NOT NULL,
    view character varying(50) DEFAULT 'GRID'::character varying NOT NULL,
    align character varying(50) DEFAULT 'center'::character varying NOT NULL,
    icon_contrast boolean DEFAULT true NOT NULL,
    title_column character varying(100) NOT NULL,
    text_column character varying(100),
    desc_column character varying(100),
    icon_column character varying(100),
    color_column character varying(100),
    CONSTRAINT t_tiles_chk CHECK (((theme)::text = ANY (ARRAY[('CLASSIC'::character varying)::text, ('CLASSIC_CONTRAST'::character varying)::text, ('HORIZONTAL'::character varying)::text, ('HORIZONTAL_CONTRAST'::character varying)::text])))
);


ALTER TABLE cmp.t_tiles OWNER TO xrad_user;

--
-- Name: t_tree; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_tree (
    id uuid NOT NULL,
    pkey_col character varying(100) NOT NULL,
    fkey_col character varying(100) NOT NULL,
    label_col character varying(100) NOT NULL,
    id_page uuid,
    link text,
    link_column character varying(100)
);


ALTER TABLE cmp.t_tree OWNER TO xrad_user;

--
-- Name: COLUMN t_tree.id; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_tree.id IS 'ИД компонента';


--
-- Name: COLUMN t_tree.pkey_col; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_tree.pkey_col IS 'Столбец с первичным ключем';


--
-- Name: COLUMN t_tree.fkey_col; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_tree.fkey_col IS 'Название столбца с вторичным ключем';


--
-- Name: COLUMN t_tree.label_col; Type: COMMENT; Schema: cmp; Owner: xrad_user
--

COMMENT ON COLUMN cmp.t_tree.label_col IS 'Название столбца с наименованием';


--
-- Name: t_wizard; Type: TABLE; Schema: cmp; Owner: xrad_user
--

CREATE TABLE cmp.t_wizard (
    id uuid NOT NULL,
    clickable boolean DEFAULT false NOT NULL,
    label_display character varying DEFAULT 'all'::character varying NOT NULL,
    orientation character varying DEFAULT 'horizontal'::character varying NOT NULL,
    id_page uuid NOT NULL,
    CONSTRAINT chk_wizard_label CHECK (((label_display)::text = ANY (ARRAY[('all'::character varying)::text, ('current'::character varying)::text, ('never'::character varying)::text]))),
    CONSTRAINT chk_wizard_orientation CHECK (((orientation)::text = ANY (ARRAY[('horizontal'::character varying)::text, ('vertical'::character varying)::text])))
);


ALTER TABLE cmp.t_wizard OWNER TO xrad_user;

--
-- Name: t_regions; Type: TABLE; Schema: region; Owner: xrad_user
--

CREATE TABLE region.t_regions (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_page uuid NOT NULL,
    id_parent uuid,
    "position" character varying(100),
    seq integer NOT NULL,
    static_id character varying(500) NOT NULL,
    title character varying(1000),
    toggle boolean DEFAULT false,
    active boolean DEFAULT false,
    comp_type character varying(100) NOT NULL,
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying NOT NULL,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    col_span integer DEFAULT 12,
    source_type character varying(50),
    source_text text,
    source_input character varying(100)[],
    id_list bigint,
    class character varying(500),
    component_classes text,
    show_header boolean DEFAULT true,
    start_new_row boolean DEFAULT true NOT NULL,
    settings jsonb,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    id_source integer NOT NULL,
    generic_columns boolean DEFAULT false,
    generic_cols_count integer,
    store_state boolean DEFAULT false
);


ALTER TABLE region.t_regions OWNER TO xrad_user;

--
-- Name: COLUMN t_regions.id; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.id IS 'ИД региона';


--
-- Name: COLUMN t_regions.id_page; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.id_page IS 'ИД страницы';


--
-- Name: COLUMN t_regions.id_parent; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.id_parent IS 'ИД родительского региона';


--
-- Name: COLUMN t_regions."position"; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions."position" IS 'Позиция на странице';


--
-- Name: COLUMN t_regions.seq; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.seq IS 'Последовательность отображения';


--
-- Name: COLUMN t_regions.static_id; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.static_id IS 'HTML ID';


--
-- Name: COLUMN t_regions.title; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.title IS 'Название';


--
-- Name: COLUMN t_regions.toggle; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.toggle IS 'Выводить как аккордеон';


--
-- Name: COLUMN t_regions.active; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.active IS 'Свернут/развернут';


--
-- Name: COLUMN t_regions.comp_type; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.comp_type IS 'Тип компонента';


--
-- Name: COLUMN t_regions.condition_type; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.condition_type IS 'Тип условия';


--
-- Name: COLUMN t_regions.condition_first; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.condition_first IS 'Первое условие';


--
-- Name: COLUMN t_regions.condition_first_input; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.condition_first_input IS 'Входные параметры первого';


--
-- Name: COLUMN t_regions.condition_second; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.condition_second IS 'Второе условие';


--
-- Name: COLUMN t_regions.condition_second_input; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.condition_second_input IS 'Входные параметры второго';


--
-- Name: COLUMN t_regions.col_span; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.col_span IS 'Сколько колонок занимает';


--
-- Name: COLUMN t_regions.source_type; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.source_type IS 'Тип источника';


--
-- Name: COLUMN t_regions.source_text; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.source_text IS 'Источник данных';


--
-- Name: COLUMN t_regions.source_input; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.source_input IS 'Параметры для источника';


--
-- Name: COLUMN t_regions.id_list; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.id_list IS 'Ссылка на лист';


--
-- Name: COLUMN t_regions.class; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.class IS 'Класс региона';


--
-- Name: COLUMN t_regions.show_header; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.show_header IS 'Отображение заголовка региона';


--
-- Name: COLUMN t_regions.start_new_row; Type: COMMENT; Schema: region; Owner: xrad_user
--

COMMENT ON COLUMN region.t_regions.start_new_row IS 'Перенести на новую строку';


--
-- Name: v_calendar_cols; Type: VIEW; Schema: cmp; Owner: xrad_user
--

CREATE VIEW cmp.v_calendar_cols AS
 SELECT c.pkey_column,
    c.display_column,
    c.start_column,
    c.end_column,
    c.css_column,
    utils.f_get_link(c.view_link, (('#'::text || (r.static_id)::text))::character varying) AS view_link,
    c.id
   FROM cmp.t_calendars c,
    region.t_regions r
  WHERE (r.id = c.id);


ALTER TABLE cmp.v_calendar_cols OWNER TO xrad_user;

--
-- Name: v_report; Type: VIEW; Schema: cmp; Owner: xrad_user
--

CREATE VIEW cmp.v_report AS
 SELECT r.id_page,
    cr.appearance,
    cr.enable_heading,
    cr.enable_pagination,
    cr.enable_search,
    cr.row_limit,
    cr.id
   FROM region.t_regions r,
    cmp.t_report cr
  WHERE (cr.id = r.id);


ALTER TABLE cmp.v_report OWNER TO xrad_user;

--
-- Name: v_report_columns; Type: VIEW; Schema: cmp; Owner: xrad_user
--

CREATE VIEW cmp.v_report_columns AS
 SELECT c.column_alias,
    c.column_heading,
    c.column_type,
    utils.f_get_link(c.column_link, (('#'::text || (r.static_id)::text))::character varying) AS column_link,
    c.column_icon,
    c.query_column_id,
    c.sortable,
    c.searchable,
    c.align,
    c.format_mask,
    c.column_width,
    c.column_formating,
    c.associated_item,
    c.condition_type,
    c.condition_first,
    c.condition_first_input,
    c.condition_second,
    c.condition_second_input,
    c.id_region,
    c.column_display_seq,
    c.data_type,
    c.link_class,
    c.link_target,
    c.link_title
   FROM cmp.t_report_columns c,
    region.t_regions r
  WHERE (c.id_region = r.id);


ALTER TABLE cmp.v_report_columns OWNER TO xrad_user;

--
-- Name: v_table_columns; Type: VIEW; Schema: cmp; Owner: xrad_user
--

CREATE VIEW cmp.v_table_columns AS
 SELECT c.column_alias,
    c.column_heading,
    c.column_type,
    utils.f_get_link(c.column_link, (('#'::text || (r.static_id)::text))::character varying) AS column_link,
    c.column_icon,
    c.query_column_id,
    c.sortable,
    c.align,
    c.format_mask,
    c.column_width,
    c.column_formating,
    c.associated_item,
    c.condition_type,
    c.condition_first,
    c.condition_first_input,
    c.condition_second,
    c.condition_second_input,
    c.id_region,
    c.column_display_seq,
    c.link_class,
    c.link_target,
    c.link_title
   FROM cmp.t_table_columns c,
    region.t_regions r
  WHERE (c.id_region = r.id);


ALTER TABLE cmp.v_table_columns OWNER TO xrad_user;

--
-- Name: v_tree; Type: VIEW; Schema: cmp; Owner: xrad_user
--

CREATE VIEW cmp.v_tree AS
 SELECT s.source_text,
    s.source_input,
    t.pkey_col,
    t.fkey_col,
    t.label_col,
    utils.f_get_link(t.link, (('#'::text || (s.static_id)::text))::character varying) AS link,
    t.link_column,
    t.id,
    s.id_source
   FROM region.t_regions s,
    cmp.t_tree t
  WHERE (s.id = t.id);


ALTER TABLE cmp.v_tree OWNER TO xrad_user;

--
-- Name: t_actions; Type: TABLE; Schema: da; Owner: xrad_user
--

CREATE TABLE da.t_actions (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_event uuid NOT NULL,
    id_page uuid NOT NULL,
    init_on_load boolean DEFAULT false,
    code text NOT NULL,
    sequence integer NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone
);


ALTER TABLE da.t_actions OWNER TO xrad_user;

--
-- Name: t_events; Type: TABLE; Schema: da; Owner: xrad_user
--

CREATE TABLE da.t_events (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_page uuid NOT NULL,
    event_name character varying(1000) NOT NULL,
    event_sequence integer NOT NULL,
    triggering_element_type character varying(50) NOT NULL,
    triggering_element character varying(4000),
    triggering_region_id uuid,
    triggering_button_id uuid,
    bind_event_type character varying(200) NOT NULL,
    bind_event_type_custom character varying(500),
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    id_source integer NOT NULL
);


ALTER TABLE da.t_events OWNER TO xrad_user;

--
-- Name: COLUMN t_events.id; Type: COMMENT; Schema: da; Owner: xrad_user
--

COMMENT ON COLUMN da.t_events.id IS 'ИД события';


--
-- Name: COLUMN t_events.id_page; Type: COMMENT; Schema: da; Owner: xrad_user
--

COMMENT ON COLUMN da.t_events.id_page IS 'ИД страницы';


--
-- Name: COLUMN t_events.event_name; Type: COMMENT; Schema: da; Owner: xrad_user
--

COMMENT ON COLUMN da.t_events.event_name IS 'Наименование события';


--
-- Name: COLUMN t_events.event_sequence; Type: COMMENT; Schema: da; Owner: xrad_user
--

COMMENT ON COLUMN da.t_events.event_sequence IS 'Номер последовательности';


--
-- Name: COLUMN t_events.triggering_element_type; Type: COMMENT; Schema: da; Owner: xrad_user
--

COMMENT ON COLUMN da.t_events.triggering_element_type IS 'Тип триггера';


--
-- Name: COLUMN t_events.triggering_element; Type: COMMENT; Schema: da; Owner: xrad_user
--

COMMENT ON COLUMN da.t_events.triggering_element IS 'Элемент вызывающий событие';


--
-- Name: COLUMN t_events.triggering_region_id; Type: COMMENT; Schema: da; Owner: xrad_user
--

COMMENT ON COLUMN da.t_events.triggering_region_id IS 'ID регоина триггера';


--
-- Name: COLUMN t_events.triggering_button_id; Type: COMMENT; Schema: da; Owner: xrad_user
--

COMMENT ON COLUMN da.t_events.triggering_button_id IS 'ID кнопки триггера';


--
-- Name: COLUMN t_events.bind_event_type; Type: COMMENT; Schema: da; Owner: xrad_user
--

COMMENT ON COLUMN da.t_events.bind_event_type IS 'Тип события';


--
-- Name: COLUMN t_events.bind_event_type_custom; Type: COMMENT; Schema: da; Owner: xrad_user
--

COMMENT ON COLUMN da.t_events.bind_event_type_custom IS 'Наименование пользовательского события';


--
-- Name: v_events; Type: VIEW; Schema: da; Owner: xrad_user
--

CREATE VIEW da.v_events AS
 SELECT e.id_page,
        CASE e.triggering_element_type
            WHEN 'REGION'::text THEN ( SELECT COALESCE(r.static_id, (r.id)::character varying) AS "coalesce"
               FROM region.t_regions r
              WHERE (r.id = e.triggering_region_id))
            WHEN 'BUTTON'::text THEN ( SELECT COALESCE(b.static_id, (b.id)::character varying) AS "coalesce"
               FROM button.t_buttons b
              WHERE (b.id = e.triggering_button_id))
            ELSE (e.triggering_element)::character varying
        END AS trigger_element,
    e.id,
    e.bind_event_type,
    e.condition_type,
    e.condition_first,
    e.condition_first_input,
    e.condition_second,
    e.condition_second_input,
    e.triggering_element_type,
    e.id_source,
    e.event_sequence
   FROM da.t_events e;


ALTER TABLE da.v_events OWNER TO xrad_user;

--
-- Name: t_messages; Type: TABLE; Schema: debug; Owner: xrad_user
--

CREATE TABLE debug.t_messages (
    id bigint NOT NULL,
    id_view bigint,
    date_created timestamp without time zone,
    message text,
    page_num integer,
    id_session bigint,
    user_name character varying(500),
    elapsed numeric
);


ALTER TABLE debug.t_messages OWNER TO xrad_user;

--
-- Name: t_messages_id_seq; Type: SEQUENCE; Schema: debug; Owner: xrad_user
--

CREATE SEQUENCE debug.t_messages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE debug.t_messages_id_seq OWNER TO xrad_user;

--
-- Name: t_messages_id_seq; Type: SEQUENCE OWNED BY; Schema: debug; Owner: xrad_user
--

ALTER SEQUENCE debug.t_messages_id_seq OWNED BY debug.t_messages.id;


--
-- Name: view_id_seq; Type: SEQUENCE; Schema: debug; Owner: xrad_user
--

CREATE SEQUENCE debug.view_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE debug.view_id_seq OWNER TO xrad_user;

--
-- Name: view_id_seq; Type: SEQUENCE OWNED BY; Schema: debug; Owner: xrad_user
--

ALTER SEQUENCE debug.view_id_seq OWNED BY debug.t_messages.id_view;


--
-- Name: t_data_grids; Type: TABLE; Schema: dg; Owner: xrad_user
--

CREATE TABLE dg.t_data_grids (
    id uuid NOT NULL,
    id_page uuid NOT NULL,
    editable boolean DEFAULT false NOT NULL,
    edit_operations character varying(1)[],
    edit_row_column character varying(500),
    lost_update_type character varying(50),
    row_version_column character varying(500),
    insert_auth bigint,
    delete_auth bigint,
    update_auth bigint,
    lazy_loading boolean DEFAULT false NOT NULL,
    fixed_row_height boolean DEFAULT true NOT NULL,
    select_first_row boolean DEFAULT true NOT NULL,
    no_data_message text,
    show_toolbar boolean DEFAULT true NOT NULL,
    toolbar_buttons character varying(50)[],
    enable_download boolean DEFAULT false NOT NULL,
    csv_separator character(1),
    download_name character varying,
    csv_encoding character varying(50),
    show_null_values character varying(20),
    download_formats character varying(50)[]
);


ALTER TABLE dg.t_data_grids OWNER TO xrad_user;

--
-- Name: t_dg_columns; Type: TABLE; Schema: dg; Owner: xrad_user
--

CREATE TABLE dg.t_dg_columns (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_region uuid NOT NULL,
    id_page uuid NOT NULL,
    column_name character varying(4000),
    column_display_seq integer NOT NULL,
    column_heading character varying(4000),
    column_type character varying(100) NOT NULL,
    link text,
    link_target character varying(500),
    link_title text,
    link_class text,
    link_icon character varying(500),
    sort_enabled boolean DEFAULT true,
    hide_enabled boolean DEFAULT true,
    align character varying(10) DEFAULT 'left'::character varying,
    format_mask character varying(100),
    source_column character varying(500),
    data_type character varying(50),
    query_only boolean DEFAULT false,
    primary_key boolean DEFAULT false,
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    static_id character varying(100),
    lov text,
    lov_input character varying(100)[],
    heading_align character varying(10) DEFAULT 'left'::character varying,
    read_only_type character varying(500) DEFAULT 'NEVER'::character varying,
    read_only_first text,
    read_only_first_input character varying(100)[],
    read_only_second text,
    read_only_second_input character varying(100)[],
    mask character varying(500),
    max_length integer,
    js_settings json,
    required boolean DEFAULT false,
    link_text character varying(500),
    property_01 character varying(500),
    property_02 character varying(500),
    property_03 character varying(500),
    property_04 character varying(500),
    default_value_type character varying(50),
    default_source text,
    default_input character varying(100)[],
    CONSTRAINT chk_dg_column_align CHECK (((align)::text = ANY (ARRAY[('left'::character varying)::text, ('right'::character varying)::text, ('center'::character varying)::text]))),
    CONSTRAINT chk_dg_column_default_type CHECK (((default_value_type)::text = ANY (ARRAY[('SQL'::character varying)::text, ('ITEM'::character varying)::text, ('STATIC'::character varying)::text])))
);


ALTER TABLE dg.t_dg_columns OWNER TO xrad_user;

--
-- Name: t_dg_processing; Type: TABLE; Schema: dg; Owner: xrad_user
--

CREATE TABLE dg.t_dg_processing (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_page uuid NOT NULL,
    id_region uuid,
    process_seq integer NOT NULL,
    process_name character varying(500) NOT NULL,
    process_type character varying(50) DEFAULT 'SHOW'::character varying NOT NULL,
    success_message character varying(1000),
    error_message character varying(1000),
    delete_code text,
    delete_input character varying(100)[],
    delete_output character varying(100)[],
    insert_code text,
    insert_input character varying(100)[],
    insert_output character varying(100)[],
    update_code text,
    update_input character varying(100)[],
    update_output character varying(100)[],
    lost_update boolean DEFAULT true NOT NULL,
    lock_row boolean DEFAULT true NOT NULL,
    accept_modal boolean DEFAULT false,
    commit_tx boolean DEFAULT false NOT NULL,
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    condition_scope character varying(20) DEFAULT 'ONCE'::character varying
);


ALTER TABLE dg.t_dg_processing OWNER TO xrad_user;

--
-- Name: t_dg_report_columns; Type: TABLE; Schema: dg; Owner: xrad_user
--

CREATE TABLE dg.t_dg_report_columns (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_report uuid NOT NULL,
    id_column uuid NOT NULL,
    display_seq integer NOT NULL,
    visible boolean DEFAULT true NOT NULL,
    frozen boolean DEFAULT false NOT NULL,
    width numeric(10,2),
    sort_order integer,
    sort_direction character varying(4),
    sort_nulls character varying(5),
    CONSTRAINT chk_dg_report_col_sort_order CHECK (((sort_direction)::text = ANY (ARRAY[('ASC'::character varying)::text, ('DESC'::character varying)::text])))
);


ALTER TABLE dg.t_dg_report_columns OWNER TO xrad_user;

--
-- Name: t_dg_report_filters; Type: TABLE; Schema: dg; Owner: xrad_user
--

CREATE TABLE dg.t_dg_report_filters (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_report uuid NOT NULL,
    filter_type character varying(50) NOT NULL,
    filter_name text,
    id_column uuid,
    operator character varying(50),
    expression character varying(500),
    enabled boolean DEFAULT true,
    case_sensetive boolean DEFAULT false
);


ALTER TABLE dg.t_dg_report_filters OWNER TO xrad_user;

--
-- Name: t_dg_report_highlights; Type: TABLE; Schema: dg; Owner: xrad_user
--

CREATE TABLE dg.t_dg_report_highlights (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_report uuid NOT NULL,
    seq integer NOT NULL,
    name character varying(40) NOT NULL,
    id_column uuid,
    background_color character varying(15),
    text_color character varying(15),
    cond_type character varying(7) NOT NULL,
    cond_id_column uuid,
    cond_operator character varying(40),
    cond_case_sensitive boolean,
    condition_expression text,
    enabled boolean DEFAULT true NOT NULL
);


ALTER TABLE dg.t_dg_report_highlights OWNER TO xrad_user;

--
-- Name: t_dg_reports; Type: TABLE; Schema: dg; Owner: xrad_user
--

CREATE TABLE dg.t_dg_reports (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_page uuid NOT NULL,
    id_region uuid NOT NULL,
    name character varying(100),
    report_type character varying(50) NOT NULL,
    app_user character varying(500),
    id_session bigint,
    id_base uuid,
    rows_per_page integer,
    last_updated_by character varying(500),
    last_updated_on timestamp without time zone,
    version integer DEFAULT 1 NOT NULL,
    show_row_numbers boolean DEFAULT false
);


ALTER TABLE dg.t_dg_reports OWNER TO xrad_user;

--
-- Name: v_dg_columns; Type: VIEW; Schema: dg; Owner: xrad_user
--

CREATE VIEW dg.v_dg_columns AS
 SELECT c.id,
    c.id_region,
    c.id_page,
    c.column_name,
    c.column_display_seq,
    c.column_heading,
    c.column_type,
    utils.f_get_link(c.link, (('#'::text || (r.static_id)::text))::character varying) AS link,
    c.link_text,
    c.link_target,
    c.link_title,
    c.link_class,
    c.link_icon,
    c.sort_enabled,
    c.hide_enabled,
    c.align,
    c.format_mask,
    c.source_column,
    c.data_type,
    c.query_only,
    c.primary_key,
    c.js_settings,
    c.required,
    c.condition_type,
    c.condition_first,
    c.condition_first_input,
    c.condition_second,
    c.condition_second_input,
    c.static_id,
    c.lov,
    c.lov_input,
    c.heading_align,
    c.read_only_type,
    c.read_only_first,
    c.read_only_first_input,
    c.read_only_second,
    c.read_only_second_input,
    c.property_01,
    c.property_02,
    c.property_03,
    c.property_04,
    c.default_value_type,
    c.default_source,
    c.default_input
   FROM dg.t_dg_columns c,
    region.t_regions r
  WHERE (c.id_region = r.id);


ALTER TABLE dg.v_dg_columns OWNER TO xrad_user;

--
-- Name: t_button_positions; Type: TABLE; Schema: dict; Owner: xrad_user
--

CREATE TABLE dict.t_button_positions (
    "position" character varying(100) NOT NULL,
    descr text,
    location character varying(50)
);
ALTER TABLE ONLY dict.t_button_positions ALTER COLUMN "position" SET STATISTICS 0;


ALTER TABLE dict.t_button_positions OWNER TO xrad_user;

--
-- Name: TABLE t_button_positions; Type: COMMENT; Schema: dict; Owner: xrad_user
--

COMMENT ON TABLE dict.t_button_positions IS 'Позиции доступные кнопкам';


--
-- Name: COLUMN t_button_positions."position"; Type: COMMENT; Schema: dict; Owner: xrad_user
--

COMMENT ON COLUMN dict.t_button_positions."position" IS 'Позиция';


--
-- Name: COLUMN t_button_positions.descr; Type: COMMENT; Schema: dict; Owner: xrad_user
--

COMMENT ON COLUMN dict.t_button_positions.descr IS 'Описание';


--
-- Name: COLUMN t_button_positions.location; Type: COMMENT; Schema: dict; Owner: xrad_user
--

COMMENT ON COLUMN dict.t_button_positions.location IS 'Действительно для расположения';


--
-- Name: t_condition_types; Type: TABLE; Schema: dict; Owner: xrad_user
--

CREATE TABLE dict.t_condition_types (
    cond_code character varying(100) NOT NULL,
    cond_display character varying(500),
    is_condition boolean,
    is_validation boolean
);


ALTER TABLE dict.t_condition_types OWNER TO xrad_user;

--
-- Name: t_csv_encodings; Type: TABLE; Schema: dict; Owner: xrad_user
--

CREATE TABLE dict.t_csv_encodings (
    encoding_name character varying(50) NOT NULL
);
ALTER TABLE ONLY dict.t_csv_encodings ALTER COLUMN encoding_name SET STATISTICS 0;


ALTER TABLE dict.t_csv_encodings OWNER TO xrad_user;

--
-- Name: t_event_types; Type: TABLE; Schema: dict; Owner: xrad_user
--

CREATE TABLE dict.t_event_types (
    id integer DEFAULT nextval(('dict.t_event_types_id_seq'::text)::regclass) NOT NULL,
    name character varying(100),
    display character varying(100),
    event_type character varying(50),
    CONSTRAINT chk_event_types_type CHECK (((event_type)::text = ANY (ARRAY[('BROWSER'::character varying)::text, ('FRAMEWORK'::character varying)::text, ('COMPONENT'::character varying)::text, ('CUSTOM'::character varying)::text])))
);


ALTER TABLE dict.t_event_types OWNER TO xrad_user;

--
-- Name: t_event_types_id_seq; Type: SEQUENCE; Schema: dict; Owner: xrad_user
--

CREATE SEQUENCE dict.t_event_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 2147483647
    CACHE 1;


ALTER TABLE dict.t_event_types_id_seq OWNER TO xrad_user;

--
-- Name: t_region_types; Type: TABLE; Schema: dict; Owner: xrad_user
--

CREATE TABLE dict.t_region_types (
    code_type character varying(50) NOT NULL,
    type_name character varying(1000),
    lang_code character varying(50)
);


ALTER TABLE dict.t_region_types OWNER TO xrad_user;

--
-- Name: t_comp_prop_dep; Type: TABLE; Schema: ds; Owner: xrad_user
--

CREATE TABLE ds.t_comp_prop_dep (
    id bigint NOT NULL,
    id_comp_prop integer NOT NULL,
    depending_on_prop_id integer NOT NULL,
    condition_type character varying NOT NULL,
    has_to_exist boolean DEFAULT false,
    expression text
);


ALTER TABLE ds.t_comp_prop_dep OWNER TO xrad_user;

--
-- Name: t_comp_prop_dep_id_seq; Type: SEQUENCE; Schema: ds; Owner: xrad_user
--

CREATE SEQUENCE ds.t_comp_prop_dep_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE ds.t_comp_prop_dep_id_seq OWNER TO xrad_user;

--
-- Name: t_comp_prop_dep_id_seq; Type: SEQUENCE OWNED BY; Schema: ds; Owner: xrad_user
--

ALTER SEQUENCE ds.t_comp_prop_dep_id_seq OWNED BY ds.t_comp_prop_dep.id;


--
-- Name: t_component_props; Type: TABLE; Schema: ds; Owner: xrad_user
--

CREATE TABLE ds.t_component_props (
    id integer NOT NULL,
    id_component integer NOT NULL,
    id_property integer NOT NULL,
    db_column character varying(50) NOT NULL,
    display_seq integer NOT NULL,
    is_required boolean DEFAULT false,
    is_read_only boolean DEFAULT false,
    default_value text,
    help_text character varying(1000),
    query_only boolean DEFAULT false NOT NULL,
    parent_id integer
);


ALTER TABLE ds.t_component_props OWNER TO xrad_user;

--
-- Name: COLUMN t_component_props.id; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_component_props.id IS 'ID';


--
-- Name: COLUMN t_component_props.id_component; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_component_props.id_component IS 'Component ID';


--
-- Name: COLUMN t_component_props.id_property; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_component_props.id_property IS 'Propertie ID';


--
-- Name: COLUMN t_component_props.db_column; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_component_props.db_column IS 'DB column';


--
-- Name: COLUMN t_component_props.display_seq; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_component_props.display_seq IS 'Display sequence';


--
-- Name: COLUMN t_component_props.is_required; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_component_props.is_required IS 'Required';


--
-- Name: COLUMN t_component_props.is_read_only; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_component_props.is_read_only IS 'Read only';


--
-- Name: COLUMN t_component_props.default_value; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_component_props.default_value IS 'Default value';


--
-- Name: t_component_props_id_seq; Type: SEQUENCE; Schema: ds; Owner: xrad_user
--

CREATE SEQUENCE ds.t_component_props_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE ds.t_component_props_id_seq OWNER TO xrad_user;

--
-- Name: t_component_props_id_seq; Type: SEQUENCE OWNED BY; Schema: ds; Owner: xrad_user
--

ALTER SEQUENCE ds.t_component_props_id_seq OWNED BY ds.t_component_props.id;


--
-- Name: t_components; Type: TABLE; Schema: ds; Owner: xrad_user
--

CREATE TABLE ds.t_components (
    id integer NOT NULL,
    name character varying(500) NOT NULL,
    plural_title text NOT NULL,
    singular_title text NOT NULL,
    table_name character varying(500) NOT NULL,
    display_sequence integer NOT NULL,
    pk_column character varying(50) NOT NULL,
    parent_comp_id integer,
    parent_fk_column character varying(50),
    page_id_column character varying(50),
    display_column character varying(50),
    include_parent boolean DEFAULT false
);


ALTER TABLE ds.t_components OWNER TO xrad_user;

--
-- Name: COLUMN t_components.id; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.id IS 'ID component';


--
-- Name: COLUMN t_components.name; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.name IS 'Component name';


--
-- Name: COLUMN t_components.plural_title; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.plural_title IS 'Plural title for component';


--
-- Name: COLUMN t_components.singular_title; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.singular_title IS 'Singular title for component';


--
-- Name: COLUMN t_components.table_name; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.table_name IS 'Table name for coresponding component';


--
-- Name: COLUMN t_components.display_sequence; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.display_sequence IS 'Display sequence';


--
-- Name: COLUMN t_components.pk_column; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.pk_column IS 'Primary key column of table, containing component data';


--
-- Name: COLUMN t_components.parent_comp_id; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.parent_comp_id IS 'FK to parent comp';


--
-- Name: COLUMN t_components.parent_fk_column; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.parent_fk_column IS 'Column with parent id';


--
-- Name: COLUMN t_components.page_id_column; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.page_id_column IS 'Page ID column';


--
-- Name: COLUMN t_components.display_column; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_components.display_column IS 'Display column';


--
-- Name: t_components_id_seq; Type: SEQUENCE; Schema: ds; Owner: xrad_user
--

CREATE SEQUENCE ds.t_components_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE ds.t_components_id_seq OWNER TO xrad_user;

--
-- Name: t_components_id_seq; Type: SEQUENCE OWNED BY; Schema: ds; Owner: xrad_user
--

ALTER SEQUENCE ds.t_components_id_seq OWNED BY ds.t_components.id;


--
-- Name: t_display_groups; Type: TABLE; Schema: ds; Owner: xrad_user
--

CREATE TABLE ds.t_display_groups (
    id integer NOT NULL,
    name character varying(100),
    title character varying(500)
);


ALTER TABLE ds.t_display_groups OWNER TO xrad_user;

--
-- Name: t_lang_text; Type: TABLE; Schema: ds; Owner: xrad_user
--

CREATE TABLE ds.t_lang_text (
    id bigint NOT NULL,
    text_code character varying(255) NOT NULL,
    lang_code character varying(10) NOT NULL,
    message_text text NOT NULL
);


ALTER TABLE ds.t_lang_text OWNER TO xrad_user;

--
-- Name: COLUMN t_lang_text.text_code; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_lang_text.text_code IS 'Message code';


--
-- Name: COLUMN t_lang_text.lang_code; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_lang_text.lang_code IS 'Language of message';


--
-- Name: COLUMN t_lang_text.message_text; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_lang_text.message_text IS 'Text of message';


--
-- Name: t_lang_text_id_seq; Type: SEQUENCE; Schema: ds; Owner: xrad_user
--

CREATE SEQUENCE ds.t_lang_text_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE ds.t_lang_text_id_seq OWNER TO xrad_user;

--
-- Name: t_lang_text_id_seq; Type: SEQUENCE OWNED BY; Schema: ds; Owner: xrad_user
--

ALTER SEQUENCE ds.t_lang_text_id_seq OWNED BY ds.t_lang_text.id;


--
-- Name: t_propertie_lov_values; Type: TABLE; Schema: ds; Owner: xrad_user
--

CREATE TABLE ds.t_propertie_lov_values (
    id integer NOT NULL,
    id_property integer NOT NULL,
    display_value character varying(500) NOT NULL,
    return_value character varying(500) NOT NULL,
    display_sequence integer NOT NULL
);


ALTER TABLE ds.t_propertie_lov_values OWNER TO xrad_user;

--
-- Name: t_propertie_lov_values_id_seq; Type: SEQUENCE; Schema: ds; Owner: xrad_user
--

CREATE SEQUENCE ds.t_propertie_lov_values_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE ds.t_propertie_lov_values_id_seq OWNER TO xrad_user;

--
-- Name: t_propertie_lov_values_id_seq; Type: SEQUENCE OWNED BY; Schema: ds; Owner: xrad_user
--

ALTER SEQUENCE ds.t_propertie_lov_values_id_seq OWNED BY ds.t_propertie_lov_values.id;


--
-- Name: t_properties; Type: TABLE; Schema: ds; Owner: xrad_user
--

CREATE TABLE ds.t_properties (
    id integer NOT NULL,
    name character varying(500) NOT NULL,
    prompt character varying(500) NOT NULL,
    prop_type character varying(50) NOT NULL,
    multi_value_delimeter character varying(2),
    display_group_id integer,
    lov_type character varying(50) DEFAULT 'STATIC'::character varying,
    lov_source text,
    help_text text,
    max_length integer
);


ALTER TABLE ds.t_properties OWNER TO xrad_user;

--
-- Name: COLUMN t_properties.id; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_properties.id IS 'Propertie ID';


--
-- Name: COLUMN t_properties.name; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_properties.name IS 'Propertie name';


--
-- Name: COLUMN t_properties.prompt; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_properties.prompt IS 'Propertie display name';


--
-- Name: COLUMN t_properties.prop_type; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_properties.prop_type IS 'Type of property input';


--
-- Name: COLUMN t_properties.multi_value_delimeter; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_properties.multi_value_delimeter IS 'Value delimeter';


--
-- Name: COLUMN t_properties.display_group_id; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_properties.display_group_id IS 'Display group';


--
-- Name: COLUMN t_properties.lov_type; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_properties.lov_type IS 'List of values type';


--
-- Name: COLUMN t_properties.lov_source; Type: COMMENT; Schema: ds; Owner: xrad_user
--

COMMENT ON COLUMN ds.t_properties.lov_source IS 'source of dynamic lov';


--
-- Name: t_properties_id_seq; Type: SEQUENCE; Schema: ds; Owner: xrad_user
--

CREATE SEQUENCE ds.t_properties_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE ds.t_properties_id_seq OWNER TO xrad_user;

--
-- Name: t_properties_id_seq; Type: SEQUENCE OWNED BY; Schema: ds; Owner: xrad_user
--

ALTER SEQUENCE ds.t_properties_id_seq OWNED BY ds.t_properties.id;


--
-- Name: table_id_seq; Type: SEQUENCE; Schema: ds; Owner: xrad_user
--

CREATE SEQUENCE ds.table_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 2147483647
    CACHE 1;


ALTER TABLE ds.table_id_seq OWNER TO xrad_user;

--
-- Name: table_id_seq; Type: SEQUENCE OWNED BY; Schema: ds; Owner: xrad_user
--

ALTER SEQUENCE ds.table_id_seq OWNED BY ds.t_display_groups.id;


--
-- Name: v_buttons; Type: VIEW; Schema: ds; Owner: xrad_user
--

CREATE VIEW ds.v_buttons AS
 SELECT t_buttons.id,
        CASE t_buttons.location
            WHEN 'ITEM'::text THEN t_buttons.id_item
            ELSE t_buttons.id_region
        END AS id_parent,
    t_buttons.id_page,
    t_buttons.id_region,
    t_buttons.sequence,
    t_buttons.name,
    t_buttons.static_id,
    t_buttons.alias,
    t_buttons.condition_type,
    t_buttons.condition_first,
    t_buttons.condition_first_input,
    t_buttons.condition_second,
    t_buttons.condition_second_input,
    t_buttons.redirect_url,
    t_buttons."position",
    t_buttons.class,
    t_buttons.id_item,
    t_buttons.location,
    t_buttons.id_list,
    t_buttons.button_action,
    t_buttons.col_span,
    t_buttons.start_new_row,
    t_buttons.last_updated_by,
    t_buttons.last_updated_on,
    t_buttons.id_source,
    t_buttons.link_target,
    t_buttons.link_title,
    t_buttons.link_class
   FROM button.t_buttons;


ALTER TABLE ds.v_buttons OWNER TO xrad_user;

--
-- Name: v_chart_series; Type: VIEW; Schema: ds; Owner: xrad_user
--

CREATE VIEW ds.v_chart_series AS
 SELECT s.id_series,
    s.id_region,
    s.name,
    s.seq,
    s.value_column,
    s.condition_type,
    s.condition_first,
    s.condition_first_input,
    s.condition_second,
    s.condition_second_input,
    s.id_page,
    ( SELECT r.id_source
           FROM region.t_regions r
          WHERE (r.id = s.id_region)) AS id_source
   FROM cmp.t_chart_series s;


ALTER TABLE ds.v_chart_series OWNER TO xrad_user;

--
-- Name: t_page_items; Type: TABLE; Schema: item; Owner: xrad_user
--

CREATE TABLE item.t_page_items (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_page uuid NOT NULL,
    id_region uuid,
    name character varying(500) NOT NULL,
    type character varying(50) DEFAULT 'HIDDEN'::character varying NOT NULL,
    label text,
    placeholder text,
    required boolean DEFAULT false,
    lov text,
    lov_input character varying(100)[],
    is_temp boolean DEFAULT false,
    default_value_type character varying(50),
    default_value text,
    default_input character varying(100)[],
    condition_type character varying(500) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    col_span integer DEFAULT 0,
    seq integer,
    mask character varying(500),
    js_settings json,
    max_length integer,
    start_new_row boolean DEFAULT true,
    read_only_type character varying(500),
    read_only_first text,
    read_only_first_input character varying(100)[],
    read_only_second text,
    read_only_second_input character varying(100)[],
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    id_source integer NOT NULL,
    upload_sources integer[],
    tooltip text,
    protection_level character(1) DEFAULT 'N'::bpchar NOT NULL,
    trim_spaces character varying(50),
    CONSTRAINT chk_item_default_type CHECK (((default_value_type)::text = ANY (ARRAY[('SQL'::character varying)::text, ('ITEM'::character varying)::text, ('STATIC'::character varying)::text]))),
    CONSTRAINT chk_item_max_length CHECK ((max_length >= 0))
);


ALTER TABLE item.t_page_items OWNER TO xrad_user;

--
-- Name: COLUMN t_page_items.mask; Type: COMMENT; Schema: item; Owner: xrad_user
--

COMMENT ON COLUMN item.t_page_items.mask IS 'Маска ввода';


--
-- Name: COLUMN t_page_items.js_settings; Type: COMMENT; Schema: item; Owner: xrad_user
--

COMMENT ON COLUMN item.t_page_items.js_settings IS 'Настройки json';


--
-- Name: COLUMN t_page_items.max_length; Type: COMMENT; Schema: item; Owner: xrad_user
--

COMMENT ON COLUMN item.t_page_items.max_length IS 'Максимальное количество символов';


--
-- Name: COLUMN t_page_items.start_new_row; Type: COMMENT; Schema: item; Owner: xrad_user
--

COMMENT ON COLUMN item.t_page_items.start_new_row IS 'Перенести инпут на новую строку';


--
-- Name: v_items; Type: VIEW; Schema: ds; Owner: xrad_user
--

CREATE VIEW ds.v_items AS
 SELECT t_page_items.id,
    t_page_items.id_page,
    COALESCE(t_page_items.id_region, t_page_items.id_page) AS id_parent,
    t_page_items.id_region,
    t_page_items.name,
    t_page_items.type,
    t_page_items.label,
    t_page_items.placeholder,
    t_page_items.required,
    t_page_items.lov,
    t_page_items.lov_input,
    t_page_items.is_temp,
    t_page_items.default_value_type,
    t_page_items.default_value,
    t_page_items.default_input,
    t_page_items.condition_type,
    t_page_items.condition_first,
    t_page_items.condition_first_input,
    t_page_items.condition_second,
    t_page_items.condition_second_input,
    t_page_items.col_span,
    t_page_items.seq,
    t_page_items.mask,
    t_page_items.js_settings,
    t_page_items.max_length,
    t_page_items.start_new_row,
    t_page_items.read_only_type,
    t_page_items.read_only_first,
    t_page_items.read_only_first_input,
    t_page_items.read_only_second,
    t_page_items.read_only_second_input,
    t_page_items.last_updated_by,
    t_page_items.last_updated_on,
    t_page_items.id_source,
    t_page_items.upload_sources,
    t_page_items.tooltip,
    t_page_items.trim_spaces
   FROM item.t_page_items;


ALTER TABLE ds.v_items OWNER TO xrad_user;

--
-- Name: t_list_items; Type: TABLE; Schema: list; Owner: xrad_user
--

CREATE TABLE list.t_list_items (
    id bigint NOT NULL,
    id_list bigint NOT NULL,
    id_parent bigint,
    name character varying(500),
    target character varying(4000),
    icon character varying(1000),
    condition_type character varying(100) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    display_sequence integer,
    condition_second text,
    condition_first_input character varying(100)[],
    condition_second_input character varying(100)[],
    attribute_01 text,
    attribute_02 text,
    target_page integer,
    current_for_pages integer[],
    separated boolean DEFAULT false,
    id_source integer NOT NULL,
    tooltip text,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone
);


ALTER TABLE list.t_list_items OWNER TO xrad_user;

--
-- Name: COLUMN t_list_items.condition_type; Type: COMMENT; Schema: list; Owner: xrad_user
--

COMMENT ON COLUMN list.t_list_items.condition_type IS 'Тип условия';


--
-- Name: COLUMN t_list_items.condition_first; Type: COMMENT; Schema: list; Owner: xrad_user
--

COMMENT ON COLUMN list.t_list_items.condition_first IS 'Условие 1';


--
-- Name: COLUMN t_list_items.condition_second; Type: COMMENT; Schema: list; Owner: xrad_user
--

COMMENT ON COLUMN list.t_list_items.condition_second IS 'Условие 2';


--
-- Name: COLUMN t_list_items.condition_first_input; Type: COMMENT; Schema: list; Owner: xrad_user
--

COMMENT ON COLUMN list.t_list_items.condition_first_input IS 'Входные параметры для условия';


--
-- Name: COLUMN t_list_items.condition_second_input; Type: COMMENT; Schema: list; Owner: xrad_user
--

COMMENT ON COLUMN list.t_list_items.condition_second_input IS 'Входные параметры для условия 2';


--
-- Name: COLUMN t_list_items.attribute_02; Type: COMMENT; Schema: list; Owner: xrad_user
--

COMMENT ON COLUMN list.t_list_items.attribute_02 IS 'Аттрибут 2';


--
-- Name: COLUMN t_list_items.target_page; Type: COMMENT; Schema: list; Owner: xrad_user
--

COMMENT ON COLUMN list.t_list_items.target_page IS 'Номер страницы на которую ссылается лист';


--
-- Name: COLUMN t_list_items.current_for_pages; Type: COMMENT; Schema: list; Owner: xrad_user
--

COMMENT ON COLUMN list.t_list_items.current_for_pages IS 'Массив страницы для которых данный итем является текущим';


--
-- Name: COLUMN t_list_items.separated; Type: COMMENT; Schema: list; Owner: xrad_user
--

COMMENT ON COLUMN list.t_list_items.separated IS 'Разделитель';


--
-- Name: v_lists_summary; Type: VIEW; Schema: ds; Owner: xrad_user
--

CREATE VIEW ds.v_lists_summary AS
 SELECT l.id,
    l.name,
    l.breadcrumb,
        CASE l.list_type
            WHEN 'STATIC'::text THEN 'Static'::character varying
            WHEN 'SQL_QUERY'::text THEN 'Dynamic'::character varying
            ELSE l.list_type
        END AS list_type,
    ( SELECT count(1) AS count
           FROM list.t_list_items i
          WHERE (i.id_list = l.id)) AS cnt_ent,
    ( SELECT (l.id = (s.value)::integer)
           FROM app.t_settings s
          WHERE ((s.key)::text = 'NAVIGATION_BAR'::text)) AS is_nav_bar,
    ( SELECT (l.id = (s.value)::integer)
           FROM app.t_settings s
          WHERE ((s.key)::text = 'NAVIGATION_MENU'::text)) AS is_nav_menu
   FROM list.t_lists l;


ALTER TABLE ds.v_lists_summary OWNER TO xrad_user;

--
-- Name: v_prop_source; Type: VIEW; Schema: ds; Owner: xrad_user
--

CREATE VIEW ds.v_prop_source AS
 SELECT c.name,
    c.table_name,
    c.page_id_column,
    c.pk_column,
    c.parent_fk_column,
    array_agg(
        CASE
            WHEN (p.multi_value_delimeter IS NOT NULL) THEN ((((('array_to_string('::text || (cp.db_column)::text) || ','''::text) || (p.multi_value_delimeter)::text) || (''')'::character varying)::text))::character varying
            ELSE cp.db_column
        END) AS prop_fields,
    array_agg(p.name) AS prop_names
   FROM ds.t_component_props cp,
    ds.t_properties p,
    ds.t_components c
  WHERE ((c.id = cp.id_component) AND (cp.id_property = p.id))
  GROUP BY c.name, c.table_name, c.page_id_column, c.pk_column, c.parent_fk_column;


ALTER TABLE ds.v_prop_source OWNER TO xrad_user;

--
-- Name: v_report_columns; Type: VIEW; Schema: ds; Owner: xrad_user
--

CREATE VIEW ds.v_report_columns AS
 SELECT c.id,
    c.id_region,
    c.query_column_id,
    c.column_alias,
    c.column_display_seq,
    c.column_heading,
    c.column_type,
    c.column_link,
    c.column_icon,
    c.sortable,
    c.searchable,
    c.align,
    c.format_mask,
    c.column_width,
    c.condition_type,
    c.condition_first,
    c.condition_first_input,
    c.condition_second,
    c.condition_second_input,
    c.column_formating,
    c.associated_item,
    c.id_page,
    ( SELECT r.id_source
           FROM region.t_regions r
          WHERE (r.id = c.id_region)) AS id_source,
    c.generic,
    c.data_type,
    c.link_class,
    c.link_target,
    c.link_title
   FROM cmp.t_report_columns c;


ALTER TABLE ds.v_report_columns OWNER TO xrad_user;

--
-- Name: v_table_columns; Type: VIEW; Schema: ds; Owner: xrad_user
--

CREATE VIEW ds.v_table_columns AS
 SELECT c.id,
    c.id_region,
    c.query_column_id,
    c.column_alias,
    c.column_display_seq,
    c.column_heading,
    c.column_type,
    c.column_link,
    c.column_icon,
    c.sortable,
    c.align,
    c.format_mask,
    c.column_width,
    c.condition_type,
    c.condition_first,
    c.condition_first_input,
    c.condition_second,
    c.condition_second_input,
    c.column_formating,
    c.associated_item,
    c.id_page,
    ( SELECT r.id_source
           FROM region.t_regions r
          WHERE (r.id = c.id_region)) AS id_source,
    c.generic,
    c.link_class,
    c.link_target,
    c.link_title
   FROM cmp.t_table_columns c;


ALTER TABLE ds.v_table_columns OWNER TO xrad_user;

--
-- Name: v_all_items; Type: VIEW; Schema: item; Owner: xrad_user
--

CREATE VIEW item.v_all_items AS
 SELECT g.item_name,
    g.is_temp,
    'GLOBAL'::text AS item_type,
    g.protection_level
   FROM item.t_global_items g
UNION ALL
 SELECT s.name AS item_name,
    s.is_temp,
    'PAGE'::text AS item_type,
    s.protection_level
   FROM item.t_page_items s;


ALTER TABLE item.v_all_items OWNER TO xrad_user;

--
-- Name: t_app_list_items_id_seq; Type: SEQUENCE; Schema: list; Owner: xrad_user
--

CREATE SEQUENCE list.t_app_list_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE list.t_app_list_items_id_seq OWNER TO xrad_user;

--
-- Name: t_app_list_items_id_seq; Type: SEQUENCE OWNED BY; Schema: list; Owner: xrad_user
--

ALTER SEQUENCE list.t_app_list_items_id_seq OWNED BY list.t_list_items.id;


--
-- Name: t_app_lists_id_seq; Type: SEQUENCE; Schema: list; Owner: xrad_user
--

CREATE SEQUENCE list.t_app_lists_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE list.t_app_lists_id_seq OWNER TO xrad_user;

--
-- Name: t_app_lists_id_seq; Type: SEQUENCE OWNED BY; Schema: list; Owner: xrad_user
--

ALTER SEQUENCE list.t_app_lists_id_seq OWNED BY list.t_lists.id;


--
-- Name: t_folder_groups; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_folder_groups (
    id integer NOT NULL,
    id_folder integer NOT NULL,
    id_group integer NOT NULL,
    created_by character varying,
    date_created timestamp without time zone
);


ALTER TABLE page.t_folder_groups OWNER TO xrad_user;

--
-- Name: t_folder_groups_id_seq; Type: SEQUENCE; Schema: page; Owner: xrad_user
--

CREATE SEQUENCE page.t_folder_groups_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 2147483647
    CACHE 1;


ALTER TABLE page.t_folder_groups_id_seq OWNER TO xrad_user;

--
-- Name: t_folder_groups_id_seq; Type: SEQUENCE OWNED BY; Schema: page; Owner: xrad_user
--

ALTER SEQUENCE page.t_folder_groups_id_seq OWNED BY page.t_folder_groups.id;


--
-- Name: t_folder_page; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_folder_page (
    id integer NOT NULL,
    id_folder integer NOT NULL,
    id_page uuid NOT NULL,
    created_by character varying,
    date_created timestamp without time zone,
    disp_seq integer
);


ALTER TABLE page.t_folder_page OWNER TO xrad_user;

--
-- Name: t_folder_page_id_seq; Type: SEQUENCE; Schema: page; Owner: xrad_user
--

CREATE SEQUENCE page.t_folder_page_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 2147483647
    CACHE 1;


ALTER TABLE page.t_folder_page_id_seq OWNER TO xrad_user;

--
-- Name: t_folder_page_id_seq; Type: SEQUENCE OWNED BY; Schema: page; Owner: xrad_user
--

ALTER SEQUENCE page.t_folder_page_id_seq OWNED BY page.t_folder_page.id;


--
-- Name: t_folder_users; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_folder_users (
    id integer NOT NULL,
    id_folder integer NOT NULL,
    id_user integer NOT NULL,
    created_by character varying,
    date_created timestamp without time zone
);


ALTER TABLE page.t_folder_users OWNER TO xrad_user;

--
-- Name: t_folder_users_id_seq; Type: SEQUENCE; Schema: page; Owner: xrad_user
--

CREATE SEQUENCE page.t_folder_users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 2147483647
    CACHE 1;


ALTER TABLE page.t_folder_users_id_seq OWNER TO xrad_user;

--
-- Name: t_folder_users_id_seq; Type: SEQUENCE OWNED BY; Schema: page; Owner: xrad_user
--

ALTER SEQUENCE page.t_folder_users_id_seq OWNED BY page.t_folder_users.id;


--
-- Name: t_folders; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_folders (
    id integer NOT NULL,
    id_parent integer,
    folder_name character varying(500) NOT NULL,
    created_by character varying(500),
    date_created timestamp without time zone,
    folder_seq integer
);


ALTER TABLE page.t_folders OWNER TO xrad_user;

--
-- Name: t_folders_id_seq; Type: SEQUENCE; Schema: page; Owner: xrad_user
--

CREATE SEQUENCE page.t_folders_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    MAXVALUE 2147483647
    CACHE 1;


ALTER TABLE page.t_folders_id_seq OWNER TO xrad_user;

--
-- Name: t_folders_id_seq; Type: SEQUENCE OWNED BY; Schema: page; Owner: xrad_user
--

ALTER SEQUENCE page.t_folders_id_seq OWNED BY page.t_folders.id;


--
-- Name: t_page_branches; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_page_branches (
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    id_page uuid NOT NULL,
    branch_name character varying(500) NOT NULL,
    branch_type character varying(50) DEFAULT 'REDIRECT_URL'::character varying NOT NULL,
    branch_action text NOT NULL,
    branch_seq integer NOT NULL,
    condition_type character varying(50) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    branch_point character varying(20) DEFAULT 'PROCESS'::character varying NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    id_source integer NOT NULL,
    action_input character varying(100)[],
    CONSTRAINT chk_branches_type CHECK (((branch_type)::text = ANY (ARRAY[('REDIRECT_URL'::character varying)::text, ('FUNCTION_RETURNING_URL'::character varying)::text]))),
    CONSTRAINT chk_page_branche_point CHECK (((branch_point)::text = ANY (ARRAY[('SHOW'::character varying)::text, ('PROCESS'::character varying)::text])))
);


ALTER TABLE page.t_page_branches OWNER TO xrad_user;

--
-- Name: TABLE t_page_branches; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON TABLE page.t_page_branches IS 'Переходы по страницам';


--
-- Name: COLUMN t_page_branches.id; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_branches.id IS 'ИД';


--
-- Name: COLUMN t_page_branches.id_page; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_branches.id_page IS 'ИД страницы с бранчем';


--
-- Name: COLUMN t_page_branches.branch_name; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_branches.branch_name IS 'Наименование бранча';


--
-- Name: COLUMN t_page_branches.branch_type; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_branches.branch_type IS 'Тип перехода';


--
-- Name: COLUMN t_page_branches.branch_action; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_branches.branch_action IS 'Действие';


--
-- Name: COLUMN t_page_branches.branch_seq; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_branches.branch_seq IS 'Сиквенс';


--
-- Name: t_page_downloads; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_page_downloads (
    id_page uuid NOT NULL,
    source text NOT NULL,
    source_input character varying(100)[],
    file_name_column character varying(63),
    file_content_column character varying(63) NOT NULL,
    mime_type_column character varying(63),
    content_disposition character varying(100) DEFAULT 'attachment'::character varying NOT NULL,
    request_name character varying(500) NOT NULL,
    download_name character varying(500),
    download_seq integer,
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    id_source integer NOT NULL,
    CONSTRAINT t_page_downloads_chk CHECK (((content_disposition)::text = ANY (ARRAY[('attachment'::character varying)::text, ('inline'::character varying)::text])))
);


ALTER TABLE page.t_page_downloads OWNER TO xrad_user;

--
-- Name: t_page_locks; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_page_locks (
    id integer NOT NULL,
    id_page uuid NOT NULL,
    locked_by character varying(100) NOT NULL,
    locked_on timestamp without time zone NOT NULL,
    lock_comment text
);


ALTER TABLE page.t_page_locks OWNER TO xrad_user;

--
-- Name: t_page_locks_id_seq; Type: SEQUENCE; Schema: page; Owner: xrad_user
--

CREATE SEQUENCE page.t_page_locks_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE page.t_page_locks_id_seq OWNER TO xrad_user;

--
-- Name: t_page_locks_id_seq; Type: SEQUENCE OWNED BY; Schema: page; Owner: xrad_user
--

ALTER SEQUENCE page.t_page_locks_id_seq OWNED BY page.t_page_locks.id;


--
-- Name: t_page_validations; Type: TABLE; Schema: page; Owner: xrad_user
--

CREATE TABLE page.t_page_validations (
    id_page uuid NOT NULL,
    validation_name character varying(500) NOT NULL,
    validation_sequence integer NOT NULL,
    validation_first text NOT NULL,
    validation_first_input character varying(100)[],
    validation_second text,
    validation_second_input character varying(100)[],
    validation_type character varying(500) NOT NULL,
    error_message text,
    condition_type character varying(500) DEFAULT 'ALWAYS'::character varying,
    condition_first text,
    condition_first_input character varying(100)[],
    condition_second text,
    condition_second_input character varying(100)[],
    id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    created_by character varying(100),
    created_on timestamp without time zone,
    last_updated_by character varying(100),
    last_updated_on timestamp without time zone,
    id_source integer,
    id_region uuid,
    associated_column uuid,
    condition_scope character varying(20) DEFAULT 'ONCE'::character varying,
    associated_item character varying(500),
    CONSTRAINT chk_condition_scope CHECK (((condition_scope)::text = ANY (ARRAY[('ONCE'::character varying)::text, ('EACH_ROW'::character varying)::text])))
);


ALTER TABLE page.t_page_validations OWNER TO xrad_user;

--
-- Name: COLUMN t_page_validations.id_page; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_validations.id_page IS 'ИД страницы';


--
-- Name: COLUMN t_page_validations.validation_name; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_validations.validation_name IS 'Наименование';


--
-- Name: COLUMN t_page_validations.validation_sequence; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_validations.validation_sequence IS 'Порядковый номер';


--
-- Name: COLUMN t_page_validations.validation_first; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_validations.validation_first IS 'Проверка 1';


--
-- Name: COLUMN t_page_validations.validation_first_input; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_validations.validation_first_input IS 'Входные параметры для провенрки 1';


--
-- Name: COLUMN t_page_validations.validation_second; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_validations.validation_second IS 'Проверка 2';


--
-- Name: COLUMN t_page_validations.validation_second_input; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_validations.validation_second_input IS 'Входные параметры для проверки 2';


--
-- Name: COLUMN t_page_validations.validation_type; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_validations.validation_type IS 'Тип валидации';


--
-- Name: COLUMN t_page_validations.error_message; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_validations.error_message IS 'Сообщение с ошибкой';


--
-- Name: COLUMN t_page_validations.condition_type; Type: COMMENT; Schema: page; Owner: xrad_user
--

COMMENT ON COLUMN page.t_page_validations.condition_type IS 'Условия';


--
-- Name: v_folder_pages; Type: VIEW; Schema: page; Owner: xrad_user
--

CREATE VIEW page.v_folder_pages AS
 SELECT (s.id)::character varying AS id,
    (s.id_parent)::character varying AS id_parent,
    s.folder_seq AS display_seq,
    s.folder_name AS ent_name,
    'FOLDER'::text AS ent_type,
    NULL::integer AS page_num,
    NULL::character varying AS page_mode
   FROM page.t_folders s
UNION ALL
 SELECT (p.id)::character varying AS id,
    (fp.id_folder)::character varying AS id_parent,
    fp.disp_seq AS display_seq,
    p.page_name AS ent_name,
    'PAGE'::text AS ent_type,
    p.page_num,
    p.page_mode
   FROM page.t_pages p,
    page.t_folders s,
    page.t_folder_page fp
  WHERE ((s.id = fp.id_folder) AND (fp.id_page = p.id));


ALTER TABLE page.v_folder_pages OWNER TO xrad_user;

--
-- Name: audit_statement; Type: TABLE; Schema: pgaudit; Owner: pgaudit_owner
--

CREATE TABLE pgaudit.audit_statement (
    session_id text NOT NULL,
    statement_id numeric NOT NULL,
    state text DEFAULT 'ok'::text NOT NULL,
    error_session_line_num numeric,
    CONSTRAINT auditstatement_state_ck CHECK ((state = ANY (ARRAY['ok'::text, 'error'::text])))
);


ALTER TABLE pgaudit.audit_statement OWNER TO pgaudit_owner;

--
-- Name: audit_substatement; Type: TABLE; Schema: pgaudit; Owner: pgaudit_owner
--

CREATE TABLE pgaudit.audit_substatement (
    session_id text NOT NULL,
    statement_id numeric NOT NULL,
    substatement_id numeric NOT NULL,
    substatement text,
    parameter text[]
);


ALTER TABLE pgaudit.audit_substatement OWNER TO pgaudit_owner;

--
-- Name: audit_substatement_detail; Type: TABLE; Schema: pgaudit; Owner: pgaudit_owner
--

CREATE TABLE pgaudit.audit_substatement_detail (
    session_id text NOT NULL,
    statement_id numeric NOT NULL,
    substatement_id numeric NOT NULL,
    session_line_num numeric NOT NULL,
    audit_type text NOT NULL,
    class text NOT NULL,
    command text NOT NULL,
    object_type text,
    object_name text,
    CONSTRAINT auditsubstatementdetail_audittype_ck CHECK ((audit_type = ANY (ARRAY['session'::text, 'object'::text])))
);


ALTER TABLE pgaudit.audit_substatement_detail OWNER TO pgaudit_owner;

--
-- Name: log_event; Type: TABLE; Schema: pgaudit; Owner: pgaudit_owner
--

CREATE TABLE pgaudit.log_event (
    session_id text NOT NULL,
    session_line_num numeric NOT NULL,
    log_time timestamp(3) with time zone NOT NULL,
    command text,
    error_severity text,
    sql_state_code text,
    virtual_transaction_id text,
    transaction_id bigint,
    message text,
    detail text,
    hint text,
    query text,
    query_pos integer,
    internal_query text,
    internal_query_pos integer,
    context text,
    location text
);


ALTER TABLE pgaudit.log_event OWNER TO pgaudit_owner;

--
-- Name: logon; Type: TABLE; Schema: pgaudit; Owner: pgaudit_owner
--

CREATE TABLE pgaudit.logon (
    user_name text NOT NULL,
    last_success timestamp with time zone,
    current_success timestamp with time zone,
    last_failure timestamp with time zone,
    failures_since_last_success integer NOT NULL
);


ALTER TABLE pgaudit.logon OWNER TO pgaudit_owner;

--
-- Name: session; Type: TABLE; Schema: pgaudit; Owner: pgaudit_owner
--

CREATE TABLE pgaudit.session (
    session_id text NOT NULL,
    process_id integer NOT NULL,
    session_start_time timestamp with time zone NOT NULL,
    user_name text NOT NULL,
    application_name text,
    connection_from text,
    state text NOT NULL,
    CONSTRAINT session_state_ck CHECK ((state = ANY (ARRAY['ok'::text, 'error'::text])))
);


ALTER TABLE pgaudit.session OWNER TO pgaudit_owner;

--
-- Name: vw_audit_event; Type: VIEW; Schema: pgaudit; Owner: pgaudit_owner
--

CREATE VIEW pgaudit.vw_audit_event AS
 SELECT session.session_id,
    log_event.session_line_num,
    log_event.log_time,
    session.user_name,
    audit_statement.statement_id,
    audit_statement.state,
    audit_statement.error_session_line_num,
    audit_substatement.substatement_id,
    audit_substatement.substatement,
    audit_substatement_detail.audit_type,
    audit_substatement_detail.class,
    audit_substatement_detail.command,
    audit_substatement_detail.object_type,
    audit_substatement_detail.object_name
   FROM ((((pgaudit.audit_substatement_detail
     JOIN pgaudit.log_event ON (((log_event.session_id = audit_substatement_detail.session_id) AND (log_event.session_line_num = audit_substatement_detail.session_line_num))))
     JOIN pgaudit.session ON ((session.session_id = audit_substatement_detail.session_id)))
     JOIN pgaudit.audit_substatement ON (((audit_substatement.session_id = audit_substatement_detail.session_id) AND (audit_substatement.statement_id = audit_substatement_detail.statement_id) AND (audit_substatement.substatement_id = audit_substatement_detail.substatement_id))))
     JOIN pgaudit.audit_statement ON (((audit_statement.session_id = audit_substatement_detail.session_id) AND (audit_statement.statement_id = audit_substatement_detail.statement_id))));


ALTER TABLE pgaudit.vw_audit_event OWNER TO pgaudit_owner;

--
-- Name: t_patches; Type: TABLE; Schema: ver; Owner: xrad_user
--

CREATE TABLE ver.t_patches (
    id integer NOT NULL,
    patch_number character varying(50) NOT NULL,
    patch_version character varying(50) NOT NULL,
    patch_name character varying(500) NOT NULL,
    patch_description text,
    start_install_time timestamp without time zone,
    end_install_time timestamp without time zone
);


ALTER TABLE ver.t_patches OWNER TO xrad_user;

--
-- Name: t_patches_id_seq; Type: SEQUENCE; Schema: ver; Owner: xrad_user
--

CREATE SEQUENCE ver.t_patches_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE ver.t_patches_id_seq OWNER TO xrad_user;

--
-- Name: t_patches_id_seq; Type: SEQUENCE OWNED BY; Schema: ver; Owner: xrad_user
--

ALTER SEQUENCE ver.t_patches_id_seq OWNED BY ver.t_patches.id;


--
-- Name: xrad_release; Type: TABLE; Schema: ver; Owner: xrad_user
--

CREATE TABLE ver.xrad_release (
    version_number character varying(50) NOT NULL
);


ALTER TABLE ver.xrad_release OWNER TO xrad_user;

--
-- Name: t_action_log; Type: TABLE; Schema: xlog; Owner: xrad_user
--

CREATE TABLE xlog.t_action_log (
    log_id uuid DEFAULT public.uuid_generate_v4() NOT NULL,
    log_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    elapsed numeric,
    page_num integer,
    user_name character varying(255),
    user_agent text,
    ip_address text,
    request_val text,
    id_session bigint,
    error_message text,
    component_type character varying(50),
    component_name character varying(1000),
    action_type character varying(2)
);


ALTER TABLE xlog.t_action_log OWNER TO xrad_user;

--
-- Name: t_app_user_group_access id; Type: DEFAULT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_app_user_group_access ALTER COLUMN id SET DEFAULT nextval('app.t_app_user_group_access_id_seq'::regclass);


--
-- Name: t_app_user_groups id; Type: DEFAULT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_app_user_groups ALTER COLUMN id SET DEFAULT nextval('app.t_app_user_groups_id_seq'::regclass);


--
-- Name: t_app_users id_user; Type: DEFAULT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_app_users ALTER COLUMN id_user SET DEFAULT nextval('app.t_app_users_id_user_seq'::regclass);


--
-- Name: t_auth_list id; Type: DEFAULT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_auth_list ALTER COLUMN id SET DEFAULT nextval('app.t_auth_list_id_seq'::regclass);


--
-- Name: t_data_sources id; Type: DEFAULT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_data_sources ALTER COLUMN id SET DEFAULT nextval('app.t_data_sources_id_seq'::regclass);


--
-- Name: t_sessions id; Type: DEFAULT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_sessions ALTER COLUMN id SET DEFAULT nextval('app.t_app_sessions_id_seq'::regclass);


--
-- Name: t_messages id; Type: DEFAULT; Schema: debug; Owner: xrad_user
--

ALTER TABLE ONLY debug.t_messages ALTER COLUMN id SET DEFAULT nextval('debug.t_messages_id_seq'::regclass);


--
-- Name: t_comp_prop_dep id; Type: DEFAULT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_comp_prop_dep ALTER COLUMN id SET DEFAULT nextval('ds.t_comp_prop_dep_id_seq'::regclass);


--
-- Name: t_component_props id; Type: DEFAULT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_component_props ALTER COLUMN id SET DEFAULT nextval('ds.t_component_props_id_seq'::regclass);


--
-- Name: t_components id; Type: DEFAULT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_components ALTER COLUMN id SET DEFAULT nextval('ds.t_components_id_seq'::regclass);


--
-- Name: t_display_groups id; Type: DEFAULT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_display_groups ALTER COLUMN id SET DEFAULT nextval('ds.table_id_seq'::regclass);


--
-- Name: t_lang_text id; Type: DEFAULT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_lang_text ALTER COLUMN id SET DEFAULT nextval('ds.t_lang_text_id_seq'::regclass);


--
-- Name: t_propertie_lov_values id; Type: DEFAULT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_propertie_lov_values ALTER COLUMN id SET DEFAULT nextval('ds.t_propertie_lov_values_id_seq'::regclass);


--
-- Name: t_properties id; Type: DEFAULT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_properties ALTER COLUMN id SET DEFAULT nextval('ds.t_properties_id_seq'::regclass);


--
-- Name: t_list_items id; Type: DEFAULT; Schema: list; Owner: xrad_user
--

ALTER TABLE ONLY list.t_list_items ALTER COLUMN id SET DEFAULT nextval('list.t_app_list_items_id_seq'::regclass);


--
-- Name: t_lists id; Type: DEFAULT; Schema: list; Owner: xrad_user
--

ALTER TABLE ONLY list.t_lists ALTER COLUMN id SET DEFAULT nextval('list.t_app_lists_id_seq'::regclass);


--
-- Name: t_folder_groups id; Type: DEFAULT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_folder_groups ALTER COLUMN id SET DEFAULT nextval('page.t_folder_groups_id_seq'::regclass);


--
-- Name: t_folder_page id; Type: DEFAULT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_folder_page ALTER COLUMN id SET DEFAULT nextval('page.t_folder_page_id_seq'::regclass);


--
-- Name: t_folder_users id; Type: DEFAULT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_folder_users ALTER COLUMN id SET DEFAULT nextval('page.t_folder_users_id_seq'::regclass);


--
-- Name: t_folders id; Type: DEFAULT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_folders ALTER COLUMN id SET DEFAULT nextval('page.t_folders_id_seq'::regclass);


--
-- Name: t_page_locks id; Type: DEFAULT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_locks ALTER COLUMN id SET DEFAULT nextval('page.t_page_locks_id_seq'::regclass);


--
-- Name: t_patches id; Type: DEFAULT; Schema: ver; Owner: xrad_user
--

ALTER TABLE ONLY ver.t_patches ALTER COLUMN id SET DEFAULT nextval('ver.t_patches_id_seq'::regclass);


--
-- Name: t_data_sources idx_data_sources_pk; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_data_sources
    ADD CONSTRAINT idx_data_sources_pk PRIMARY KEY (id);


--
-- Name: t_authentications pk_app_auth_id; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_authentications
    ADD CONSTRAINT pk_app_auth_id PRIMARY KEY (id);


--
-- Name: t_app_processing t_app_processing_pkey; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_app_processing
    ADD CONSTRAINT t_app_processing_pkey PRIMARY KEY (id);


--
-- Name: t_sessions t_app_sessions_pkey; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_sessions
    ADD CONSTRAINT t_app_sessions_pkey PRIMARY KEY (id);


--
-- Name: t_app_user_group_access t_app_user_group_access_pkey; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_app_user_group_access
    ADD CONSTRAINT t_app_user_group_access_pkey PRIMARY KEY (id);


--
-- Name: t_app_user_groups t_app_user_groups_pkey; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_app_user_groups
    ADD CONSTRAINT t_app_user_groups_pkey PRIMARY KEY (id);


--
-- Name: t_app_users t_app_users_idx; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_app_users
    ADD CONSTRAINT t_app_users_idx UNIQUE (user_name);


--
-- Name: t_app_users t_app_users_pkey; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_app_users
    ADD CONSTRAINT t_app_users_pkey PRIMARY KEY (id_user);


--
-- Name: t_auth_list t_auth_list_pkey; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_auth_list
    ADD CONSTRAINT t_auth_list_pkey PRIMARY KEY (id);


--
-- Name: t_authorization_schemes t_authorization_schemes_pkey; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_authorization_schemes
    ADD CONSTRAINT t_authorization_schemes_pkey PRIMARY KEY (id);


--
-- Name: t_settings t_settings_idx; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_settings
    ADD CONSTRAINT t_settings_idx UNIQUE (key);


--
-- Name: t_session_values uq_session_val; Type: CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_session_values
    ADD CONSTRAINT uq_session_val UNIQUE (id_session, id_item);


--
-- Name: t_buttons t_buttons_pkey; Type: CONSTRAINT; Schema: button; Owner: xrad_user
--

ALTER TABLE ONLY button.t_buttons
    ADD CONSTRAINT t_buttons_pkey PRIMARY KEY (id);


--
-- Name: t_chat pk_chat_id; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_chat
    ADD CONSTRAINT pk_chat_id PRIMARY KEY (id);


--
-- Name: t_calendars t_calendars_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_calendars
    ADD CONSTRAINT t_calendars_pkey PRIMARY KEY (id);


--
-- Name: t_cards t_cards_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_cards
    ADD CONSTRAINT t_cards_pkey PRIMARY KEY (id);


--
-- Name: t_charts t_charts_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_charts
    ADD CONSTRAINT t_charts_pkey PRIMARY KEY (id);


--
-- Name: t_chart_series t_region_charts_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_chart_series
    ADD CONSTRAINT t_region_charts_pkey PRIMARY KEY (id_series);


--
-- Name: t_report_columns t_report_columns_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_report_columns
    ADD CONSTRAINT t_report_columns_pkey PRIMARY KEY (id);


--
-- Name: t_report_conditions t_report_conditions_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_report_conditions
    ADD CONSTRAINT t_report_conditions_pkey PRIMARY KEY (id);


--
-- Name: t_report t_report_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_report
    ADD CONSTRAINT t_report_pkey PRIMARY KEY (id);


--
-- Name: t_saved_reports t_saved_reports_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_saved_reports
    ADD CONSTRAINT t_saved_reports_pkey PRIMARY KEY (id);


--
-- Name: t_table_columns t_table_columns_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_table_columns
    ADD CONSTRAINT t_table_columns_pkey PRIMARY KEY (id);


--
-- Name: t_tables t_tables_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_tables
    ADD CONSTRAINT t_tables_pkey PRIMARY KEY (id);


--
-- Name: t_tiles t_tiles_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_tiles
    ADD CONSTRAINT t_tiles_pkey PRIMARY KEY (id);


--
-- Name: t_tree t_tree_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_tree
    ADD CONSTRAINT t_tree_pkey PRIMARY KEY (id);


--
-- Name: t_wizard t_wizard_pkey; Type: CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_wizard
    ADD CONSTRAINT t_wizard_pkey PRIMARY KEY (id);


--
-- Name: t_actions t_actions_pkey; Type: CONSTRAINT; Schema: da; Owner: xrad_user
--

ALTER TABLE ONLY da.t_actions
    ADD CONSTRAINT t_actions_pkey PRIMARY KEY (id);


--
-- Name: t_events t_events_pkey; Type: CONSTRAINT; Schema: da; Owner: xrad_user
--

ALTER TABLE ONLY da.t_events
    ADD CONSTRAINT t_events_pkey PRIMARY KEY (id);


--
-- Name: t_messages t_messages_pkey; Type: CONSTRAINT; Schema: debug; Owner: xrad_user
--

ALTER TABLE ONLY debug.t_messages
    ADD CONSTRAINT t_messages_pkey PRIMARY KEY (id);


--
-- Name: t_dg_columns pk_t_dg_columns; Type: CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_columns
    ADD CONSTRAINT pk_t_dg_columns PRIMARY KEY (id);


--
-- Name: t_data_grids t_data_grids_pkey; Type: CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_data_grids
    ADD CONSTRAINT t_data_grids_pkey PRIMARY KEY (id);


--
-- Name: t_dg_processing t_dg_processing_pkey; Type: CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_processing
    ADD CONSTRAINT t_dg_processing_pkey PRIMARY KEY (id);


--
-- Name: t_dg_report_columns t_dg_report_columns_pkey; Type: CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_report_columns
    ADD CONSTRAINT t_dg_report_columns_pkey PRIMARY KEY (id);


--
-- Name: t_dg_report_filters t_dg_report_filters_pkey; Type: CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_report_filters
    ADD CONSTRAINT t_dg_report_filters_pkey PRIMARY KEY (id);


--
-- Name: t_dg_report_highlights t_dg_report_highlights_idx; Type: CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_report_highlights
    ADD CONSTRAINT t_dg_report_highlights_idx PRIMARY KEY (id);


--
-- Name: t_dg_reports t_dg_reports_pkey; Type: CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_reports
    ADD CONSTRAINT t_dg_reports_pkey PRIMARY KEY (id);


--
-- Name: t_button_positions t_button_positions_pkey; Type: CONSTRAINT; Schema: dict; Owner: xrad_user
--

ALTER TABLE ONLY dict.t_button_positions
    ADD CONSTRAINT t_button_positions_pkey PRIMARY KEY ("position");


--
-- Name: t_condition_types t_condition_types_pkey; Type: CONSTRAINT; Schema: dict; Owner: xrad_user
--

ALTER TABLE ONLY dict.t_condition_types
    ADD CONSTRAINT t_condition_types_pkey PRIMARY KEY (cond_code);


--
-- Name: t_csv_encodings t_csv_encodings_pkey; Type: CONSTRAINT; Schema: dict; Owner: xrad_user
--

ALTER TABLE ONLY dict.t_csv_encodings
    ADD CONSTRAINT t_csv_encodings_pkey PRIMARY KEY (encoding_name);


--
-- Name: t_event_types t_event_types_pkey; Type: CONSTRAINT; Schema: dict; Owner: xrad_user
--

ALTER TABLE ONLY dict.t_event_types
    ADD CONSTRAINT t_event_types_pkey PRIMARY KEY (id);


--
-- Name: t_region_types t_region_types_pkey; Type: CONSTRAINT; Schema: dict; Owner: xrad_user
--

ALTER TABLE ONLY dict.t_region_types
    ADD CONSTRAINT t_region_types_pkey PRIMARY KEY (code_type);


--
-- Name: t_comp_prop_dep t_comp_prop_dep_pkey; Type: CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_comp_prop_dep
    ADD CONSTRAINT t_comp_prop_dep_pkey PRIMARY KEY (id);


--
-- Name: t_component_props t_component_props_pkey; Type: CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_component_props
    ADD CONSTRAINT t_component_props_pkey PRIMARY KEY (id);


--
-- Name: t_components t_components_name_key; Type: CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_components
    ADD CONSTRAINT t_components_name_key UNIQUE (name);


--
-- Name: t_components t_components_pkey; Type: CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_components
    ADD CONSTRAINT t_components_pkey PRIMARY KEY (id);


--
-- Name: t_lang_text t_lang_text_pkey; Type: CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_lang_text
    ADD CONSTRAINT t_lang_text_pkey PRIMARY KEY (id);


--
-- Name: t_propertie_lov_values t_propertie_lov_values_pkey; Type: CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_propertie_lov_values
    ADD CONSTRAINT t_propertie_lov_values_pkey PRIMARY KEY (id);


--
-- Name: t_properties t_properties_name_key; Type: CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_properties
    ADD CONSTRAINT t_properties_name_key UNIQUE (name);


--
-- Name: t_properties t_properties_pkey; Type: CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_properties
    ADD CONSTRAINT t_properties_pkey PRIMARY KEY (id);


--
-- Name: t_display_groups table_name_key; Type: CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_display_groups
    ADD CONSTRAINT table_name_key UNIQUE (name);


--
-- Name: t_display_groups table_pkey; Type: CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_display_groups
    ADD CONSTRAINT table_pkey PRIMARY KEY (id);


--
-- Name: t_global_items t_global_items_idx; Type: CONSTRAINT; Schema: item; Owner: xrad_user
--

ALTER TABLE ONLY item.t_global_items
    ADD CONSTRAINT t_global_items_idx PRIMARY KEY (id);


--
-- Name: t_page_items t_items_name_key; Type: CONSTRAINT; Schema: item; Owner: xrad_user
--

ALTER TABLE ONLY item.t_page_items
    ADD CONSTRAINT t_items_name_key UNIQUE (name);


--
-- Name: t_page_items t_items_pkey; Type: CONSTRAINT; Schema: item; Owner: xrad_user
--

ALTER TABLE ONLY item.t_page_items
    ADD CONSTRAINT t_items_pkey PRIMARY KEY (id);


--
-- Name: t_list_items t_app_list_items_pkey; Type: CONSTRAINT; Schema: list; Owner: xrad_user
--

ALTER TABLE ONLY list.t_list_items
    ADD CONSTRAINT t_app_list_items_pkey PRIMARY KEY (id);


--
-- Name: t_lists t_app_lists_pkey; Type: CONSTRAINT; Schema: list; Owner: xrad_user
--

ALTER TABLE ONLY list.t_lists
    ADD CONSTRAINT t_app_lists_pkey PRIMARY KEY (id);


--
-- Name: t_pages t_app_pages_pkey; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_pages
    ADD CONSTRAINT t_app_pages_pkey PRIMARY KEY (id);


--
-- Name: t_folder_page t_folder_page_pkey; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_folder_page
    ADD CONSTRAINT t_folder_page_pkey PRIMARY KEY (id);


--
-- Name: t_folder_users t_folder_users_pkey; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_folder_users
    ADD CONSTRAINT t_folder_users_pkey PRIMARY KEY (id);


--
-- Name: t_folders t_folders_pkey; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_folders
    ADD CONSTRAINT t_folders_pkey PRIMARY KEY (id);


--
-- Name: t_page_branches t_page_branches_pkey; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_branches
    ADD CONSTRAINT t_page_branches_pkey PRIMARY KEY (id);


--
-- Name: t_page_downloads t_page_downloads_pkey; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_downloads
    ADD CONSTRAINT t_page_downloads_pkey PRIMARY KEY (id);


--
-- Name: t_page_processing t_page_processing_pkey; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_processing
    ADD CONSTRAINT t_page_processing_pkey PRIMARY KEY (id);


--
-- Name: t_page_validations t_page_validations_pkey; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_validations
    ADD CONSTRAINT t_page_validations_pkey PRIMARY KEY (id);


--
-- Name: t_rest_calls t_rest_calls_pkey; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_rest_calls
    ADD CONSTRAINT t_rest_calls_pkey PRIMARY KEY (id);


--
-- Name: t_pages ud_page_num; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_pages
    ADD CONSTRAINT ud_page_num UNIQUE (page_num);


--
-- Name: t_folder_page uq_folder_page_page; Type: CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_folder_page
    ADD CONSTRAINT uq_folder_page_page UNIQUE (id_page);


--
-- Name: audit_statement auditstatement_pk; Type: CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.audit_statement
    ADD CONSTRAINT auditstatement_pk PRIMARY KEY (session_id, statement_id);


--
-- Name: audit_substatement auditsubstatement_pk; Type: CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.audit_substatement
    ADD CONSTRAINT auditsubstatement_pk PRIMARY KEY (session_id, statement_id, substatement_id);


--
-- Name: audit_substatement_detail auditsubstatementdetail_pk; Type: CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.audit_substatement_detail
    ADD CONSTRAINT auditsubstatementdetail_pk PRIMARY KEY (session_id, statement_id, substatement_id, session_line_num);


--
-- Name: audit_substatement_detail auditsubstatementdetail_sessionid_sessionlinenum_unq; Type: CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.audit_substatement_detail
    ADD CONSTRAINT auditsubstatementdetail_sessionid_sessionlinenum_unq UNIQUE (session_id, session_line_num);


--
-- Name: log_event logevent_pk; Type: CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.log_event
    ADD CONSTRAINT logevent_pk PRIMARY KEY (session_id, session_line_num);


--
-- Name: logon logon_pk; Type: CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.logon
    ADD CONSTRAINT logon_pk PRIMARY KEY (user_name);


--
-- Name: session session_pk; Type: CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.session
    ADD CONSTRAINT session_pk PRIMARY KEY (session_id);


--
-- Name: t_regions t_regions_pkey; Type: CONSTRAINT; Schema: region; Owner: xrad_user
--

ALTER TABLE ONLY region.t_regions
    ADD CONSTRAINT t_regions_pkey PRIMARY KEY (id);


--
-- Name: t_patches t_patches_pkey; Type: CONSTRAINT; Schema: ver; Owner: xrad_user
--

ALTER TABLE ONLY ver.t_patches
    ADD CONSTRAINT t_patches_pkey PRIMARY KEY (id);


--
-- Name: t_action_log t_action_log_pkey; Type: CONSTRAINT; Schema: xlog; Owner: xrad_user
--

ALTER TABLE ONLY xlog.t_action_log
    ADD CONSTRAINT t_action_log_pkey PRIMARY KEY (log_id);


--
-- Name: idx_session_values; Type: INDEX; Schema: app; Owner: xrad_user
--

CREATE INDEX idx_session_values ON app.t_session_values USING btree (id_session);


--
-- Name: idx_sessions_cookie; Type: INDEX; Schema: app; Owner: xrad_user
--

CREATE INDEX idx_sessions_cookie ON app.t_sessions USING btree (cookie_value);


--
-- Name: t_buttons_idx_button_page; Type: INDEX; Schema: button; Owner: xrad_user
--

CREATE INDEX t_buttons_idx_button_page ON button.t_buttons USING btree (id_page);


--
-- Name: t_buttons_idx_button_region; Type: INDEX; Schema: button; Owner: xrad_user
--

CREATE INDEX t_buttons_idx_button_region ON button.t_buttons USING btree (id_region);


--
-- Name: t_buttons_idx_item; Type: INDEX; Schema: button; Owner: xrad_user
--

CREATE INDEX t_buttons_idx_item ON button.t_buttons USING btree (id_item);


--
-- Name: idx_calendar_page; Type: INDEX; Schema: cmp; Owner: xrad_user
--

CREATE INDEX idx_calendar_page ON cmp.t_calendars USING btree (id_page);


--
-- Name: idx_chart_series_fk; Type: INDEX; Schema: cmp; Owner: xrad_user
--

CREATE INDEX idx_chart_series_fk ON cmp.t_chart_series USING btree (id_region);


--
-- Name: idx_report_columns_reg_fk; Type: INDEX; Schema: cmp; Owner: xrad_user
--

CREATE INDEX idx_report_columns_reg_fk ON cmp.t_report_columns USING btree (id_region);


--
-- Name: idx_tiles_page; Type: INDEX; Schema: cmp; Owner: xrad_user
--

CREATE INDEX idx_tiles_page ON cmp.t_tiles USING btree (id_page);


--
-- Name: t_saved_reports_idx; Type: INDEX; Schema: cmp; Owner: xrad_user
--

CREATE INDEX t_saved_reports_idx ON cmp.t_saved_reports USING btree (id_region);


--
-- Name: t_saved_reports_idx_page; Type: INDEX; Schema: cmp; Owner: xrad_user
--

CREATE INDEX t_saved_reports_idx_page ON cmp.t_saved_reports USING btree (id_page);


--
-- Name: idx_da_action_event_fk; Type: INDEX; Schema: da; Owner: xrad_user
--

CREATE INDEX idx_da_action_event_fk ON da.t_actions USING btree (id_event);


--
-- Name: idx_da_actions_page_fk; Type: INDEX; Schema: da; Owner: xrad_user
--

CREATE INDEX idx_da_actions_page_fk ON da.t_actions USING btree (id_page);


--
-- Name: idx_data_grid_page; Type: INDEX; Schema: dg; Owner: xrad_user
--

CREATE INDEX idx_data_grid_page ON dg.t_data_grids USING btree (id_page);


--
-- Name: idx_dg_reports_region; Type: INDEX; Schema: dg; Owner: xrad_user
--

CREATE INDEX idx_dg_reports_region ON dg.t_dg_reports USING btree (id_region);


--
-- Name: idx_dg_reports_session; Type: INDEX; Schema: dg; Owner: xrad_user
--

CREATE INDEX idx_dg_reports_session ON dg.t_dg_reports USING btree (id_session);


--
-- Name: uq_dg_columns_name; Type: INDEX; Schema: dg; Owner: xrad_user
--

CREATE UNIQUE INDEX uq_dg_columns_name ON dg.t_dg_columns USING btree (id_region, column_name);


--
-- Name: idx_component_props_cmp_fk; Type: INDEX; Schema: ds; Owner: xrad_user
--

CREATE INDEX idx_component_props_cmp_fk ON ds.t_component_props USING btree (id_component);


--
-- Name: idx_component_props_prp_fk; Type: INDEX; Schema: ds; Owner: xrad_user
--

CREATE INDEX idx_component_props_prp_fk ON ds.t_component_props USING btree (id_property);


--
-- Name: idx_components_parent_id_fk; Type: INDEX; Schema: ds; Owner: xrad_user
--

CREATE INDEX idx_components_parent_id_fk ON ds.t_components USING btree (parent_comp_id);


--
-- Name: idx_propertie_lov_values_fk; Type: INDEX; Schema: ds; Owner: xrad_user
--

CREATE INDEX idx_propertie_lov_values_fk ON ds.t_propertie_lov_values USING btree (id_property);


--
-- Name: t_lang_text_idx; Type: INDEX; Schema: ds; Owner: xrad_user
--

CREATE UNIQUE INDEX t_lang_text_idx ON ds.t_lang_text USING btree (lang_code, text_code);


--
-- Name: idx_global_items_name_uq; Type: INDEX; Schema: item; Owner: xrad_user
--

CREATE UNIQUE INDEX idx_global_items_name_uq ON item.t_global_items USING btree (item_name);


--
-- Name: idx_page_branches_page_fk; Type: INDEX; Schema: page; Owner: xrad_user
--

CREATE INDEX idx_page_branches_page_fk ON page.t_page_branches USING btree (id_page);


--
-- Name: t_report_columns trg_report_column_sync; Type: TRIGGER; Schema: cmp; Owner: xrad_user
--

CREATE TRIGGER trg_report_column_sync AFTER INSERT OR DELETE ON cmp.t_report_columns FOR EACH ROW EXECUTE FUNCTION cmp.f_report_column_sync();


--
-- Name: t_report trg_report_delete; Type: TRIGGER; Schema: cmp; Owner: xrad_user
--

CREATE TRIGGER trg_report_delete AFTER DELETE ON cmp.t_report FOR EACH ROW EXECUTE FUNCTION cmp.f_saved_report_delete();


--
-- Name: t_data_grids trg_dg_dml; Type: TRIGGER; Schema: dg; Owner: xrad_user
--

CREATE TRIGGER trg_dg_dml AFTER INSERT OR DELETE ON dg.t_data_grids FOR EACH ROW EXECUTE FUNCTION dg.f_trg_dg_dml();


--
-- Name: t_dg_columns trg_dg_report_column_sync; Type: TRIGGER; Schema: dg; Owner: xrad_user
--

CREATE TRIGGER trg_dg_report_column_sync AFTER INSERT OR DELETE ON dg.t_dg_columns FOR EACH ROW EXECUTE FUNCTION dg.f_report_column_sync();


--
-- Name: t_app_processing fk_app_processing_cond; Type: FK CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_app_processing
    ADD CONSTRAINT fk_app_processing_cond FOREIGN KEY (condition_type) REFERENCES dict.t_condition_types(cond_code);


--
-- Name: t_app_processing fk_t_app_processing_source; Type: FK CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_app_processing
    ADD CONSTRAINT fk_t_app_processing_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_authentications fk_t_authentications_source; Type: FK CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_authentications
    ADD CONSTRAINT fk_t_authentications_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_authorization_schemes fk_t_authorization_schemes_source; Type: FK CONSTRAINT; Schema: app; Owner: xrad_user
--

ALTER TABLE ONLY app.t_authorization_schemes
    ADD CONSTRAINT fk_t_authorization_schemes_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_buttons fk_button_condition; Type: FK CONSTRAINT; Schema: button; Owner: xrad_user
--

ALTER TABLE ONLY button.t_buttons
    ADD CONSTRAINT fk_button_condition FOREIGN KEY (condition_type) REFERENCES dict.t_condition_types(cond_code);


--
-- Name: t_buttons fk_button_list; Type: FK CONSTRAINT; Schema: button; Owner: xrad_user
--

ALTER TABLE ONLY button.t_buttons
    ADD CONSTRAINT fk_button_list FOREIGN KEY (id_list) REFERENCES list.t_lists(id) DEFERRABLE;


--
-- Name: t_buttons fk_button_page; Type: FK CONSTRAINT; Schema: button; Owner: xrad_user
--

ALTER TABLE ONLY button.t_buttons
    ADD CONSTRAINT fk_button_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_buttons fk_button_position; Type: FK CONSTRAINT; Schema: button; Owner: xrad_user
--

ALTER TABLE ONLY button.t_buttons
    ADD CONSTRAINT fk_button_position FOREIGN KEY ("position") REFERENCES dict.t_button_positions("position");


--
-- Name: t_buttons fk_button_region; Type: FK CONSTRAINT; Schema: button; Owner: xrad_user
--

ALTER TABLE ONLY button.t_buttons
    ADD CONSTRAINT fk_button_region FOREIGN KEY (id_region) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_buttons fk_t_buttons_source; Type: FK CONSTRAINT; Schema: button; Owner: xrad_user
--

ALTER TABLE ONLY button.t_buttons
    ADD CONSTRAINT fk_t_buttons_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_buttons t_buttons_fk; Type: FK CONSTRAINT; Schema: button; Owner: xrad_user
--

ALTER TABLE ONLY button.t_buttons
    ADD CONSTRAINT t_buttons_fk FOREIGN KEY (id_item) REFERENCES item.t_page_items(id) DEFERRABLE;


--
-- Name: t_calendars fk_calendars_page; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_calendars
    ADD CONSTRAINT fk_calendars_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_cards fk_cards_id; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_cards
    ADD CONSTRAINT fk_cards_id FOREIGN KEY (id) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_cards fk_cards_page; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_cards
    ADD CONSTRAINT fk_cards_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_charts fk_chart_id; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_charts
    ADD CONSTRAINT fk_chart_id FOREIGN KEY (id) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_chart_series fk_chart_series_page; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_chart_series
    ADD CONSTRAINT fk_chart_series_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_charts fk_charts_page; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_charts
    ADD CONSTRAINT fk_charts_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_chat fk_chat_id_page; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_chat
    ADD CONSTRAINT fk_chat_id_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_chat fk_chat_id_region; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_chat
    ADD CONSTRAINT fk_chat_id_region FOREIGN KEY (id) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_chart_series fk_region_charts_region; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_chart_series
    ADD CONSTRAINT fk_region_charts_region FOREIGN KEY (id_region) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_report_columns fk_region_column_region; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_report_columns
    ADD CONSTRAINT fk_region_column_region FOREIGN KEY (id_region) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_report_columns fk_report_columns_page_id; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_report_columns
    ADD CONSTRAINT fk_report_columns_page_id FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_table_columns fk_report_columns_page_id; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_table_columns
    ADD CONSTRAINT fk_report_columns_page_id FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_report fk_report_id_region; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_report
    ADD CONSTRAINT fk_report_id_region FOREIGN KEY (id) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_report fk_report_page; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_report
    ADD CONSTRAINT fk_report_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_table_columns fk_table_column_region; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_table_columns
    ADD CONSTRAINT fk_table_column_region FOREIGN KEY (id_region) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_tables fk_table_id_region; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_tables
    ADD CONSTRAINT fk_table_id_region FOREIGN KEY (id) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_tables fk_table_page; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_tables
    ADD CONSTRAINT fk_table_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_tiles fk_tiles_page; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_tiles
    ADD CONSTRAINT fk_tiles_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_tiles fk_tiles_region; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_tiles
    ADD CONSTRAINT fk_tiles_region FOREIGN KEY (id) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_tree fk_tree_id; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_tree
    ADD CONSTRAINT fk_tree_id FOREIGN KEY (id) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_wizard fk_wizard_page; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_wizard
    ADD CONSTRAINT fk_wizard_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_wizard fk_wizard_region; Type: FK CONSTRAINT; Schema: cmp; Owner: xrad_user
--

ALTER TABLE ONLY cmp.t_wizard
    ADD CONSTRAINT fk_wizard_region FOREIGN KEY (id) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_actions fk_da_action_event; Type: FK CONSTRAINT; Schema: da; Owner: xrad_user
--

ALTER TABLE ONLY da.t_actions
    ADD CONSTRAINT fk_da_action_event FOREIGN KEY (id_event) REFERENCES da.t_events(id);


--
-- Name: t_actions fk_da_action_page; Type: FK CONSTRAINT; Schema: da; Owner: xrad_user
--

ALTER TABLE ONLY da.t_actions
    ADD CONSTRAINT fk_da_action_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_events fk_da_events_button; Type: FK CONSTRAINT; Schema: da; Owner: xrad_user
--

ALTER TABLE ONLY da.t_events
    ADD CONSTRAINT fk_da_events_button FOREIGN KEY (triggering_button_id) REFERENCES button.t_buttons(id) DEFERRABLE;


--
-- Name: t_events fk_da_events_page; Type: FK CONSTRAINT; Schema: da; Owner: xrad_user
--

ALTER TABLE ONLY da.t_events
    ADD CONSTRAINT fk_da_events_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_events fk_da_events_region; Type: FK CONSTRAINT; Schema: da; Owner: xrad_user
--

ALTER TABLE ONLY da.t_events
    ADD CONSTRAINT fk_da_events_region FOREIGN KEY (triggering_region_id) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_events fk_t_events_source; Type: FK CONSTRAINT; Schema: da; Owner: xrad_user
--

ALTER TABLE ONLY da.t_events
    ADD CONSTRAINT fk_t_events_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_data_grids fk_data_grid_page; Type: FK CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_data_grids
    ADD CONSTRAINT fk_data_grid_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_data_grids fk_data_grids_id; Type: FK CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_data_grids
    ADD CONSTRAINT fk_data_grids_id FOREIGN KEY (id) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_dg_columns fk_dg_column_region; Type: FK CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_columns
    ADD CONSTRAINT fk_dg_column_region FOREIGN KEY (id_region) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_dg_columns fk_dg_columns_page_id; Type: FK CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_columns
    ADD CONSTRAINT fk_dg_columns_page_id FOREIGN KEY (id_page) REFERENCES page.t_pages(id) DEFERRABLE;


--
-- Name: t_dg_processing fk_dg_processing_cond; Type: FK CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_processing
    ADD CONSTRAINT fk_dg_processing_cond FOREIGN KEY (condition_type) REFERENCES dict.t_condition_types(cond_code);


--
-- Name: t_dg_processing fk_dg_processing_page; Type: FK CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_processing
    ADD CONSTRAINT fk_dg_processing_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_dg_processing fk_dg_processing_region; Type: FK CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_processing
    ADD CONSTRAINT fk_dg_processing_region FOREIGN KEY (id_region) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_dg_report_columns fk_dg_report_columns_col; Type: FK CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_report_columns
    ADD CONSTRAINT fk_dg_report_columns_col FOREIGN KEY (id_column) REFERENCES dg.t_dg_columns(id) DEFERRABLE;


--
-- Name: t_dg_report_columns t_dg_report_columns_fk; Type: FK CONSTRAINT; Schema: dg; Owner: xrad_user
--

ALTER TABLE ONLY dg.t_dg_report_columns
    ADD CONSTRAINT t_dg_report_columns_fk FOREIGN KEY (id_report) REFERENCES dg.t_dg_reports(id);


--
-- Name: t_component_props fk_component_props_cmp; Type: FK CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_component_props
    ADD CONSTRAINT fk_component_props_cmp FOREIGN KEY (id_component) REFERENCES ds.t_components(id);


--
-- Name: t_component_props fk_component_props_prp; Type: FK CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_component_props
    ADD CONSTRAINT fk_component_props_prp FOREIGN KEY (id_property) REFERENCES ds.t_properties(id);


--
-- Name: t_components fk_components_id; Type: FK CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_components
    ADD CONSTRAINT fk_components_id FOREIGN KEY (parent_comp_id) REFERENCES ds.t_components(id);


--
-- Name: t_propertie_lov_values t_propertie_lov_values_fk; Type: FK CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_propertie_lov_values
    ADD CONSTRAINT t_propertie_lov_values_fk FOREIGN KEY (id_property) REFERENCES ds.t_properties(id);


--
-- Name: t_properties t_properties_fk; Type: FK CONSTRAINT; Schema: ds; Owner: xrad_user
--

ALTER TABLE ONLY ds.t_properties
    ADD CONSTRAINT t_properties_fk FOREIGN KEY (display_group_id) REFERENCES ds.t_display_groups(id) DEFERRABLE;


--
-- Name: t_page_items fk_item_cond_type; Type: FK CONSTRAINT; Schema: item; Owner: xrad_user
--

ALTER TABLE ONLY item.t_page_items
    ADD CONSTRAINT fk_item_cond_type FOREIGN KEY (condition_type) REFERENCES dict.t_condition_types(cond_code);


--
-- Name: t_page_items fk_item_page; Type: FK CONSTRAINT; Schema: item; Owner: xrad_user
--

ALTER TABLE ONLY item.t_page_items
    ADD CONSTRAINT fk_item_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_page_items fk_item_region; Type: FK CONSTRAINT; Schema: item; Owner: xrad_user
--

ALTER TABLE ONLY item.t_page_items
    ADD CONSTRAINT fk_item_region FOREIGN KEY (id_region) REFERENCES region.t_regions(id) DEFERRABLE;


--
-- Name: t_page_items fk_t_page_items_source; Type: FK CONSTRAINT; Schema: item; Owner: xrad_user
--

ALTER TABLE ONLY item.t_page_items
    ADD CONSTRAINT fk_t_page_items_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_list_items fk_id_list_item; Type: FK CONSTRAINT; Schema: list; Owner: xrad_user
--

ALTER TABLE ONLY list.t_list_items
    ADD CONSTRAINT fk_id_list_item FOREIGN KEY (id_list) REFERENCES list.t_lists(id);


--
-- Name: t_list_items fk_id_list_parent; Type: FK CONSTRAINT; Schema: list; Owner: xrad_user
--

ALTER TABLE ONLY list.t_list_items
    ADD CONSTRAINT fk_id_list_parent FOREIGN KEY (id_parent) REFERENCES list.t_list_items(id) DEFERRABLE;


--
-- Name: t_list_items fk_t_list_items_source; Type: FK CONSTRAINT; Schema: list; Owner: xrad_user
--

ALTER TABLE ONLY list.t_list_items
    ADD CONSTRAINT fk_t_list_items_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_lists fk_t_lists_source; Type: FK CONSTRAINT; Schema: list; Owner: xrad_user
--

ALTER TABLE ONLY list.t_lists
    ADD CONSTRAINT fk_t_lists_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_page_downloads fk_dwnld_page; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_downloads
    ADD CONSTRAINT fk_dwnld_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_page_branches fk_page_branches_page; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_branches
    ADD CONSTRAINT fk_page_branches_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_page_validations fk_page_validation_page; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_validations
    ADD CONSTRAINT fk_page_validation_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_rest_calls fk_rest_calls_cond; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_rest_calls
    ADD CONSTRAINT fk_rest_calls_cond FOREIGN KEY (condition_type) REFERENCES dict.t_condition_types(cond_code);


--
-- Name: t_rest_calls fk_rest_calls_page; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_rest_calls
    ADD CONSTRAINT fk_rest_calls_page FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: t_rest_calls fk_rest_calls_source; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_rest_calls
    ADD CONSTRAINT fk_rest_calls_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_page_branches fk_t_page_branches_source; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_branches
    ADD CONSTRAINT fk_t_page_branches_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_page_downloads fk_t_page_downloads_source; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_downloads
    ADD CONSTRAINT fk_t_page_downloads_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_page_processing fk_t_page_processing_source; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_processing
    ADD CONSTRAINT fk_t_page_processing_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_page_validations fk_t_page_validations_source; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_validations
    ADD CONSTRAINT fk_t_page_validations_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: t_page_processing t_page_processing_fk; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_processing
    ADD CONSTRAINT t_page_processing_fk FOREIGN KEY (condition_type) REFERENCES dict.t_condition_types(cond_code);


--
-- Name: t_page_processing t_page_processing_fk1; Type: FK CONSTRAINT; Schema: page; Owner: xrad_user
--

ALTER TABLE ONLY page.t_page_processing
    ADD CONSTRAINT t_page_processing_fk1 FOREIGN KEY (id_page) REFERENCES page.t_pages(id);


--
-- Name: audit_statement auditstatement_sessionid_fk; Type: FK CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.audit_statement
    ADD CONSTRAINT auditstatement_sessionid_fk FOREIGN KEY (session_id) REFERENCES pgaudit.session(session_id);


--
-- Name: audit_statement auditstatement_sessionid_sessionlinenum_fk; Type: FK CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.audit_statement
    ADD CONSTRAINT auditstatement_sessionid_sessionlinenum_fk FOREIGN KEY (session_id, error_session_line_num) REFERENCES pgaudit.log_event(session_id, session_line_num) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: audit_substatement auditsubstatement_sessionid_statementid_fk; Type: FK CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.audit_substatement
    ADD CONSTRAINT auditsubstatement_sessionid_statementid_fk FOREIGN KEY (session_id, statement_id) REFERENCES pgaudit.audit_statement(session_id, statement_id);


--
-- Name: audit_substatement_detail auditsubstatementdetail_sessionid_sessionlinenum_fk; Type: FK CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.audit_substatement_detail
    ADD CONSTRAINT auditsubstatementdetail_sessionid_sessionlinenum_fk FOREIGN KEY (session_id, session_line_num) REFERENCES pgaudit.log_event(session_id, session_line_num) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: audit_substatement_detail auditsubstatementdetail_sessionid_statementid_substatementid_fk; Type: FK CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.audit_substatement_detail
    ADD CONSTRAINT auditsubstatementdetail_sessionid_statementid_substatementid_fk FOREIGN KEY (session_id, statement_id, substatement_id) REFERENCES pgaudit.audit_substatement(session_id, statement_id, substatement_id);


--
-- Name: log_event logevent_sessionid_fk; Type: FK CONSTRAINT; Schema: pgaudit; Owner: pgaudit_owner
--

ALTER TABLE ONLY pgaudit.log_event
    ADD CONSTRAINT logevent_sessionid_fk FOREIGN KEY (session_id) REFERENCES pgaudit.session(session_id);


--
-- Name: t_regions fk_t_regions_source; Type: FK CONSTRAINT; Schema: region; Owner: xrad_user
--

ALTER TABLE ONLY region.t_regions
    ADD CONSTRAINT fk_t_regions_source FOREIGN KEY (id_source) REFERENCES app.t_data_sources(id) DEFERRABLE;


--
-- Name: SCHEMA debug; Type: ACL; Schema: -; Owner: xrad_user
--

REVOKE ALL ON SCHEMA debug FROM xrad_user;


--
-- Name: SCHEMA ds; Type: ACL; Schema: -; Owner: xrad_user
--

REVOKE ALL ON SCHEMA ds FROM xrad_user;


--
-- Name: SCHEMA export; Type: ACL; Schema: -; Owner: xrad_user
--

REVOKE ALL ON SCHEMA export FROM xrad_user;


--
-- Name: SCHEMA pgaudit; Type: ACL; Schema: -; Owner: pgaudit_owner
--

GRANT USAGE ON SCHEMA pgaudit TO PUBLIC;


--
-- Name: SCHEMA utils; Type: ACL; Schema: -; Owner: xrad_user
--

REVOKE ALL ON SCHEMA utils FROM xrad_user;


--
-- Name: TABLE t_app_processing; Type: ACL; Schema: app; Owner: xrad_user
--

REVOKE ALL ON TABLE app.t_app_processing FROM xrad_user;


--
-- Name: FUNCTION get_processings(p_type character varying, p_request character varying); Type: ACL; Schema: app; Owner: xrad_user
--

REVOKE ALL ON FUNCTION app.get_processings(p_type character varying, p_request character varying) FROM PUBLIC;
REVOKE ALL ON FUNCTION app.get_processings(p_type character varying, p_request character varying) FROM xrad_user;


--
-- Name: FUNCTION create_button(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_button(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_button(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_card(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_card(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_card(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_chart(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_chart(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_chart(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_chart_series(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_chart_series(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_chart_series(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_da_action(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_da_action(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_da_action(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_da_event(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_da_event(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_da_event(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_page(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_page(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_page(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_page_item(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_page_item(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_page_item(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_page_processing(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_page_processing(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_page_processing(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_page_validation(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_page_validation(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_page_validation(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_region(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_region(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_region(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_report(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_report(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_report(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_report_column(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_report_column(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_report_column(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_tree(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_tree(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_tree(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION create_wizard(p_id uuid); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.create_wizard(p_id uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.create_wizard(p_id uuid) FROM xrad_user;


--
-- Name: FUNCTION write_call(p_proc_name character varying); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.write_call(p_proc_name character varying) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.write_call(p_proc_name character varying) FROM xrad_user;


--
-- Name: FUNCTION write_call_end(); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.write_call_end() FROM PUBLIC;
REVOKE ALL ON FUNCTION export.write_call_end() FROM xrad_user;


--
-- Name: FUNCTION write_param(p_param character varying, p_value character varying[], p_comma boolean); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.write_param(p_param character varying, p_value character varying[], p_comma boolean) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.write_param(p_param character varying, p_value character varying[], p_comma boolean) FROM xrad_user;


--
-- Name: FUNCTION write_param(p_param character varying, p_value boolean, p_comma boolean); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.write_param(p_param character varying, p_value boolean, p_comma boolean) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.write_param(p_param character varying, p_value boolean, p_comma boolean) FROM xrad_user;


--
-- Name: FUNCTION write_param(p_param character varying, p_value bigint, p_comma boolean); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.write_param(p_param character varying, p_value bigint, p_comma boolean) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.write_param(p_param character varying, p_value bigint, p_comma boolean) FROM xrad_user;


--
-- Name: FUNCTION write_param(p_param character varying, p_value timestamp without time zone, p_comma boolean); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.write_param(p_param character varying, p_value timestamp without time zone, p_comma boolean) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.write_param(p_param character varying, p_value timestamp without time zone, p_comma boolean) FROM xrad_user;


--
-- Name: FUNCTION write_param(p_param character varying, p_value character varying, p_comma boolean); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.write_param(p_param character varying, p_value character varying, p_comma boolean) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.write_param(p_param character varying, p_value character varying, p_comma boolean) FROM xrad_user;


--
-- Name: FUNCTION write_perform(p_func_name character varying); Type: ACL; Schema: export; Owner: xrad_user
--

REVOKE ALL ON FUNCTION export.write_perform(p_func_name character varying) FROM PUBLIC;
REVOKE ALL ON FUNCTION export.write_perform(p_func_name character varying) FROM xrad_user;


--
-- Name: PROCEDURE p_delete_list(IN p_id bigint); Type: ACL; Schema: list; Owner: xrad_user
--

REVOKE ALL ON PROCEDURE list.p_delete_list(IN p_id bigint) FROM PUBLIC;
REVOKE ALL ON PROCEDURE list.p_delete_list(IN p_id bigint) FROM xrad_user;


--
-- Name: FUNCTION f_get_link(p_link text, p_selector character varying); Type: ACL; Schema: utils; Owner: xrad_user
--

REVOKE ALL ON FUNCTION utils.f_get_link(p_link text, p_selector character varying) FROM PUBLIC;
REVOKE ALL ON FUNCTION utils.f_get_link(p_link text, p_selector character varying) FROM xrad_user;


--
-- Name: SEQUENCE t_app_users_id_user_seq; Type: ACL; Schema: app; Owner: xrad_user
--

REVOKE ALL ON SEQUENCE app.t_app_users_id_user_seq FROM xrad_user;


--
-- Name: TABLE t_messages; Type: ACL; Schema: debug; Owner: xrad_user
--

REVOKE ALL ON TABLE debug.t_messages FROM xrad_user;


--
-- Name: SEQUENCE t_messages_id_seq; Type: ACL; Schema: debug; Owner: xrad_user
--

REVOKE ALL ON SEQUENCE debug.t_messages_id_seq FROM xrad_user;


--
-- Name: SEQUENCE view_id_seq; Type: ACL; Schema: debug; Owner: xrad_user
--

REVOKE ALL ON SEQUENCE debug.view_id_seq FROM xrad_user;


--
-- Name: SEQUENCE t_comp_prop_dep_id_seq; Type: ACL; Schema: ds; Owner: xrad_user
--

REVOKE ALL ON SEQUENCE ds.t_comp_prop_dep_id_seq FROM xrad_user;


--
-- Name: SEQUENCE t_component_props_id_seq; Type: ACL; Schema: ds; Owner: xrad_user
--

REVOKE ALL ON SEQUENCE ds.t_component_props_id_seq FROM xrad_user;


--
-- Name: SEQUENCE t_components_id_seq; Type: ACL; Schema: ds; Owner: xrad_user
--

REVOKE ALL ON SEQUENCE ds.t_components_id_seq FROM xrad_user;


--
-- Name: SEQUENCE t_lang_text_id_seq; Type: ACL; Schema: ds; Owner: xrad_user
--

REVOKE ALL ON SEQUENCE ds.t_lang_text_id_seq FROM xrad_user;


--
-- Name: SEQUENCE t_propertie_lov_values_id_seq; Type: ACL; Schema: ds; Owner: xrad_user
--

REVOKE ALL ON SEQUENCE ds.t_propertie_lov_values_id_seq FROM xrad_user;


--
-- Name: SEQUENCE t_properties_id_seq; Type: ACL; Schema: ds; Owner: xrad_user
--

REVOKE ALL ON SEQUENCE ds.t_properties_id_seq FROM xrad_user;


--
-- Name: SEQUENCE table_id_seq; Type: ACL; Schema: ds; Owner: xrad_user
--

REVOKE ALL ON SEQUENCE ds.table_id_seq FROM xrad_user;


--
-- Name: TABLE audit_statement; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT SELECT,INSERT ON TABLE pgaudit.audit_statement TO pgaudit_etl;


--
-- Name: COLUMN audit_statement.state; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT UPDATE(state) ON TABLE pgaudit.audit_statement TO pgaudit_etl;


--
-- Name: COLUMN audit_statement.error_session_line_num; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT UPDATE(error_session_line_num) ON TABLE pgaudit.audit_statement TO pgaudit_etl;


--
-- Name: TABLE audit_substatement; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT SELECT,INSERT ON TABLE pgaudit.audit_substatement TO pgaudit_etl;


--
-- Name: TABLE audit_substatement_detail; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT SELECT,INSERT ON TABLE pgaudit.audit_substatement_detail TO pgaudit_etl;


--
-- Name: TABLE log_event; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT SELECT,INSERT ON TABLE pgaudit.log_event TO pgaudit_etl;


--
-- Name: TABLE logon; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT SELECT ON TABLE pgaudit.logon TO pgaudit_etl;


--
-- Name: COLUMN logon.user_name; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT INSERT(user_name) ON TABLE pgaudit.logon TO pgaudit_etl;


--
-- Name: COLUMN logon.last_success; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT UPDATE(last_success) ON TABLE pgaudit.logon TO pgaudit_etl;


--
-- Name: COLUMN logon.current_success; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT INSERT(current_success),UPDATE(current_success) ON TABLE pgaudit.logon TO pgaudit_etl;


--
-- Name: COLUMN logon.last_failure; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT INSERT(last_failure),UPDATE(last_failure) ON TABLE pgaudit.logon TO pgaudit_etl;


--
-- Name: COLUMN logon.failures_since_last_success; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT INSERT(failures_since_last_success),UPDATE(failures_since_last_success) ON TABLE pgaudit.logon TO pgaudit_etl;


--
-- Name: TABLE session; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT SELECT,INSERT ON TABLE pgaudit.session TO pgaudit_etl;


--
-- Name: COLUMN session.application_name; Type: ACL; Schema: pgaudit; Owner: pgaudit_owner
--

GRANT UPDATE(application_name) ON TABLE pgaudit.session TO pgaudit_etl;


--
-- PostgreSQL database dump complete
--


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
-- Name: Test_c; Type: SCHEMA; Schema: -; Owner: el_user
--

CREATE SCHEMA "Test_c";


ALTER SCHEMA "Test_c" OWNER TO el_user;

--
-- Name: api; Type: SCHEMA; Schema: -; Owner: app_user
--

CREATE SCHEMA api;


ALTER SCHEMA api OWNER TO app_user;

--
-- Name: chat; Type: SCHEMA; Schema: -; Owner: app_user
--

CREATE SCHEMA chat;


ALTER SCHEMA chat OWNER TO app_user;

--
-- Name: dep; Type: SCHEMA; Schema: -; Owner: app_user
--

CREATE SCHEMA dep;


ALTER SCHEMA dep OWNER TO app_user;

--
-- Name: menu; Type: SCHEMA; Schema: -; Owner: el_user
--

CREATE SCHEMA menu;


ALTER SCHEMA menu OWNER TO el_user;

--
-- Name: pref; Type: SCHEMA; Schema: -; Owner: app_user
--

CREATE SCHEMA pref;


ALTER SCHEMA pref OWNER TO app_user;

--
-- Name: roles; Type: SCHEMA; Schema: -; Owner: el_user
--

CREATE SCHEMA roles;


ALTER SCHEMA roles OWNER TO el_user;

--
-- Name: users; Type: SCHEMA; Schema: -; Owner: app_user
--

CREATE SCHEMA users;


ALTER SCHEMA users OWNER TO app_user;

--
-- Name: t_chat_messages; Type: TYPE; Schema: chat; Owner: xrad_user
--

CREATE TYPE chat.t_chat_messages AS (
	id bigint,
	message_text character varying,
	message_date timestamp without time zone,
	id_chat bigint,
	id_user bigint
);


ALTER TYPE chat.t_chat_messages OWNER TO xrad_user;

--
-- Name: test(); Type: FUNCTION; Schema: Test_c; Owner: xrad_user
--

CREATE FUNCTION "Test_c".test() RETURNS json
    LANGUAGE plpgsql
    AS $$
DECLARE
BEGIN
	RETURN '{"GET_RETURN": "Hello world!!"}'::json;
END;
$$;


ALTER FUNCTION "Test_c".test() OWNER TO xrad_user;

--
-- Name: f_concat_str(character varying, character varying); Type: FUNCTION; Schema: api; Owner: app_user
--

CREATE FUNCTION api.f_concat_str(p_first_str character varying DEFAULT ''::character varying, p_second_str character varying DEFAULT ''::character varying) RETURNS json
    LANGUAGE plpgsql
    AS $$
DECLARE
	l_result VARCHAR;
BEGIN
	l_result := CONCAT(p_first_str,p_second_str);
  
	RETURN ('{"CONCAT_RESULT": "'||l_result||'"}')::JSON;
END;
$$;


ALTER FUNCTION api.f_concat_str(p_first_str character varying, p_second_str character varying) OWNER TO app_user;

--
-- Name: f_get_client(bigint); Type: FUNCTION; Schema: api; Owner: app_user
--

CREATE FUNCTION api.f_get_client(p_id bigint) RETURNS json
    LANGUAGE plpgsql
    AS $$
	DECLARE
		l_client_info json;
	BEGIN
		SELECT json_build_object('fi', CONCAT(c.last_name,' ',c.first_name),
								 'date_of_birth', to_char(c.date_of_birth, 'dd.mm.yyyy'),
								 'phone', c.phone,
								 'email', c.email)
		INTO l_client_info
		FROM cli.t_clients c
		WHERE c.id = p_id;

		RETURN l_client_info;
	END;
$$;


ALTER FUNCTION api.f_get_client(p_id bigint) OWNER TO app_user;

--
-- Name: f_get_mass(); Type: FUNCTION; Schema: api; Owner: app_user
--

CREATE FUNCTION api.f_get_mass() RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
	DECLARE
		l_mass_clients JSONB;
	BEGIN
		

		WITH tbl AS (
			SELECT c.last_name, c.first_name, c.date_of_birth, c.email, c.phone
			FROM cli.t_clients c
			LIMIT 3
		)	
		SELECT jsonb_pretty(JSON_AGG(tbl.*)::JSONB) as mass_clients
		INTO l_mass_clients
		FROM tbl;

		RETURN l_mass_clients;
		
	END;
$$;


ALTER FUNCTION api.f_get_mass() OWNER TO app_user;

--
-- Name: f_hello(); Type: FUNCTION; Schema: api; Owner: app_user
--

CREATE FUNCTION api.f_hello() RETURNS json
    LANGUAGE plpgsql
    AS $$
DECLARE
BEGIN
	RETURN '{"GET_RETURN": "Hello world!!"}'::json;
END;
$$;


ALTER FUNCTION api.f_hello() OWNER TO app_user;

--
-- Name: f_json_parse(json); Type: FUNCTION; Schema: api; Owner: app_user
--

CREATE FUNCTION api.f_json_parse(p_json json) RETURNS json
    LANGUAGE plpgsql
    AS $$
DECLARE
BEGIN
	RETURN ('{"JSON_OUTPUT": '||p_json::TEXT||'}')::JSON;
  
EXCEPTION WHEN OTHERS
THEN
	RETURN 'Некорректный формат JSON!';
END;
$$;


ALTER FUNCTION api.f_json_parse(p_json json) OWNER TO app_user;

--
-- Name: f$scope(integer, integer); Type: FUNCTION; Schema: dep; Owner: app_user
--

CREATE FUNCTION dep."f$scope"(p_id_user integer, p_id_dep integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
BEGIN
  
  IF EXISTS (WITH RECURSIVE x AS 
              (
                SELECT 
                  d.id,
                  d.id_fk
                FROM
                  dep.t_departments d 
                WHERE
                  d.id IN (SELECT s.id_dep FROM users.t_scope s WHERE s.id_user = p_id_user AND s.deleted = FALSE)
                UNION ALL
                SELECT
                  d.id,
                  d.id_fk
                FROM
                  dep.t_departments d,
                  x
                WHERE
                  d.id_fk = x.id
              )
              SELECT 1 
              FROM x
              WHERE x.id = p_id_dep
            ) 
  THEN
    RETURN TRUE;
  ELSE
    RETURN FALSE;
  END IF;
  
EXCEPTION
WHEN OTHERS THEN
  RAISE;
END;
$$;


ALTER FUNCTION dep."f$scope"(p_id_user integer, p_id_dep integer) OWNER TO app_user;

--
-- Name: f_get_tree_with_scope(integer); Type: FUNCTION; Schema: dep; Owner: app_user
--

CREATE FUNCTION dep.f_get_tree_with_scope(p_id_user integer) RETURNS TABLE(id integer, id_fk integer, name character varying, code character varying)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id	  INTEGER;
  l_id_fk VARCHAR;
  l_depth INTEGER;
  l_scope VARCHAR;
BEGIN

  FOR 
    l_id,
    l_id_fk,
    l_depth 
  IN (WITH RECURSIVE x AS (
                            SELECT 
                              d.id,
                              d.id_fk::varchar,
                              1 AS depth
                            FROM dep.t_departments d 
                            WHERE
                              d.id_fk = (SELECT dd.id FROM dep.t_departments dd WHERE dd.code = 'ROOT')
                            UNION ALL
                            SELECT 
                              d.id,
                              (d.id_fk||':'||x.id_fk)::varchar,
                              x.depth+1
                            FROM
                              dep.t_departments d,
                              x
                            WHERE d.id_fk = x.id
                          )
      SELECT 
        x.id::integer,
        x.id_fk::varchar,
        x.depth::integer
      FROM x
      ORDER BY x.depth
      )
      
  LOOP
        
    IF l_depth = 1 THEN
      l_scope := CONCAT(l_scope,':',l_id);
    ELSE
      
      IF l_id_fk NOT IN (SELECT UNNEST(STRING_TO_ARRAY(l_scope, ':'))) THEN
        l_scope := CONCAT(l_scope,':',l_id);
      END IF;
    
    END IF;
  
  END LOOP;

  l_scope := TRIM(l_scope,':');

  RETURN QUERY
    WITH RECURSIVE x AS (
                          SELECT 
                            d.id,
                            d.id_fk,
                            d.name,
                            d.code
                          FROM dep.t_departments d 
                          WHERE 
                            d.id IN (SELECT UNNEST(STRING_TO_ARRAY(l_scope, ':'))::integer)
                          UNION
                          SELECT 
                            d.id,
                            d.id_fk,
                            d.name,
                            d.code 
                          FROM
                            dep.t_departments d,
                            x 
                          WHERE d.id_fk = x.id)
    SELECT * 
    FROM x 
    WHERE x.code != 'ROOT' 
    ORDER BY x.id;

EXCEPTION
WHEN OTHERS THEN
  RAISE;
END;
$$;


ALTER FUNCTION dep.f_get_tree_with_scope(p_id_user integer) OWNER TO app_user;

--
-- Name: f_insert_department(integer, character varying, character varying, character varying, bigint, integer, timestamp without time zone); Type: FUNCTION; Schema: dep; Owner: app_user
--

CREATE FUNCTION dep.f_insert_department(p_id_fk integer, p_code character varying, p_name character varying, p_full_name character varying, p_id_user bigint DEFAULT 0, p_id_curator integer DEFAULT NULL::integer, p_date_created timestamp without time zone DEFAULT CURRENT_TIMESTAMP) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_dep_fk	dep.t_departments%ROWTYPE;
  l_id	 	INTEGER;																									
BEGIN
  
  SELECT d.* INTO STRICT l_dep_fk FROM dep.t_departments d WHERE d.id = p_id_fk;

  l_id := nextval('dep.t_departments_id_seq');

  INSERT INTO 
    dep.t_departments(
      id,
      id_fk,
      code,
      name,
      full_name,
      date_created,
      created_by_id,
      id_curator,
      full_path_id,
      full_path_name
    )
  VALUES
    (
      l_id,
      p_id_fk,
      TRIM(UPPER(p_code)),
      TRIM(REPLACE(p_name,'/','\')),
      TRIM(REPLACE(p_full_name,'/','\')),
      p_date_created,
      p_id_user,
      p_id_curator,
      CONCAT(l_dep_fk.full_path_id,'/',l_id::varchar),
      CONCAT(l_dep_fk.full_path_name,'/',TRIM(REPLACE(p_name,'/','\')))
    );
                          
  RETURN l_id; 
      
END;
$$;


ALTER FUNCTION dep.f_insert_department(p_id_fk integer, p_code character varying, p_name character varying, p_full_name character varying, p_id_user bigint, p_id_curator integer, p_date_created timestamp without time zone) OWNER TO app_user;

--
-- Name: p_delete_dep(integer); Type: PROCEDURE; Schema: dep; Owner: app_user
--

CREATE PROCEDURE dep.p_delete_dep(IN p_id integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
BEGIN
  DELETE FROM dep.t_departments d WHERE d.id = p_id;
  /*
EXCEPTION
  WHEN FOREIGN_KEY_VIOLATION THEN
    RAISE 'Существуют порожденные записи';  	 */
END;
$$;


ALTER PROCEDURE dep.p_delete_dep(IN p_id integer) OWNER TO app_user;

--
-- Name: p_update_dep(integer, integer, character varying, character varying, character varying, bigint, integer, timestamp without time zone); Type: PROCEDURE; Schema: dep; Owner: app_user
--

CREATE PROCEDURE dep.p_update_dep(IN p_id integer, IN p_id_fk integer, IN p_code character varying, IN p_name character varying, IN p_full_name character varying, IN p_user_id bigint, IN p_id_curator integer DEFAULT NULL::integer, IN p_date_modified timestamp without time zone DEFAULT CURRENT_TIMESTAMP)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_dep_fk			dep.t_departments%ROWTYPE;
  l_id 				INTEGER;
  l_full_path_id	VARCHAR(4000);
  l_full_path_name	TEXT;
BEGIN

  SELECT d.* INTO STRICT l_dep_fk FROM dep.t_departments d WHERE d.id = p_id_fk;  

  UPDATE 
    dep.t_departments 
  SET 
    id_fk  = p_id_fk,
    code  = UPPER(TRIM(p_code)),
    name  = TRIM(REPLACE(p_name,'/','\')),
    full_name   = TRIM(REPLACE(p_full_name,'/','\')),
    id_curator  = p_id_curator,
    modified_by_id  = p_user_id,
    date_modified   = p_date_modified,
    full_path_id    = CONCAT(l_dep_fk.full_path_id,'/',p_id::varchar),
    full_path_name  = CONCAT(l_dep_fk.full_path_name,'/',TRIM(REPLACE(p_name,'/','\')))
  WHERE
    id = p_id;

  FOR 
    l_id,
    l_full_path_id,
    l_full_path_name IN
    (WITH RECURSIVE x AS 
      (
        SELECT 
         d.id,
         d.id_fk,
         d.full_path_id::varchar,
         d.full_path_name::text
        FROM
         dep.t_departments d 
        WHERE
         d.id = p_id
        UNION ALL
        SELECT 
         d.id,
         d.id_fk,
         CONCAT(x.full_path_id,'/',d.id::varchar)::varchar,
         CONCAT(x.full_path_name,'/',d.name)::text
        FROM 
         dep.t_departments d,
         x
        WHERE
         d.id_fk = x.id
      )
    SELECT 
      x.id,
      x.full_path_id,
      x.full_path_name 
    FROM 
      x
    WHERE
      x.id != p_id
    )
  LOOP

    UPDATE
      dep.t_departments 
    SET 
      full_path_id   = l_full_path_id,
      full_path_name = l_full_path_name
    WHERE
      id = l_id;

  END LOOP;
   
END;
$$;


ALTER PROCEDURE dep.p_update_dep(IN p_id integer, IN p_id_fk integer, IN p_code character varying, IN p_name character varying, IN p_full_name character varying, IN p_user_id bigint, IN p_id_curator integer, IN p_date_modified timestamp without time zone) OWNER TO app_user;

--
-- Name: f_get_mob_bottom_menu_html(); Type: FUNCTION; Schema: menu; Owner: app_user
--

CREATE FUNCTION menu.f_get_mob_bottom_menu_html() RETURNS text
    LANGUAGE plpgsql
    AS $$
	BEGIN

	END;
$$;


ALTER FUNCTION menu.f_get_mob_bottom_menu_html() OWNER TO app_user;

--
-- Name: FUNCTION f_get_mob_bottom_menu_html(); Type: COMMENT; Schema: menu; Owner: app_user
--

COMMENT ON FUNCTION menu.f_get_mob_bottom_menu_html() IS 'Функция формирует html строку нижнего меню (в основном в мобильной версии) для вставки в компонент html xrad';


--
-- Name: f$blob(character varying); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref."f$blob"(p_code character varying) RETURNS bytea
    LANGUAGE plpgsql
    AS $$ DECLARE L_REC pref.t_parameters%ROWTYPE; BEGIN  L_REC := pref.F_GET_PARAM(P_CODE); RETURN L_REC.B_LOB; 	END;$$;


ALTER FUNCTION pref."f$blob"(p_code character varying) OWNER TO app_user;

--
-- Name: f$c1(character varying); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref."f$c1"(p_code character varying) RETURNS character varying
    LANGUAGE plpgsql
    AS $$ DECLARE L_REC pref.t_parameters%ROWTYPE; BEGIN  L_REC := pref.F_GET_PARAM(P_CODE); RETURN L_REC.C1; 	END;$$;


ALTER FUNCTION pref."f$c1"(p_code character varying) OWNER TO app_user;

--
-- Name: f$clob(character varying); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref."f$clob"(p_code character varying) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE L_REC pref.t_parameters%ROWTYPE; BEGIN  L_REC := pref.F_GET_PARAM(P_CODE); RETURN L_REC.C_LOB; 	END;
$$;


ALTER FUNCTION pref."f$clob"(p_code character varying) OWNER TO app_user;

--
-- Name: f$d1(character varying); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref."f$d1"(p_code character varying) RETURNS character varying
    LANGUAGE plpgsql
    AS $$ DECLARE L_REC pref.t_parameters%ROWTYPE; BEGIN  L_REC := pref.F_GET_PARAM(P_CODE); RETURN L_REC.D1; 	END;$$;


ALTER FUNCTION pref."f$d1"(p_code character varying) OWNER TO app_user;

--
-- Name: f$desc1(character varying); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref."f$desc1"(p_code character varying) RETURNS character varying
    LANGUAGE plpgsql
    AS $$ DECLARE L_REC pref.t_parameters%ROWTYPE; BEGIN  L_REC := pref.F_GET_PARAM(P_CODE); RETURN L_REC.DESC1; 	END;$$;


ALTER FUNCTION pref."f$desc1"(p_code character varying) OWNER TO app_user;

--
-- Name: f$id(character varying); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref."f$id"(p_code character varying) RETURNS integer
    LANGUAGE plpgsql
    AS $$ DECLARE L_REC pref.t_parameters%ROWTYPE; BEGIN L_REC := pref.F_GET_PARAM(P_CODE); RETURN L_REC.ID; 	END;$$;


ALTER FUNCTION pref."f$id"(p_code character varying) OWNER TO app_user;

--
-- Name: f$n1(character varying); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref."f$n1"(p_code character varying) RETURNS character varying
    LANGUAGE plpgsql
    AS $$ DECLARE L_REC pref.t_parameters%ROWTYPE; BEGIN  L_REC := pref.F_GET_PARAM(P_CODE); RETURN L_REC.N1; 	END;$$;


ALTER FUNCTION pref."f$n1"(p_code character varying) OWNER TO app_user;

--
-- Name: f$name(character varying); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref."f$name"(p_code character varying) RETURNS character varying
    LANGUAGE plpgsql
    AS $$ DECLARE L_REC pref.t_parameters%ROWTYPE; BEGIN  L_REC := pref.F_GET_PARAM(P_CODE); RETURN L_REC.name; END;$$;


ALTER FUNCTION pref."f$name"(p_code character varying) OWNER TO app_user;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: t_parameters; Type: TABLE; Schema: pref; Owner: app_user
--

CREATE TABLE pref.t_parameters (
    id integer NOT NULL,
    code character varying(200) NOT NULL,
    name character varying(2000) NOT NULL,
    desc1 character varying(2000),
    c1 character varying(2000),
    n1 numeric,
    d1 date,
    created_by_id integer NOT NULL,
    modified_by_id integer,
    created_date timestamp without time zone NOT NULL,
    modified_date timestamp without time zone,
    b_lob bytea,
    c_lob text
);


ALTER TABLE pref.t_parameters OWNER TO app_user;

--
-- Name: f_get_param(character varying); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref.f_get_param(p_code character varying) RETURNS pref.t_parameters
    LANGUAGE plpgsql
    AS $_$
	DECLARE
		L$ pref.t_parameters%ROWTYPE;
	BEGIN
		SELECT * INTO L$
			FROM pref.t_parameters d WHERE d.code = TRIM(UPPER(P_CODE));
		RETURN L$;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			raise 'Параметр с кодом "%" не найден.',UPPER(TRIM(P_CODE));
	END;$_$;


ALTER FUNCTION pref.f_get_param(p_code character varying) OWNER TO app_user;

--
-- Name: f_get_param_by_id(integer); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref.f_get_param_by_id(p_id integer) RETURNS pref.t_parameters
    LANGUAGE plpgsql
    AS $_$
	DECLARE
		L$ pref.t_parameters%ROWTYPE;
	BEGIN
		SELECT * INTO L$
			FROM pref.t_parameters d WHERE d.ID = P_ID;
		RETURN L$;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			raise 'Параметр с Ид. "%" не найден.',UPPER(TRIM(P_ID));
	END;$_$;


ALTER FUNCTION pref.f_get_param_by_id(p_id integer) OWNER TO app_user;

--
-- Name: f_insert_param(character varying, character varying, integer, character varying, character varying, numeric, character varying); Type: FUNCTION; Schema: pref; Owner: app_user
--

CREATE FUNCTION pref.f_insert_param(p_code character varying, p_name character varying, p_created_by integer, p_desc1 character varying DEFAULT NULL::character varying, p_c1 character varying DEFAULT NULL::character varying, p_n1 numeric DEFAULT NULL::integer, p_d1 character varying DEFAULT NULL::character varying) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id INTEGER;
BEGIN
  INSERT INTO 
    pref.t_parameters
      (
        code,
        NAME,
        created_by_id,
        created_date,
        modified_by_id,
        modified_date,
        desc1,
        c1,
        n1,
        d1
      )
  VALUES
    (
      upper(TRIM(P_CODE)),
      replace(TRIM(P_NAME),'/','\'),
      p_created_by,
      CURRENT_TIMESTAMP,
      p_created_by,
      CURRENT_TIMESTAMP,
      trim(p_desc1),
      trim(p_c1),
      p_n1,
      to_date(p_d1,'dd.mm.yyyy hh24:mi:ss')
    ) 
  RETURNING id INTO l_id;

  RETURN l_id;
      
exception
  when unique_violation then
    raise 'Укзанный код уже существует: %',p_code;    
END;
$$;


ALTER FUNCTION pref.f_insert_param(p_code character varying, p_name character varying, p_created_by integer, p_desc1 character varying, p_c1 character varying, p_n1 numeric, p_d1 character varying) OWNER TO app_user;

--
-- Name: p_delete_param(bigint); Type: PROCEDURE; Schema: pref; Owner: app_user
--

CREATE PROCEDURE pref.p_delete_param(IN p_id bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
BEGIN
	DELETE FROM 
  	pref.t_parameters
  WHERE id = p_id;
END;
$$;


ALTER PROCEDURE pref.p_delete_param(IN p_id bigint) OWNER TO app_user;

--
-- Name: p_update_param(integer, character varying, character varying, character varying, character varying, numeric, character varying, bigint); Type: PROCEDURE; Schema: pref; Owner: app_user
--

CREATE PROCEDURE pref.p_update_param(IN p_id integer, IN p_code character varying, IN p_name character varying, IN p_desc1 character varying DEFAULT NULL::character varying, IN p_c1 character varying DEFAULT NULL::character varying, IN p_n1 numeric DEFAULT NULL::integer, IN p_d1 character varying DEFAULT NULL::character varying, IN p_user bigint DEFAULT NULL::integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
  UPDATE 
    pref.t_parameters
  SET 
    code = TRIM(upper(p_code)),
    name = replace(TRIM(P_NAME),'/','\'),
    desc1 = TRIM(p_desc1),
    c1 = trim(p_c1),
    n1 = p_n1,
    d1 = to_date(p_d1,'dd.mm.yyyy hh24:mi:ss'),
    modified_by_id = p_user,
    modified_date = CURRENT_TIMESTAMP
  WHERE id = p_id;
END;
$$;


ALTER PROCEDURE pref.p_update_param(IN p_id integer, IN p_code character varying, IN p_name character varying, IN p_desc1 character varying, IN p_c1 character varying, IN p_n1 numeric, IN p_d1 character varying, IN p_user bigint) OWNER TO app_user;

--
-- Name: dblink(text, text); Type: FUNCTION; Schema: public; Owner: xrad_user
--

CREATE FUNCTION public.dblink(text, text) RETURNS SETOF record
    LANGUAGE c STRICT PARALLEL RESTRICTED
    AS '$libdir/dblink', 'dblink_record';


ALTER FUNCTION public.dblink(text, text) OWNER TO xrad_user;

--
-- Name: f_get_mob_bottom_menu_html(); Type: FUNCTION; Schema: public; Owner: app_user
--

CREATE FUNCTION public.f_get_mob_bottom_menu_html() RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  menu_html text;
BEGIN
  SELECT
    '<nav class="mobile-bottom-nav" style="position:fixed;bottom:0;left:0;width:100%;background:#fff;border-top:1px solid #eee;display:flex;justify-content:space-around;align-items:center;height:80px;z-index:100;">'
    ||
    string_agg(
      '<a href="' || url || '" style="flex:1;text-align:center;color:#555;text-decoration:none;font-size:12px;">'
        || '<div>' || icon_svg || '</div>'
        || label ||
      '</a>',
      '' ORDER BY position
    )
    ||
    '</nav>'
  INTO menu_html
  FROM menu.t_mob_bottom_menu;

  RETURN menu_html;
END;
$$;


ALTER FUNCTION public.f_get_mob_bottom_menu_html() OWNER TO app_user;

--
-- Name: get_mobile_menu_html(); Type: FUNCTION; Schema: public; Owner: app_user
--

CREATE FUNCTION public.get_mobile_menu_html() RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  menu_html text;
BEGIN
  SELECT
    '<nav class="mobile-bottom-nav" style="position:fixed;bottom:0;left:0;width:100%;background:#fff;border-top:1px solid #eee;display:flex;justify-content:space-around;align-items:center;height:60px;z-index:100;">'
    ||
    string_agg(
      '<a href="' || url || '" style="flex:1;text-align:center;color:#555;text-decoration:none;font-size:12px;">'
        || '<div>' || icon_svg || '</div>'
        || label ||
      '</a>',
      '',
      'ORDER BY position'
    )
    ||
    '</nav>'
  INTO menu_html
  FROM menu.t_mob_bottom_menu;

  RETURN menu_html;
END;
$$;


ALTER FUNCTION public.get_mobile_menu_html() OWNER TO app_user;

--
-- Name: f$rls(bigint, bigint); Type: FUNCTION; Schema: roles; Owner: xrad_user
--

CREATE FUNCTION roles."f$rls"(p_id_page bigint, p_id_user bigint) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_ret BOOLEAN;
BEGIN

  SELECT EXISTS INTO l_ret 
    (
      SELECT 1
      FROM roles.t_role_access ra
      JOIN roles.t_role_users ru ON ra.id_role = ru.role_id
      WHERE ra.id_page = p_id_page
      AND   ru.user_id = p_id_user
    );
  
  RETURN l_ret;
  
END;
$$;


ALTER FUNCTION roles."f$rls"(p_id_page bigint, p_id_user bigint) OWNER TO xrad_user;

--
-- Name: f_get_page_access(bigint, character varying); Type: FUNCTION; Schema: roles; Owner: xrad_user
--

CREATE FUNCTION roles.f_get_page_access(p_id_page bigint, p_user character varying) RETURNS boolean
    LANGUAGE plpgsql
    AS $_X$
DECLARE
  l_user_id bigint;
  l_ret     boolean;
BEGIN
  l_user_id := users.f$_usr_id(p_user);
  
  return roles.f$rls(p_id_page,l_user_id);
  
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    return false;
END;
$_X$;


ALTER FUNCTION roles.f_get_page_access(p_id_page bigint, p_user character varying) OWNER TO xrad_user;

--
-- Name: p_add_role(bigint, bigint, bigint); Type: PROCEDURE; Schema: roles; Owner: xrad_user
--

CREATE PROCEDURE roles.p_add_role(IN p_user_id bigint, IN p_role_id bigint, IN p_created_by bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO 
    roles.t_role_users
      (
        user_id,
        role_id,
        date_created,
        created_by_id
      )
  VALUES 
    (
      p_user_id,
      p_role_id,
      CURRENT_TIMESTAMP,
      p_created_by
    );
exception 
  when unique_violation then
    raise 'Роль уже выдана пользователю';
  when others then 
    raise;
END;
$$;


ALTER PROCEDURE roles.p_add_role(IN p_user_id bigint, IN p_role_id bigint, IN p_created_by bigint) OWNER TO xrad_user;

--
-- Name: p_add_role_access(bigint, bigint, bigint); Type: PROCEDURE; Schema: roles; Owner: xrad_user
--

CREATE PROCEDURE roles.p_add_role_access(IN p_id_role bigint, IN p_id_page bigint, IN p_id_user bigint DEFAULT 0)
    LANGUAGE plpgsql
    AS $$
DECLARE
BEGIN
  INSERT INTO
    roles.t_role_access
      (
        id_role,
        id_page,
        created_by
      )
  VALUES
    (
      p_id_role,
      p_id_page,
      p_id_user
    );
END;
$$;


ALTER PROCEDURE roles.p_add_role_access(IN p_id_role bigint, IN p_id_page bigint, IN p_id_user bigint) OWNER TO xrad_user;

--
-- Name: p_create_role(character varying, character varying, character varying, bigint); Type: PROCEDURE; Schema: roles; Owner: xrad_user
--

CREATE PROCEDURE roles.p_create_role(IN p_short_name character varying, IN p_name character varying, IN p_description character varying, IN p_created_by bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
  INSERT INTO 
    roles.t_roles
      (
        short_name,
        name,
        description,
        created_by_id,
        date_created
      )
  VALUES 
    (
      TRIM(UPPER(p_short_name)),
      TRIM(p_name),
      TRIM(p_description),
      p_created_by,
      CURRENT_TIMESTAMP
    );
END;
$$;


ALTER PROCEDURE roles.p_create_role(IN p_short_name character varying, IN p_name character varying, IN p_description character varying, IN p_created_by bigint) OWNER TO xrad_user;

--
-- Name: p_delete_role(bigint); Type: PROCEDURE; Schema: roles; Owner: xrad_user
--

CREATE PROCEDURE roles.p_delete_role(IN p_id bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_cnt int;
BEGIN

  select count(1) 
  into   l_cnt 
  from   roles.t_role_users s 
  where  s.role_id = p_id;
  
  if l_cnt > 0 then
    raise 'Для удаления роли необходимо удалить её у всех пользователей с этой ролью.';
  end if;
  
  delete from 
  	roles.t_roles r 
  where r.id = p_id;  
END;
$$;


ALTER PROCEDURE roles.p_delete_role(IN p_id bigint) OWNER TO xrad_user;

--
-- Name: p_revoke_role(bigint, character varying); Type: PROCEDURE; Schema: roles; Owner: xrad_user
--

CREATE PROCEDURE roles.p_revoke_role(IN p_id bigint, IN p_user character varying)
    LANGUAGE plpgsql
    AS $$
begin

  if upper(p_user) = 'DEMO' then
  	raise 'Действие недоступно для данного пользователя';
  end if;
  
  delete from 
    roles.t_role_users u 
  where u.id = p_id;
  
end;
$$;


ALTER PROCEDURE roles.p_revoke_role(IN p_id bigint, IN p_user character varying) OWNER TO xrad_user;

--
-- Name: p_revoke_role_access(bigint, bigint); Type: PROCEDURE; Schema: roles; Owner: xrad_user
--

CREATE PROCEDURE roles.p_revoke_role_access(IN p_id_role bigint, IN p_id_page bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
BEGIN
	DELETE FROM 
  	roles.t_role_access
  WHERE 
  	id_role = p_id_role AND 
    id_page = p_id_page;
END;
$$;


ALTER PROCEDURE roles.p_revoke_role_access(IN p_id_role bigint, IN p_id_page bigint) OWNER TO xrad_user;

--
-- Name: p_update_role(bigint, character varying, character varying, character varying, bigint); Type: PROCEDURE; Schema: roles; Owner: xrad_user
--

CREATE PROCEDURE roles.p_update_role(IN p_id bigint, IN p_short_name character varying, IN p_name character varying, IN p_desc character varying, IN p_modified bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
  UPDATE 
  	roles.t_roles r
  SET 
  	short_name = TRIM(UPPER(p_short_name)),
    name = TRIM(p_name),
    description = TRIM(p_desc),
    modified_by_id = p_modified,
    date_modified = CURRENT_TIMESTAMP
  WHERE r.id = p_id;
END;
$$;


ALTER PROCEDURE roles.p_update_role(IN p_id bigint, IN p_short_name character varying, IN p_name character varying, IN p_desc character varying, IN p_modified bigint) OWNER TO xrad_user;

--
-- Name: f$_usr_id(character varying); Type: FUNCTION; Schema: users; Owner: xrad_user
--

CREATE FUNCTION users."f$_usr_id"(p_user_name character varying) RETURNS integer
    LANGUAGE plpgsql STRICT
    AS $$
DECLARE
 l_ret INTEGER;
BEGIN
  select l.id 
  into 	 l_ret
  from users.t_user_list l
  where l.username = trim(upper(p_user_name));
  
  return l_ret;	
END;
$$;


ALTER FUNCTION users."f$_usr_id"(p_user_name character varying) OWNER TO xrad_user;

--
-- Name: f_auth(character varying, character varying); Type: FUNCTION; Schema: users; Owner: xrad_user
--

CREATE FUNCTION users.f_auth(p_username character varying, p_password character varying) RETURNS boolean
    LANGUAGE plpgsql
    AS $_X$
DECLARE
    l_correct BOOLEAN;
BEGIN

  SELECT EXISTS 
  INTO l_correct 
    (
      SELECT 1
      FROM   users.t_user_list tul 
      WHERE  
        tul.username = TRIM(UPPER(p_username)) AND
        tul."password" = p_password 
    );
  
  IF l_correct 
  THEN
    UPDATE users.t_user_list l
    SET    last_login = CURRENT_TIMESTAMP
    WHERE  l.username = TRIM(UPPER(P_USERNAME));

    INSERT INTO
      users.t_user_auth_log 
        (
          id_user,
          date_created,
          ip_addr
        )
    VALUES
      (
        users."f$_usr_id"(TRIM(UPPER(p_username))),
        CURRENT_TIMESTAMP,
        inet_client_addr()
      );

    RETURN TRUE;
     
  ELSE
    RETURN FALSE;
  END IF;

END;
$_X$;


ALTER FUNCTION users.f_auth(p_username character varying, p_password character varying) OWNER TO xrad_user;

--
-- Name: f_create_user(character varying, character varying, character varying, character varying, character varying, character varying, character varying, integer, integer, character varying, character varying, integer, character varying, timestamp without time zone); Type: FUNCTION; Schema: users; Owner: xrad_user
--

CREATE FUNCTION users.f_create_user(p_username character varying, p_password character varying, p_email character varying DEFAULT NULL::character varying, p_last_name character varying DEFAULT NULL::character varying, p_first_name character varying DEFAULT NULL::character varying, p_phone character varying DEFAULT NULL::character varying, p_is_locked character varying DEFAULT NULL::character varying, p_id_dep integer DEFAULT NULL::integer, p_created_by integer DEFAULT NULL::integer, p_phone_priv character varying DEFAULT NULL::character varying, p_comments character varying DEFAULT NULL::character varying, p_id_block_reason integer DEFAULT NULL::integer, p_position character varying DEFAULT NULL::character varying, p_date_created timestamp without time zone DEFAULT CURRENT_TIMESTAMP) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_id INTEGER;
BEGIN
    
  IF EXISTS (SELECT 1 FROM users.t_user_list l WHERE l.email = TRIM(LOWER(p_email))) THEN
     RAISE 'Email уже занят: %', p_email;
  END IF;
  
  IF EXISTS (SELECT 1 FROM users.t_user_list l WHERE l.phone = utils.f_clear_phone(p_phone)) THEN
     RAISE 'Телефон уже занят: %', p_phone;
  END IF;
       
  INSERT INTO 
    users.t_user_list
      (
        username,
        password,
        email,
        date_created,
        created_by,
        date_modified,
        modified_by,
        is_first_login,
        last_name,
        first_name,
        phone,
        phone_priv,
        position,
        comments,
        is_locked,
        id_dep,
        last_login,
        block_reason
      )
  VALUES
    (
      TRIM(UPPER(p_username)),
      p_password,
      TRIM(LOWER(p_email)),
      p_date_created,
      p_created_by,
      p_date_created,
      p_created_by,
      'N',
      TRIM(UPPER(p_last_name)),
      TRIM(UPPER(p_first_name)),
      utils.f_clear_phone(p_phone),
      TRIM(p_phone_priv),
      TRIM(p_position),
      TRIM(p_comments),
      UPPER(TRIM(p_is_locked)),
      p_id_dep,
      NULL,
      p_id_block_reason)
  RETURNING id INTO l_id;


  RETURN l_id;
        
EXCEPTION
  WHEN unique_violation THEN
    RAISE 'Имя пользователя занято: %', p_username;
  WHEN OTHERS THEN
    RAISE;  
END;
$$;


ALTER FUNCTION users.f_create_user(p_username character varying, p_password character varying, p_email character varying, p_last_name character varying, p_first_name character varying, p_phone character varying, p_is_locked character varying, p_id_dep integer, p_created_by integer, p_phone_priv character varying, p_comments character varying, p_id_block_reason integer, p_position character varying, p_date_created timestamp without time zone) OWNER TO xrad_user;

--
-- Name: f_get_fi_by_id(bigint, boolean); Type: FUNCTION; Schema: users; Owner: xrad_user
--

CREATE FUNCTION users.f_get_fi_by_id(p_id bigint, p_short boolean DEFAULT false) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_ret varchar(1000);
BEGIN
  IF p_short THEN 
  	SELECT COALESCE(l.last_name,'')||' '||COALESCE(SUBSTR(l.first_name,1,1),'')
    INTO l_ret FROM users.t_user_list l  where l.id = p_id;
  ELSE
    SELECT COALESCE(l.last_name,'')||' '||COALESCE(l.first_name,'')
    INTO l_ret FROM users.t_user_list l  where l.id = p_id;
  END IF;
  
  RETURN l_ret;

END;
$$;


ALTER FUNCTION users.f_get_fi_by_id(p_id bigint, p_short boolean) OWNER TO xrad_user;

--
-- Name: f_get_initials(integer); Type: FUNCTION; Schema: users; Owner: xrad_user
--

CREATE FUNCTION users.f_get_initials(p_id integer) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_ret varchar;
BEGIN
  select string_agg(substr(t,1,1),'') 
  into l_ret
  from unnest(string_to_array(users.f_get_fi_by_id(p_id),' ')) t;
  
  return l_ret;
END;
$$;


ALTER FUNCTION users.f_get_initials(p_id integer) OWNER TO xrad_user;

--
-- Name: f_get_username_by_id(integer); Type: FUNCTION; Schema: users; Owner: xrad_user
--

CREATE FUNCTION users.f_get_username_by_id(p_id integer) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
DECLARE
  l_ret VARCHAR;
BEGIN
  
  SELECT l.username
  INTO STRICT l_ret
  FROM  users.t_user_list l
  WHERE l.id = p_id;
  
  RETURN l_ret;
  
EXCEPTION
WHEN OTHERS THEN
  RAISE;
END;
$$;


ALTER FUNCTION users.f_get_username_by_id(p_id integer) OWNER TO xrad_user;

--
-- Name: f_is_user_exist(character varying); Type: FUNCTION; Schema: users; Owner: xrad_user
--

CREATE FUNCTION users.f_is_user_exist(p_user character varying) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
	L_RET BOOLEAN := FALSE;
  L_CNT INTEGER;
BEGIN
  SELECT COUNT(1) 
  INTO   L_CNT
  FROM   users.t_user_list LST
  WHERE  LST.username = UPPER(TRIM(p_user));

  IF L_CNT = 0 THEN
    L_RET := FALSE;
  ELSE
    L_RET := TRUE;
  END IF;

  RETURN L_RET;
END;
$$;


ALTER FUNCTION users.f_is_user_exist(p_user character varying) OWNER TO xrad_user;

--
-- Name: p_update_user(integer, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character, integer, character varying, timestamp without time zone); Type: PROCEDURE; Schema: users; Owner: xrad_user
--

CREATE PROCEDURE users.p_update_user(IN p_id integer, IN p_username character varying, IN p_password character varying, IN p_email character varying, IN p_last_name character varying, IN p_first_name character varying, IN p_phone character varying, IN p_dep character varying, IN p_is_blocked character, IN p_modified_by integer, IN p_block_reason character varying DEFAULT NULL::character varying, IN p_date_modified timestamp without time zone DEFAULT CURRENT_TIMESTAMP)
    LANGUAGE plpgsql
    AS $$
BEGIN

  IF EXISTS 
    (
      SELECT 1 
      FROM   users.t_user_list l 
      WHERE  
        l.phone = utils.f_clear_phone(p_phone) AND 
        l.id != p_id
    ) 
  THEN
    RAISE 'Телефон уже занят: %', p_phone;
  END IF;
  
  UPDATE 
    users.t_user_list 
  SET 
    username      = p_username,
    password      = p_password,
    email         = TRIM(LOWER(p_email)),
    last_name     = UPPER(p_last_name),
    first_name    = UPPER(p_first_name),
    phone         = utils.f_clear_phone(p_phone),
    id_dep        = (SELECT d.id FROM dep.t_departments d WHERE d.code = p_dep),
    is_locked     = p_is_blocked,
    block_reason  = p_block_reason,
    modified_by   = p_modified_by,
    date_modified = p_date_modified
  WHERE id = p_id;

EXCEPTION
WHEN OTHERS THEN
  RAISE;   
END;
$$;


ALTER PROCEDURE users.p_update_user(IN p_id integer, IN p_username character varying, IN p_password character varying, IN p_email character varying, IN p_last_name character varying, IN p_first_name character varying, IN p_phone character varying, IN p_dep character varying, IN p_is_blocked character, IN p_modified_by integer, IN p_block_reason character varying, IN p_date_modified timestamp without time zone) OWNER TO xrad_user;

--
-- Name: data_test_app; Type: TABLE; Schema: Test_c; Owner: app_user
--

CREATE TABLE "Test_c".data_test_app (
    column1 character varying,
    column2 boolean[],
    column3 double precision[]
);


ALTER TABLE "Test_c".data_test_app OWNER TO app_user;

--
-- Name: gigi_za_shagi; Type: TABLE; Schema: Test_c; Owner: app_user
--

CREATE TABLE "Test_c".gigi_za_shagi (
);


ALTER TABLE "Test_c".gigi_za_shagi OWNER TO app_user;

--
-- Name: ssssss; Type: TABLE; Schema: Test_c; Owner: app_user
--

CREATE TABLE "Test_c".ssssss (
);


ALTER TABLE "Test_c".ssssss OWNER TO app_user;

--
-- Name: test; Type: TABLE; Schema: Test_c; Owner: xrad_user
--

CREATE TABLE "Test_c".test (
    column1 character varying NOT NULL,
    column2 xid8,
    column3 integer[]
);


ALTER TABLE "Test_c".test OWNER TO xrad_user;

--
-- Name: t_departments; Type: TABLE; Schema: dep; Owner: app_user
--

CREATE TABLE dep.t_departments (
    id integer NOT NULL,
    id_fk integer,
    code character varying(50) NOT NULL,
    name character varying(100),
    full_name character varying(300),
    date_created timestamp without time zone NOT NULL,
    created_by_id integer NOT NULL,
    date_modified timestamp without time zone,
    modified_by_id integer,
    id_curator integer,
    full_path_id character varying(4000),
    full_path_name text
);


ALTER TABLE dep.t_departments OWNER TO app_user;

--
-- Name: TABLE t_departments; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON TABLE dep.t_departments IS 'Отделения';


--
-- Name: COLUMN t_departments.id; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.id IS 'Ид';


--
-- Name: COLUMN t_departments.id_fk; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.id_fk IS 'Ид родителя';


--
-- Name: COLUMN t_departments.code; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.code IS 'Код отделения';


--
-- Name: COLUMN t_departments.name; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.name IS 'Наименование';


--
-- Name: COLUMN t_departments.full_name; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.full_name IS 'Полное наименование';


--
-- Name: COLUMN t_departments.date_created; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.date_created IS 'Дата создания';


--
-- Name: COLUMN t_departments.created_by_id; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.created_by_id IS 'Создано пользователем';


--
-- Name: COLUMN t_departments.date_modified; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.date_modified IS 'Дата изменения';


--
-- Name: COLUMN t_departments.modified_by_id; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.modified_by_id IS 'Изменено пользователем';


--
-- Name: COLUMN t_departments.full_path_id; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.full_path_id IS 'Полный путь Ид';


--
-- Name: COLUMN t_departments.full_path_name; Type: COMMENT; Schema: dep; Owner: app_user
--

COMMENT ON COLUMN dep.t_departments.full_path_name IS 'Полный путь Наименование';


--
-- Name: t_departments_id_seq; Type: SEQUENCE; Schema: dep; Owner: app_user
--

CREATE SEQUENCE dep.t_departments_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE dep.t_departments_id_seq OWNER TO app_user;

--
-- Name: t_departments_id_seq; Type: SEQUENCE OWNED BY; Schema: dep; Owner: app_user
--

ALTER SEQUENCE dep.t_departments_id_seq OWNED BY dep.t_departments.id;


--
-- Name: t_mob_bottom_menu; Type: TABLE; Schema: menu; Owner: app_user
--

CREATE TABLE menu.t_mob_bottom_menu (
    id integer NOT NULL,
    label character varying(32) NOT NULL,
    icon_svg text NOT NULL,
    url character varying(255) NOT NULL,
    "position" integer NOT NULL
);


ALTER TABLE menu.t_mob_bottom_menu OWNER TO app_user;

--
-- Name: t_mob_bottom_menu_id_seq; Type: SEQUENCE; Schema: menu; Owner: app_user
--

CREATE SEQUENCE menu.t_mob_bottom_menu_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE menu.t_mob_bottom_menu_id_seq OWNER TO app_user;

--
-- Name: t_mob_bottom_menu_id_seq; Type: SEQUENCE OWNED BY; Schema: menu; Owner: app_user
--

ALTER SEQUENCE menu.t_mob_bottom_menu_id_seq OWNED BY menu.t_mob_bottom_menu.id;


--
-- Name: t_parameters_id_seq; Type: SEQUENCE; Schema: pref; Owner: app_user
--

CREATE SEQUENCE pref.t_parameters_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE pref.t_parameters_id_seq OWNER TO app_user;

--
-- Name: t_parameters_id_seq; Type: SEQUENCE OWNED BY; Schema: pref; Owner: app_user
--

ALTER SEQUENCE pref.t_parameters_id_seq OWNED BY pref.t_parameters.id;


--
-- Name: t_user_access_id_seq; Type: SEQUENCE; Schema: roles; Owner: xrad_user
--

CREATE SEQUENCE roles.t_user_access_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE roles.t_user_access_id_seq OWNER TO xrad_user;

--
-- Name: t_role_access; Type: TABLE; Schema: roles; Owner: xrad_user
--

CREATE TABLE roles.t_role_access (
    id bigint DEFAULT nextval('roles.t_user_access_id_seq'::regclass) NOT NULL,
    id_role bigint NOT NULL,
    id_page bigint NOT NULL,
    date_created timestamp(0) without time zone DEFAULT CURRENT_TIMESTAMP,
    created_by bigint DEFAULT 0
);


ALTER TABLE roles.t_role_access OWNER TO xrad_user;

--
-- Name: t_user_roles_id_seq; Type: SEQUENCE; Schema: roles; Owner: xrad_user
--

CREATE SEQUENCE roles.t_user_roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE roles.t_user_roles_id_seq OWNER TO xrad_user;

--
-- Name: t_role_users; Type: TABLE; Schema: roles; Owner: app_user
--

CREATE TABLE roles.t_role_users (
    id bigint DEFAULT nextval('roles.t_user_roles_id_seq'::regclass) NOT NULL,
    user_id bigint NOT NULL,
    role_id bigint NOT NULL,
    date_created timestamp without time zone NOT NULL,
    created_by_id bigint NOT NULL,
    main_role boolean NOT NULL
);


ALTER TABLE roles.t_role_users OWNER TO app_user;

--
-- Name: COLUMN t_role_users.id; Type: COMMENT; Schema: roles; Owner: app_user
--

COMMENT ON COLUMN roles.t_role_users.id IS 'Ид';


--
-- Name: COLUMN t_role_users.user_id; Type: COMMENT; Schema: roles; Owner: app_user
--

COMMENT ON COLUMN roles.t_role_users.user_id IS 'Пользователь';


--
-- Name: COLUMN t_role_users.role_id; Type: COMMENT; Schema: roles; Owner: app_user
--

COMMENT ON COLUMN roles.t_role_users.role_id IS 'Роль';


--
-- Name: COLUMN t_role_users.date_created; Type: COMMENT; Schema: roles; Owner: app_user
--

COMMENT ON COLUMN roles.t_role_users.date_created IS 'Дата добавления';


--
-- Name: COLUMN t_role_users.created_by_id; Type: COMMENT; Schema: roles; Owner: app_user
--

COMMENT ON COLUMN roles.t_role_users.created_by_id IS 'Кем добавлено';


--
-- Name: COLUMN t_role_users.main_role; Type: COMMENT; Schema: roles; Owner: app_user
--

COMMENT ON COLUMN roles.t_role_users.main_role IS 'Главная роль';


--
-- Name: t_roles; Type: TABLE; Schema: roles; Owner: xrad_user
--

CREATE TABLE roles.t_roles (
    id bigint NOT NULL,
    short_name character varying(30),
    name character varying(240),
    description character varying(2000),
    created_by_id bigint NOT NULL,
    date_created timestamp without time zone NOT NULL,
    modified_by_id bigint,
    date_modified timestamp without time zone,
    page_redirect integer DEFAULT 100000
);


ALTER TABLE roles.t_roles OWNER TO xrad_user;

--
-- Name: t_roles_id_seq; Type: SEQUENCE; Schema: roles; Owner: xrad_user
--

CREATE SEQUENCE roles.t_roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE roles.t_roles_id_seq OWNER TO xrad_user;

--
-- Name: t_roles_id_seq; Type: SEQUENCE OWNED BY; Schema: roles; Owner: xrad_user
--

ALTER SEQUENCE roles.t_roles_id_seq OWNED BY roles.t_roles.id;


--
-- Name: v_app_pages; Type: VIEW; Schema: roles; Owner: xrad_user
--

CREATE VIEW roles.v_app_pages AS
 SELECT t.id,
    t.name
   FROM public.dblink('dbname=xraddb'::text, 'select page_num, page_name from page.t_pages s'::text) t(id bigint, name text);


ALTER TABLE roles.v_app_pages OWNER TO xrad_user;

--
-- Name: t_user_auth_log; Type: TABLE; Schema: users; Owner: xrad_user
--

CREATE TABLE users.t_user_auth_log (
    id bigint NOT NULL,
    id_user integer NOT NULL,
    date_created timestamp without time zone NOT NULL,
    ip_addr inet
);


ALTER TABLE users.t_user_auth_log OWNER TO xrad_user;

--
-- Name: TABLE t_user_auth_log; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON TABLE users.t_user_auth_log IS 'Логирование входов в систему';


--
-- Name: COLUMN t_user_auth_log.id; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_auth_log.id IS 'Ид';


--
-- Name: COLUMN t_user_auth_log.id_user; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_auth_log.id_user IS 'Ид. пользователя';


--
-- Name: COLUMN t_user_auth_log.date_created; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_auth_log.date_created IS 'Дата входа';


--
-- Name: COLUMN t_user_auth_log.ip_addr; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_auth_log.ip_addr IS 'IP';


--
-- Name: t_user_auth_log_id_seq1; Type: SEQUENCE; Schema: users; Owner: xrad_user
--

CREATE SEQUENCE users.t_user_auth_log_id_seq1
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE users.t_user_auth_log_id_seq1 OWNER TO xrad_user;

--
-- Name: t_user_auth_log_id_seq1; Type: SEQUENCE OWNED BY; Schema: users; Owner: xrad_user
--

ALTER SEQUENCE users.t_user_auth_log_id_seq1 OWNED BY users.t_user_auth_log.id;


--
-- Name: t_user_list; Type: TABLE; Schema: users; Owner: xrad_user
--

CREATE TABLE users.t_user_list (
    id integer NOT NULL,
    username character varying(200) NOT NULL,
    password character varying(4000) NOT NULL,
    email character varying(200),
    date_created timestamp without time zone NOT NULL,
    created_by integer NOT NULL,
    date_modified timestamp without time zone NOT NULL,
    modified_by integer NOT NULL,
    is_first_login character varying(1) NOT NULL,
    last_name character varying(300),
    first_name character varying(300),
    phone character varying(200),
    phone_priv character varying(200),
    "position" character varying(500),
    comments character varying(2000),
    is_locked character(1) DEFAULT 'N'::character(1),
    id_dep integer NOT NULL,
    last_login timestamp without time zone,
    block_reason character varying(100),
    hash character varying(4000),
    hash_created timestamp without time zone,
    password_no_hash character varying(200),
    is_master_pass character(1)
);


ALTER TABLE users.t_user_list OWNER TO xrad_user;

--
-- Name: TABLE t_user_list; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON TABLE users.t_user_list IS 'Список пользователей';


--
-- Name: COLUMN t_user_list.id; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.id IS 'Идентификатор';


--
-- Name: COLUMN t_user_list.username; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.username IS 'Логин пользователя';


--
-- Name: COLUMN t_user_list.password; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.password IS 'Пароль пользователя';


--
-- Name: COLUMN t_user_list.email; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.email IS 'Email';


--
-- Name: COLUMN t_user_list.date_created; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.date_created IS 'Дата создания';


--
-- Name: COLUMN t_user_list.created_by; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.created_by IS 'Дата создания';


--
-- Name: COLUMN t_user_list.date_modified; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.date_modified IS 'Дата обновления';


--
-- Name: COLUMN t_user_list.modified_by; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.modified_by IS 'Кто обновил';


--
-- Name: COLUMN t_user_list.is_first_login; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.is_first_login IS 'Был ли первый вход';


--
-- Name: COLUMN t_user_list.last_name; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.last_name IS 'Фамиилия';


--
-- Name: COLUMN t_user_list.first_name; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.first_name IS 'Имя';


--
-- Name: COLUMN t_user_list.phone; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.phone IS 'Телефон рабочий';


--
-- Name: COLUMN t_user_list.phone_priv; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.phone_priv IS 'Личный телефон';


--
-- Name: COLUMN t_user_list."position"; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list."position" IS 'Должность';


--
-- Name: COLUMN t_user_list.comments; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.comments IS 'Комментарий';


--
-- Name: COLUMN t_user_list.is_locked; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.is_locked IS 'Заблокирован';


--
-- Name: COLUMN t_user_list.id_dep; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.id_dep IS 'Ид отдела';


--
-- Name: COLUMN t_user_list.last_login; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.last_login IS 'Последний вход';


--
-- Name: COLUMN t_user_list.block_reason; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.block_reason IS 'Причина блокировки';


--
-- Name: COLUMN t_user_list.hash; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.hash IS 'Хеш для сброса пароля';


--
-- Name: COLUMN t_user_list.hash_created; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.hash_created IS 'Дата создания хеша';


--
-- Name: COLUMN t_user_list.is_master_pass; Type: COMMENT; Schema: users; Owner: xrad_user
--

COMMENT ON COLUMN users.t_user_list.is_master_pass IS 'Последний вход - через Мастер Пароль';


--
-- Name: t_user_list_id_seq1; Type: SEQUENCE; Schema: users; Owner: xrad_user
--

CREATE SEQUENCE users.t_user_list_id_seq1
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER TABLE users.t_user_list_id_seq1 OWNER TO xrad_user;

--
-- Name: t_user_list_id_seq1; Type: SEQUENCE OWNED BY; Schema: users; Owner: xrad_user
--

ALTER SEQUENCE users.t_user_list_id_seq1 OWNED BY users.t_user_list.id;


--
-- Name: t_departments id; Type: DEFAULT; Schema: dep; Owner: app_user
--

ALTER TABLE ONLY dep.t_departments ALTER COLUMN id SET DEFAULT nextval('dep.t_departments_id_seq'::regclass);


--
-- Name: t_mob_bottom_menu id; Type: DEFAULT; Schema: menu; Owner: app_user
--

ALTER TABLE ONLY menu.t_mob_bottom_menu ALTER COLUMN id SET DEFAULT nextval('menu.t_mob_bottom_menu_id_seq'::regclass);


--
-- Name: t_parameters id; Type: DEFAULT; Schema: pref; Owner: app_user
--

ALTER TABLE ONLY pref.t_parameters ALTER COLUMN id SET DEFAULT nextval('pref.t_parameters_id_seq'::regclass);


--
-- Name: t_roles id; Type: DEFAULT; Schema: roles; Owner: xrad_user
--

ALTER TABLE ONLY roles.t_roles ALTER COLUMN id SET DEFAULT nextval('roles.t_roles_id_seq'::regclass);


--
-- Name: t_user_auth_log id; Type: DEFAULT; Schema: users; Owner: xrad_user
--

ALTER TABLE ONLY users.t_user_auth_log ALTER COLUMN id SET DEFAULT nextval('users.t_user_auth_log_id_seq1'::regclass);


--
-- Name: t_user_list id; Type: DEFAULT; Schema: users; Owner: xrad_user
--

ALTER TABLE ONLY users.t_user_list ALTER COLUMN id SET DEFAULT nextval('users.t_user_list_id_seq1'::regclass);


--
-- Data for Name: data_test_app; Type: TABLE DATA; Schema: Test_c; Owner: app_user
--

COPY "Test_c".data_test_app (column1, column2, column3) FROM stdin;
\.


--
-- Data for Name: gigi_za_shagi; Type: TABLE DATA; Schema: Test_c; Owner: app_user
--

COPY "Test_c".gigi_za_shagi  FROM stdin;
\.


--
-- Data for Name: ssssss; Type: TABLE DATA; Schema: Test_c; Owner: app_user
--

COPY "Test_c".ssssss  FROM stdin;
\.


--
-- Data for Name: test; Type: TABLE DATA; Schema: Test_c; Owner: xrad_user
--

COPY "Test_c".test (column1, column2, column3) FROM stdin;
\.


--
-- Data for Name: t_departments; Type: TABLE DATA; Schema: dep; Owner: app_user
--

COPY dep.t_departments (id, id_fk, code, name, full_name, date_created, created_by_id, date_modified, modified_by_id, id_curator, full_path_id, full_path_name) FROM stdin;
1	\N	ROOT	Корень	Корень	2021-03-11 11:06:21.795	0	\N	\N	0	\N	\N
2	1	ORG	Хи-квадрат	Хи-квадрат	2021-05-26 00:00:00	0	2021-06-08 18:11:22.525	0	0	2	Хи-квадрат
51	2	SUPPORT_USERS	Отдел поддержки пользователей	Отдел поддержки пользователей	2024-02-09 12:31:45.831	0	\N	\N	\N	2/51	Хи-квадрат/Отдел поддержки пользователей
52	2	DEVELOPERS_INFORMATION_SYSTEM	Отдел разработки информационных систем	Отдел разработки информационных систем	2024-02-09 12:32:51.582	0	2024-02-09 13:08:38.685	0	103	2/52	Хи-квадрат/Отдел разработки информационных систем
53	2	INFRASTRUCTURE_GROWTH	Отдел развития инфраструктуры	Отдел развития инфраструктуры	2024-02-09 12:36:54.879	0	\N	\N	\N	2/53	Хи-квадрат/Отдел развития инфраструктуры
54	2	COMMUNICATION	Отдел связи	Отдел связи	2024-02-09 12:40:01.242	0	\N	\N	\N	2/54	Хи-квадрат/Отдел связи
55	2	TECHNICAL_SUPPORT	Отдел тех. поддержки	Отдел технической поддержки и материально-технического обеспечения	2024-02-09 12:47:07.185	0	\N	\N	\N	2/55	Хи-квадрат/Отдел тех. поддержки
56	2	AUTOMATIC_SYSTEMS	Отдел автоматизированных систем	Отдел автоматизированных систем управления технологическими процессами	2024-02-09 12:47:52.104	0	\N	\N	\N	2/56	Хи-квадрат/Отдел автоматизированных систем
59	51	MASHINE_SUPPORT	Группа тех. обслуживания ЭВМ	Группа технического обслуживания ЭВМ	2024-02-09 12:51:36.89	0	\N	\N	\N	2/51/59	Хи-квадрат/Отдел поддержки пользователей/Группа тех. обслуживания ЭВМ
60	52	APPLICATION_DEVELOPERS	Группа разработки приложений и интеграции	Группа разработки приложений и интеграции	2024-02-09 12:52:15.019	0	\N	\N	\N	2/52/60	Хи-квадрат/Отдел разработки информационных систем/Группа разработки приложений и интеграции
61	52	INFORM_SYSTEM_DEVELOPERS	Группа разработки информационных систем	Группа разработки информационных систем предприятия	2024-02-09 12:52:54.906	0	\N	\N	\N	2/52/61	Хи-квадрат/Отдел разработки информационных систем/Группа разработки информационных систем
62	52	ANALITICS	Группа аналитиков	Группа аналитиков	2024-02-09 12:53:46.455	0	\N	\N	\N	2/52/62	Хи-квадрат/Отдел разработки информационных систем/Группа аналитиков
63	53	LVS_SUPPORT	Группа обслуживания ЛВС	Группа обслуживания ЛВС	2024-02-09 12:54:24.616	0	\N	\N	\N	2/53/63	Хи-квадрат/Отдел развития инфраструктуры/Группа обслуживания ЛВС
66	54	LINE_CHAIN_SERVICE	Группа обслуживания линейной сети	Группа обслуживания линейной сети	2024-02-09 12:56:24.124	0	\N	\N	\N	2/54/66	Хи-квадрат/Отдел связи/Группа обслуживания линейной сети
67	55	LOGISTICAL_SUPPORT	Группа материально-технического обеспечения	Группа материально-технического обеспечения	2024-02-09 13:05:56.24	0	\N	\N	\N	2/55/67	Хи-квадрат/Отдел тех. поддержки/Группа материально-технического обеспечения
68	56	ASYTP_DEVELOPERS	Группа разработки АСУТП	Группа разработки АСУТП	2024-02-09 13:06:29.976	0	\N	\N	\N	2/56/68	Хи-квадрат/Отдел автоматизированных систем/Группа разработки АСУТП
\.


--
-- Data for Name: t_mob_bottom_menu; Type: TABLE DATA; Schema: menu; Owner: app_user
--

COPY menu.t_mob_bottom_menu (id, label, icon_svg, url, "position") FROM stdin;
5	Профиль	<svg width="24" height="24" fill="none" stroke="#555" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="8" r="4"/><path d="M6 20v-2a4 4 0 014-4h0a4 4 0 014 4v2"/></svg>	/#/content/91000	5
3	Add	<svg width="24" height="24" fill="none" stroke="#555" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>	#	3
4	Уведомления	🔔	#	4
1	Main	🤪	#/content/90000	1
2	Search	😶‍🌫️	#	2
\.


--
-- Data for Name: t_parameters; Type: TABLE DATA; Schema: pref; Owner: app_user
--

COPY pref.t_parameters (id, code, name, desc1, c1, n1, d1, created_by_id, modified_by_id, created_date, modified_date, b_lob, c_lob) FROM stdin;
1	ENVIRONMENT	Среда	\N	Продуктивная	\N	\N	0	0	2021-11-25 00:00:00	2021-11-25 00:00:00	\N	\N
2	REP_ADDRESS	Путь к серверу отчетов	Параметр для определения пути к серверу отчетов в функциях	http://127.0.0.1:8886/	\N	\N	0	0	2024-06-13 12:09:25.08	2024-12-25 14:49:33.898	\N	\N
3	SERVER_TIMEZONE	Часовой пояс сервера	\N	GMT+03:00	\N	\N	0	0	2022-02-09 17:49:42.21	2025-04-22 21:49:02.397	\N	\N
4	APP_NAME	Наименование приложения	\N	Демо стенд – XSQUARE - EDU v.5.3	\N	\N	0	0	2021-11-25 00:00:00	2025-07-07 15:55:16.588	\N	\N
\.


--
-- Data for Name: t_role_access; Type: TABLE DATA; Schema: roles; Owner: xrad_user
--

COPY roles.t_role_access (id, id_role, id_page, date_created, created_by) FROM stdin;
181	1	1000	2024-06-11 14:36:07	0
182	1	15	2024-06-11 15:51:47	0
183	1	16	2024-06-11 15:51:47	0
184	1	17	2024-06-11 15:51:48	0
185	1	18	2024-06-11 15:51:48	0
186	1	19	2024-06-11 15:51:48	0
187	1	20	2024-06-11 15:51:48	0
188	1	21	2024-06-11 15:51:49	0
189	1	51	2024-06-11 15:51:49	0
190	1	200	2024-06-11 15:51:49	0
191	1	6051	2024-06-11 15:51:50	0
192	1	1100	2024-06-11 15:51:50	0
193	1	1101	2024-06-11 15:51:50	0
194	1	1102	2024-06-11 15:51:50	0
195	1	1115	2024-06-11 15:51:50	0
196	1	1116	2024-06-11 15:51:51	0
197	1	1200	2024-06-11 15:51:51	0
198	1	1300	2024-06-11 15:51:51	0
199	1	1310	2024-06-11 15:51:51	0
200	1	3000	2024-06-11 15:51:52	0
201	1	3010	2024-06-11 15:51:52	0
202	1	3011	2024-06-11 15:51:52	0
203	1	3012	2024-06-11 15:51:52	0
204	1	3013	2024-06-11 15:51:53	0
205	1	4000	2024-06-11 15:51:53	0
206	1	5000	2024-06-11 15:51:53	0
207	1	5001	2024-06-11 15:51:53	0
208	1	5002	2024-06-11 15:51:54	0
209	1	5003	2024-06-11 15:51:54	0
210	1	5004	2024-06-11 15:51:54	0
211	1	5005	2024-06-11 15:51:54	0
212	1	5006	2024-06-11 15:51:55	0
213	1	5007	2024-06-11 15:51:55	0
214	1	5008	2024-06-11 15:51:55	0
215	1	5011	2024-06-11 15:51:55	0
216	1	5020	2024-06-11 15:51:56	0
217	1	5021	2024-06-11 15:51:56	0
218	1	5022	2024-06-11 15:51:56	0
219	1	5023	2024-06-11 15:51:56	0
220	1	5024	2024-06-11 15:51:57	0
221	1	5025	2024-06-11 15:51:57	0
222	1	5026	2024-06-11 15:51:57	0
223	1	5027	2024-06-11 15:51:57	0
224	1	5028	2024-06-11 15:51:58	0
225	1	5029	2024-06-11 15:51:58	0
226	1	5030	2024-06-11 15:51:58	0
227	1	5050	2024-06-11 15:51:58	0
228	1	5051	2024-06-11 15:51:58	0
229	1	5060	2024-06-11 15:51:59	0
230	1	5070	2024-06-11 15:51:59	0
231	1	5071	2024-06-11 15:51:59	0
232	1	5080	2024-06-11 15:51:59	0
233	1	5101	2024-06-11 15:52:00	0
234	1	5102	2024-06-11 15:52:00	0
235	1	5103	2024-06-11 15:52:00	0
236	1	5104	2024-06-11 15:52:00	0
237	1	5200	2024-06-11 15:52:01	0
238	1	5300	2024-06-11 15:52:01	0
239	1	5400	2024-06-11 15:52:01	0
240	1	5500	2024-06-11 15:52:01	0
241	1	6050	2024-06-11 15:52:02	0
242	1	1105	2024-06-11 16:18:21	0
243	1	23	2024-06-11 16:42:00	0
244	37	1	2024-06-11 17:18:46	0
245	37	2	2024-06-11 17:18:51	0
246	1	3	2024-06-11 17:19:17	0
247	1	1000	2024-06-11 17:21:39	0
249	34	6050	2024-06-12 07:40:03	0
250	45	6050	2024-06-12 07:40:55	0
251	45	6050	2024-06-12 08:08:02	0
252	46	6050	2024-06-12 08:08:09	0
253	1	5090	2024-07-08 10:22:13	0
254	1	5091	2024-07-08 10:22:16	0
255	1	5105	2024-07-08 10:22:19	0
256	1	5106	2024-07-08 10:22:21	0
257	1	5550	2024-07-08 10:22:23	0
258	1	6000	2024-07-08 10:22:25	0
259	1	6100	2024-07-08 10:22:28	0
260	1	6200	2024-07-08 10:22:30	0
261	1	6300	2024-07-08 10:22:32	0
262	1	6301	2024-07-08 10:22:35	0
263	1	6400	2024-07-08 10:22:37	0
264	1	6500	2024-07-08 10:22:40	0
265	1	7000	2024-07-08 10:22:42	0
266	1	7100	2024-07-08 10:22:44	0
267	1	9000	2024-07-08 10:22:47	0
268	1	9100	2024-07-08 10:22:50	0
269	1	2	2024-07-08 10:52:53	0
270	1	5210	2024-07-09 03:49:00	0
271	1	5220	2024-07-09 03:49:02	0
272	1	7200	2024-07-09 03:53:28	0
280	32	51	2024-07-09 04:16:28	0
306	32	5103	2024-07-09 04:17:55	0
311	32	5080	2024-07-09 04:18:06	0
313	32	5060	2024-07-09 04:18:11	0
324	1	7201	2024-07-09 06:33:39	0
325	1	7202	2024-07-09 06:33:41	0
326	1	7203	2024-07-09 06:33:45	0
327	1	7300	2024-07-09 06:33:47	0
328	1	7301	2024-07-09 07:06:19	0
329	1	9050	2024-07-15 03:20:13	0
330	1	6600	2024-07-16 06:13:53	0
331	1	9200	2024-07-16 08:51:30	0
332	1	6700	2024-07-17 05:42:09	0
333	1	7400	2024-07-18 02:44:53	0
334	1	9300	2024-10-14 12:01:01	0
335	1	5450	2025-04-21 16:38:13	0
336	1	5460	2025-04-21 18:22:37	0
337	1	5470	2025-04-21 18:28:33	0
338	1	5480	2025-04-21 18:28:37	0
339	1	909	2025-04-22 21:50:20	0
341	1	91000	2025-07-07 10:26:03	0
342	1	91100	2025-07-07 10:31:41	0
343	1	92000	2025-07-07 12:54:47	0
344	1	92100	2025-07-07 12:54:47	0
345	1	92200	2025-07-07 12:54:47	0
346	1	93000	2025-07-07 13:13:36	0
347	1	93100	2025-07-07 13:13:36	0
348	1	93110	2025-07-07 13:13:36	0
349	1	93111	2025-07-07 13:13:36	0
350	1	93120	2025-07-07 13:13:36	0
352	1	91001	2025-07-07 13:14:45	0
353	1	94100	2025-07-07 14:49:42	0
354	1	94000	2025-07-07 14:49:42	0
355	48	7777	2025-07-07 15:04:25	0
356	48	95000	2025-07-07 15:05:27	0
357	1	95000	2025-07-07 15:06:24	0
358	1	95100	2025-07-07 15:06:24	0
359	1	91002	2025-07-07 15:18:20	0
360	1	1	2025-07-07 15:22:52	0
361	1	1100	2025-07-08 15:06:55	0
351	1	100001	2025-07-07 13:14:25	0
363	8	0	2025-07-14 15:52:43	0
364	8	15	2025-07-14 15:52:45	0
365	8	16	2025-07-14 15:52:47	0
366	8	18	2025-07-14 15:52:49	0
367	8	18	2025-07-14 15:52:52	0
368	8	18	2025-07-14 15:52:55	0
369	8	1	2025-07-14 15:52:58	0
\.


--
-- Data for Name: t_role_users; Type: TABLE DATA; Schema: roles; Owner: app_user
--

COPY roles.t_role_users (id, user_id, role_id, date_created, created_by_id, main_role) FROM stdin;
37	0	1	2021-04-06 00:00:00	0	f
64	126	4	2025-07-11 09:59:28.442593	0	f
66	126	1	2025-07-11 09:59:35.702024	0	t
67	11	1	2021-04-06 00:00:00	0	t
68	11	8	2021-04-06 00:00:00	0	f
69	11	4	2021-04-06 00:00:00	0	f
\.


--
-- Data for Name: t_roles; Type: TABLE DATA; Schema: roles; Owner: xrad_user
--

COPY roles.t_roles (id, short_name, name, description, created_by_id, date_created, modified_by_id, date_modified, page_redirect) FROM stdin;
1	ADMIN	Администратор	Роль администратора	0	2021-04-06 00:00:00	\N	\N	90000
4	DEVELOPER	Разработчик	\N	0	2025-07-10 10:02:50.667589	\N	\N	100000
5	GEN_DIR	Ген.Директор	\N	0	2025-07-10 10:03:17.840611	\N	\N	100000
6	COMMDIR	Комм.директор	\N	0	2025-07-10 10:03:36.904719	\N	\N	100000
8	TEST_C	TEST_C	Test_c	0	2025-07-14 15:29:50.669	\N	\N	100000
\.


--
-- Data for Name: t_user_auth_log; Type: TABLE DATA; Schema: users; Owner: xrad_user
--

COPY users.t_user_auth_log (id, id_user, date_created, ip_addr) FROM stdin;
3664	0	2025-06-23 10:42:41.350152	127.0.0.1
3665	0	2025-06-23 11:35:04.813503	127.0.0.1
3666	0	2025-06-23 12:45:49.135755	127.0.0.1
3667	0	2025-06-23 13:32:31.873565	127.0.0.1
3668	0	2025-06-23 15:03:21.53379	127.0.0.1
3669	0	2025-06-23 17:18:08.969827	127.0.0.1
3670	0	2025-06-23 17:47:05.223576	127.0.0.1
3671	0	2025-06-23 18:46:41.015067	127.0.0.1
3672	0	2025-06-23 22:49:48.63791	127.0.0.1
3673	0	2025-06-24 17:14:15.548675	127.0.0.1
3674	0	2025-06-24 18:18:57.424564	127.0.0.1
3675	0	2025-06-24 22:24:11.07009	127.0.0.1
3676	0	2025-06-25 13:11:14.960954	127.0.0.1
3677	0	2025-06-25 13:28:45.409846	127.0.0.1
3678	0	2025-06-26 15:27:04.41422	127.0.0.1
3679	0	2025-06-27 14:56:32.534117	127.0.0.1
3680	126	2025-06-27 15:35:06.975326	127.0.0.1
3681	127	2025-06-27 15:40:03.028878	127.0.0.1
3682	0	2025-06-27 16:23:16.358349	127.0.0.1
3683	0	2025-06-27 17:27:06.621327	127.0.0.1
3684	0	2025-06-27 17:40:43.675952	127.0.0.1
3685	0	2025-06-27 18:48:27.253385	127.0.0.1
3686	0	2025-06-27 18:48:42.86951	127.0.0.1
3687	0	2025-06-27 18:48:51.012494	127.0.0.1
3688	0	2025-06-27 18:48:58.844867	127.0.0.1
3689	0	2025-06-27 18:49:07.597116	127.0.0.1
3690	0	2025-06-30 09:20:25.445239	127.0.0.1
3691	0	2025-06-30 09:53:59.12174	127.0.0.1
3692	0	2025-06-30 10:10:16.779729	127.0.0.1
3693	0	2025-06-30 11:11:28.406233	127.0.0.1
3694	0	2025-06-30 11:59:07.204575	127.0.0.1
3695	0	2025-06-30 11:59:24.940963	127.0.0.1
3696	0	2025-06-30 15:29:44.313678	127.0.0.1
3697	0	2025-06-30 15:30:01.012254	127.0.0.1
3698	0	2025-06-30 15:30:24.782162	127.0.0.1
3699	0	2025-06-30 15:30:40.149385	127.0.0.1
3700	0	2025-06-30 15:30:50.156912	127.0.0.1
3701	0	2025-07-01 15:52:42.755178	127.0.0.1
3702	0	2025-07-01 15:55:58.021531	127.0.0.1
3703	0	2025-07-01 17:38:41.630304	127.0.0.1
3704	0	2025-07-01 17:38:48.125308	127.0.0.1
3705	0	2025-07-01 17:47:47.939287	127.0.0.1
3706	126	2025-07-01 17:55:24.688046	127.0.0.1
3707	126	2025-07-01 17:57:31.810463	127.0.0.1
3708	0	2025-07-01 17:58:00.472808	127.0.0.1
3709	0	2025-07-01 18:13:57.346767	127.0.0.1
3710	0	2025-07-02 10:26:19.879471	127.0.0.1
3711	0	2025-07-02 11:37:32.106836	127.0.0.1
3712	0	2025-07-02 11:55:15.248553	127.0.0.1
3713	0	2025-07-02 12:19:21.465667	127.0.0.1
3714	0	2025-07-02 12:39:13.699102	127.0.0.1
3715	0	2025-07-02 12:45:03.55099	127.0.0.1
3716	0	2025-07-02 12:45:34.603795	127.0.0.1
3717	0	2025-07-02 12:46:08.031019	127.0.0.1
3718	0	2025-07-02 17:25:32.696668	127.0.0.1
3719	0	2025-07-03 04:44:28.960518	127.0.0.1
3720	0	2025-07-03 07:36:58.469172	127.0.0.1
3721	0	2025-07-03 09:03:42.363785	127.0.0.1
3722	0	2025-07-03 09:26:58.871772	127.0.0.1
3723	0	2025-07-03 11:31:43.602511	127.0.0.1
3724	0	2025-07-03 11:36:07.696391	127.0.0.1
3725	0	2025-07-03 20:38:59.312428	127.0.0.1
3726	0	2025-07-04 09:08:23.930684	127.0.0.1
3727	0	2025-07-04 09:21:42.758355	127.0.0.1
3728	0	2025-07-04 09:25:06.9415	127.0.0.1
3729	0	2025-07-04 09:26:07.971821	127.0.0.1
3730	0	2025-07-04 09:26:41.705447	127.0.0.1
3731	0	2025-07-04 09:27:28.979866	127.0.0.1
3732	0	2025-07-04 10:05:16.027953	127.0.0.1
3733	126	2025-07-04 10:06:33.518917	127.0.0.1
3734	126	2025-07-04 10:09:31.185178	127.0.0.1
3735	126	2025-07-04 10:12:51.304753	127.0.0.1
3736	126	2025-07-04 10:17:48.156985	127.0.0.1
3737	126	2025-07-04 10:24:13.390628	127.0.0.1
3738	0	2025-07-04 10:30:42.172183	127.0.0.1
3739	126	2025-07-04 10:39:23.815755	127.0.0.1
3740	126	2025-07-04 10:39:55.787389	127.0.0.1
3741	126	2025-07-04 10:40:57.225316	127.0.0.1
3742	126	2025-07-04 10:41:58.382306	127.0.0.1
3743	0	2025-07-04 10:43:13.086813	127.0.0.1
3744	0	2025-07-04 10:43:47.078539	127.0.0.1
3745	0	2025-07-04 10:46:50.726003	127.0.0.1
3746	0	2025-07-04 10:47:24.995644	127.0.0.1
3747	0	2025-07-04 10:48:26.973518	127.0.0.1
3748	0	2025-07-04 10:49:07.53637	127.0.0.1
3749	0	2025-07-04 10:54:01.148389	127.0.0.1
3750	126	2025-07-04 10:54:03.068594	127.0.0.1
3751	0	2025-07-04 10:54:59.687245	127.0.0.1
3752	0	2025-07-04 11:00:03.296924	127.0.0.1
3753	0	2025-07-04 11:08:02.556007	127.0.0.1
3754	126	2025-07-04 11:12:42.835816	127.0.0.1
3755	126	2025-07-04 11:13:55.950663	127.0.0.1
3756	126	2025-07-04 11:15:50.202283	127.0.0.1
3757	126	2025-07-04 11:17:11.159599	127.0.0.1
3758	0	2025-07-04 11:24:18.682086	127.0.0.1
3759	0	2025-07-04 11:32:10.479046	127.0.0.1
3760	0	2025-07-04 11:33:43.801788	127.0.0.1
3761	0	2025-07-04 11:34:00.83289	127.0.0.1
3762	0	2025-07-04 11:35:33.417461	127.0.0.1
3763	0	2025-07-04 11:38:36.739583	127.0.0.1
3764	0	2025-07-04 11:39:21.608423	127.0.0.1
3765	0	2025-07-04 11:40:05.79203	127.0.0.1
3766	0	2025-07-04 11:41:00.508737	127.0.0.1
3767	0	2025-07-04 11:41:46.114773	127.0.0.1
3768	0	2025-07-04 11:42:51.98075	127.0.0.1
3769	0	2025-07-04 11:44:54.575971	127.0.0.1
3770	126	2025-07-04 11:45:16.71171	127.0.0.1
3771	126	2025-07-04 11:45:36.817129	127.0.0.1
3772	126	2025-07-04 11:46:34.259672	127.0.0.1
3773	126	2025-07-04 11:48:08.045181	127.0.0.1
3774	0	2025-07-04 11:52:07.691193	127.0.0.1
3775	0	2025-07-04 11:54:52.84069	127.0.0.1
3776	0	2025-07-04 11:57:09.299126	127.0.0.1
3777	0	2025-07-04 11:58:06.427219	127.0.0.1
3778	0	2025-07-04 11:58:53.13878	127.0.0.1
3779	0	2025-07-04 11:59:29.693719	127.0.0.1
3780	126	2025-07-04 12:03:02.506674	127.0.0.1
3781	126	2025-07-04 12:06:14.524127	127.0.0.1
3782	0	2025-07-04 12:06:25.758513	127.0.0.1
3783	126	2025-07-04 12:06:35.807246	127.0.0.1
3784	0	2025-07-04 12:06:44.311367	127.0.0.1
3785	0	2025-07-04 12:09:13.021126	127.0.0.1
3786	0	2025-07-04 12:15:03.551299	127.0.0.1
3787	126	2025-07-04 12:15:18.141045	127.0.0.1
3788	0	2025-07-04 12:15:50.128693	127.0.0.1
3789	126	2025-07-04 12:16:01.36202	127.0.0.1
3790	0	2025-07-04 12:17:59.941064	127.0.0.1
3791	126	2025-07-04 12:18:12.266936	127.0.0.1
3792	126	2025-07-04 12:20:57.091129	127.0.0.1
3793	126	2025-07-04 12:22:42.055156	127.0.0.1
3794	0	2025-07-04 12:23:08.271162	127.0.0.1
3795	126	2025-07-04 12:23:21.743458	127.0.0.1
3796	126	2025-07-04 12:35:30.697717	127.0.0.1
3797	0	2025-07-04 12:36:03.588191	127.0.0.1
3798	126	2025-07-04 12:36:17.448036	127.0.0.1
3799	126	2025-07-04 12:38:41.526819	127.0.0.1
3800	126	2025-07-04 12:40:24.783658	127.0.0.1
3801	126	2025-07-04 12:40:56.751559	127.0.0.1
3802	126	2025-07-04 12:41:46.961018	127.0.0.1
3803	126	2025-07-04 12:42:34.259716	127.0.0.1
3804	126	2025-07-04 12:42:54.281688	127.0.0.1
3805	0	2025-07-04 12:44:25.51277	127.0.0.1
3806	126	2025-07-04 12:44:32.493533	127.0.0.1
3807	126	2025-07-04 12:44:52.271456	127.0.0.1
3808	126	2025-07-04 12:45:47.050914	127.0.0.1
3809	126	2025-07-04 12:47:23.2869	127.0.0.1
3810	126	2025-07-04 12:47:39.53005	127.0.0.1
3811	126	2025-07-04 12:47:54.145723	127.0.0.1
3812	126	2025-07-04 12:50:00.33935	127.0.0.1
3813	126	2025-07-04 12:50:12.21301	127.0.0.1
3814	126	2025-07-04 12:50:14.597875	127.0.0.1
3815	126	2025-07-04 12:50:25.273435	127.0.0.1
3816	126	2025-07-04 12:50:57.920794	127.0.0.1
3817	126	2025-07-04 12:51:40.223334	127.0.0.1
3818	126	2025-07-04 12:52:47.761497	127.0.0.1
3819	0	2025-07-04 12:53:01.782986	127.0.0.1
3820	0	2025-07-04 12:54:47.08442	127.0.0.1
3821	0	2025-07-04 12:55:34.24942	127.0.0.1
3822	0	2025-07-04 12:56:08.268944	127.0.0.1
3823	0	2025-07-04 12:57:29.097826	127.0.0.1
3824	126	2025-07-04 12:57:44.596716	127.0.0.1
3825	126	2025-07-04 12:58:22.348833	127.0.0.1
3826	126	2025-07-04 13:00:58.455485	127.0.0.1
3827	0	2025-07-04 14:07:48.927054	127.0.0.1
3828	0	2025-07-04 14:09:54.691971	127.0.0.1
3829	0	2025-07-04 14:10:15.26211	127.0.0.1
3830	126	2025-07-04 15:16:05.680546	127.0.0.1
3831	126	2025-07-04 15:17:08.300488	127.0.0.1
3832	126	2025-07-04 15:17:24.547879	127.0.0.1
3833	126	2025-07-04 15:22:37.562595	127.0.0.1
3834	126	2025-07-04 15:22:48.824843	127.0.0.1
3835	126	2025-07-04 15:23:24.523978	127.0.0.1
3836	126	2025-07-04 15:23:41.514559	127.0.0.1
3837	0	2025-07-04 15:27:41.453352	127.0.0.1
3838	0	2025-07-04 15:34:57.750222	127.0.0.1
3839	126	2025-07-04 15:35:11.888211	127.0.0.1
3840	0	2025-07-04 15:36:52.096841	127.0.0.1
3841	126	2025-07-04 15:37:05.840209	127.0.0.1
3842	126	2025-07-04 15:37:39.536705	127.0.0.1
3843	126	2025-07-04 15:38:15.375389	127.0.0.1
3844	0	2025-07-04 15:40:00.100366	127.0.0.1
3845	0	2025-07-04 15:40:12.03644	127.0.0.1
3846	0	2025-07-04 15:40:56.974453	127.0.0.1
3847	126	2025-07-04 15:41:10.725552	127.0.0.1
3848	0	2025-07-04 15:41:45.357588	127.0.0.1
3849	126	2025-07-04 15:41:59.463846	127.0.0.1
3850	126	2025-07-04 15:44:18.516246	127.0.0.1
3851	0	2025-07-04 15:45:24.213721	127.0.0.1
3852	0	2025-07-04 15:47:37.323278	127.0.0.1
3853	0	2025-07-04 15:48:20.044145	127.0.0.1
3854	0	2025-07-04 15:49:03.939265	127.0.0.1
3855	0	2025-07-04 15:50:10.090928	127.0.0.1
3856	0	2025-07-04 15:52:33.880495	127.0.0.1
3857	0	2025-07-04 15:52:53.75913	127.0.0.1
3858	0	2025-07-04 15:58:07.417444	127.0.0.1
3859	0	2025-07-04 15:58:19.552548	127.0.0.1
3860	126	2025-07-04 15:59:07.08673	127.0.0.1
3861	0	2025-07-04 16:02:11.227885	127.0.0.1
3862	0	2025-07-04 16:10:59.135233	127.0.0.1
3863	126	2025-07-04 16:38:11.078127	127.0.0.1
3864	126	2025-07-04 16:43:27.352487	127.0.0.1
3865	0	2025-07-04 17:09:45.453294	127.0.0.1
3866	0	2025-07-06 17:54:22.537946	127.0.0.1
3867	0	2025-07-06 18:56:10.384071	127.0.0.1
11	0	2025-07-07 17:22:48.978863	127.0.0.1
12	0	2025-07-07 20:58:32.025002	127.0.0.1
13	0	2025-07-07 21:10:41.112978	127.0.0.1
14	0	2025-07-07 21:25:12.325411	127.0.0.1
15	0	2025-07-07 21:34:34.222171	127.0.0.1
16	0	2025-07-07 22:24:06.045997	127.0.0.1
17	0	2025-07-08 00:43:13.304896	127.0.0.1
18	0	2025-07-08 00:49:10.418132	127.0.0.1
19	0	2025-07-08 00:51:19.017878	127.0.0.1
20	126	2025-07-08 01:52:35.196714	127.0.0.1
21	0	2025-07-08 01:53:31.35659	127.0.0.1
22	0	2025-07-08 14:33:34.199815	127.0.0.1
23	0	2025-07-09 01:08:29.553693	127.0.0.1
24	0	2025-07-09 14:36:56.017028	127.0.0.1
25	0	2025-07-09 15:12:11.815913	127.0.0.1
26	0	2025-07-09 15:12:25.842714	127.0.0.1
27	0	2025-07-09 15:14:02.563665	127.0.0.1
28	0	2025-07-09 15:14:11.059234	127.0.0.1
29	0	2025-07-10 09:23:15.294942	127.0.0.1
30	126	2025-07-10 09:23:25.969688	127.0.0.1
31	0	2025-07-10 09:58:06.68459	127.0.0.1
32	0	2025-07-10 11:53:42.231475	127.0.0.1
33	0	2025-07-10 11:54:30.075688	127.0.0.1
34	0	2025-07-10 14:52:51.782458	127.0.0.1
35	126	2025-07-10 21:37:27.003766	127.0.0.1
36	0	2025-07-10 21:38:11.747539	127.0.0.1
37	0	2025-07-11 09:25:43.517212	127.0.0.1
38	0	2025-07-11 09:41:11.749269	127.0.0.1
39	0	2025-07-11 09:59:09.2853	127.0.0.1
40	0	2025-07-11 18:19:15.325274	127.0.0.1
41	126	2025-07-11 18:22:18.466649	127.0.0.1
42	0	2025-07-14 11:51:59.309984	127.0.0.1
43	0	2025-07-14 14:45:09.726527	127.0.0.1
44	0	2025-07-14 15:07:52.737233	127.0.0.1
45	0	2025-07-19 23:56:59.97978	127.0.0.1
46	0	2025-08-05 09:50:24.681129	127.0.0.1
47	0	2025-08-05 11:01:46.677762	127.0.0.1
48	0	2025-08-05 13:17:40.257373	127.0.0.1
49	0	2025-08-06 14:53:51.759978	127.0.0.1
50	0	2025-08-07 11:20:06.477899	127.0.0.1
51	0	2025-09-22 18:20:45.121581	127.0.0.1
52	0	2025-09-25 09:11:31.028348	127.0.0.1
\.


--
-- Data for Name: t_user_list; Type: TABLE DATA; Schema: users; Owner: xrad_user
--

COPY users.t_user_list (id, username, password, email, date_created, created_by, date_modified, modified_by, is_first_login, last_name, first_name, phone, phone_priv, "position", comments, is_locked, id_dep, last_login, block_reason, hash, hash_created, password_no_hash, is_master_pass) FROM stdin;
118	YA.GOROHOV	yn9sWb58	ya.gorohov@xsquare.ru	2024-02-09 13:48:42.870394	0	2024-02-09 13:48:42.870394	0	N	ГОРОХОВ	ЯРОСЛАВ	79098994699	\N	\N	\N	N	69	\N	\N	\N	\N	\N	\N
113	MI.FEDOROV	3yBp@HuM	mi.fedorov@xsquare.ru	2024-02-09 13:41:20.291368	0	2024-02-09 13:49:37.782222	0	N	ФЕДОРОВ	МИРОСЛАВ	79036478501	\N	\N	\N	N	58	\N	\N	\N	\N	\N	\N
105	A.BIKOV	sdrpxK5Y	xtoster@xsquare.ru	2024-02-09 13:31:51.131291	0	2024-02-09 13:31:51.131291	0	N	БЫКОВ	АЛЕКСАНДР	79991180561	\N	\N	\N	N	67	\N	\N	\N	\N	\N	\N
104	DEVELOPER	dev_user	developer@xsquare.ru	2024-01-25 16:19:28.820528	0	2024-02-09 13:07:31.278557	0	Y	РАЗРАБОТЧИК	ПРОГРАММ	79992481212	\N	\N	\N	N	61	2024-01-26 12:39:56.997213	\N	\N	\N	\N	\N
106	G.GRACHOV	dR&uT7bs	g.grachov@xsquare.ru	2024-02-09 13:36:08.55302	0	2024-02-09 13:36:08.55302	0	N	ГРАЧЕВ	ГРИГОРИЙ	\N	\N	\N	\N	N	53	\N	\N	\N	\N	\N	\N
107	A.ROMANOV	h8tX#aMW	a.romanov@xsquare.ru	2024-02-09 13:36:57.248374	0	2024-02-09 13:36:57.248374	0	N	РОМАНОВ	АЛЕКСЕЙ	79084101790	\N	\N	\N	N	54	\N	\N	\N	\N	\N	\N
108	M.FEDOROV	ahcHD5zr	m.fedorov@xsquare.ru	2024-02-09 13:37:38.894517	0	2024-02-09 13:37:38.894517	0	N	ФЕДОРОВ	МАРК	79008926811	\N	\N	\N	N	55	\N	\N	\N	\N	\N	\N
109	G.BOGDANOV	GtqCQyrJ	g.bogdanov@xsquare.ru	2024-02-09 13:38:22.271469	0	2024-02-09 13:38:22.271469	0	N	БОГДАНОВ	ГЕРМАН	79679771116	\N	\N	\N	N	56	\N	\N	\N	\N	\N	\N
110	V.JDANOV	@cvYhtGe	v.jdanov@xsquare.ru	2024-02-09 13:39:05.456699	0	2024-02-09 13:39:05.456699	0	N	ЖДАНОВ	ВАСИЛИЙ	79027074698	\N	\N	\N	N	52	\N	\N	\N	\N	\N	\N
111	YA.TARASOV	8&XzwY8p	ya.tarasov@xsquare.ru	2024-02-09 13:39:44.055292	0	2024-02-09 13:39:44.055292	0	N	ТАРАСОВ	ЯРОСЛАВ	79503368971	\N	\N	\N	N	57	\N	\N	\N	\N	\N	\N
114	S.KISELEV	gBn6wKNZ	s.kiselev@xsquare.ru	2024-02-09 13:42:52.137813	0	2024-02-09 13:42:52.137813	0	N	КИСЕЛЕВ	САВЕЛИЙ	79996054054	\N	\N	\N	N	59	\N	\N	\N	\N	\N	\N
103	SUPPORT	jhqsa#HC	support@xsquare.ru	2022-06-08 10:59:32.534585	0	2024-07-19 08:21:56.008489	0	N	ТЕЛЕКОМ	НИКОЛАЙ	\N	\N	\N	\N	N	2	\N	\N	\N	\N	\N	\N
117	R.SHISHKIN	ZqNTHmvp	r.shishkin@xsquare.ru	2024-02-09 13:45:16.259169	0	2024-07-19 08:29:42.408739	0	N	ШИШКИН	РОБЕРТ	79515781621	\N	\N	\N	N	60	\N	\N	\N	\N	\N	\N
115	R.MARKIN	Z9pwAMXh	r.markin@xsquare.ru	2024-02-09 13:43:37.490541	0	2024-07-19 10:05:09.52824	0	N	МАРКИН	РУСЛАН	79293189324	\N	\N	\N	N	64	\N	\N	\N	\N	\N	\N
119	NEW_USER	new-user	ds@xsquare.ru	2025-02-27 22:45:09.147071	0	2025-02-27 22:45:09.147071	0	N	НОВЫЙ	ПОЛЬЗОВАТЕЛЬ	\N	\N	\N	\N	N	2	\N	\N	\N	\N	\N	\N
120	DEMOS	demos	kv@ya.rues	2025-03-01 19:19:49.420487	0	2025-03-01 19:19:49.420487	0	N	DEMOS	IVAM	76786876876	\N	\N	\N	N	2	\N	\N	\N	\N	\N	\N
102	DEMO	demo	demo@xsquare.ru	2022-06-08 10:58:53.390832	0	2024-06-11 17:25:24.050419	0	Y	АСТРА	ИВАН	\N	\N	\N	\N	N	2	2024-07-08 12:13:14.331746	\N	\N	\N	\N	\N
116	S.PETROV	%7%F33zu	s.petrov@xsquare.ru	2024-02-09 13:44:23.873473	0	2025-07-04 16:59:05.332282	0	N	ПЕТРОВ	СВЯТОСЛАВ	79503438696	\N	\N	\N	N	66	\N	\N	\N	\N	\N	\N
127	LOL	KEK	\N	2025-06-27 15:39:41.403726	0	2025-06-27 15:39:41.403726	0	N	\N	\N	\N	\N	\N	\N	N	66	2025-06-27 15:40:03.028878	\N	\N	\N	\N	\N
123	d_Ilya	admin	ya.gorohov@xsquare.ru	2024-02-09 13:48:42.87	0	2024-02-09 13:48:42.87	0	Y	ГОРОХОВ	ЯРОСЛАВ	79098994697	\N	\N	\N	N	66	\N	\N	\N	\N	\N	\N
126	ILYA	DOMNIN	\N	2025-06-27 15:34:13.330813	0	2025-07-04 16:35:25.09679	0	N	ДОМНИН	ИЛЬЯ	\N	\N	\N	\N	N	66	2025-07-11 18:22:18.466649	\N	\N	\N	\N	\N
11	test_c	test_c	test_c@test.ru	2025-02-09 13:41:20.291	0	2024-02-09 13:41:20.291	0	N	test_C	test_C	70000000000	\N	\N	\N	N	66	\N	\N	\N	\N	\N	\N
0	ADMIN	admin	info@xsquare.ru	2021-02-18 00:00:00	0	2024-03-24 09:51:58.678372	0	Y	ТЕХХ	ПЕТР	\N	\N	\N	\N	N	2	2025-09-25 09:11:31.028348	\N	\N	\N	\N	\N
\.


--
-- Name: t_departments_id_seq; Type: SEQUENCE SET; Schema: dep; Owner: app_user
--

SELECT pg_catalog.setval('dep.t_departments_id_seq', 10, true);


--
-- Name: t_mob_bottom_menu_id_seq; Type: SEQUENCE SET; Schema: menu; Owner: app_user
--

SELECT pg_catalog.setval('menu.t_mob_bottom_menu_id_seq', 5, true);


--
-- Name: t_parameters_id_seq; Type: SEQUENCE SET; Schema: pref; Owner: app_user
--

SELECT pg_catalog.setval('pref.t_parameters_id_seq', 12, true);


--
-- Name: t_roles_id_seq; Type: SEQUENCE SET; Schema: roles; Owner: xrad_user
--

SELECT pg_catalog.setval('roles.t_roles_id_seq', 9, true);


--
-- Name: t_user_access_id_seq; Type: SEQUENCE SET; Schema: roles; Owner: xrad_user
--

SELECT pg_catalog.setval('roles.t_user_access_id_seq', 369, true);


--
-- Name: t_user_roles_id_seq; Type: SEQUENCE SET; Schema: roles; Owner: xrad_user
--

SELECT pg_catalog.setval('roles.t_user_roles_id_seq', 69, true);


--
-- Name: t_user_auth_log_id_seq1; Type: SEQUENCE SET; Schema: users; Owner: xrad_user
--

SELECT pg_catalog.setval('users.t_user_auth_log_id_seq1', 52, true);


--
-- Name: t_user_list_id_seq1; Type: SEQUENCE SET; Schema: users; Owner: xrad_user
--

SELECT pg_catalog.setval('users.t_user_list_id_seq1', 11, true);


--
-- Name: t_departments code_dep_uk; Type: CONSTRAINT; Schema: dep; Owner: app_user
--

ALTER TABLE ONLY dep.t_departments
    ADD CONSTRAINT code_dep_uk UNIQUE (code);


--
-- Name: t_departments id_dep_pk; Type: CONSTRAINT; Schema: dep; Owner: app_user
--

ALTER TABLE ONLY dep.t_departments
    ADD CONSTRAINT id_dep_pk PRIMARY KEY (id);


--
-- Name: t_mob_bottom_menu t_mob_bottom_menu_pkey; Type: CONSTRAINT; Schema: menu; Owner: app_user
--

ALTER TABLE ONLY menu.t_mob_bottom_menu
    ADD CONSTRAINT t_mob_bottom_menu_pkey PRIMARY KEY (id);


--
-- Name: t_parameters id_pk34; Type: CONSTRAINT; Schema: pref; Owner: app_user
--

ALTER TABLE ONLY pref.t_parameters
    ADD CONSTRAINT id_pk34 PRIMARY KEY (id);


--
-- Name: t_parameters uk_657; Type: CONSTRAINT; Schema: pref; Owner: app_user
--

ALTER TABLE ONLY pref.t_parameters
    ADD CONSTRAINT uk_657 UNIQUE (code);


--
-- Name: t_role_users usr_priv_pk; Type: CONSTRAINT; Schema: roles; Owner: app_user
--

ALTER TABLE ONLY roles.t_role_users
    ADD CONSTRAINT usr_priv_pk PRIMARY KEY (id);


--
-- Name: t_role_users usr_rls_uk; Type: CONSTRAINT; Schema: roles; Owner: app_user
--

ALTER TABLE ONLY roles.t_role_users
    ADD CONSTRAINT usr_rls_uk UNIQUE (user_id, role_id);


--
-- Name: t_user_list t_user_list_phone_key; Type: CONSTRAINT; Schema: users; Owner: xrad_user
--

ALTER TABLE ONLY users.t_user_list
    ADD CONSTRAINT t_user_list_phone_key UNIQUE (phone);


--
-- Name: t_user_auth_log user_auth_pk; Type: CONSTRAINT; Schema: users; Owner: xrad_user
--

ALTER TABLE ONLY users.t_user_auth_log
    ADD CONSTRAINT user_auth_pk PRIMARY KEY (id);


--
-- Name: t_user_list user_list_pk; Type: CONSTRAINT; Schema: users; Owner: xrad_user
--

ALTER TABLE ONLY users.t_user_list
    ADD CONSTRAINT user_list_pk PRIMARY KEY (id);


--
-- Name: dep_created_by_idx; Type: INDEX; Schema: dep; Owner: app_user
--

CREATE INDEX dep_created_by_idx ON dep.t_departments USING btree (created_by_id);


--
-- Name: dep_modified_by_idx; Type: INDEX; Schema: dep; Owner: app_user
--

CREATE INDEX dep_modified_by_idx ON dep.t_departments USING btree (modified_by_id);


--
-- Name: id_dep_fk_idx; Type: INDEX; Schema: dep; Owner: app_user
--

CREATE INDEX id_dep_fk_idx ON dep.t_departments USING btree (id_fk);


--
-- Name: t_departments_full_path_id_idx; Type: INDEX; Schema: dep; Owner: app_user
--

CREATE INDEX t_departments_full_path_id_idx ON dep.t_departments USING btree (full_path_id);


--
-- Name: created_by_id_usr_priv_fk_i; Type: INDEX; Schema: roles; Owner: app_user
--

CREATE INDEX created_by_id_usr_priv_fk_i ON roles.t_role_users USING btree (created_by_id);


--
-- Name: created_by_usr_role_idx; Type: INDEX; Schema: roles; Owner: xrad_user
--

CREATE INDEX created_by_usr_role_idx ON roles.t_roles USING btree (created_by_id);


--
-- Name: modified_by_usr_role_idx; Type: INDEX; Schema: roles; Owner: xrad_user
--

CREATE INDEX modified_by_usr_role_idx ON roles.t_roles USING btree (modified_by_id);


--
-- Name: name_rls_uk; Type: INDEX; Schema: roles; Owner: xrad_user
--

CREATE UNIQUE INDEX name_rls_uk ON roles.t_roles USING btree (name);


--
-- Name: short_name_r_uk; Type: INDEX; Schema: roles; Owner: xrad_user
--

CREATE UNIQUE INDEX short_name_r_uk ON roles.t_roles USING btree (short_name);


--
-- Name: t_user_access_pkey; Type: INDEX; Schema: roles; Owner: xrad_user
--

CREATE UNIQUE INDEX t_user_access_pkey ON roles.t_role_access USING btree (id);


--
-- Name: usr_priv_role_fk_i; Type: INDEX; Schema: roles; Owner: app_user
--

CREATE INDEX usr_priv_role_fk_i ON roles.t_role_users USING btree (role_id);


--
-- Name: usr_priv_usr_fk_i; Type: INDEX; Schema: roles; Owner: app_user
--

CREATE INDEX usr_priv_usr_fk_i ON roles.t_role_users USING btree (user_id);


--
-- Name: usr_role_id_pk; Type: INDEX; Schema: roles; Owner: xrad_user
--

CREATE UNIQUE INDEX usr_role_id_pk ON roles.t_roles USING btree (id);


--
-- Name: idx_user_auth_log_id; Type: INDEX; Schema: users; Owner: xrad_user
--

CREATE INDEX idx_user_auth_log_id ON users.t_user_auth_log USING btree (id_user);


--
-- Name: users_list_usersname_uindex; Type: INDEX; Schema: users; Owner: xrad_user
--

CREATE UNIQUE INDEX users_list_usersname_uindex ON users.t_user_list USING btree (username);


--
-- Name: t_departments dep_created_by_fk; Type: FK CONSTRAINT; Schema: dep; Owner: app_user
--

ALTER TABLE ONLY dep.t_departments
    ADD CONSTRAINT dep_created_by_fk FOREIGN KEY (created_by_id) REFERENCES users.t_user_list(id);


--
-- Name: t_departments dep_modified_by_fk; Type: FK CONSTRAINT; Schema: dep; Owner: app_user
--

ALTER TABLE ONLY dep.t_departments
    ADD CONSTRAINT dep_modified_by_fk FOREIGN KEY (modified_by_id) REFERENCES users.t_user_list(id);


--
-- Name: t_departments fk_dep_curator; Type: FK CONSTRAINT; Schema: dep; Owner: app_user
--

ALTER TABLE ONLY dep.t_departments
    ADD CONSTRAINT fk_dep_curator FOREIGN KEY (id_curator) REFERENCES users.t_user_list(id);


--
-- Name: t_departments id_dep_fk_; Type: FK CONSTRAINT; Schema: dep; Owner: app_user
--

ALTER TABLE ONLY dep.t_departments
    ADD CONSTRAINT id_dep_fk_ FOREIGN KEY (id_fk) REFERENCES dep.t_departments(id);


--
-- Name: t_parameters fk_parameter_created; Type: FK CONSTRAINT; Schema: pref; Owner: app_user
--

ALTER TABLE ONLY pref.t_parameters
    ADD CONSTRAINT fk_parameter_created FOREIGN KEY (created_by_id) REFERENCES users.t_user_list(id);


--
-- Name: t_parameters fk_parameter_modified; Type: FK CONSTRAINT; Schema: pref; Owner: app_user
--

ALTER TABLE ONLY pref.t_parameters
    ADD CONSTRAINT fk_parameter_modified FOREIGN KEY (modified_by_id) REFERENCES users.t_user_list(id);


--
-- Name: t_role_users created_by_id_usr_priv_fk; Type: FK CONSTRAINT; Schema: roles; Owner: app_user
--

ALTER TABLE ONLY roles.t_role_users
    ADD CONSTRAINT created_by_id_usr_priv_fk FOREIGN KEY (created_by_id) REFERENCES users.t_user_list(id);


--
-- Name: t_role_users fk_usr; Type: FK CONSTRAINT; Schema: roles; Owner: app_user
--

ALTER TABLE ONLY roles.t_role_users
    ADD CONSTRAINT fk_usr FOREIGN KEY (user_id) REFERENCES users.t_user_list(id);


--
-- Name: t_role_users usr_priv_role_fk; Type: FK CONSTRAINT; Schema: roles; Owner: app_user
--

ALTER TABLE ONLY roles.t_role_users
    ADD CONSTRAINT usr_priv_role_fk FOREIGN KEY (role_id) REFERENCES roles.t_roles(id);


--
-- Name: t_user_auth_log fk_user_auth; Type: FK CONSTRAINT; Schema: users; Owner: xrad_user
--

ALTER TABLE ONLY users.t_user_auth_log
    ADD CONSTRAINT fk_user_auth FOREIGN KEY (id_user) REFERENCES users.t_user_list(id);


--
-- Name: SCHEMA roles; Type: ACL; Schema: -; Owner: el_user
--

GRANT ALL ON SCHEMA roles TO app_user;


--
-- PostgreSQL database dump complete
--


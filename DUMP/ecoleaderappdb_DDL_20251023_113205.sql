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


-- Step 3. Give the agent exactly one door into the data.
-- A read-only role that can see messy_crm and nothing else, behind one function
-- that rejects anything but SELECT, caps results at 200 rows, and logs every query.

do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'data_agent_ro') then
    create role data_agent_ro nologin;
  end if;
end $$;
grant data_agent_ro to postgres;  -- lets the owner hand the function to this role

grant usage on schema messy_crm to data_agent_ro;
grant select on all tables in schema messy_crm to data_agent_ro;

create schema if not exists data_agent;
grant usage, create on schema data_agent to data_agent_ro;

create table data_agent.query_log (
  id bigserial primary key,
  run_at timestamptz not null default now(),
  label text,
  query text not null,
  ok boolean not null,
  error text,
  row_count int
);
grant insert on data_agent.query_log to data_agent_ro;
grant usage on sequence data_agent.query_log_id_seq to data_agent_ro;

create or replace function data_agent.ask(q text, label text default null)
returns jsonb
language plpgsql
security definer
set search_path = messy_crm
as $$
declare
  result jsonb;
  n int;
begin
  if q !~* '^\s*(select|with)\s' then
    insert into data_agent.query_log (label, query, ok, error) values (label, q, false, 'only SELECT queries are allowed');
    return jsonb_build_object('error', 'only SELECT queries are allowed');
  end if;
  begin
    perform set_config('statement_timeout', '15000', true);
    execute format('select coalesce(jsonb_agg(t), ''[]''::jsonb), count(*) from (select * from (%s) s limit 200) t', regexp_replace(q, ';\s*$', ''))
      into result, n;
    insert into data_agent.query_log (label, query, ok, row_count) values (label, q, true, n);
    return result;
  exception when others then
    insert into data_agent.query_log (label, query, ok, error) values (label, q, false, sqlerrm);
    return jsonb_build_object('error', sqlerrm);
  end;
end;
$$;

-- The function runs as the read-only role, so it inherits that role's limits
alter function data_agent.ask(text, text) owner to data_agent_ro;
revoke create on schema data_agent from data_agent_ro;
revoke all on function data_agent.ask(text, text) from public;

-- Smoke test. The first should work and the rest should be refused.
-- select data_agent.ask('select count(*) from messy_crm.accounts', 'smoke');
-- select data_agent.ask('select count(*) from crm_truth.accounts', 'smoke');
-- select data_agent.ask('delete from messy_crm.accounts', 'smoke');
-- select data_agent.ask('with x as (delete from messy_crm.accounts returning 1) select count(*) from x', 'smoke');

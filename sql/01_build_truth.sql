-- Step 1. Build the clean "truth" company.
-- Vantor Security is fictional. About $200M ARR, fiscal year starts Feb 1, as-of date 2026-12-07.
-- crm_truth is the answer key. Never give the agent access to it.
-- Uses random(). Your company will be close to the published one, not identical.

create schema if not exists crm_truth;
select setseed(0.4217);

-- Reps
create table crm_truth.reps as
with b as (
  select g as rep_id,
    (array['Ava','Ben','Carla','Dev','Elena','Farid','Grace','Hugo','Iris','Jon','Kira','Leo','Maya','Nate','Olga','Pablo','Quinn','Rosa','Sam','Tara'])[1 + (g-1) % 20] || ' ' ||
    (array['Alvarez','Brooks','Chen','Dawson','Eze','Fischer','Grant'])[1 + (g-1) % 7] as full_name,
    case when g <= 32 then 'AE' when g <= 48 then 'CSM' else 'SDR' end as role,
    random() r1, random() r2, random() r3, random() r4, random() r5
  from generate_series(1,60) g
)
select rep_id, full_name, role,
  case when r1 < 0.35 then 'Enterprise' when r1 < 0.70 then 'Mid-Market' else 'Commercial' end as segment,
  case when r2 < 0.60 then 'AMER' when r2 < 0.88 then 'EMEA' else 'APAC' end as region,
  (date '2019-01-01' + (r3*2200)::int) as hired_on,
  case when r4 < 0.20 then (date '2025-06-01' + (r5*520)::int) end as left_on
from b;

-- Partners
create table crm_truth.partners as
select g as partner_id,
  (array['Altura Networks','Beacon IT','Cinder Security','Deltaware','Eastfield Group','Forge MSSP','Glasswing','Helix Integrators','Inlet Systems','Jetstream Cloud','Kiteworks Partners','Lumen Path','Mosaic Tech','Northbay Resell','Optic Shield','Parallel Six','Quorum Advisory','Redwood MSSP','Signal Peak','Trellis IT','Umbra Defense','Vista Channel','Wavecrest','Xenon Labs','Yardarm','Zephyr Group','AWS Marketplace','Azure Marketplace','Google Cloud Marketplace','CrowdStrike Marketplace'])[g] as partner_name,
  case when g >= 27 then 'Cloud Marketplace' when g % 3 = 0 then 'MSSP' when g % 3 = 1 then 'Reseller' else 'Systems Integrator' end as partner_type,
  case when g % 5 = 0 then 'EMEA' when g % 7 = 0 then 'APAC' else 'AMER' end as region
from generate_series(1,30) g;

-- Accounts (2,500 companies, about 38% have ever been customers)
create table crm_truth.accounts as
with w as (
  select array['Northwind','Bluepeak','Ironbridge','Clearwater','Redstone','Silverline','Oakhaven','Brightpath','Stonegate','Meridian','Harborview','Summit','Ridgeway','Lakeshore','Evergreen','Pinecrest','Goldleaf','Cobalt','Vertex','Halcyon','Kestrel','Larkspur','Monarch','Novus','Orchard','Pioneer','Quarry','Riverton','Sterling','Tidewater','Unity','Vanguard','Westbrook','Yellowfin','Zenith','Amberfield','Birchwood','Cedarline','Driftwood','Eastgate','Foxglove','Granite','Highland','Ivory','Juniper','Keystone','Lighthouse','Maple','Nimbus','Osprey'] as w1,
         array['Financial','Health','Logistics','Energy','Retail','Insurance','Manufacturing','Media','Telecom','Pharma','Bank','Airlines','Foods','Motors','Systems','Labs','Partners','Holdings','Group','Industries','Networks','Software','Capital','Medical','Freight','Utilities','Stores','Mutual','Devices','Studios','Wireless','Biotech','Credit Union','Aviation','Beverage','Automotive','Technologies','Research','Advisors','Global','Robotics','Analytics','Hospitality','Education','Properties','Materials','Shipping','Semiconductors','Payments','Diagnostics'] as w2
), base as (
  select g as account_id,
         w.w1[1 + (g-1)/50] || ' ' || w.w2[1 + (g-1)%50] as name,
         lower(replace(w.w1[1 + (g-1)/50] || w.w2[1 + (g-1)%50], ' ', '')) || '.com' as domain,
         random() r_emp, random() r_reg, random() r_cty, random() r_cust, random() r_arr, random() r_date, random() r_term, random() r_ind, random() r_hb,
         1 + floor(random()*32)::int as owner_rep_id,
         33 + floor(random()*16)::int as csm_rep_id
  from generate_series(1,2500) g cross join w
), s as (
  select *, floor(exp(3.5 + 7*power(r_emp,1.4)))::int as employee_count from base
), t as (
  select *,
    case when employee_count >= 2500 then 'Enterprise' when employee_count >= 250 then 'Mid-Market' else 'Commercial' end as segment,
    case when r_reg < 0.60 then 'AMER' when r_reg < 0.88 then 'EMEA' else 'APAC' end as region
  from s
), u as (
  select *, (r_cust < case segment when 'Enterprise' then 0.50 when 'Mid-Market' then 0.42 else 0.33 end) as is_customer from t
)
select account_id, name, domain,
  (array['Financial Services','Healthcare','Technology','Manufacturing','Retail','Energy','Public Sector','Media','Transportation','Education'])[1+floor(r_ind*10)::int] as industry,
  employee_count, segment, region,
  case when region = 'AMER' then (case when r_cty<0.85 then 'United States' when r_cty<0.95 then 'Canada' else 'Brazil' end)
       when region = 'EMEA' then (case when r_cty<0.35 then 'United Kingdom' when r_cty<0.60 then 'Germany' when r_cty<0.75 then 'France' when r_cty<0.85 then 'Netherlands' when r_cty<0.93 then 'Israel' else 'United Arab Emirates' end)
       else (case when r_cty<0.40 then 'Australia' when r_cty<0.70 then 'Japan' when r_cty<0.90 then 'Singapore' else 'India' end) end as country,
  owner_rep_id,
  case when is_customer then csm_rep_id end as csm_rep_id,
  is_customer as ever_customer,
  case when is_customer then (date '2021-02-01' + (2100*sqrt(r_date))::int) end as first_close_date,
  case when is_customer then (case when r_term<0.70 then 12 when r_term<0.82 then 24 else 36 end) end as init_term,
  case when is_customer then round((case segment when 'Enterprise' then 150000+750000*r_arr*r_arr when 'Mid-Market' then 50000+200000*r_arr*r_arr else 15000+65000*r_arr*r_arr end)::numeric, -2) end as init_arr,
  round((35 + 60*r_hb)::numeric,1) as health_base
from u;

alter table crm_truth.accounts add primary key (account_id);
alter table crm_truth.reps add primary key (rep_id);
alter table crm_truth.partners add primary key (partner_id);

-- Contract chain: each customer renews, expands or churns term by term
create table crm_truth.sub_chain as
with recursive chain as (
  select a.account_id, a.segment, 1 as seq, a.first_close_date as start_date,
         (a.first_close_date + make_interval(months => a.init_term))::date as end_date,
         a.init_term as term_months, a.init_arr::numeric as arr, false as churned,
         (case when x.ra < 0.30 then round((a.init_arr*(0.10+0.30*x.rb))::numeric, -2) else 0 end)::numeric as addon_arr,
         x.rc::double precision as addon_r,
         x.rd::double precision as prod_r
  from crm_truth.accounts a
  cross join lateral (select random() ra, random() rb, random() rc, random() rd where a.account_id > 0) x
  where a.ever_customer
  union all
  select c.account_id, c.segment, c.seq+1, c.end_date,
         (c.end_date + make_interval(months => r.t))::date, r.t,
         round(((c.arr + c.addon_arr) * r.f)::numeric, -2)::numeric, r.ch,
         (case when r.ra < 0.30 and not r.ch then round(((c.arr + c.addon_arr) * r.f * (0.10+0.30*r.rb))::numeric, -2) else 0 end)::numeric,
         r.rc::double precision, r.rd::double precision
  from chain c
  cross join lateral (
    select case when y.r1 < 0.70 then 12 when y.r1 < 0.82 then 24 else 36 end as t,
           (0.86 + 0.42*y.r2) as f,
           (y.r3 < case c.segment when 'Enterprise' then 0.05 when 'Mid-Market' then 0.08 else 0.13 end) as ch,
           y.ra, y.rb, y.rc, y.rd
    from (select random() r1, random() r2, random() r3, random() ra, random() rb, random() rc, random() rd where c.seq > 0) y
  ) r
  where not c.churned and c.end_date <= date '2026-12-07'
)
select *, (start_date + floor(addon_r * 0.8 * (end_date - start_date))::int) as addon_start from chain;

-- Billing subscriptions (core platform plus add-ons)
create table crm_truth.subscriptions as
with s as (
  select account_id, seq, 'core' as kind, 'Core Platform' as product, start_date, end_date, term_months, arr
  from crm_truth.sub_chain where not churned
  union all
  select account_id, seq, 'addon',
         case when prod_r < 0.55 then 'Exposure Management' else 'SaaS Security' end,
         addon_start, end_date,
         greatest(1, round((end_date - addon_start)/30.44)::int), addon_arr
  from crm_truth.sub_chain
  where not churned and addon_arr > 0 and addon_start <= date '2026-12-07'
)
select row_number() over (order by start_date, account_id, kind)::int as sub_id, * from s;
alter table crm_truth.subscriptions add primary key (sub_id);

-- Opportunities: won, lost and open, for new business, renewal and expansion
create table crm_truth.opportunities as
with nb_won as (
  select c.account_id, 'New Business'::text as opp_type, 'Closed Won'::text as stage, c.arr, c.term_months, c.start_date as close_date,
         (c.start_date - (case a.segment when 'Enterprise' then 90 + (random()*150)::int when 'Mid-Market' then 50 + (random()*90)::int else 20 + (random()*50)::int end)) as created_date,
         a.owner_rep_id, null::text as lost_reason, random() as rp, random() as rq, random() as rs
  from crm_truth.sub_chain c join crm_truth.accounts a using (account_id) where c.seq = 1
),
exp_won as (
  select c.account_id, 'Expansion', 'Closed Won', c.addon_arr, greatest(1, round((c.end_date - c.addon_start)/30.44)::int), c.addon_start,
         c.addon_start - (15 + (random()*60)::int), a.csm_rep_id, null::text, random(), random(), random()
  from crm_truth.sub_chain c join crm_truth.accounts a using (account_id)
  where not c.churned and c.addon_arr > 0 and c.addon_start <= date '2026-12-07'
),
ren_won as (
  select c.account_id, 'Renewal', 'Closed Won', c.arr, c.term_months, c.start_date - (random()*25)::int,
         c.start_date - 120 - (random()*20)::int, a.csm_rep_id, null::text, random(), random(), random()
  from crm_truth.sub_chain c join crm_truth.accounts a using (account_id)
  where c.seq > 1 and not c.churned
),
ren_lost as (
  select c.account_id, 'Renewal', 'Closed Lost', (p.arr + p.addon_arr), 12, c.start_date,
         c.start_date - 120 - (random()*20)::int, a.csm_rep_id,
         (array['Budget cut','Acquired / consolidated','Switched to competitor','Low adoption','Went out of business'])[1 + floor(random()*5)::int],
         random(), random(), random()
  from crm_truth.sub_chain c
  join crm_truth.sub_chain p on p.account_id = c.account_id and p.seq = c.seq - 1
  join crm_truth.accounts a on a.account_id = c.account_id
  where c.churned
),
prospects as (
  select account_id, segment, owner_rep_id, row_number() over (order by account_id) as rn from crm_truth.accounts where not ever_customer
),
pn as (select count(*)::int as n from prospects),
lost_pick as (
  select g, 1 + floor(random() * (select n from pn))::int as pick, random() r1, random() r2, random() r3, random() r4
  from generate_series(1,2600) g
),
nb_lost as (
  select p.account_id, 'New Business', 'Closed Lost',
         round((case p.segment when 'Enterprise' then 150000+750000*x.r1*x.r1 when 'Mid-Market' then 50000+200000*x.r1*x.r1 else 15000+65000*x.r1*x.r1 end)::numeric, -2),
         case when x.r2 < 0.70 then 12 when x.r2 < 0.82 then 24 else 36 end,
         least(date '2021-03-01' + (2100*sqrt(x.r3))::int, date '2026-12-04'),
         least(date '2021-03-01' + (2100*sqrt(x.r3))::int, date '2026-12-04') - (30 + (x.r4*150)::int),
         p.owner_rep_id,
         (array['Lost to competitor','No decision','Budget','Timing','Went dark','Product gap'])[1 + floor(random()*6)::int],
         random(), random(), random()
  from lost_pick x join prospects p on p.rn = x.pick
),
open_pick as (
  select g, 1 + floor(random() * (select n from pn))::int as pick, random() r1, random() r2, random() r3, random() r4, random() r5
  from generate_series(1,550) g
),
open_nb as (
  select p.account_id, 'New Business',
         case when x.r5 < 0.15 then 'Prospecting' when x.r5 < 0.45 then 'Discovery' when x.r5 < 0.70 then 'Technical Validation' when x.r5 < 0.88 then 'Proposal' else 'Negotiation' end,
         round((case p.segment when 'Enterprise' then 150000+750000*x.r1*x.r1 when 'Mid-Market' then 50000+200000*x.r1*x.r1 else 15000+65000*x.r1*x.r1 end)::numeric, -2),
         case when x.r2 < 0.70 then 12 when x.r2 < 0.82 then 24 else 36 end,
         date '2026-12-07' + 5 + (x.r3*200)::int,
         date '2026-12-07' - (x.r4*270)::int,
         p.owner_rep_id, null::text, random(), random(), random()
  from open_pick x join prospects p on p.rn = x.pick
),
open_ren as (
  select c.account_id, 'Renewal',
         case when c.end_date - date '2026-12-07' > 150 then 'Discovery' when c.end_date - date '2026-12-07' > 90 then 'Technical Validation' when c.end_date - date '2026-12-07' > 40 then 'Proposal' else 'Negotiation' end,
         c.arr + case when c.addon_arr > 0 and c.addon_start <= date '2026-12-07' then c.addon_arr else 0 end,
         12, c.end_date, c.start_date + 30, a.csm_rep_id, null::text, random(), random(), random()
  from crm_truth.sub_chain c join crm_truth.accounts a using (account_id)
  where not c.churned and c.end_date > date '2026-12-07' and c.end_date <= date '2026-12-07' + 240
),
active as (
  select c.account_id, c.arr, c.end_date, a.csm_rep_id, row_number() over (order by c.account_id) rn
  from crm_truth.sub_chain c join crm_truth.accounts a using (account_id)
  where not c.churned and c.end_date > date '2026-12-07'
),
an as (select count(*)::int n from active),
exp_pick as (
  select g, 1 + floor(random() * (select n from an))::int as pick, random() r1, random() r3, random() r4, random() r5
  from generate_series(1,120) g
),
open_exp as (
  select a.account_id, 'Expansion',
         case when x.r5 < 0.30 then 'Discovery' when x.r5 < 0.60 then 'Technical Validation' when x.r5 < 0.85 then 'Proposal' else 'Negotiation' end,
         round((a.arr*(0.10+0.30*x.r1))::numeric, -2),
         greatest(1, round((a.end_date - (date '2026-12-07' + 10 + (x.r3*120)::int))/30.44)::int),
         least(date '2026-12-07' + 10 + (x.r3*120)::int, a.end_date - 15),
         date '2026-12-07' - (x.r4*90)::int,
         a.csm_rep_id, null::text, random(), random(), random()
  from exp_pick x join active a on a.rn = x.pick
),
allopps as (
  select * from nb_won union all select * from exp_won union all select * from ren_won union all select * from ren_lost
  union all select * from nb_lost union all select * from open_nb union all select * from open_ren union all select * from open_exp
),
flagged as (
  select o.*,
    case when o.opp_type = 'New Business' then
           case when o.rp < (case o.stage when 'Closed Won' then 0.38 when 'Closed Lost' then 0.22 else 0.30 end) then 'Sourced'
                when o.rp < (case o.stage when 'Closed Won' then 0.38 when 'Closed Lost' then 0.22 else 0.30 end) + 0.15 then 'Influenced' end
         when o.opp_type = 'Expansion' and o.rp < 0.10 then 'Influenced' end as partner_role
  from allopps o
)
select row_number() over (order by f.created_date, f.account_id, f.opp_type)::int as opp_id,
  f.account_id,
  a.name || ' - ' || f.opp_type || ' ' || to_char(f.close_date, 'YYYY') as opp_name,
  f.opp_type, f.stage,
  (f.stage in ('Closed Won','Closed Lost')) as is_closed,
  (f.stage = 'Closed Won') as is_won,
  f.arr, f.term_months, round(f.arr * f.term_months / 12.0) as tcv,
  f.close_date, f.created_date, f.owner_rep_id,
  case when f.partner_role is not null then 1 + floor(f.rq*30)::int end as partner_id,
  f.partner_role,
  case when f.partner_role = 'Sourced' then 'Partner'
       when f.opp_type in ('Renewal','Expansion') then 'Customer Success'
       when f.rs < 0.45 then 'Outbound' when f.rs < 0.80 then 'Inbound' when f.rs < 0.92 then 'Event' else 'Referral' end as lead_source,
  case when f.stage = 'Closed Won' then 'Closed' when f.stage = 'Closed Lost' then 'Omitted'
       when f.stage = 'Negotiation' then 'Commit' when f.stage = 'Proposal' then 'Best Case' else 'Pipeline' end as forecast_category,
  f.lost_reason
from flagged f join crm_truth.accounts a on a.account_id = f.account_id;
alter table crm_truth.opportunities add primary key (opp_id);

-- Any open deal that drifted into the past gets a future date in the truth set
update crm_truth.opportunities set close_date = date '2026-12-20' where not is_closed and close_date <= date '2026-12-07';

-- Monthly health snapshots, Jun to Nov 2026, on a 0-100 scale
create table crm_truth.health_snapshots as
with act as (
  select c.account_id, a.health_base, a.employee_count, a.first_close_date
  from crm_truth.sub_chain c join crm_truth.accounts a using (account_id)
  where not c.churned and c.end_date > date '2026-12-07'
), months as (
  select (date_trunc('month', date '2026-06-01' + make_interval(months => g)) + interval '1 month - 1 day')::date as snapshot_date from generate_series(0,5) g
)
select act.account_id, months.snapshot_date,
  round(greatest(0, least(100, act.health_base + (random()*16 - 8)))::numeric, 1) as health_score,
  (act.employee_count * (2 + random()*4))::int as assets_connected,
  5 + floor(random()*55)::int as adapters_active,
  floor(random() * 40 * (act.health_base/60.0))::int as logins_30d
from act cross join months
where act.first_close_date <= months.snapshot_date;

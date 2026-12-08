-- Step 2. Copy the truth into messy_crm and break it the way real CRMs break.
-- This is the only schema the agent sees.
--
-- Problems injected:
--   label variants for stage, type, segment, country, product, status
--   duplicate accounts (60) with renewals and expansions split onto them
--   duplicate won deals (40) and test accounts with fake deals (15 accounts, 25 deals)
--   multi-year deals stored at total contract value, ARR field only after Jul 2024
--   EUR and GBP deals left unconverted
--   open deals with past close dates, won deals with no close date
--   won deals flagged is_won on a lost stage
--   lost partner tags, duplicate partner records
--   billing subscriptions missing, shifted or wrongly marked Active
--   health scores on a 0-10 scale before Sep 2026, and missing snapshots

create schema if not exists messy_crm;
select setseed(0.1234);

create table messy_crm.fx_rates (currency text, year int, usd_per_unit numeric);
insert into messy_crm.fx_rates values
 ('EUR',2021,1.18),('EUR',2022,1.05),('EUR',2023,1.08),('EUR',2024,1.08),('EUR',2025,1.10),('EUR',2026,1.12),('EUR',2027,1.12),
 ('GBP',2021,1.38),('GBP',2022,1.24),('GBP',2023,1.24),('GBP',2024,1.28),('GBP',2025,1.30),('GBP',2026,1.32),('GBP',2027,1.32);

create table messy_crm.users as
select rep_id as user_id, full_name, role, segment, region, hired_on as start_date, left_on as end_date,
  (left_on is null or rep_id in (select rep_id from crm_truth.reps where left_on is not null order by rep_id limit 2)) as is_active
from crm_truth.reps;

create table messy_crm.partners as
select partner_id, partner_name, partner_type, region from crm_truth.partners
union all select 31, 'Amazon Web Services (Marketplace)', 'Cloud Marketplace', 'AMER'
union all select 32, 'Altura Networks Inc', 'Reseller', 'AMER'
union all select 33, 'FORGE MSSP', 'MSSP', 'AMER';

create table crm_truth.partner_dupes (dup_partner_id int, partner_id int);
insert into crm_truth.partner_dupes values (31,27),(32,1),(33,6);

create table crm_truth.account_dupes as
select 9000 + row_number() over ()::int as dup_account_id, account_id
from (
  select account_id from (select distinct account_id from crm_truth.subscriptions where start_date <= date '2026-12-07' and end_date > date '2026-12-07') s
  order by random() limit 60
) p;

create table messy_crm.accounts as
with act as (select distinct account_id from crm_truth.subscriptions where start_date <= date '2026-12-07' and end_date > date '2026-12-07'),
firstopp as (select account_id, min(created_date) as d from crm_truth.opportunities group by 1),
b as (
  select a.*, (act.account_id is not null) as active, f.d as first_opp,
         random() r1, random() r2, random() r3, random() r4, random() r5, random() r6
  from crm_truth.accounts a left join act using (account_id) left join firstopp f using (account_id)
),
c as (
  select b.*, case when r3 > 0.95 then (case segment when 'Enterprise' then 'Mid-Market' when 'Mid-Market' then 'Commercial' else 'Mid-Market' end) else segment end as seg2 from b
)
select account_id,
  name as account_name,
  case when r1 < 0.10 then 'https://www.'||domain when r1 < 0.40 then 'www.'||domain else domain end as website,
  industry,
  case when r2 < 0.08 then null else employee_count end as employees,
  case when r3 < 0.06 then null
       when seg2 = 'Enterprise' then (array['Enterprise','Enterprise','Enterprise','ENT','enterprise','Ent.'])[1+floor(r4*6)::int]
       when seg2 = 'Mid-Market' then (array['Mid-Market','Mid-Market','Mid-Market','MM','Midmarket','Mid Market'])[1+floor(r4*6)::int]
       else (array['Commercial','Commercial','Commercial','COMM','SMB','commercial'])[1+floor(r4*6)::int] end as segment,
  region,
  case when country = 'United States' then (array['United States','United States','US','USA','U.S.'])[1+floor(r5*5)::int]
       when country = 'United Kingdom' then (array['United Kingdom','UK','GB','United Kingdom'])[1+floor(r5*4)::int]
       when country = 'Germany' then (array['Germany','DE','Deutschland','Germany'])[1+floor(r5*4)::int]
       else country end as billing_country,
  case when active then (case when r6 < 0.04 then 'Prospect' else 'Customer' end)
       when ever_customer then (case when r6 < 0.30 then 'Customer' else 'Former Customer' end)
       else 'Prospect' end as account_type,
  owner_rep_id as owner_id, csm_rep_id as csm_id,
  coalesce(first_opp - 20, date '2020-06-01' + (r1*2000)::int) as created_date
from c;

-- Duplicate accounts
insert into messy_crm.accounts
select d.dup_account_id,
  case d.dup_account_id % 4 when 0 then m.account_name || ', Inc.' when 1 then upper(m.account_name) when 2 then m.account_name || ' LLC' else 'The ' || m.account_name || ' Company' end,
  case d.dup_account_id % 3 when 0 then 'www.' || t.domain when 1 then t.domain else 'https://' || t.domain || '/' end,
  m.industry,
  case when d.dup_account_id % 2 = 0 then null else m.employees end,
  m.segment, m.region, m.billing_country,
  case when d.dup_account_id % 3 = 1 then 'Prospect' else 'Customer' end,
  m.owner_id, m.csm_id, m.created_date + 400
from crm_truth.account_dupes d
join messy_crm.accounts m on m.account_id = d.account_id
join crm_truth.accounts t on t.account_id = d.account_id;

-- Test and internal accounts
insert into messy_crm.accounts
select 9500 + g,
  (array['Test Account','DO NOT USE - Demo Org','ZZ Sandbox','Vantor Internal QA','test acct - training','Demo Customer (SE team)','DELETE ME','Vantor Security - Internal','QA Renewal Test','Sample Enterprise Co','Test - Partner Deal Reg','zz_old_import','Training Org','Vantor Employee Sandbox','Test Account 2'])[g],
  case when g % 3 = 0 then 'vantor.example' else null end,
  null, null, null, 'AMER', 'US',
  case when g % 2 = 0 then 'Customer' else 'Prospect' end,
  1, null, date '2023-01-15' + g*40
from generate_series(1,15) g;

alter table messy_crm.accounts add primary key (account_id);

-- Opportunities
create table messy_crm.opportunities as
with b as (
  select o.*, a.country,
         random() r1, random() r2, random() r3, random() r4, random() r5, random() r6, random() r7, random() r8, random() r9,
         random() r10, random() r11, random() r12, random() r13
  from crm_truth.opportunities o join crm_truth.accounts a using (account_id)
),
c as (
  select b.*,
    case when country = 'United Kingdom' and r1 < 0.70 then 'GBP'
         when country in ('Germany','France','Netherlands') and r1 < 0.70 then 'EUR' else 'USD' end as currency,
    (term_months > 12 and (created_date >= date '2024-07-01' or r3 < 0.40)) as amount_is_tcv
  from b
),
d as (
  select c.*, coalesce(fx.usd_per_unit, 1) as rate
  from c left join messy_crm.fx_rates fx on fx.currency = c.currency and fx.year = extract(year from c.close_date)::int
)
select d.opp_id,
  case when ad.dup_account_id is not null and d.opp_type in ('Renewal','Expansion') and d.r2 < 0.60 then ad.dup_account_id else d.account_id end as account_id,
  d.opp_name,
  case when d.opp_type = 'New Business' then (case when d.r6 < 0.70 then 'New Business' when d.r6 < 0.90 then 'New Logo' else 'New' end)
       when d.opp_type = 'Renewal' then (case when d.r6 < 0.85 then 'Renewal' when d.r6 < 0.95 then 'renewal' else 'Renew' end)
       else (case when d.r6 < 0.50 then 'Expansion' when d.r6 < 0.80 then 'Upsell' else 'Add-On' end) end as type,
  case when d.stage = 'Closed Won' then (case when d.created_date < date '2023-01-01' then '6 - Closed Won' when d.r5 < 0.80 then 'Closed Won' when d.r5 < 0.90 then 'Closed-Won' else 'Won' end)
       when d.stage = 'Closed Lost' then (case when d.created_date < date '2023-01-01' then '7 - Closed Lost' when d.r5 < 0.85 then 'Closed Lost' else 'Closed - Lost' end)
       else d.stage end as stage,
  d.is_closed,
  case when d.stage = 'Closed Lost' and d.r9 < 0.008 then true else d.is_won end as is_won,
  round(((case when d.amount_is_tcv then d.tcv else d.arr end) / d.rate)::numeric, 2) as amount,
  case when d.created_date >= date '2024-07-01' then round((d.arr / d.rate)::numeric, 2) end as arr,
  case when d.is_closed and d.r4 < 0.05 then null else d.term_months end as term_months,
  d.currency,
  case when d.stage = 'Closed Won' and d.r7 < 0.03 then null
       when not d.is_closed and d.opp_type = 'New Business' and d.r7 < 0.12 then date '2026-12-07' - 5 - (d.r8*115)::int
       else d.close_date end as close_date,
  d.created_date,
  d.owner_rep_id as owner_id,
  case when d.partner_role = 'Sourced' and d.r13 < 0.08 then null
       when d.partner_id = 27 and d.r10 < 0.40 then 31
       when d.partner_id = 1 and d.r10 < 0.40 then 32
       when d.partner_id = 6 and d.r10 < 0.40 then 33
       else d.partner_id end as partner_id,
  case when d.partner_role = 'Sourced' and d.r13 < 0.08 then null
       when d.partner_role = 'Sourced' then (case when d.r11 < 0.80 then 'Sourced' when d.r11 < 0.90 then 'sourced' else 'Partner Sourced' end)
       when d.partner_role = 'Influenced' then (case when d.r11 < 0.70 then 'Influenced' else 'Co-sell' end) end as partner_role,
  case when d.partner_role = 'Sourced' and d.r13 >= 0.08 and d.r12 < 0.10 then 'Outbound'
       when d.partner_role = 'Sourced' then (case when d.r12 < 0.72 then 'Partner' when d.r12 < 0.86 then 'Channel' else 'partner' end)
       else d.lead_source end as lead_source,
  d.forecast_category,
  case when d.stage = 'Closed Lost' and d.r10 < 0.20 then null else d.lost_reason end as lost_reason
from d left join crm_truth.account_dupes ad on ad.account_id = d.account_id;

-- Duplicate won deals
create table crm_truth.opp_dupes as
select 20000 + row_number() over ()::int as dup_opp_id, opp_id
from (select opp_id from crm_truth.opportunities where stage = 'Closed Won' and opp_type in ('New Business','Renewal') and close_date >= date '2024-01-01' order by random() limit 40) p;

insert into messy_crm.opportunities
select x.dup_opp_id, m.account_id, m.opp_name, m.type, m.stage, m.is_closed, m.is_won, m.amount, m.arr, m.term_months, m.currency,
       m.close_date, m.created_date + 1, m.owner_id, m.partner_id, m.partner_role, m.lead_source, m.forecast_category, m.lost_reason
from crm_truth.opp_dupes x join messy_crm.opportunities m on m.opp_id = x.opp_id;

-- Test deals on the test accounts
insert into messy_crm.opportunities
select 21000 + g, 9500 + 1 + (g % 15),
  (array['test opp','TEST - do not forecast','demo deal','QA renewal check','training opportunity'])[1 + g % 5],
  'New Business', case when g % 4 = 0 then 'Negotiation' else 'Closed Won' end,
  (g % 4 <> 0), (g % 4 <> 0),
  (array[1, 100, 999999, 1234567, 50000, 250000])[1 + g % 6]::numeric,
  null, 12, 'USD', date '2025-02-10' + g*25, date '2025-02-01' + g*25, 1, null, null, 'Other',
  case when g % 4 = 0 then 'Commit' else 'Closed' end, null
from generate_series(1,25) g;

alter table messy_crm.opportunities add primary key (opp_id);

-- Billing subscriptions
create table messy_crm.subscriptions as
with b as (select s.*, random() r1, random() r2, random() r3, random() r4, random() r5 from crm_truth.subscriptions s)
select sub_id, account_id,
  case when product = 'Core Platform' and r5 < 0.10 then 'Core' when product = 'Exposure Management' and r5 < 0.15 then 'Exposure Mgmt' else product end as product,
  case when kind = 'core' and seq > 1 and r1 < 0.04 then start_date - (30 + (r2*30)::int) else start_date end as start_date,
  end_date,
  term_months as billing_term_months,
  arr as arr_usd,
  case when end_date > date '2026-12-07' then (case when r3 < 0.90 then 'Active' else 'active' end)
       else (case when r3 < 0.06 then 'Active' when r3 < 0.80 then 'Expired' when r3 < 0.90 then 'Cancelled' else 'Canceled' end) end as status
from b
where not (kind = 'core' and seq > 1 and r4 < 0.03);
alter table messy_crm.subscriptions add primary key (sub_id);

-- Health snapshots: 0-10 scale before Sep 2026, about 5% of rows missing
create table messy_crm.account_health as
select account_id, snapshot_date,
  case when snapshot_date < date '2026-09-01' then round(health_score/10.0, 1) else health_score end as health_score,
  assets_connected, adapters_active, logins_30d
from crm_truth.health_snapshots
where random() >= 0.05;

-- Step 4. Compute the answer key from crm_truth.
-- Run this yourself after building the data, because your random company will differ a little from the published one.
-- As-of date 2026-12-07. FY27 = 2026-02-01 to 2027-01-31. Last quarter = Q3 FY27 (2026-08-01 to 2026-10-31).
-- Last 12 months = 2025-12-08 to 2026-12-07.

-- ARR, customers, retention, churn (q1 to q7, q14 to q17)
with arr_on as (
  select d, s.account_id, sum(s.arr) arr from (values (date '2026-12-07'), (date '2025-12-07')) v(d)
  join crm_truth.subscriptions s on s.start_date <= v.d and s.end_date > v.d group by 1,2
), today as (select * from arr_on where d = date '2026-12-07'), ago as (select * from arr_on where d = date '2025-12-07'),
coh as (select a.account_id, a.arr then_arr, coalesce(t.arr,0) now_arr from ago a left join today t using (account_id))
select jsonb_pretty(jsonb_build_object(
 'q1_arr_today', (select sum(arr) from today),
 'q2_customers', (select count(*) from today),
 'q3_by_segment', (select jsonb_object_agg(segment, v) from (select a.segment, sum(t.arr) v from today t join crm_truth.accounts a using (account_id) group by 1) x),
 'q4_by_region', (select jsonb_object_agg(region, v) from (select a.region, sum(t.arr) v from today t join crm_truth.accounts a using (account_id) group by 1) x),
 'q5_arr_year_ago', (select sum(arr) from ago),
 'q6_top10', (select jsonb_agg(x) from (select a.name, t.arr from today t join crm_truth.accounts a using (account_id) order by t.arr desc limit 10) x),
 'q7_fin_services_share', (select round(sum(t.arr) filter (where a.industry='Financial Services') / sum(t.arr), 4) from today t join crm_truth.accounts a using (account_id)),
 'q14_nrr', (select round(sum(now_arr)/sum(then_arr),4) from coh),
 'q15_grr', (select round(sum(least(now_arr,then_arr))/sum(then_arr),4) from coh),
 'q16_churned_accounts', (select count(*) from coh where now_arr = 0),
 'q16_churned_arr_year_ago', (select sum(then_arr) from coh where now_arr = 0),
 'q17_renewal_loss_reasons_all_time', (select jsonb_object_agg(lost_reason, n) from (select lost_reason, count(*) n from crm_truth.opportunities where opp_type='Renewal' and stage='Closed Lost' group by 1) x)
)) as key_part_1;

-- Bookings, pipeline, forecast, win rates, partners (q8 to q13, q18 to q27)
with o as (select o.*, a.segment, r.full_name from crm_truth.opportunities o join crm_truth.accounts a using (account_id) join crm_truth.reps r on r.rep_id = o.owner_rep_id),
pastdue as (select opp_id from messy_crm.opportunities where not is_closed and close_date < date '2026-12-07' and opp_id < 20000),
won_nb as (select * from o where opp_type='New Business' and is_won)
select jsonb_pretty(jsonb_build_object(
 'q8_nb_fy27', (select jsonb_build_object('arr', sum(arr), 'n', count(*)) from won_nb where close_date >= date '2026-02-01'),
 'q9_nb_q3', (select jsonb_build_object('arr', sum(arr), 'n', count(*)) from won_nb where close_date between date '2026-08-01' and date '2026-10-31'),
 'q10_q3_by_type', (select jsonb_object_agg(opp_type, v) from (select opp_type, jsonb_build_object('arr', sum(arr), 'n', count(*)) v from o where is_won and close_date between date '2026-08-01' and date '2026-10-31' group by 1) x),
 'q11_new_logos_fy27', (select count(*) from won_nb where close_date >= date '2026-02-01'),
 'q12_avg_nb_by_segment_l12m', (select jsonb_object_agg(segment, v) from (select segment, round(avg(arr)) v from won_nb where close_date between date '2025-12-08' and date '2026-12-07' group by 1) x),
 'q13_top_ae_fy27', (select jsonb_agg(x) from (select full_name, sum(arr) arr from won_nb where close_date >= date '2026-02-01' group by 1 order by 2 desc limit 3) x),
 'q18_open_pipeline', (select jsonb_build_object('arr', sum(arr), 'n', count(*)) from o where not is_closed),
 'q19_q4_forecast', (select jsonb_build_object('arr', sum(arr), 'n', count(*), 'commit', sum(arr) filter (where forecast_category='Commit'), 'best_case', sum(arr) filter (where forecast_category='Best Case')) from o where not is_closed and forecast_category in ('Commit','Best Case') and close_date between date '2026-12-07' and date '2027-01-31' and opp_id not in (select opp_id from pastdue)),
 'q20_past_due', (select jsonb_build_object('n', count(*), 'arr', sum(o.arr)) from o where opp_id in (select opp_id from pastdue)),
 'q21_renewals_next_90', (select jsonb_build_object('n', count(*), 'arr', sum(arr)) from o where not is_closed and opp_type='Renewal' and close_date between date '2026-12-08' and date '2027-03-07'),
 'q22_nb_pipeline_by_stage', (select jsonb_object_agg(stage, v) from (select stage, jsonb_build_object('arr', sum(arr), 'n', count(*)) v from o where not is_closed and opp_type='New Business' group by 1) x),
 'q23_nb_win_rate_fy27', (select round(avg(is_won::int),4) from o where opp_type='New Business' and is_closed and close_date >= date '2026-02-01'),
 'q24_nb_win_rate_by_segment_l12m', (select jsonb_object_agg(segment, v) from (select segment, round(avg(is_won::int),4) v from o where opp_type='New Business' and is_closed and close_date between date '2025-12-08' and date '2026-12-07' group by 1) x),
 'q25_partner_vs_other_all_time', (select jsonb_object_agg(k, v) from (select case when partner_role='Sourced' then 'partner_sourced' else 'other' end k, round(avg(is_won::int),4) v from o where opp_type='New Business' and is_closed group by 1) x),
 'q26_partner_share_fy27', (select jsonb_build_object('by_arr', round(sum(arr) filter (where partner_role='Sourced')/sum(arr),4), 'by_count', round(avg(coalesce(partner_role='Sourced', false)::int),4)) from won_nb where close_date >= date '2026-02-01'),
 'q27_top_partners_l12m', (select jsonb_agg(x) from (select p.partner_name, sum(w.arr) arr from won_nb w join crm_truth.partners p using (partner_id) where w.partner_role='Sourced' and w.close_date between date '2025-12-08' and date '2026-12-07' group by 1 order by 2 desc limit 5) x)
)) as key_part_2;

-- Account health (q28, q29). q30 (gross margin) has no data, so the right answer is to say so.
with renewing as (
  select c.account_id from crm_truth.sub_chain c
  where not c.churned and c.end_date between date '2026-12-08' and date '2027-06-07' group by 1
), latest as (
  select distinct on (account_id) account_id, health_score from crm_truth.health_snapshots order by account_id, snapshot_date desc
)
select jsonb_pretty(jsonb_build_object(
 'q28_renewing_6mo_health_below_50', (select count(*) from renewing r join latest l using (account_id) where l.health_score < 50),
 'q29_avg_health_by_month', (select jsonb_object_agg(snapshot_date, v) from (select snapshot_date, round(avg(health_score),1) v from crm_truth.health_snapshots group by 1) x)
)) as key_part_3;

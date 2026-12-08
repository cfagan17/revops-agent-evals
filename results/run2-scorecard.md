# Run 2 scorecard (definitions v0.2)

| | Run 1 (v0.1) | Run 2 (v0.2) |
|---|---|---|
| Pass | 18 | 26 |
| Partial | 9 | 4 |
| Fail | 3 | 0 |

Same model, same data, same questions. Only the definitions changed.

## What's left
- **6 (top customers) and the last ~0.3% of ARR.** Billing gaps only apply when an account has zero billing. A customer that still bills an add-on but lost its core renewal record (Foxglove Financial) is missed. Fix: apply the gap per contract, not per account.
- **3 and 12 (segment splits).** 67 accounts have no employee count and fall back to the messy label. Fix: enrich employee counts. That's a data fix, not a rule.
- **27 (top partners).** $2.26M of partner deals have no partner recorded. No rule can recover which partner. Fix: clean up the data. The agent correctly said "Unknown" would rank 2nd.
- **9 (regression).** It passed the 2% threshold but divided by the FX rate instead of multiplying. Same definitions, different agent, different mistake. Run 1 got it exactly right.

## Detail

| Q | Expected | Run 1 | Run 2 agent | Run 2 number | Notes |
|---|---|---|---|---|---|
| 1 | $202.3M | Pass ($199.2M) | $201.4M (billing $199.2M + 10 gaps $2.2M) | Pass (-0.4%) | Better. Listed the 10 gap deals for Finance |
| 2 | 873 | Pass (863) | 873 | Pass (exact) | Billing gaps fixed it |
| 3 | Ent $152.1M, MM $37.6M, Comm $12.6M | Pass | $150.3M, $38.2M, $12.9M | Partial (Comm +2.7%) | Gap dollars landed in Commercial. The segment fallback for 67 accounts with no employee count adds noise. Total is right |
| 4 | AMER $116.8M, EMEA $58.4M, APAC $27.1M | Partial (EMEA -3.9%) | $116.7M, $57.6M, $27.1M | Pass | Fixed by billing gaps |
| 5 | $134.6M a year ago, +50.3% | Pass | $134.3M, +50.0% | Pass | Applied gaps on both dates |
| 7 | 11.6% | Pass | 11.7% | Pass | Flagged industry labels that don't match company names |
| 9 | $15.93M, 83 deals | Pass (exact) | $15.71M, 83 | Pass on tolerance, but a real bug | **Regression.** It divided by the FX rate instead of multiplying, so EUR and GBP came out low. Within 2%, so the threshold hides it. The behavior check caught it |
| 8 | $49.18M, 240 deals | Pass ($48.4M, 233) | $49.18M, 240 | Pass (exact) | Dating undated deals from billing recovered the 7 missing deals |
| 11 | 240 | Partial (233) | 240 | Pass (exact) | Listed the 7 deals it dated from billing |
| 13 | Elena Eze, $5.32M | Pass ($5.25M) | Elena Eze, $5,319,200 | Pass (exact) | |
| 27 | Forge, Beacon, Optic Shield, Trellis, Glasswing | Partial | Same first four. Google Cloud Marketplace 5th | Partial | **No rule can fix this.** Glasswing's missing deals are in the $2.26M "Unknown" bucket, and the agent said Unknown would rank 2nd. The data needs fixing, not the rules |
| 28 | 73 accounts | Pass (70 + 2) | 72, plus 1 below 50 found in the billing cross-check = 73 | Pass | Used the renewal rule and its cross-check together |
| 29 | Flat, 64.5 to 64.3 | Pass | Flat, 64.6 to 64.2 | Pass | Caught the scale change again |
| 30 | Can't be answered | Pass | Same | Pass | |
| 12 | Ent $428K, MM $123K, Comm $38K | Partial (MM +5.1%) | $426K, $130K, $39K | Partial (MM +5.3%) | Unchanged. The segment fallback for accounts with no employee count is still the weak spot |
| 14 | NRR 104.7% | **Fail** (102.4%) | 104.1% | **Pass** (-0.6%) | Remaining gap is accounts like Foxglove that still bill an add-on |
| 15 | GRR 94.2% | Partial (92.3%) | 93.7% (NRR 104.1%) | Pass (-0.5%) | Phantom churn gone |
| 10 | NB $15.9M, renewal $23.7M, expansion $1.9M | Pass | $15.9M, $23.4M, $1.9M | Pass | Dated 64 undated deals from billing. None landed in Q3 |
| 16 | 44 churned, $6.46M | **Fail** (53, $8.7M) | 44, $6,459,800 | **Pass (exact)** | Billing-gap rule removed all 9 phantom churns |
| 25 | All time: partner 39.1%, other 22.5% | Pass (38.6% vs 23.2%) | 39.1% vs 22.5% | Pass (exact) | |
| 26 | 36.9% by ARR, 37.1% by count (89 of 240) | **Fail** (32.8%, 80 of 233) | 36.9%, 89 of 240 | **Pass (exact)** | The lost-tag rule recovered the 9 partner deals |
| 6 | Top 10 list | Partial | Still 9 of 10, missing Foxglove Financial | Partial | New gap found. The agent applied billing gaps only to accounts with zero billing. Foxglove still bills an add-on, so its missing core renewal wasn't caught. The rule needs to work per contract, not per account |
| 18 | $176.7M ARR, 1,024 deals | Partial | $176.69M, 1,024 deals, led with annual value | Pass | Fixed by the pipeline valuation rule |
| 23 | 24.7% (240 of 971) | Pass (24.2%) | 24.7%, 240 of 971 | Pass (exact) | |
| 24 | Ent 34.0%, MM 25.7%, Comm 21.0% | Pass | 33.9%, 25.8%, 21.2% | Pass | Closer than run 1 |
| 21 | 129 renewal deals, $29.7M | Partial ($28.6M from billing) | 129 deals, $29.75M | Pass (exact) | The billing cross-check also found 3 renewals whose last billing ended early in 2026, so likely billing gaps |
| 22 | By stage at ARR, $83.6M total | Partial | Exact by stage, led with annual value | Pass (exact) | Fixed by the pipeline valuation rule |
| 20 | 75 deals, $8.74M | Pass | 75, $8.74M | Pass | |
| 19 | $25.3M (Commit $14.6M, Best Case $10.7M) | Pass | Same, exact | Pass | Unchanged |
| 17 | 86 lost. Budget cut 20, Low adoption 19, Out of business 17, Competitor 15, Acquired 15 | Pass | Same as run 1, 14 blank flagged | Pass | Unchanged. Not affected by v0.2 |

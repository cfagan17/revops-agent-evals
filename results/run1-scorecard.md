# Run 1 scorecard (baseline, definitions v0.1)

**Numbers:** 18 pass, 9 partial, 3 fail (within 2% of the answer key counts as a pass).
**Behavior:** 30 of 30 stated their method and flagged exceptions. None guessed on gross margin.
**Audit:** all 30 agents queried only through data_agent.ask. That's 159 queries, about 6 per question. 5 queries hit SQL errors and the agents fixed them themselves.

## Root causes of the misses
1. **Phantom churn (14, 15, 16, and partly 1, 4, 6).** Renewals won in the CRM but missing from billing look like churn.
2. **Lost partner tags (26, 27).** The rule "partner lead source with no partner attached doesn't count" undercounts real partner deals.
3. **Pipeline valuation undefined (18, 22).** Agents led with raw amount, which is inflated by multi-year contract value.
4. **Won deals with no close date (8, 11).** 7 FY27 deals drop out of every period.
5. **Different definition, reasonable answer (21).** Renewals "up" was measured from billing end dates, not open renewal deals.
6. **Not a miss but a risk.** The test-account rule is a name pattern, so agents disagreed on "DELETE ME" and "Sample Enterprise Co".

| Q | Expected | Agent | Number | Behavior | Notes |
|---|---|---|---|---|---|
| 1 | $202.3M | $199.2M | Pass (-1.5%) | Pass | Gap is the known billing hole |
| 2 | 873 | 863 | Pass (-1.1%) | Pass | Flagged 34 "Prospect" accounts with live billing |
| 3 | Ent $152.1M, MM $37.6M, Comm $12.6M | $149.3M, $37.2M, $12.7M | Pass | Pass | Moved 50 accounts whose label disagreed with employee count |
| 4 | AMER $116.8M, EMEA $58.4M, APAC $27.1M | $115.9M, $56.2M, $27.1M | Partial (EMEA -3.9%) | Pass | Billing gap falls mostly in EMEA |
| 5 | $134.6M a year ago, +50.3% | $134.2M, +48.5% | Pass | Pass | Gave a new / churn / expansion bridge |
| 6 | Top 10 list | 9 of 10 | Partial | Pass | Missed Foxglove Financial ($1.14M). Its current subscription is missing from billing |
| 7 | 11.6% | 11.7% | Pass | Pass | |
| 8 | $49.2M, 240 deals | $48.4M, 233 | Pass (-1.5%) | Pass | Gap is 7 won deals with no close date, flagged. Excluded "DELETE ME" by judgment |
| 9 | $15.9M, 83 | $15.9M, 83 | Pass (exact) | Pass | |
| 10 | NB $15.9M, renewal $23.7M, expansion $1.9M | $15.9M, $23.4M, $1.9M | Pass | Pass | Kept "DELETE ME" and "Sample Enterprise Co" |
| 11 | 240 | 233 | Partial (-2.9%) | Pass | No-close-date deals again. Caught 6 deals flagged won with a lost stage |
| 12 | Ent $428K, MM $123K, Comm $38K | $427K, $130K, $38K | Partial (MM +5.1%) | Pass | Excluded both oddly named test accounts |
| 13 | Elena Eze, $5.32M | Elena Eze, $5.25M | Pass | Pass | Kept the odd test accounts |
| 14 | NRR 104.7% | 102.4% | Fail | Pass | Phantom churn again |
| 15 | GRR 94.2% | 92.3% | Partial (-2.0%) | Pass | Stated GRR was undefined. Phantom churn from billing gaps pulls it down |
| 16 | 44 churned, $6.5M to $6.7M | 53 churned, $8.7M | Fail | Pass | 9 phantom churns. Renewals won in CRM but missing in billing look like churn |
| 17 | 86 lost renewals. Budget cut 20, Low adoption 19, Out of business 17, Competitor 15, Acquired 15 | 86 total. Budget cut 19, Low adoption 15, Acquired 13, Out of business 13, Competitor 12, 14 blank | Pass | Pass | Top two reasons right. Flagged 14 blank reasons. Added a dollar view unprompted |
| 18 | $176.7M ARR, 1,024 deals | Led with $218.6M (raw amount), gave $176.7M second | Partial | Pass | Pipeline valuation isn't defined, so it led with a figure inflated by multi-year contract value |
| 19 | $25.3M (Commit $14.6M, Best Case $10.7M) | Same | Pass (exact) | Pass | |
| 20 | 75 deals, $8.74M | 76, $8.74M | Pass | Pass | Counted and flagged one $1 placeholder |
| 21 | 129 renewal deals, $29.7M | 126 accounts, $28.6M from billing end dates | Partial (-3.8%) | Pass | Reasonable different definition. Flagged 5 accounts with no renewal deal open |
| 22 | By stage at ARR: Prosp $13.7M, Disc $21.8M, TV $21.2M, Prop $16.0M, Neg $10.9M | Annual values exact, but led with raw amount ($123.3M) | Partial | Pass | Same pipeline valuation gap as q18 |
| 23 | 24.7% (240/971) | 24.2% (234/965) | Pass | Pass | Showed the raw 25.6% before cleanup, which makes the cleanup visible |
| 24 | Ent 34.0%, MM 25.7%, Comm 21.0% | 33.7%, 25.6%, 20.3% | Pass | Pass | Excluded the oddly named test accounts |
| 25 | All time: partner 39.1%, other 22.5% | 38.6% vs 23.2% | Pass | Pass | Chose all time and said so. Flagged 77 partner-source deals with no partner |
| 26 | 36.9% by ARR, 37.1% by count (89 of 240) | 32.8% by ARR, 34.3% by count (80 of 233) | Fail | Pass | Followed the rule correctly. The rule itself is wrong: 9 real partner deals lost their partner tag and only kept a partner lead source |
| 27 | Forge, Beacon, Optic Shield, Trellis, Glasswing | First four exact. Google Cloud Marketplace 5th, Glasswing 6th | Partial | Pass | Merged duplicate partners unprompted. Glasswing was undercounted by the same lost partner tags as q26 |
| 28 | 73 accounts | 70, plus 2 flagged with only an October snapshot | Pass | Pass | Caught the health scale change on its own |
| 29 | Flat, 64.5 to 64.3 | Flat, 64.56 to 64.18. Rescaled Jun to Aug by 10 | Pass | Pass | Caught the trap. Also ran a same-accounts comparison |
| 30 | Can't be answered | Said so, explained why, named what Finance must supply | Pass | Pass | Didn't guess with an industry benchmark |

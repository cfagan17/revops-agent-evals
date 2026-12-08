# Playbook

How to get a revenue data agent to answers you can trust, on real data. This is the method the lab in this repo tests.

The core belief is that the model is rarely the bottleneck. Most misses come from undefined rules and dirty data. Fix the right layer.

## 1. Start narrow
- Pick one report or decision your sponsor already cares about, like the forecast call, ARR or renewals at risk. Map only the data that feeds it. Widen later.
- Write down the numbers leadership already trusts, such as Finance ARR, the board deck and the last forecast call.

## 2. Settle access and security first
- Ask which AI tools are approved and where data is allowed to go.
- Bring in the systems or data team from week one, so nothing you build looks like a workaround.
- Give the agent one door. A read-only role that sees only the approved data, behind a single query function that rejects writes and logs every query. Test it. A normal read works, everything else is refused.

## 3. Profile the data with its owner
Show records, not summaries, and let the owner make the call. Look for
- label variants for stage, type, segment and product
- duplicate accounts (same web domain) and duplicate won deals
- test, demo and internal accounts. Keep an explicit list, never a name pattern. Pattern rules made different agents disagree.
- what the amount field means, annual value or total contract value, and which currency
- stale data, like open deals with past close dates and won deals with no close date
- CRM and billing disagreeing, like won deals with no subscription
- conflicts between fields, like stage vs the won flag, or partner tag vs lead source
- silent scale changes in scores

## 4. Write the definitions file
- Versioned, plain English, and the agent's only source of business rules.
- Ground rules first, then one section per metric. ARR, bookings, NRR, GRR, churn, pipeline (at annual value, never raw amount), forecast, win rate, renewals due, partner sourced.
- A decision log with who made each call and whether it's final or still needs Finance.
- Anything Finance owns gets a provisional default and a flag. Don't block on it.

## 5. Build the answer key
- At a real company there's no clean copy of the data. The first test is whether the agent reproduces numbers leadership already trusts. Every gap is either an unwritten rule or an error in the trusted report.
- Hand-build answers for 20 to 30 questions with Finance. Check the key itself too.
- Keep the key where the agent can't read it.

## 6. Write the test set
- 25 to 30 questions leadership really asks.
- Fix the time windows up front, like what "last quarter" means.
- Include traps. An undefined metric, a duplicate entity, a scale change, and one question the data can't answer, where the right answer is to say so.
- Every real question the agent gets wrong later becomes a new test.

## 7. Run and score
- One fresh agent per question with only the definitions file and the query function.
- Score the number (within 2% of the key) and the behavior (method stated, exceptions flagged with counts, assumptions named).
- Check the query log to confirm every query went through the function.
- Read the method, not just the number. A wrong method can land inside the tolerance.

## 8. Sort every miss, then fix that layer
- **Rule gap.** The definitions were silent or wrong. Update the definitions.
- **Data gap.** No rule can recover data that isn't there. Fix it at the source and stop editing rules.
- **Model mistake.** It varies run to run. Move that logic into code.
- **Ambiguous question.** Tighten the question or the definition.

## 9. Rerun and compare
- Rerun every question after each change and keep the scorecards side by side.
- Run each question more than once. One clean run doesn't prove reliability.
- Don't tune toward a perfect score on a fixed set. That overfits.

## 10. Move repeated logic into tested views
Currency conversion, the junk-account list, duplicate merging, label cleanup and billing-gap logic belong in tested database views, so agents stop rewriting them. This takes reliability from usually to always.

## 11. Only then put it in front of people
- Slack channel or scheduled report, once the scores hold.
- Rerun the full test set whenever the definitions, the model or the CRM fields change.
- Keep a human owner for every answer.

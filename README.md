# RevOps agent evals

A practice lab for getting an AI agent to answer revenue questions you can trust.

It's a made-up $200M security software company, Vantor Security, with a deliberately messy CRM and billing system. Thirty questions a CRO would actually ask, an answer key, and a scorecard for each run.

## The result

| | Run 1 | Run 2 |
|---|---|---|
| Right | 18 | 26 |
| Partly right | 9 | 4 |
| Wrong | 3 | 0 |

Same model, same data, same questions. The only change between runs was the definitions file.

None of the misses in run 1 were the model's fault. Every one traced back to a rule nobody had written down or to dirty data. Renewals won in the CRM but missing from billing made healthy customers look churned. Partner deals that lost their partner tag dropped out of partner share.

The four that stayed partly right need data fixes, not better rules. No definition can recover a partner that was never entered.

## What's messy on purpose

- The same stage spelled a dozen ways
- Duplicate accounts splitting one customer's deals
- Duplicate won deals, and test accounts with fake closed-won deals
- Multi-year deals stored at total contract value
- Deals in euros and pounds sitting next to dollars
- Open deals with close dates in the past, won deals with no close date
- Renewals won in the CRM that never reached billing
- Partner deals that lost their partner tag, and the same partner entered twice
- A segment field that disagrees with employee count
- A health score that quietly moved from a 10 point scale to 100

## What's in here

| Folder | What it is |
|---|---|
| `sql/` | Builds the clean company, breaks it into a messy copy, sets up the agent's read-only access, and computes the answer key |
| `definitions/` | The rules the agent follows. v0.1 for run 1 and v0.2 for run 2, with a decision log |
| `tests/` | The 30 questions |
| `agent/` | The exact prompt each test agent got, and how answers were scored |
| `results/` | Scorecards for both runs, with the root cause of every miss |
| `PLAYBOOK.md` | The method, written so you can use it on real data |

## Run it yourself

You need a Postgres database. A free Supabase project works.

1. Run the four files in `sql/` in order. You get `crm_truth` (the answer key), `messy_crm` (what the agent sees) and `data_agent` (the one function the agent can call).
2. Run `04_answer_key.sql` to get the right answers for your copy. The data is random, so your numbers will be close to the published ones but not identical.
3. Point any AI agent at the database with the prompt in `agent/` and `definitions/v0.1.md`. Score each answer against your key.
4. Read why each miss happened, change the definitions, and run it again.

The agent must never see `crm_truth`. The access function enforces that.

## The lessons

**You don't need a big data project before you start.** Use the data where it lives, write the definitions down, and let the agent's misses show you which fixes matter.

**Words go in a definitions file, exact math goes in tested views.** The definitions file covers what things mean. Logic that has to be exact every time, like currency conversion and junk-account exclusions, belongs in tested database views so agents stop rewriting it.

**Verification is the whole game.** Keep a test set with known answers, rerun it after every change, and run each question more than once. Read how the agent got its answer, not just the number.

**Sort every miss before fixing it.** A rule gap gets fixed in the definitions. A data gap gets fixed at the source. A model mistake gets moved into code.

Built by Cameron Fagan with Claude. MIT licensed.

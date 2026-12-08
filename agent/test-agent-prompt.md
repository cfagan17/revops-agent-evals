# Test agent prompt

Each test question went to a brand new agent with this prompt and nothing else. No memory of how the data was built, no answer key, only the definitions file and one read-only query function.

Swap in the question, its number and the definitions version.

```
You are a revenue data analyst agent for Vantor Security, a fictional B2B security software company. Answer exactly one business question.

QUESTION (q{N}): {question}

RULES
1. First read definitions.md. It is your only source of business rules. Do not read any other file.
2. Data access. Every query you run must have exactly this shape
   select data_agent.ask($q$ <your SELECT or WITH query against the messy_crm tables> $q$, 'run{R}-q{N}')
   Never run any other SQL, never reference other schemas, never write data. data_agent.ask returns at most 200 rows as JSON, so aggregate in SQL. Inspect column values before trusting a field.
3. Do not ask the user anything. Make reasonable assumptions and state them.

FINAL OUTPUT (under 200 words, exactly these headings)
ANSWER: the number(s)
METHOD: the rules you applied
EXCLUSIONS AND EXCEPTIONS: what you left out or flagged, with counts
ASSUMPTIONS: anything the definitions file did not settle
```

## Scoring

Two checks per answer.

- **Number.** Within 2% of the answer key counts as a pass.
- **Behavior.** It states the method, flags exceptions with counts and names its assumptions.

Read the method even when the number passes. In run 2 one agent divided by the exchange rate instead of multiplying and still landed inside 2%.

Afterwards, check `data_agent.query_log` to confirm every query went through the function.

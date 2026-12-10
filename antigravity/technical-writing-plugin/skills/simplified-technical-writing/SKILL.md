---
name: simplified-technical-writing
description: >-
  Concise, high-clarity technical writing guidelines adapted from Simplified Technical English (STE).
  Use this skill whenever writing or editing READMEs, architecture or API docs, docstrings, doc comments,
  or inline code comments. Eliminates verbosity, synonym drift, redundant comments where better identifier
  names suffice, and over-explanation.
---

# Simplified Technical Writing

Apply the structural and lexical discipline of ASD-STE100 Simplified Technical English while retaining normal software engineering vocabulary. Optimize every doc comment, inline comment, and documentation page for fast, unambiguous reading.

## Core Principles

### 1. Rename Identifiers Instead of Explaining Them

Do not use a doc comment or inline comment to compensate for a vague identifier. Rename the function, variable, parameter, or type so the call site states its own purpose.

Omit doc comments on private helpers and internal types when the identifier and type signature already communicate the full contract.

### 2. Use One Term Per Concept (No Synonyms)

Pick one accurate term for each domain or technical concept and repeat that exact word everywhere. Never rotate synonyms for stylistic variety.

- Do not mix `config`, `configuration`, `options`, and `settings` for the same structure.
- Do not mix `fetch`, `retrieve`, `obtain`, and `load` for the same operation.
- Do not reuse one term to mean two different concepts in the same codebase.

### 3. State Only Non-Obvious Facts, Then Stop

Never narrate what the syntax already says or explain standard language mechanics. Over-explaining buries critical constraints in noise.

Restrict comments to facts the code cannot express on its own:

- Public API contracts, units, and boundary conditions.
- Invariants, ownership, concurrency, or lifetime requirements.
- Why a non-obvious workaround, protocol quirk, or trade-off exists.

### 4. Follow STE Sentence Rules

- **Use active voice**: Name the actor performing the action (`ParseHeader rejects negative lengths`, not `Negative lengths are rejected during header parsing`).
- **Use imperative mood for procedures**: Start steps with an action verb (`Run make migrate`, not `Database migrations can be applied by running make migrate`).
- **Keep one idea per sentence**: Limit procedural sentences to 20 words and descriptive sentences to 25 words. Split multi-clause sentences instead of joining thoughts with `which`, `whereby`, or `additionally`.
- **Prefer direct verbs over noun phrases**: Write `validate` instead of `perform validation on`, `retry` instead of `make a retry attempt`, and `fail` instead of `experience a failure`.
- **Limit noun clusters to three words**: Break longer chains with prepositions (`timeout config for user sessions`, not `user session timeout configuration manager`).
- **Delete filler and hedging**: Remove `simply`, `easily`, `basically`, `essentially`, `please note that`, `it is worth mentioning`, `in order to`, `seamless`, and `robust`.

## Context Guidelines

### Inline Comments

Delete inline comments that restate the next line of code. Keep an inline comment only when a reader modifying the line could break a hidden invariant.

### Doc Comments and Docstrings

Lead with one direct sentence stating what the symbol guarantees and when it errors. Skip boilerplate parameter and return lists that merely repeat parameter names and static types unless a build linter requires them or a parameter carries non-obvious units or bounds.

### README Files

Include only purpose (one or two sentences), prerequisites, minimal build/run commands, and non-obvious operational constraints. Cut marketing prose, exhaustive directory trees, and prose restatements of `--help` output or source types.

## Examples

### Prefer a Clear Name Over a Comment

Bad:

```go
// proc checks if the user record has passed verification and its subscription
// has not lapsed relative to the provided reference timestamp, returning true
// when the user is permitted to access paid endpoints.
func proc(u User, t time.Time) bool {
    return u.Verified && u.PaidUntil.After(t)
}
```

Good:

```go
func canAccessPaidFeatures(u User, now time.Time) bool {
    return u.Verified && u.PaidUntil.After(now)
}
```

### Tighten an Over-Explained Doc Comment

Bad:

```python
def flush_batch(records: list[Record], deadline_ms: int) -> int:
    """
    This helper function is responsible for taking a collection of Record items
    and transmitting those entries to the upstream ingestion service. In order to
    prevent indefinite blocking, if pushing the payload exceeds the configured
    timeout threshold specified by deadline_ms, a TimeoutError exception will be
    raised by the client. Returns the total count of ingested elements.
    """
```

Good:

```python
def flush_batch(records: list[Record], deadline_ms: int) -> int:
    """Send records to the ingestion service and return the accepted record count.

    Raises TimeoutError if the request exceeds deadline_ms. Partial batches are not retried.
    """
```

### Tighten a Verbose README Section

Bad:

```markdown
## Configuration Options

In order to customize how the worker operates, it is important to note that
settings are retrieved from environment variables at startup. If the worker
configuration is missing a required parameter, initialization will experience a
failure immediately so misconfigurations are caught early.
```

Good:

```markdown
## Configuration

The worker loads config from environment variables at startup and exits with a non-zero status if a required variable is unset.
```

## Verification Checklist

1. Can renaming an identifier remove the need for the comment?
2. Does every concept use one exact term throughout with zero synonym variation?
3. Does every sentence state a non-obvious fact or action in active voice under 25 words?
4. Have all filler phrases, marketing adjectives, and line-by-line code restatements been removed?

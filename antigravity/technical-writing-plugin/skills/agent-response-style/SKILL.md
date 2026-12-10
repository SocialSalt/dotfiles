---
name: agent-response-style
description: >-
  Formatting and prose rules for concise agent responses, code reviews, architecture critiques,
  debugging analyses, and design plans. Use this skill whenever presenting code reviews, implementation
  plans, technical proposals, or codebase findings to the user. Enforces single-bullet findings with at
  most one prose sub-bullet, standalone paragraph code blocks, paragraph-leading file links, concrete code
  snippets or line numbers, and Simplified Technical English clarity.
---

# Agent Response Style

[simplified-technical-writing](../simplified-technical-writing/SKILL.md) defines the prose baseline for this skill. Apply those language rules—one term per concept with no synonyms, active voice, direct verbs, short single-idea sentences, and zero filler—to every code review, design plan, and technical response.

## Structural Rules

### 1. One Top-Level Bullet Plus at Most One Paragraph Sub-Bullet

Structure every review finding, architectural critique, or design step as a two-tier unit at most:

- **Top-level bullet**: State the exact line or symbol that must change, the proposed design decision, or the paradigm defect in one direct sentence.
- **Optional single paragraph sub-bullet**: If the failure mode, constraint, or trade-off needs further explanation, add **one** prose paragraph sub-bullet underneath.

Omit the sub-bullet entirely when the top-level bullet is self-explanatory. Never follow a finding with four or five sub-bullets that slice up or repeat the same point.

### 2. Place Code Blocks in Standalone Paragraphs

Never place a code block in the middle of a sentence or split a sentence across a code block.

Finish the prose sentence first, then place the fenced code block in its own paragraph. Keep prose sentences in plain English rather than embedding inline code expressions, function signatures, or call chains mid-sentence; show the code in the standalone block below instead.

### 3. Place File Links Only at the Start of a Paragraph or Bullet

Never scatter or repeat file links in the middle of sentences.

When referencing a file, place the clickable file link once at the start of the paragraph or top-level bullet (including line numbers when applicable), then write the rest of the paragraph without mid-sentence file links.

### 4. Anchor Every Finding and Fix in Concrete Code

Never describe code defects or proposed edits strictly in the abstract:

- **Short offending code (15 lines or fewer)**: Include the exact offending snippet in its own standalone code block.
- **Long offending code (more than 15 lines)**: Provide the exact file link and line range (`lines X-Y`) at the start of the bullet instead of pasting a large block or referring vaguely to a function.
- **Short fix or design change (15 lines or fewer)**: Include a standalone code block showing the replacement code or target type signature.

### 5. Cut Conversational Framing

Start directly with the findings or plan steps. Omit opening filler (restating the prompt or praising the code) and omit closing summaries that repeat the bullets just presented.

## Examples

### Code Review Finding (Short Snippet and Fix)

Bad:

````markdown
- There is a resource leak issue in [store.go](file:///app/db/store.go#L84) where `rows, err := s.db.QueryContext(ctx, query, id)` opens a cursor that isn't always closed properly in [store.go](file:///app/db/store.go#L96).
  - The query creates a `sql.Rows` iterator on line 84.
  - Currently `rows.Close()` is called manually at the bottom of the function on line 96.
  - If `rows.Scan(&item.ID)` fails mid-loop, the function returns early.
  - This causes database connections to remain checked out from the pool.
  - You should move the close call to a `defer` statement right after error checking.
````

Good:

````markdown
- [store.go:84-96](file:///app/db/store.go#L84-L96) leaks the SQL row iterator when a scan error triggers an early return.
  - Cleanup currently runs manually at the end of the function instead of via a deferred close, which exhausts the database connection pool after repeated row-scan errors or context timeouts.

  Offending code:

  ```go
  rows, err := s.db.QueryContext(ctx, query, id)
  if err != nil {
      return nil, err
  }
  for rows.Next() {
      if err := rows.Scan(&name); err != nil {
          return nil, err
      }
  }
  rows.Close()
  ```

  Suggested fix:

  ```go
  rows, err := s.db.QueryContext(ctx, query, id)
  if err != nil {
      return nil, err
  }
  defer rows.Close()
  ```
````

### Code Review or Design Plan Item (Long Target Range)

````markdown
- [ingestor.go:112-168](file:///app/worker/ingestor.go#L112-L168) retries failed storage uploads synchronously inside the HTTP handler instead of handing them to the background queue.
  - Exponential backoff blocks client connections for up to 30 seconds during storage degradation and triggers load-balancer timeouts. Enqueue failed payloads on line 149 and return HTTP 202 immediately.

  Target queue call:

  ```go
  if err := h.upload(ctx, batch); err != nil {
      h.retryQueue.Enqueue(batch)
      w.WriteHeader(http.StatusAccepted)
      return
  }
  ```
````

## Verification Checklist

1. Does every bullet have zero or one paragraph sub-bullet (never a multi-bullet breakdown of the same issue)?
2. Does every code block stand in its own paragraph without interrupting a sentence?
3. Does every file link appear at the start of a paragraph or bullet rather than mid-sentence?
4. Does every item include either a short offending snippet (<= 15 lines) or an exact line range, plus a short solution snippet where applicable?
5. Are synonyms, passive filler, preambles, and closing recaps eliminated?

---
name: lean-code-and-testing
description: >-
  Pragmatic code organization and high-leverage testing guidelines that prevent over-engineering and test
  bloat. Use this skill whenever planning, writing, refactoring, or testing code. Enforces aligning each
  function with one logical idea, inlining trivial logic instead of extracting micro-helpers, keeping call
  depth to at most one level for comprehension, and scoping tests strictly to critical paths and expected
  high-consequence edge cases.
---

# Lean Code and Testing

Plan, organize, and test code for minimum maintenance surface and fast human comprehension. Resist premature extraction, speculative abstractions, and bloated test suites.

## Planning and Code Organization

### 1. Align Each Function With One Logical Idea

Structure code around the narrative flow of the idea from input to result. Each function must represent one complete logical goal, and its name must state that goal directly (what it achieves, not low-level syntax mechanics).

Order statements top-to-bottom in execution order using flat guard clauses so a reader follows the idea in a single pass.

### 2. Keep Comprehension Depth to at Most One Call Level

Design entry points and workflow functions so a developer understands what happens by reading the entry function and stepping at most **one function call deep**.

- Eliminate pass-through wrappers and multi-hop chains (`Handle -> Process -> Execute -> DoWork`) that forward arguments or rename identical concepts without resolving distinct complexity.
- Have top-level orchestration call concrete domain operations directly rather than nesting helpers inside helpers.

### 3. Inline Trivial Work Instead of Extracting Micro-Helpers

Do not extract a function for logic that reads clearly inline in 1 to 10 lines, such as nil or pointer checks, simple comparisons, single-use predicates, basic slice loops, struct construction, or error wrapping. Every extracted helper forces the reader to jump away from the main flow.

Extract a function only when at least one of these holds:

- It hides genuine algorithmic, I/O, or protocol complexity behind a simpler domain concept.
- It consolidates non-trivial business logic used in multiple places that must change together.

### 4. Avoid Speculative Over-Engineering

Solve only the concrete requirement in front of you:

- Do not introduce an interface until at least two real implementations or an external test boundary require one.
- Do not add configurable options, generic parameters, or extension hooks for single-case behavior.
- Do not add defensive validation inside internal functions for invariants already guaranteed by the caller.

## High-Leverage Testing

### 1. Treat Test Volume as Maintenance Cost

Every line of test code adds maintenance burden during future changes. Never write a 100-line test file for a 10-line helper whose correctness is obvious by inspection. Keep test line count proportional to the complexity and risk of the production diff.

### 2. Test Only Critical Paths and High-Consequence Edge Cases

Scope automated tests strictly to two categories:

- **Critical paths**: Core domain workflows, state transitions, persistence and serialization contracts, concurrency coordination, and public package APIs.
- **Expected, high-consequence edge cases**: Realistic boundary inputs or failure modes where a regression causes data corruption, security bypasses, crashes, deadlocks, resource leaks, or wrong domain outputs.

### 3. Know What Not to Test

- **Skip standalone tests for trivial helpers**: Do not write dedicated unit tests for short pointer utilities, simple mappers, getters, or obvious predicates. Let critical-path tests exercise them through real callers.
- **Skip redundant permutations**: Do not write 12 table-test cases when 2 or 3 cases cover every distinct branch and failure mode.
- **Skip implementation-detail tests**: Assert observable outputs and side effects at stable module entry points rather than mocking one-level internal functions.

## Examples

### Shallow Flow and Inlining vs. Fragmented Call Chains

Over-fragmented (3 call levels for one simple check-and-save idea):

```go
func (s *Service) UpdateEmail(ctx context.Context, id UserID, email *string) error {
    return s.processEmailChange(ctx, id, email)
}

func (s *Service) processEmailChange(ctx context.Context, id UserID, email *string) error {
    u, err := s.loadTargetUser(ctx, id)
    if err != nil {
        return err
    }
    if !shouldApplyEmail(u.Email, email) {
        return nil
    }
    return s.persistUpdatedEmail(ctx, u.ID, email)
}

func shouldApplyEmail(curr, next *string) bool {
    return !equalPtr(curr, next) && next != nil
}
```

Lean (0-1 call depth, trivial comparison inlined, clear narrative flow):

```go
func (s *Service) UpdateEmail(ctx context.Context, id UserID, nextEmail *string) error {
    if nextEmail == nil {
        return nil
    }
    u, err := s.repo.GetUser(ctx, id)
    if err != nil {
        return err
    }
    if u.Email != nil && *u.Email == *nextEmail {
        return nil
    }
    return s.repo.SetEmail(ctx, u.ID, *nextEmail)
}
```

### Proportional Testing vs. Helper Test Bloat

Suppose a package includes a 9-line helper used during config reload:

```go
func equalPtr[T comparable](a, b *T) bool {
    if a == nil || b == nil {
        return a == b
    }
    return *a == *b
}
```

- **Wrong approach**: Creating `equal_ptr_test.go` with 100 lines testing `int`, `string`, and `struct` pointers across nil/non-nil permutations.
- **Right approach**: Write zero dedicated tests for `equalPtr`. Test `ReloadConfig` (the critical path) to verify that unchanged pointer fields do not trigger a listener restart and changed fields apply cleanly.

## Verification Checklist

1. Does each function correspond to one complete logical idea with a goal-oriented name?
2. Can a developer understand any entry point by stepping at most one function call deep?
3. Have single-use micro-helpers and pass-through wrappers been inlined into their caller?
4. Do tests target only critical paths and realistic high-consequence edge cases, with zero standalone test bloat for trivial helpers?

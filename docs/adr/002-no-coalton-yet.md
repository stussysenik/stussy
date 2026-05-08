# ADR-002: No Coalton Yet — Wait for the Metaphor

Date: 2026-05-08
Status: accepted

## Context

We are building a Creative OS for NVIDIA Thor vehicles. Common Lisp + Coalton
is the stated stack. However, the breaking-research project deferred Coalton
integration and never implemented it. We must decide: integrate Coalton from day
one, or wait.

## Decision

**Coalton integration is deferred.** We write pure Common Lisp until the metaphor
and toy solidify. Coalton types will be introduced retroactively once:

1. A toy is built and working in plain CL
2. The data shapes have stabilized through use
3. We know which types are worth locking down

## Why

- Coalton is not in our ASDF dependencies yet
- The breaking-research project shows the risk: if you defer Coalton "for later"
  you may never do it. But the risk is worse if you commit to types prematurely
  and then the metaphor shifts.
- Currently we have one core struct (`car-frame`) and one more (`scene`). These
  are too few and too unstable to justify Coalton's type system.
- Coalton requires `named-readtables` and a different readtable (`coalton:coalton`).
  That's a non-trivial setup cost that distracts from exploration.

## When to Revisit

Revisit this ADR when:
- At least one toy is implemented and tested
- At least three structs/type-definitions exist
- The core data flow (sense → match → act) is stable
- We start needing type safety for refactoring

## Consequences

- `kernel.lisp` uses plain `defstruct` and `defun`, not `coalton-typed`
- No Coalton in the ASDF `:depends-on` list
- The `define-type Mood`, `define-type Environment`, and `define-struct CarState`
  from the initial conversation are NOT implemented yet — they live in the
  `creative-kernel.md` spec as aspirational
- When we DO introduce Coalton, we'll need to rewrite `kernel.lisp` or create
  a parallel `logic.lisp` with the Coalton-typed equivalents

# OpenSpec Instructions for creative-os

## The Two Questions (Creation Rules)

Every change proposal MUST explicitly answer:

1. **Metaphor**: Which metaphor does this advance? (kernel | grammar | inference | signal graph | category theory | unification | other)
2. **Toy**: What concrete first thing does this help build? (specific, runnable, < 100 lines)

When neither question is advanced, the change is out of scope.

## Project Context

Creative AI-Vehicle Stack. Common Lisp on NVIDIA Thor. Spatial OS for in-car
entertainment, audio, visuals, HMI. The car as a "Creative Brain" over Czech
mechatronic precision. Pure Lisp garden — no C++ to touch. Simulation-first.

Read `openspec/project.md` for the full state, decisions, and file map.

## Current State (2026-05-08)

- **Kernel scaffold** is built: car-frame, 10 composable predicates, define-scene registry, match-scene engine
- **No metaphor chosen** yet — the architecture is intentionally shallow to not commit
- **No toy built** yet — three candidates proposed in `specs/toy-candidates.md`
- **No Coalton** yet — deferred per ADR-002
- **No tests** yet — critical gap
- **No simulation loop** — everything is REPL-manual

## Workflow

1. **Propose** — new spec goes in `openspec/specs/` as markdown. Must state which
   question(s) it addresses and what ADRs it impacts.
2. **Decide** — if the change introduces a new architectural pattern, write an ADR
   in `docs/adr/` (use sequential numbering).
3. **Implement** — code changes in `src/` or root `.lisp` files. Follow existing
   patterns: structs over classes, composable predicates, register-in-hash-table.
4. **Test** — add tests in `tests/`. At minimum, test each new predicate and each
   new scene's match behavior.
5. **Archive** — when implemented, move the spec to `openspec/archive/`.

## Code Conventions

- `defstruct` with `make-X%` (internal) + `make-X` (public with defaults) pattern
- Composable predicates: `(defun X-p (frame) ...)` taking `car-frame`, returning T/NIL
- Scene definitions: `(define-scene :name :conditions (pred1 pred2) :action (...))`
- Package: `:creative-os` with nickname `:co`
- Serial ASDF: new files go at end of component list in `creative-os.asd`

## How to Load

```bash
sbcl --load init.lisp
```

Then: `(in-package :creative-os)`, `(init-kernel)`

## Important Files

| File | Purpose |
|------|---------|
| `CONTEXT.md` | Domain stance + creation rules |
| `openspec/project.md` | Full state, decisions, file map, next steps |
| `openspec/specs/creative-kernel.md` | Root spec — metaphor + toy candidates |
| `openspec/specs/toy-candidates.md` | Detailed breakdown of three toys |
| `docs/adr/001-project-scaffold.md` | Architecture decisions (serial ASDF, structs, predicates, define-scene) |
| `docs/adr/002-no-coalton-yet.md` | Why Coalton is deferred |
| `creative-os.asd` | ASDF system definition |
| `kernel.lisp` | Car-frame + predicates + scene registry |
| `src/package.lisp` | Package definition |
| `init.lisp` | One-shot loader |
| `research/template.lisp` | Daily journal scaffold |

## Reference Project

Architectural patterns are drawn from `~/Desktop/common-lisp-breaking-research`.
Key mappings: `physics-frame` → `car-frame`, `define-move` → `define-scene`,
composable predicates (`hand-plant-p`) → composable predicates (`urban-p`).

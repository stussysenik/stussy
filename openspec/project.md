# Project: Creative OS Orchestrator

## What This Is

A Creative AI-Vehicle Stack — a spatial entertainment operating system for cars running NVIDIA Thor. Common Lisp + Coalton. The car as a "Creative Brain" over Czech mechatronic precision.

## The Two Questions (Creation Rules)

Every commit, file, and decision must advance one of these:

1. **What is the right metaphor?** (kernel | grammar | inference engine | signal graph | category theory | unification | something else)
2. **What is a concrete first thing to build?** (a toy that forces the metaphor to reveal itself through practice)

## Current State (2026-05-08)

### What's Built
- **ASDF system** (`creative-os.asd`) — serial loading, depends on alexandria + serapeum
- **Package** (`src/package.lisp`) — `:creative-os` with nickname `:co`
- **Car-Frame** (`kernel.lisp`) — canonical snapshot struct: speed, location, mood, environment, timestamp. Compute once, read everywhere.
- **Composable Predicates** (`kernel.lisp`) — small boolean vocabulary: `urban-p`, `creative-p`, `speeding-p`, `cruising-p`, `night-p`, etc. Combinable with AND/OR/NOT.
- **Scene Registry** (`kernel.lisp`) — `define-scene` macro + `*scene-registry*` hash-table. Three built-in scenes: `:night-cruise`, `:urban-rush`, `:forest-unwind`.
- **Scene Matcher** (`kernel.lisp`) — `match-scene` walks registry, returns first scene whose conditions all hold.
- **One-shot loader** (`init.lisp`) — `sbcl --load init.lisp` sets up ASDF + deps + loads system.
- **Research journal** (`research/template.lisp`) — daily REPL exploration scaffold.

### What's NOT Yet Built
- No Coalton types (planned for after metaphor solidifies)
- No simulation harness (no mock sensor stream)
- No test suite (critical gap — breaking-research had the same problem)
- No actual sensor bridge (all data is placeholder)
- No spatial audio routing
- No HMI rendering

### Metaphor Investigation
The current kernel leans toward **kernel** (central scheduler: read state → match rules → emit actions). But the architecture is intentionally shallow — the `car-frame` and composable predicates don't commit to any single metaphor yet. They're the shared substrate.

### Files Map

```
creative-os.asd              ASDF system definition
init.lisp                    One-shot loader
src/
  package.lisp               :creative-os (:co nickname)
kernel.lisp                  Car-frame + predicates + scene registry
research/
  template.lisp              Daily journal scaffold
CONTEXT.md                   Domain stance + creation rules
openspec/
  AGENTS.md                  Instructions for AI agents
  project.md                 This file
  specs/
    creative-kernel.md       Root spec — metaphor + toy candidates
docs/
  adr/
    (empty — decisions not yet recorded)
```

## Decisions Made

| # | Decision | Rationale |
|---|----------|-----------|
| D1 | Serial ASDF loading | Breaking-research pattern. Simple, enforces layer order. |
| D2 | `defstruct` over `defclass` | Faster, auto-readers, data-oriented. Same as breaking-research. |
| D3 | Car-frame as canonical snapshot | Compute once, read everywhere. Physics-frame pattern from breaking-research. |
| D4 | Composable predicates (not type hierarchy) | Small boolean functions combinable with AND/OR/NOT. Vocabulary, not taxonomy. |
| D5 | `define-X` + hash-table registry | Runtime-extensible without restart. Same as `define-move` in breaking-research. |
| D6 | Package nickname `:co` | Fast REPL: `co:` prefix. Same as `:bd` in breaking-research. |

## What's Next (Ordered)

### 1. Write a test suite (tests/test-kernel.lisp)
Add `:test` module to ASDF. At minimum: test each composable predicate, test `match-scene` with known frames, test scene registry operations.

### 2. Build a simulation loop (simulation.lisp)
A mock `car-frame` producer that streams different states over time, simulating a drive. Plug it into `match-scene` and observe scene transitions. This answers: does the kernel metaphor actually work?

### 3. Pick a toy and implement it
From the three candidates:
- **The Mood DJ** — G-force sensor → spatial audio zone shift (tests sense→act loop)
- **The Negotiating Zones** — 4 passengers, 4 preferences → unified mix (tests constraint satisfaction)
- **The Scene Language** — DSL macro that compiles scene descriptions (tests language-building)

### 4. Formalize with Coalton
Once the data shapes stabilize (likely after toy #1 works), lock down the types:
- `CarFrame` as a Coalton struct
- `Scene` as a Coalton `define-type`
- `matchScene` as a typed pure function

## How to Start a New Session

```bash
sbcl --load init.lisp
```

Then in the REPL:
```lisp
(use-package :creative-os)
(in-package :creative-os)
(init-kernel)

;; Test a predicate
(creative-p (make-car-frame :mood :creative))

;; Match a scene
(match-scene (make-car-frame :speed 120 :mood :calm :environment :highway))

;; List all scenes
(list-scenes)

;; Add a scene live
(define-scene :morning-commute
  :description "Early morning city drive"
  :conditions (urban-p day-p cruising-p)
  :action (:audio-profile :lofi :bpm 75 :spatial-focus :driver))
```

## Reference

The architectural patterns come from `~/Desktop/common-lisp-breaking-research`:
- `physics-frame` → `car-frame`
- `define-move` → `define-scene`
- `hand-plant-p` / `spinning-p` → `urban-p` / `creative-p`
- Serial ASDF + structs + init.lisp + research template

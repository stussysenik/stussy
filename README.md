# Stussy — Creative OS Orchestrator

Creative AI-Vehicle Stack. Common Lisp spatial entertainment kernel for NVIDIA Thor vehicles. The car as a "Creative Brain" over Czech mechatronic precision.

## Quick Start

```bash
sbcl --load init.lisp
```

Then in the REPL:
```lisp
(use-package :creative-os)
(in-package :creative-os)
(init-kernel)

;; Test the Mood DJ
(mood-dj (make-car-frame :g-force-vector #(0.8 0.1 0.0)))
;; => :REAR-LEFT

;; List scenes
(list-scenes)
;; => (:FOREST-UNWIND :URBAN-RUSH :NIGHT-CRUISE)

;; Match a scene
(match-scene (make-car-frame :speed 50 :mood :creative :environment :urban))
;; => #S(SCENE :NAME :URBAN-RUSH ...)
```

## What's Built

| Component | Description |
|-----------|-------------|
| `car-frame` | Canonical snapshot struct — speed, location, mood, environment, g-force, timestamp |
| 12 composable predicates | `urban-p`, `creative-p`, `g-force-threshold-p`, `in-straight-line-p`, etc. |
| Scene registry | `define-scene` macro + `match-scene` engine — 3 built-in scenes |
| **Toy 1: The Mood DJ** | G-force sensor → spatial audio zone shift (`src/toys/mood-dj.lisp`) |
| Spatial focus router | 8 zone routing tables for audio distribution |

## Architecture

```
sensors → car-frame → predicates → match-scene → action
                ↑                           ↓
            compute once            audio / lights / haptics
            read everywhere
```

## Run Tests

```bash
sbcl --load init.lisp --eval '(progn (creative-os:init-kernel) (load "tests/test-mood-dj.lisp") (creative-os::run-tests))' --quit
```

## Project Structure

```
src/
  package.lisp          :creative-os package (:co nickname)
  kernel.lisp           Car-frame + predicates + scene registry
  toys/
    mood-dj.lisp         Toy #1: The Mood DJ
tests/
  test-mood-dj.lisp      26 tests, all passing
openspec/
  specs/                 Full data sheets for every component
  AGENTS.md              Agent workflow instructions
  project.md             Session entry point
docs/adr/                Architecture Decision Records
```

## Dependencies

- SBCL
- Quicklisp (alexandria, serapeum)

## Metaphor

Current implementation leans **kernel** (sense → match → act). Composable predicates form the vocabulary. The car-frame is the single source of truth.

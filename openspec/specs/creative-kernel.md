# Spec: Creative Kernel v0.1

Status: **in-progress** (kernel scaffold built, metaphor not chosen, no toy)

## The Two Questions (Current Answers)

### Q1: Metaphor

The current implementation leans toward **kernel** (sense → match → act loop).
But the architecture was intentionally designed to not commit. The composable
predicate vocabulary and car-frame snapshot work equally well with:

- **Kernel**: `match-scene` is the dispatcher. Conditions are AND-ed predicates.
- **Grammar**: Scenes are production rules. Predicates are non-terminals.
- **Inference Engine**: Car-frame is the fact base. Scenes are forward-chaining rules.
- **Signal Graph**: Car-frame is the signal bundle. Predicates are signal combinators.

The metaphor will be chosen when a concrete toy forces a shape to emerge.

### Q2: Toy

None built yet. Three candidates documented in `toy-candidates.md`.

## What's Implemented (v0.1)

```
creative-os/
├── creative-os.asd          ASDF system, serial, depends on alexandria+serapeum
├── init.lisp                One-shot loader (sbcl --load init.lisp)
├── kernel.lisp              Car-frame + 10 predicates + define-scene + match-scene
├── src/package.lisp         :creative-os with :co nickname
├── research/template.lisp   Daily journal scaffold
├── CONTEXT.md               Domain stance + creation rules
└── openspec/                Specs + ADR + project.md
```

### Car-Frame

```lisp
(car-frame-p obj)            Type predicate
(make-car-frame &key ...)    Constructor with defaults
(compute-car-frame)          Placeholder sensor bridge
```

### Composable Predicates (10 total)

```
Environment      Mood             Speed            Time
urban-p          stressed-p       speeding-p       night-p
rural-p          creative-p       stopped-p        day-p
highway-p        calm-p           cruising-p
```

### Scene Registry

```lisp
(define-scene :name ...)      Macro — defines + registers
(find-scene :name)            Hash-table lookup
(list-scenes)                 All registered scene names
(match-scene frame)           Returns first matching scene (or NIL)
```

### Built-in Scenes

| Scene | Conditions | Action |
|-------|-----------|--------|
| `:night-cruise` | highway + night + calm | ambient / 85 BPM / rear-seats / neon-blue |
| `:urban-rush` | urban + cruising + creative | energetic / 128 BPM / driver / warm-amber |
| `:forest-unwind` | rural + stressed | narrative / 60 BPM / all / forest-green |

## What's NOT Implemented

- [ ] Test suite (`tests/test-kernel.lisp`)
- [ ] Simulation loop (mock car-frame stream over time)
- [ ] Coalton types (deferred per ADR-002)
- [ ] Spatial audio routing (zone output mapping)
- [ ] HMI/visual output layer
- [ ] G-force sensor integration
- [ ] Real mood detection (voice analysis)
- [ ] Real environment classifier (GPS + maps)

## Next Steps (Priority Order)

1. **Write tests** — at minimum test each predicate and `match-scene`
2. **Build a simulation loop** — stream car-frames and observe scene transitions
3. **Pick a toy** — implement one of the three candidates end-to-end
4. **Record the metaphor choice** — after the toy works, which metaphor emerged?
5. **Introduce Coalton** — after metaphor solidifies, add type safety

## References

- ADR-001: Project Scaffold (serial ASDF, structs, car-frame, predicates, define-scene)
- ADR-002: No Coalton Yet (deferred until metaphor solidifies)
- `../toy-candidates.md` — detailed breakdown of three toy candidates

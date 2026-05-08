# ADR-001: Project Scaffold — Serial ASDF, Structs, and Canonical Frame

Date: 2026-05-08
Status: accepted

## Context

We are building a Creative OS kernel in Common Lisp. We need a project structure
that supports REPL-driven development, live extensibility, and clear data flow.

## Decisions

### 1. Serial ASDF Loading

We use `:serial t` in our ASDF system definition with strict dependency order:
`package.lisp` → `kernel.lisp`.

**Why**: Serial loading enforces that each file can depend on everything before it
without circularities. This matches the pattern from `breakdance-core` where 10
source files load in a strict chain (anatomy → physics → moves → grammar → ...).
It eliminates the need for explicit dependency management.

**Rejected**: Parallel component loading. Adds complexity without benefit at this
scale. If we reach 20+ files, we can introduce `:depends-on` per-component.

### 2. Structs Over Classes

All domain objects use `defstruct` (not `defclass`), with the pattern:
- Internal constructor `make-X%` (raw allocation)
- Public constructor `make-X` (with defaults)
- Predicate `X-p`

**Why**: Structs are faster to allocate, have auto-generated readers, and are
"data-oriented" — they don't carry behavior. This matches the breaking-research
approach and keeps the kernel inspectable (REPL-friendly). We're not using CLOS
metaclasses at this layer; when we need the MOP, we can introduce classes later.

**Rejected**: CLOS classes. Too heavy for the kernel layer. Introduces generic
function dispatch overhead for operations that don't need it.

### 3. Car-Frame as Canonical Snapshot

All sensor data, mood inference, and environment classification are bundled into
a single `car-frame` struct. Every downstream function (predicates, scene matcher,
spatial router) reads from this struct — never from raw sensor channels directly.

**Why**: This is the `physics-frame` pattern from breaking-research. Compute once,
read everywhere. It decouples the sensor layer from the reasoning layer: the
sensor code can change how it populates a car-frame, but nothing downstream
changes because the interface (the struct shape) stays the same.

**Rejected**: Functions that take individual parameters (`(speeding-p speed)`
instead of `(speeding-p frame)`). This scatters the interface across multiple
function signatures. When a new sensor is added, every function must update its
parameter list. With a frame, only the frame struct and its constructor change.

### 4. Composable Predicates as Vocabulary

Mood, environment, and speed checks are implemented as small boolean functions
(`urban-p`, `creative-p`, `speeding-p`, `cruising-p`) that take a `car-frame`
and return `T` or `NIL`. They are composed with `AND`, `OR`, and `NOT`.

**Why**: This is the vocabulary approach from breaking-research (`hand-plant-p`,
`spinning-p`, `legs-above-head-p`). It's more expressive than a type hierarchy
and more composable than monolithic classification functions. New predicates
can be added without changing existing ones. The scene matching engine just
needs a list of predicate symbols — it doesn't care about their internals.

**Rejected**: A mood/environment type hierarchy with method dispatch. Too rigid.
The composable predicate approach lets us express conditions like
`(and (urban-p frame) (not (speeding-p frame)))` without defining a new class
for each intersection.

### 5. Define-and-Register Pattern

Scenes are defined via the `define-scene` macro, which creates a `scene` struct
and registers it in the `*scene-registry*` hash-table in one step.

**Why**: This is the `define-move` pattern from breaking-research. It enables
live REPL experimentation — a new scene can be defined without restarting the
system. The registry is the single source of truth for "what scenes exist."
The macro provides syntactic sugar while the hash-table provides runtime
extensibility.

**Rejected**: A hardcoded list of scenes in source code. Not extensible at
runtime. Also rejected: a CLOS-based scene hierarchy with metaclasses. Too
much machinery for a registry that's essentially a key-value store.

### 6. Package Nickname :co

The package `:creative-os` gets the nickname `:co`. This allows REPL interaction
with `co:urban-p`, `co:car-frame`, etc. Two-letter nickname matches the `:bd`
pattern from breaking-research.

## Consequences

- The kernel is REPL-explorable without restart
- New scenes can be added live via `define-scene`
- New predicates can be added by defining a new function
- The car-frame interface is the contract between sensors and logic
- Serial ASDF means order matters — new files go at the end of the component list

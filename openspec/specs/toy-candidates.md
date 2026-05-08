# Spec: Toy Candidates

Status: **proposed** (none implemented)

Three concrete toys that force the metaphor to reveal itself through practice.

---

## Toy 1: The Mood DJ

**What**: G-force sensor threshold → spatial audio shifts to a different passenger zone.

**Why this tests**: The sense → act loop. Minimal state. Clear success/failure.

**Scenario**:
```
1. Car takes a hard left turn (G-force > threshold)
2. System detects the lateral force
3. Audio focus shifts from driver-only to rear-left passenger
4. After 3 seconds of straight-line driving, audio returns to driver-zone
```

**Required predicates** (not yet built):
- `g-force-threshold-p` — did G-force cross a threshold in a direction?
- `in-straight-line-p` — is the car driving straight?

**Required actions** (not yet built):
- `set-spatial-focus` — route audio to specified zone(s)

**Acceptance criteria**:
- [ ] Mock sensor stream produces G-force events
- [ ] System detects threshold crossing and emits zone-change action
- [ ] System returns to default zone after timeout
- [ ] REPL-testable: `(mood-dj (make-car-frame :g-force-vector #(0.8 0.1)))` → `:zone-left`

**File**: `src/toys/mood-dj.lisp`
**Lines target**: < 80

---

## Toy 2: The Negotiating Zones

**What**: Four passengers each have a preferred volume. System unifies preferences into a compromise spatial mix.

**Why this tests**: Constraint satisfaction / unification. Multiple inputs, one output.

**Scenario**:
```
1. Four passengers set their volume preferences: (10, 3, 7, 5) on scale 1-10
2. System computes a compromise: (8, 4, 6, 5)
3. No passenger is >2 away from preference and total power fits the amplifier
4. Front seats are weighted higher (driver safety)
```

**Required predicates** (not yet built):
- `zone-occupied-p` — is a passenger in this zone?
- `volume-ok-p` — is a volume within speaker limits?

**Required actions** (not yet built):
- `negotiate-zones` — take preference list, return compromise list

**Acceptance criteria**:
- [ ] Four arbitrary preferences → valid compromise
- [ ] No zone deviates >2 from preference
- [ ] Total power ≤ amplifier limit
- [ ] Driver zone gets priority weight
- [ ] REPL-testable: `(negotiate-zones '(10 3 7 5))` → `(8 4 6 5)`

**File**: `src/toys/negotiating-zones.lisp`
**Lines target**: < 100

---

## Toy 3: The Scene Language

**What**: A designer writes `(night-cruise :bpm 85 :palette "neon")` and it compiles to audio + lighting + seat vibration settings.

**Why this tests**: DSL/macro compilation. Tests whether we can build a creative-description language.

**Scenario**:
```
1. Designer defines a scene: (defscene night-cruise (:bpm 85 :palette "neon-blue" :zone :rear))
2. System compiles this to the scene registry (same as define-scene now)
3. But with additional macro magic: auto-validated fields, defaults, inheritance
4. Scenes can reference other scenes: (defscene neon-cruise (:extends night-cruise :bpm 95))
```

**Things to test**:
- Can a non-programmer write scenes in this language?
- Does the macro catch invalid configurations at compile time?
- Can scenes compose/inherit?

**Acceptance criteria**:
- [ ] `defscene` macro validates required fields at compile time
- [ ] `:extends` keyword enables scene inheritance
- [ ] Compilation produces the same scene struct as `define-scene`
- [ ] Better error messages than `define-scene`
- [ ] REPL-testable: `(defscene test-scene (:bpm 120))` should error (missing required fields)

**File**: `src/toys/scene-language.lisp`
**Lines target**: < 100

---

## Recommendation

Start with **Toy 1 (The Mood DJ)**. It's the simplest, tests the core loop, and requires building only two new predicates and one action. It directly validates whether the kernel metaphor works for sense → act.

Toy 2 should come second — it tests a different metaphor (unification/constraint satisfaction).

Toy 3 should come last — it tests DSL/macro construction, which is the most ambitious and depends on the data model being stable.

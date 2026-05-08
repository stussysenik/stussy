# Spec: Composable Predicate Catalog

Status: **spec** (10 implemented, 8 planned)

## Purpose

Predicates are the vocabulary of the kernel. Each is a pure boolean function
`(pred frame) → T/NIL`. They encode the conditions that scenes match against.
New predicates can be added without changing any existing code.

## Contract

Every predicate MUST:
1. Accept exactly one argument: a `car-frame` struct
2. Return `T` or `NIL` (never signal an error, never return other values)
3. Be side-effect free (pure function)
4. Have a kebab-case name ending in `-p` (Lisp predicate convention)
5. Declare the argument type: `(declare (type car-frame frame))`

## Implemented Predicates (10)

### Environment Predicates

#### urban-p
```
Signature: (urban-p frame) → boolean
Condition: (car-frame-environment frame) eq :urban
Edge cases: Returns NIL for :unknown, :rural, :highway, or any other value
```

#### rural-p
```
Signature: (rural-p frame) → boolean
Condition: (car-frame-environment frame) eq :rural
Edge cases: Returns NIL for :unknown, :urban, :highway
```

#### highway-p
```
Signature: (highway-p frame) → boolean
Condition: (car-frame-environment frame) eq :highway
Edge cases: Returns NIL for :unknown, :urban, :rural
```

### Mood Predicates

#### calm-p
```
Signature: (calm-p frame) → boolean
Condition: (car-frame-mood frame) eq :calm
Edge cases: Returns NIL for :unknown. Placeholder always returns T in current stub.
```

#### creative-p
```
Signature: (creative-p frame) → boolean
Condition: (car-frame-mood frame) eq :creative
Edge cases: Returns NIL for :unknown.
```

#### stressed-p
```
Signature: (stressed-p frame) → boolean
Condition: (car-frame-mood frame) eq :stressed
Edge cases: Returns NIL for :unknown.
```

### Speed Predicates

#### speeding-p
```
Signature: (speeding-p frame &key (threshold 100)) → boolean
Condition: (car-frame-speed frame) > threshold
Parameters: threshold (integer, default 100 km/h)
Edge cases: Returns NIL when speed = -1 (sensor timeout) because -1 > threshold is NIL
```

#### stopped-p
```
Signature: (stopped-p frame &key (threshold 5)) → boolean
Condition: (car-frame-speed frame) < threshold
Parameters: threshold (integer, default 5 km/h)
Edge cases: Returns T when speed = -1 (timeout treated as "not moving" — safe default)
```

#### cruising-p
```
Signature: (cruising-p frame &key (min 40) (max 90)) → boolean
Condition: min ≤ speed ≤ max
Parameters: min (integer, default 40), max (integer, default 90)
Edge cases: Returns NIL when speed = -1 (outside range)
```

### Time Predicates

#### night-p
```
Signature: (night-p frame) → boolean
Condition: (currently hardcoded NIL — stub)
Edge cases: Requires time-of-day field in car-frame (NOT YET IMPLEMENTED)
```

#### day-p
```
Signature: (day-p frame) → boolean
Condition: (currently hardcoded T — stub)
Edge cases: Requires time-of-day field in car-frame (NOT YET IMPLEMENTED)
```

## Planned Predicates (8)

### Motion Predicates

#### g-force-threshold-p
```
Signature: (g-force-threshold-p frame &key (threshold 0.5) (axis :x)) → boolean
Condition: |g-force-vector[axis]| > threshold
Required: g-force-vector field in car-frame (PLANNED)
Use case: Toy #1 (Mood DJ) — detect hard turns
```

#### g-force-direction-p
```
Signature: (g-force-direction-p frame direction) → boolean
Condition: g-force-vector in specified direction > 0.3G
Directions: :left, :right, :forward, :backward, :up, :down
Required: g-force-vector field
```

#### in-straight-line-p
```
Signature: (in-straight-line-p frame &key (steering-tolerance 5.0)) → boolean
Condition: steering angle within tolerance of center
Required: steering-angle field in car-frame (PLANNED)
```

### Occupancy Predicates

#### zone-occupied-p
```
Signature: (zone-occupied-p frame zone) → boolean
Condition: passenger-presence[zone] = T
Zones: 0 (driver), 1 (front passenger), 2 (rear-left), 3 (rear-right)
Required: passenger-presence field in car-frame (PLANNED)
Use case: Toy #2 (Negotiating Zones)
```

#### solo-driver-p
```
Signature: (solo-driver-p frame) → boolean
Condition: Only zone 0 occupied
Required: passenger-presence field
```

#### full-cabin-p
```
Signature: (full-cabin-p frame) → boolean
Condition: All 4 zones occupied
Required: passenger-presence field
```

### Time Predicates (real implementations)

#### night-p (real)
```
Signature: (night-p frame) → boolean
Condition: time-of-day eq :night or :dusk threshold passed
Required: time-of-day field in car-frame (PLANNED)
```

#### dawn-dusk-p
```
Signature: (dawn-dusk-p frame) → boolean
Condition: time-of-day in (:dawn :dusk)
Required: time-of-day field
Use case: Transition-appropriate lighting (warm tones at golden hour)
```

## Composition Examples

```lisp
;; Urban rush hour: city + moving slowly + stressed
(and (urban-p frame) (cruising-p frame :max 40) (stressed-p frame))

;; Weekend getaway: highway + fast + creative + alone
(and (highway-p frame) (speeding-p frame :threshold 110) (creative-p frame) (solo-driver-p frame))

;; Hard turn while calm: trigger Mood DJ (Toy #1)
(and (calm-p frame) (g-force-threshold-p frame :threshold 0.6 :axis :x))

;; Night parking lot: stopped + rural + night + creative
(and (stopped-p frame) (rural-p frame) (night-p frame) (creative-p frame))

;; Family trip: all occupied + highway + cruising + calm
(and (full-cabin-p frame) (highway-p frame) (cruising-p frame) (calm-p frame))
```

## Testing Strategy

Each predicate needs 3 tests:
1. **Positive case**: Input that should return T
2. **Negative case**: Input that should return NIL
3. **Edge case**: Boundary, unknown, or zero value

```lisp
;; Example for speeding-p
(test speeding-p-positive
  (is (speeding-p (make-car-frame :speed 120))))

(test speeding-p-negative
  (is (not (speeding-p (make-car-frame :speed 80)))))

(test speeding-p-boundary
  (is (speeding-p (make-car-frame :speed 101) :threshold 100))
  (is (not (speeding-p (make-car-frame :speed 100) :threshold 100))))
```

## Performance

Each predicate is O(1) — a single struct accessor + comparison. Target: < 1μs per call.
With 100 scenes × 4 conditions = 400 predicate calls per tick = < 400μs total.

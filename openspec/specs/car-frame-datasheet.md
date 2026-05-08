# Spec: Car-Frame — Complete Data Sheet

Status: **spec** (documenting current + planned fields)

## Purpose

The `car-frame` is the **single source of truth** for one tick of vehicle state.
Every component in the pipeline reads from this struct. No component reads raw
sensors directly. The sensor bridge's ONLY job is to populate a car-frame.

## Struct Definition

```lisp
(defstruct (car-frame
             (:constructor make-car-frame%)
             (:predicate car-frame-p))
  ;; -- CURRENTLY IMPLEMENTED --
  (speed       0   :type integer :read-only t)
  (location    ""  :type string  :read-only t)
  (mood        nil :type symbol  :read-only t)
  (environment nil :type symbol  :read-only t)
  (timestamp   0   :type integer :read-only t)
  ;; -- PLANNED --
  (g-force-vector   #(0.0 0.0 0.0) :type (simple-array single-float (3)) :read-only t)
  (time-of-day      :day            :type symbol   :read-only t)
  (passenger-presence #(t nil nil nil) :type (simple-array boolean (4)) :read-only t)
  (cabin-temperature 22.0           :type single-float :read-only t)
  (audio-playing    nil             :type symbol   :read-only t)
  (tick-id          0               :type integer  :read-only t))
```

## Field Dictionary

### speed (integer)
| Property | Value |
|----------|-------|
| **Source** | CAN bus frame ID 0x100 |
| **Unit** | km/h |
| **Range** | 0–350 (NVIDIA Thor safety loop confirms bounds) |
| **Resolution** | 1 km/h |
| **Update rate** | 10–100 Hz (CAN bus loop) |
| **Invalid value** | -1 (sensor timeout, treated as `:unknown`) |
| **Consumers** | `speeding-p`, `stopped-p`, `cruising-p`, `g-force-threshold-p` (derived), scene conditions |
| **Safety critical** | Yes — used in HMI warnings, audio ducking |

### location (string)
| Property | Value |
|----------|-------|
| **Source** | GPS NMEA sentence + reverse geocoding |
| **Unit** | Freeform text ("urban-prague", "highway-d1-km45", "rural-bohemia") |
| **Range** | Any string, but consumed as substring match |
| **Update rate** | 1 Hz (GPS fix rate) |
| **Invalid value** | "" (empty string, treated as no location) |
| **Consumers** | `urban-p`, `rural-p`, `highway-p` |
| **Note** | This is the WEAKEST field. Classification relies on `search` for substrings. A future ADR should replace this with a proper location type. |

### mood (symbol)
| Property | Value |
|----------|-------|
| **Source** | Microphone array + cabin camera → MM classifier |
| **Enum** | `:calm`, `:creative`, `:stressed`, `:unknown` |
| **Update rate** | 2–5 Hz (model inference rate) |
| **Invalid value** | `:unknown` (model not loaded, sensor down) |
| **Consumers** | `calm-p`, `creative-p`, `stressed-p` |
| **Safety critical** | No — but stress detection gates calming interventions |
| **Note** | Placeholder returns `:calm` always. Real implementation requires a trained model. |

### environment (symbol)
| Property | Value |
|----------|-------|
| **Source** | GPS classification + camera scene understanding + speed |
| **Enum** | `:urban`, `:rural`, `:highway`, `:parked`, `:unknown` |
| **Update rate** | 1–5 Hz |
| **Invalid value** | `:unknown` |
| **Consumers** | `urban-p`, `rural-p`, `highway-p` |
| **Note** | Current implementation uses naive string matching on location. Real implementation needs proper classifier. |

### timestamp (integer)
| Property | Value |
|----------|-------|
| **Source** | `get-universal-time` |
| **Unit** | Unix epoch seconds |
| **Range** | Positive integer |
| **Update rate** | Every tick |
| **Consumers** | Logging, time-window predicates, scene duration tracking |
| **Note** | Use for deduplication and sequencing. Not high-precision (second resolution). Add `tick-id` for sub-second ordering. |

### g-force-vector (vector, PLANNED)
| Property | Value |
|----------|-------|
| **Source** | IMU (accelerometer + gyroscope) |
| **Unit** | G-force (1.0 = 9.81 m/s²) |
| **Components** | X (lateral, +right), Y (longitudinal, +forward), Z (vertical, +up) |
| **Range** | -5.0 to 5.0 G (normal driving ±2G, extreme ±5G) |
| **Update rate** | 100–400 Hz (IMU loop, downsampled to car-frame rate) |
| **Consumers** | `g-force-threshold-p`, `g-force-direction-p`, Mood DJ toy |
| **Note** | NOT IMPLEMENTED. Required for Toy #1 (Mood DJ). |

### time-of-day (symbol, PLANNED)
| Property | Value |
|----------|-------|
| **Source** | System clock + GPS UTC → local time + sunset/sunrise lookup |
| **Enum** | `:day`, `:night`, `:dawn`, `:dusk` |
| **Update rate** | 0.1 Hz (the sun moves slowly) |
| **Consumers** | `night-p`, `day-p`, scene conditions (lighting profiles) |
| **Note** | NOT IMPLEMENTED. Current `night-p`/`day-p` return hardcoded values. |

### passenger-presence (vector of boolean, PLANNED)
| Property | Value |
|----------|-------|
| **Source** | Cabin camera (4-zone person detection) + seat pressure sensors |
| **Components** | Index 0 = driver, 1 = front passenger, 2 = rear-left, 3 = rear-right |
| **Update rate** | 5–10 Hz |
| **Consumers** | `zone-occupied-p`, Negotiating Zones toy |
| **Note** | NOT IMPLEMENTED. Driver always present. |

### cabin-temperature (float, PLANNED)
| Property | Value |
|----------|-------|
| **Source** | Cabin temperature sensors (4 zones) |
| **Unit** | Celsius |
| **Range** | -20.0 to 50.0 |
| **Update rate** | 1–2 Hz |
| **Consumers** | Comfort scene conditions, HVAC integration |
| **Note** | NOT IMPLEMENTED. Optional for comfort-focused scenes. |

### audio-playing (symbol, PLANNED)
| Property | Value |
|----------|-------|
| **Source** | Audio DSP status register |
| **Enum** | `:music`, `:narration`, `:ambient`, `:silence`, `:unknown` |
| **Update rate** | 1 Hz |
| **Consumers** | Scene transition logic (don't interrupt narration for music) |
| **Note** | NOT IMPLEMENTED. Required for graceful transitions. |

### tick-id (integer, PLANNED)
| Property | Value |
|----------|-------|
| **Source** | Kernel loop counter |
| **Unit** | Monotonically increasing |
| **Range** | 0 → wraps at fixnum max |
| **Update rate** | Every tick |
| **Consumers** | Deduplication, sequencing, logging |
| **Note** | NOT IMPLEMENTED. Add with simulation loop. |

## Constructor Contract

```lisp
;; Internal — raw allocation, no defaults
(make-car-frame% :speed 60 :location "urban" :mood :calm :environment :urban :timestamp 0)

;; Public — with defaults for all fields
(make-car-frame &key (speed 0) (location "") (mood :calm) (environment :urban) (timestamp 0))

;; Sensor bridge — the ONLY function that calls make-car-frame in production
(compute-car-frame) → car-frame
```

## Invariants

1. **Immutability**: All slots are `:read-only t`. Once constructed, a car-frame is a frozen snapshot. To represent a new tick, create a new car-frame.

2. **Completeness**: Every sensor-derived field must have a value. Use `:unknown` symbol or sentinel (-1, "") for unavailable data. Never use NIL for typed fields.

3. **Single writer**: Only `compute-car-frame` (or sensor bridge equivalent) creates car-frames. No other function calls `make-car-frame%` or `make-car-frame` in production code (tests may).

4. **Type honesty**: Fields use CL types for documentation (`:type integer`). These are not enforced by SBCL without `(declare (optimize (safety 3)))`. The type annotations serve as documentation and for future Coalton migration.

## Future: Coalton Migration

When Coalton is introduced (per ADR-002 revisit), `car-frame` becomes:

```lisp
(coalton-typed
  (define-type Environment Urban Rural Highway Parked Unknown)
  (define-type Mood Calm Creative Stressed Unknown)
  (define-type TimeOfDay Day Night Dawn Dusk)

  (define-struct CarFrame
    (speed             Integer)
    (location          String)
    (mood              Mood)
    (environment       Environment)
    (timestamp         Integer)
    (g-force-vector    (Vector3 Double-Float))
    (time-of-day       TimeOfDay)
    (passenger-presence (Vector4 Boolean))
    (tick-id           Integer)))
```

This provides compile-time exhaustiveness checking on match expressions.

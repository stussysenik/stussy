# Spec: Scene Engine — Complete Data Sheet

Status: **spec** (documenting current + planned)

## Purpose

The scene engine maps car-frame snapshots to creative actions. It is the
**decision layer** of the pipeline: given a state, what should the car do?

## Architecture

```
car-frame
    │
    ▼
match-scene(frame)
    │
    │  for each scene in *scene-registry*:
    │    if ALL scene.conditions hold for frame:
    │      return scene
    │
    ▼
scene (or NIL)
    │
    ▼
execute-scene(scene)    ← not yet built
    │
    ├──▶ Audio DSP
    ├──▶ Lighting controller
    ├──▶ Haptic actuators
    └──▶ HMI displays
```

## Scene Struct

```lisp
(defstruct (scene
             (:constructor make-scene%)
             (:predicate scene-p))
  (name        nil :type symbol :read-only t)   ;; e.g., :night-cruise
  (description ""  :type string :read-only t)   ;; Human-readable summary
  (conditions  nil :type list   :read-only t)   ;; List of predicate symbols
  (action      nil :type list   :read-only t))  ;; Property list of action parameters
```

### Field Details

#### name (symbol)
| Property | Value |
|----------|-------|
| **Type** | Keyword symbol |
| **Uniqueness** | Must be unique in `*scene-registry*` (enforced by hash-table) |
| **Naming convention** | `:kebab-case`, describes the scene mood/environment |
| **Example** | `:night-cruise`, `:urban-rush`, `:forest-unwind` |
| **Used as** | Hash-table key, logging identifier |

#### description (string)
| Property | Value |
|----------|-------|
| **Type** | Freeform string |
| **Purpose** | Human documentation, debug output |
| **Example** | `"Late night highway drive — ambient neon palette, rear-seat focus."` |

#### conditions (list of symbols)
| Property | Value |
|----------|-------|
| **Type** | List of predicate function names (symbols) |
| **Protocol** | Each symbol must name a function of 1 argument (car-frame) returning boolean |
| **Composition** | ALL conditions must return T for the scene to match (implicit AND) |
| **Empty list** | Always matches (firehose — use with caution) |
| **Performance** | O(n) where n = number of conditions (short-circuit on first NIL) |
| **Example** | `(highway-p night-p calm-p)` |

#### action (property list)
| Property | Value |
|----------|-------|
| **Type** | Plist of keyword/value pairs |
| **Required keys** | None defined yet (all optional currently) |
| **Convention keys** | `:audio-profile`, `:bpm`, `:spatial-focus`, `:lighting-palette`, `:haptic-pattern`, `:display-template` |
| **Extensibility** | Any key can be added — the action pipeline interprets what it knows, ignores the rest |
| **Example** | `(:audio-profile :ambient :bpm 85 :spatial-focus :rear :lighting-palette "neon-blue")` |

## Scene Registry

```lisp
(defparameter *scene-registry*
  (make-hash-table :test 'eq :size 16))
```

| Property | Value |
|----------|-------|
| **Key type** | Symbol (the scene name) |
| **Value type** | Scene struct |
| **Test** | `eq` (symbol identity) |
| **Initial size** | 16 (grows automatically) |
| **Thread safety** | NOT thread safe (single-threaded REPL/kernel) |
| **Persistence** | In-memory only. Survives REPL session, lost on restart. |

## Scene Lifecycle

### 1. Definition (compile/load time)
```lisp
(define-scene :night-cruise
  :description "Late night highway drive"
  :conditions (highway-p night-p calm-p)
  :action (:audio-profile :ambient :bpm 85 :spatial-focus :rear))
```

The `define-scene` macro expands to:
```lisp
(progn
  (let ((s (make-scene :name :night-cruise
                       :description "Late night highway drive"
                       :conditions '(highway-p night-p calm-p)
                       :action '(:audio-profile :ambient :bpm 85 :spatial-focus :rear))))
    (setf (gethash :night-cruise *scene-registry*) s)
    :night-cruise))
```

### 2. Registration (runtime)
Scenes can be added live without restarting:
```lisp
co> (define-scene :morning-commute
      :description "Early morning city drive"
      :conditions (urban-p day-p cruising-p)
      :action (:audio-profile :lofi :bpm 75))
:morning-commute
```

The scene is immediately available to `match-scene`.

### 3. Matching (every tick)
```lisp
(defun match-scene (frame)
  (loop :for scene :being :the :hash-values :of *scene-registry*
        :when (every (lambda (pred) (funcall pred frame))
                     (scene-conditions scene))
        :return scene))
```

**Algorithm**: Linear scan of hash-table values. Short-circuits on first match.
**Order dependency**: The FIRST scene whose conditions all hold wins. Scene priority
is effectively insertion order (due to hash-table iteration being implementation-dependent).
**No match**: Returns NIL — the previous scene continues (no change).

### 4. Execution (when scene changes)
```lisp
;; Not yet implemented
(defun execute-scene (new-scene old-scene)
  (when (not (eq (scene-name new-scene) (scene-name old-scene)))
    ;; Transition: tear down old, set up new
    (crossfade-audio (scene-action old-scene) (scene-action new-scene) :duration 2.0)
    (transition-lighting (scene-action old-scene) (scene-action new-scene) :duration 0.5)))
```

### 5. Deregistration (runtime)
```lisp
;; Not yet implemented
(defun remove-scene (name)
  (remhash name *scene-registry*))
```

## Action Key Dictionary

These are the KEYS that the action pipeline recognizes:

| Key | Type | Consumer | Description |
|-----|------|----------|-------------|
| `:audio-profile` | symbol | Audio DSP | One of `:ambient`, `:energetic`, `:narrative`, `:lofi`, `:silence` |
| `:bpm` | integer | Lighting + beat-sync | Beats per minute for rhythmic effects |
| `:spatial-focus` | symbol/list | Audio router | Zone(s) to focus audio: `:driver`, `:front-passenger`, `:rear-left`, `:rear-right`, `:rear`, `:front`, `:all` |
| `:lighting-palette` | string/plist | Lighting controller | Named palette or explicit `(:r 0 :g 50 :b 255)` |
| `:haptic-pattern` | symbol | Haptic actuators | Named vibration pattern: `:gentle-pulse`, `:beat-sync`, `:alert` |
| `:display-template` | symbol | HMI renderer | Named display layout: `:minimal`, `:equalizer`, `:map`, `:cinema` |
| `:volume` | float | Audio DSP | Master volume override (0.0–1.0) |
| `:crossfade-duration` | float | Audio DSP | Transition time in seconds |
| `:cabin-temperature` | float | HVAC | Target temperature (Celsius) |

## Built-in Scenes

### :night-cruise
```
Name:        :night-cruise
Description: "Late night highway drive — ambient neon palette, rear-seat focus."
Conditions:  (highway-p night-p calm-p)
Action:
  :audio-profile    :ambient
  :bpm              85
  :spatial-focus    :rear
  :lighting-palette "neon-blue"

Match example:
  (make-car-frame :speed 130 :location "highway-d1" :mood :calm :environment :highway)
  → matches when night-p also returns T
```

### :urban-rush
```
Name:        :urban-rush
Description: "Busy city traffic — high-energy beats, driver-zone focus."
Conditions:  (urban-p cruising-p creative-p)
Action:
  :audio-profile    :energetic
  :bpm              128
  :spatial-focus    :driver
  :lighting-palette "warm-amber"

Match example:
  (make-car-frame :speed 50 :location "urban-prague" :mood :creative :environment :urban)
  → matches (all three predicates true)
```

### :forest-unwind
```
Name:        :forest-unwind
Description: "Rural road, stressed passenger — calming narration, surround nature sounds."
Conditions:  (rural-p stressed-p)
Action:
  :audio-profile    :narrative
  :bpm              60
  :spatial-focus    :all
  :lighting-palette "forest-green"

Match example:
  (make-car-frame :speed 70 :location "rural-bohemia" :mood :stressed :environment :rural)
  → matches (both predicates true)
```

## Future: Coalton Types

```
(coalton-typed
  (define-type AudioProfile Ambient Energetic Narrative Lofi Silence)
  (define-type SpatialFocus Driver FrontPassenger RearLeft RearRight Front Rear All)
  (define-type LightingPalette (Named String) (RGB Integer Integer Integer))

  (define-struct Scene
    (name        Symbol)
    (description String)
    (conditions  (List (CarFrame -> Boolean)))
    (action      Action))

  (declare match-scene (CarFrame -> (Optional Scene)))
  (define (match-scene frame)
    (head (filter (\s -> all (\p -> p frame) (scene-conditions s))
                  (hash-values *scene-registry*)))))
```

## Performance Notes

- `match-scene` is O(s × p) where s = number of scenes, p = avg conditions per scene
- With 100 scenes × 4 conditions = 400 function calls per tick
- Each condition is an `eq` check + `> / <` or `search`
- Target: < 2ms on NVIDIA Thor for 100 scenes at 60Hz (16.7ms budget)
- Optimization path: pre-sort scenes by specificity (more conditions first), use a decision tree or Rete network if scenes > 1000

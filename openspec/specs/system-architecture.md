# Spec: System Architecture — Full Vehicle Data Flow

Status: **spec** (documenting current + planned architecture)

## Overview

The Creative OS is a **sense → match → act** pipeline running on NVIDIA Thor.
It transforms vehicle sensor data into spatial entertainment decisions.

```
┌──────────────┐    ┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│   SENSORS    │───▶│  CAR-FRAME   │───▶│    SCENE     │───▶│  ACTUATORS   │
│              │    │  (canonical  │    │   MATCHER    │    │              │
│ GPS, CAN,    │    │   snapshot)  │    │              │    │ Audio zones, │
│ mic, IMU,    │    │              │    │ predicates   │    │ lighting,    │
│ camera,      │    │ speed, loc,  │    │ → scenes     │    │ haptics,     │
│ G-force      │    │ mood, env,   │    │              │    │ HMI display  │
│              │    │ orientation  │    │              │    │              │
└──────────────┘    └──────┬───────┘    └──────┬───────┘    └──────────────┘
                           │                   │
                     COMPOSABLE             SCENE
                     PREDICATES             REGISTRY
                     (vocabulary)           (hash-table)
```

## Component Catalog

### Layer 0: Hardware (NVIDIA Thor)

| Component | Capability | Interface | Latency |
|-----------|-----------|-----------|---------|
| DRIVE AGX Orin/Thor | 2000 TOPS, 32GB RAM | CUDA, Vulkan, NvMedia | — |
| CAN bus | Vehicle dynamics | CAN-FD, 5 Mbps | <1ms |
| GPS/IMU | Position, orientation, acceleration | Serial/UART | 10ms |
| Microphone array | 4-zone voice pickup | I2S/TDM | 5ms |
| Cabin camera | Passenger presence/pose | MIPI CSI | 16ms |
| Audio DSP | 12-channel spatial output | TDM, AVB | 2ms |
| Ambient lighting | RGB per zone | CAN/LIN | 10ms |
| Haptic actuators | Per-seat vibration | CAN | 5ms |
| Display | 4-zone cabin screens | DisplayPort | 16ms |

### Layer 1: Sensor Bridge (not yet built)

| Function | Input | Output | Implementation |
|----------|-------|--------|---------------|
| `read-can-speed` | CAN frame ID 0x100 | integer (km/h) | CFFI / ROS2 bridge |
| `read-gps-location` | GPS NMEA sentence | string ("urban-prague") | CFFI / ROS2 bridge |
| `read-imu-g-force` | IMU accelerometer | vector (x y z) in G | CFFI / ROS2 bridge |
| `detect-passenger-mood` | Mic array + camera | symbol (:calm/:creative/:stressed) | MM AI model |
| `classify-environment` | GPS + camera + speed | symbol (:urban/:rural/:highway) | Rule engine |
| `read-time-of-day` | System clock | (:day/:night/:dawn/:dusk) | CL `get-universal-time` |

### Layer 2: Car-Frame (built)

Canonical struct. All downstream code reads from this, never from raw sensors.

| Field | Type | Source | Range/Enum | Consumers |
|-------|------|--------|-----------|-----------|
| `speed` | integer | CAN bus | 0-300 km/h | `speeding-p`, `stopped-p`, `cruising-p` |
| `location` | string | GPS | freeform | `urban-p`, `rural-p`, `highway-p` |
| `mood` | symbol | mic + camera | `:calm` `:creative` `:stressed` | `calm-p`, `creative-p`, `stressed-p` |
| `environment` | symbol | GPS + camera + speed | `:urban` `:rural` `:highway` | `urban-p`, `rural-p`, `highway-p` |
| `timestamp` | integer | system clock | unix epoch | logging, time-window predicates |
| `g-force-vector` | vector(3) | IMU | (-5.0, -5.0, -5.0) to (5.0, 5.0, 5.0) | `g-force-threshold-p` (planned) |
| `time-of-day` | symbol | system clock | `:day` `:night` `:dawn` `:dusk` | `night-p`, `day-p` (planned) |
| `passenger-presence` | list(4) | cabin camera | boolean per zone | `zone-occupied-p` (planned) |
| `tick-id` | integer | sensor loop | monotonically increasing | deduplication |

### Layer 3: Composable Predicates (built + planned)

Boolean functions `(X-p frame) → T/NIL`. Composable with AND/OR/NOT.

See `predicate-catalog.md` for full contracts.

### Layer 4: Scene Engine (built)

| Function | Role | Input | Output |
|----------|------|-------|--------|
| `define-scene` | Register a scene | name, conditions, action | scene symbol |
| `match-scene` | Find matching scene | car-frame | scene or NIL |
| `find-scene` | Lookup by name | symbol | scene struct |
| `list-scenes` | Enumerate all | — | list of symbols |

See `scene-engine.md` for full spec.

### Layer 5: Action Pipeline (not yet built)

After `match-scene` returns a scene, the action pipeline executes:

```
scene.action
  ├── :audio-profile   → Audio DSP routing (zones, EQ, spatial mix)
  ├── :bpm             → Beat-synced lighting controller
  ├── :spatial-focus   → Which zones get priority audio
  ├── :lighting-palette → RGB values per zone
  ├── :haptic-pattern  → Seat vibration waveform
  └── :display-template → HMI scene to render
```

| Function | Role | Input | Output |
|----------|------|-------|--------|
| `execute-scene` | Dispatch action | scene | side effects |
| `route-audio` | Set zone volumes/EQ | audio-profile, spatial-focus | DSP command |
| `set-lighting` | Update cabin RGB | lighting-palette | CAN/LIN frames |
| `set-haptics` | Trigger vibrations | haptic-pattern, zone | CAN frames |
| `render-hmi` | Update displays | display-template | framebuffer |

### Layer 6: Spatial Zones (defined)

The cabin is divided into 4 passenger zones:

| Zone ID | Name | Seats | Audio channels | Light segments | Haptic actuators |
|---------|------|-------|---------------|----------------|-----------------|
| 0 | Driver | Front-left | Ch 0-2 (LCR) | Door, dash, footwell | Seat base, back |
| 1 | Front passenger | Front-right | Ch 3-5 (LCR) | Door, dash, footwell | Seat base, back |
| 2 | Rear-left | Rear-left | Ch 6-7 (LR) | Door, roof | Seat base |
| 3 | Rear-right | Rear-right | Ch 8-9 (LR) | Door, roof | Seat base |
| — | All | Entire cabin | Ch 0-9 | All segments | All actuators |

### Data Flow: One Tick

```
tick N:
  1. Sensor bridge reads CAN, GPS, IMU, mic, camera → raw data
  2. compute-car-frame() bundles all raw data into one car-frame struct
  3. match-scene(frame) walks *scene-registry*, ANDs each scene's conditions
  4. First matching scene is selected (or NIL = no scene)
  5. If scene changed from tick N-1:
     a. execute-scene(new-scene) dispatches to audio/lighting/haptics/HMI
     b. Old scene is torn down (audio crossfade, light transition)
  6. Repeat at 10-30 Hz

tick N+1:
  ... same loop
```

### Error Handling

| Failure | Behavior |
|---------|----------|
| Sensor timeout | Car-frame field set to `:unknown` symbol |
| No scene matches | Previous scene continues (no change) |
| Scene action fails | Log error, continue with last known good state |
| Predicate signals error | Treat as NIL (conservative: don't match) |
| Registry corruption | Fall back to built-in scenes only |

### Performance Budget (NVIDIA Thor)

| Stage | Target latency | Budget |
|-------|---------------|--------|
| Sensor read | <5ms | Hardware interrupt |
| Car-frame assembly | <1ms | Struct allocation |
| Match-scene (100 scenes) | <2ms | Hash-table walk + funcall |
| Execute-scene (audio routing) | <3ms | DSP command queue |
| Execute-scene (lighting) | <2ms | CAN frame transmit |
| **Total tick** | **<15ms** | Allows 60Hz loop |

## Files Map

| Layer | File | Status |
|-------|------|--------|
| 0: Hardware | N/A | NVIDIA Thor platform |
| 1: Sensor bridge | `src/sensors.lisp` | **not built** |
| 2: Car-frame | `kernel.lisp` (lines 1-40) | built |
| 3: Predicates | `kernel.lisp` (lines 42-105) | 10 built, more planned |
| 4: Scene engine | `kernel.lisp` (lines 107-165) | built |
| 5: Action pipeline | `src/actions.lisp` | **not built** |
| 6: Spatial zones | `src/zones.lisp` | **not built** |
| Tests | `tests/` | **not built** |

## Reference Specs

- `car-frame-datasheet.md` — Complete field dictionary
- `predicate-catalog.md` — Every predicate contract
- `scene-engine.md` — Scene lifecycle and matching
- `io-interface.md` — Sensor inputs + actuator outputs
- `toy-candidates.md` — Three concrete toys to build

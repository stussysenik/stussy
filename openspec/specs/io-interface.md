# Spec: I/O Interface — Sensor Inputs & Actuator Outputs

Status: **spec** (documenting planned interfaces)

## Purpose

This spec defines every sensor input that feeds the car-frame, and every actuator
output that the action pipeline controls. It is the contract between the Creative OS
kernel and the vehicle hardware.

## Input: Sensor Sources

### CAN Bus (Vehicle Dynamics)

| Signal | CAN ID | DLC | Byte range | Type | Scale | Unit | Rate |
|--------|--------|-----|------------|------|-------|------|------|
| Vehicle speed | 0x100 | 8 | 0-1 | uint16 | 0.01 | km/h | 10 Hz |
| Engine RPM | 0x100 | 8 | 2-3 | uint16 | 0.25 | RPM | 10 Hz |
| Steering angle | 0x110 | 8 | 0-1 | int16 | 0.1 | degrees | 100 Hz |
| Brake pressure | 0x120 | 8 | 0-1 | uint16 | 0.1 | bar | 50 Hz |
| Accelerator pedal | 0x120 | 8 | 2-3 | uint16 | 0.1 | % | 50 Hz |
| Gear position | 0x130 | 4 | 0 | uint8 | 1 | enum | 10 Hz |
| Turn signal | 0x140 | 4 | 0 | uint8 | 1 | enum | 10 Hz |
| Door status | 0x200 | 8 | 0-3 | bitmask | 1 | open/closed | 1 Hz |
| Seatbelt status | 0x210 | 8 | 0-3 | bitmask | 1 | buckled/unbuckled | 1 Hz |
| Seat occupancy | 0x220 | 8 | 0-3 | 4×uint8 | 0.4 | kg | 1 Hz |
| Ambient light | 0x500 | 4 | 0-1 | uint16 | 1 | lux | 1 Hz |
| Cabin temperature | 0x510 | 8 | 0-7 | 4×int16 | 0.1 | °C | 1 Hz |

### IMU (Inertial Measurement Unit)

| Signal | Register | Type | Scale | Unit | Rate |
|--------|----------|------|-------|------|------|
| Accel X (lateral) | ACCEL_X | float32 | 1 | G | 200 Hz |
| Accel Y (longitudinal) | ACCEL_Y | float32 | 1 | G | 200 Hz |
| Accel Z (vertical) | ACCEL_Z | float32 | 1 | G | 200 Hz |
| Gyro X (roll) | GYRO_X | float32 | 1 | rad/s | 200 Hz |
| Gyro Y (pitch) | GYRO_Y | float32 | 1 | rad/s | 200 Hz |
| Gyro Z (yaw) | GYRO_Z | float32 | 1 | rad/s | 200 Hz |

### GPS

| Signal | NMEA field | Type | Unit | Rate |
|--------|-----------|------|------|------|
| Latitude | GGA.2 | float64 | degrees | 1 Hz |
| Longitude | GGA.4 | float64 | degrees | 1 Hz |
| Altitude | GGA.9 | float64 | meters | 1 Hz |
| Speed over ground | VTG.7 | float64 | km/h | 1 Hz |
| Heading | VTG.1 | float64 | degrees | 1 Hz |
| UTC time | GGA.1 | string | hhmmss.ss | 1 Hz |
| Fix quality | GGA.6 | enum | 0-8 | 1 Hz |

### Microphone Array

| Signal | Source | Format | Rate |
|--------|--------|--------|------|
| Zone 0 (driver mic) | MEMS mic × 2 | PCM 16-bit 48kHz | 48 kHz |
| Zone 1 (front passenger) | MEMS mic × 2 | PCM 16-bit 48kHz | 48 kHz |
| Zone 2 (rear left) | MEMS mic × 1 | PCM 16-bit 48kHz | 48 kHz |
| Zone 3 (rear right) | MEMS mic × 1 | PCM 16-bit 48kHz | 48 kHz |
| Cabin reference | MEMS mic × 1 | PCM 16-bit 48kHz | 48 kHz |

### Cabin Camera

| Signal | Source | Resolution | Rate |
|--------|--------|------------|------|
| Cabin RGB | 4× fisheye cameras | 1920×1080 per camera | 30 Hz |
| Driver face | ROI from fisheye | 640×480 | 30 Hz |
| Passenger poses | Skeleton detection | 17 joints × 4 bodies | 15 Hz |

## Input: Lisp Bridge API

Each sensor gets a Lisp function. These are NOT built yet — this is the target API.

```lisp
;; CAN bus
(read-can-speed) → integer (km/h), or -1 on timeout
(read-can-rpm) → integer
(read-can-steering-angle) → integer (degrees × 10)
(read-can-brake-pressure) → integer (bar × 10)
(read-can-accelerator) → integer (percent)
(read-can-gear) → symbol (:park :reverse :neutral :drive)
(read-can-turn-signal) → symbol (:off :left :right :hazard)
(read-can-door-status) → list of symbols per zone
(read-can-seatbelt) → list of booleans
(read-can-seat-occupancy) → list of floats (kg)
(read-can-ambient-light) → integer (lux)
(read-can-cabin-temperature) → list of 4 floats (°C)

;; IMU
(read-imu-accel) → vector of 3 floats (G)
(read-imu-gyro) → vector of 3 floats (rad/s)

;; GPS
(read-gps-position) → (list lat lon alt) all floats
(read-gps-speed) → float (km/h)
(read-gps-heading) → float (degrees)
(read-gps-time) → integer (unix)

;; Microphone
(read-mic-level zone) → float (0.0–1.0, RMS amplitude)
(read-mic-mood zone) → symbol (mood classifier output)

;; Camera
(read-camera-occupancy) → list of 4 booleans
(read-camera-pose zone) → list of joint positions (for future spatial interaction)
```

## Output: Actuator Targets

### Audio DSP (12 channels)

| Zone | Channels | Type | Description |
|------|----------|------|-------------|
| Driver | 0-L, 1-C, 2-R | Full range | Front left door, center dash, right door |
| Front passenger | 3-L, 4-C, 5-R | Full range | Right door, center dash, far right |
| Rear left | 6-L, 7-R | Full range | Rear left door |
| Rear right | 8-L, 9-R | Full range | Rear right door |
| Subwoofer | 10-mono | 20-200 Hz | Under-seat or trunk |
| Cabin overhead | 11-mono | 200-8000 Hz | Center roof for narration focus |

**Audio Profile → DSP Preset:**

| Profile | EQ curve | Spatial mode | Crossfade | Description |
|---------|----------|-------------|-----------|-------------|
| `:ambient` | Flat + slight bass boost | Wide stereo, slow panning | 3.0s | Atmospheric, non-distracting |
| `:energetic` | V-curve (boosted lows/highs) | Narrow front, beat-synced | 0.5s | High energy, rhythmic |
| `:narrative` | Mid-boost (500-4000 Hz) | Mono center overhead | 2.0s | Clear speech, focused |
| `:lofi` | Low-pass 8kHz + tape warp | Stereo with slight wobble | 2.0s | Relaxed, warm |
| `:silence` | Mute all | — | 1.0s | No audio |

**Spatial Focus → Zone routing:**

| Focus | Zone 0 | Zone 1 | Zone 2 | Zone 3 | Overhead | Sub |
|-------|--------|--------|--------|--------|----------|-----|
| `:driver` | 100% | 30% | 20% | 20% | 50% | 100% |
| `:front-passenger` | 30% | 100% | 20% | 20% | 50% | 100% |
| `:rear` | 20% | 20% | 80% | 80% | 30% | 80% |
| `:rear-left` | 20% | 20% | 100% | 30% | 30% | 80% |
| `:rear-right` | 20% | 20% | 30% | 100% | 30% | 80% |
| `:all` | 80% | 80% | 80% | 80% | 80% | 100% |
| `:front` | 90% | 90% | 30% | 30% | 60% | 100% |

### Ambient Lighting (RGB per zone)

| Zone | Segments | Control |
|------|----------|---------|
| Driver | Door panel, dash strip, footwell | CAN ID 0x600, bytes per segment |
| Front passenger | Door panel, dash strip, footwell | CAN ID 0x604 |
| Rear left | Door panel, roof strip | CAN ID 0x608 |
| Rear right | Door panel, roof strip | CAN ID 0x60C |

**Lighting Palette → RGB values:**

| Palette | R | G | B | Mood |
|---------|---|---|---|------|
| `"neon-blue"` | 0 | 100 | 255 | Calm, night, futuristic |
| `"warm-amber"` | 255 | 150 | 50 | Energetic, urban, daytime |
| `"forest-green"` | 30 | 180 | 80 | Calming, nature, rural |
| `"sunset-orange"` | 255 | 80 | 20 | Creative, warm, transition |
| `"midnight-purple"` | 80 | 0 | 150 | Dark, focused, luxury |

**Transition behavior:** Linear crossfade between palettes over `:transition-duration` seconds.

### Haptic Actuators

| Zone | Actuator | CAN ID | Patterns |
|------|----------|--------|----------|
| Driver | Seat base, seat back | 0x700 | `:gentle-pulse` (0.5Hz sinusoid), `:beat-sync` (BPM/60 Hz), `:alert` (100ms burst) |
| Front passenger | Seat base, seat back | 0x704 | Same |
| Rear left | Seat base only | 0x708 | `:gentle-pulse` only |
| Rear right | Seat base only | 0x70C | `:gentle-pulse` only |

### HMI Display

| Zone | Display | Resolution | Content |
|------|---------|------------|---------|
| Driver | Instrument cluster + HUD | 1920×720 + AR-HUD | Minimal (speed, scene name) |
| Front passenger | Center stack + passenger screen | 3840×2160 | Equalizer, map, album art |
| Rear left | Seat-back display | 1920×1080 | Equalizer, ambient visuals |
| Rear right | Seat-back display | 1920×1080 | Equalizer, ambient visuals |

**Display Template → Layout:**

| Template | Driver sees | Passengers see |
|----------|------------|----------------|
| `:minimal` | Speed + scene name + time | Album art + minimal controls |
| `:equalizer` | Speed + EQ bars | Full equalizer visualization |
| `:map` | Navigation + speed | Map + music controls |
| `:cinema` | Speed only | Full screen ambient visuals |

## Output: Lisp Action API

```lisp
;; Audio
(set-audio-profile profile)          ;; symbol → DSP preset
(set-spatial-focus focus)            ;; symbol → zone routing matrix
(set-bpm bpm)                        ;; integer → beat-sync timing
(set-master-volume level)            ;; float 0.0–1.0
(crossfade-audio duration-seconds)   ;; float → transition time

;; Lighting
(set-lighting-palette palette)       ;; string or plist → RGB vector
(set-zone-lighting zone r g b)       ;; per-zone override
(transition-lighting duration)       ;; float → crossfade time

;; Haptics
(trigger-haptic zone pattern)        ;; zone-id + symbol → actuator waveform
(stop-haptic zone)                   ;; zone-id → stop vibration

;; HMI
(set-display-template template)      ;; symbol → layout
(set-display-content zone content)   ;; zone-id + renderable
```

## Error States

| Sensor | Timeout value | Behavior |
|--------|--------------|----------|
| CAN speed | -1 | `:unknown` in car-frame, `speeding-p` returns NIL |
| GPS location | "" | `:unknown` environment, all env predicates return NIL |
| IMU accel | #(0.0 0.0 0.0) | `g-force-threshold-p` returns NIL (safe: no trigger) |
| Microphone | `:unknown` | `:unknown` mood, all mood predicates return NIL |
| Camera occupancy | #(t nil nil nil) | Assume only driver present (safe default) |

## Startup Sequence

1. Kernel loads → `init-kernel()` → 3 built-in scenes registered
2. Sensor bridge initializes → opens CAN, GPS, IMU, mic, camera
3. First car-frame computed (all fields default then update as sensors report)
4. Kernel loop starts: tick ID = 0, match-scene, execute-scene
5. System enters running state — scenes change as car-frame changes

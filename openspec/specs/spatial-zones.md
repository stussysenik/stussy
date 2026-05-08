# Spec: Spatial Zones

Status: **spec** (documenting cabin zones, not yet implemented as module)

## Purpose

The vehicle cabin is divided into 4 passenger zones. The spatial zone system
addresses individual seats for audio routing, lighting, haptics, and HMI content.
This spec defines the zone model, addressing scheme, and properties.

## Zone Map

```
┌────────────────────────────────────────────┐
│                FRONT ROW                    │
│  ┌──────────────┐       ┌──────────────┐   │
│  │   ZONE 0     │       │   ZONE 1     │   │
│  │   DRIVER     │       │   PASSENGER  │   │
│  │              │       │              │   │
│  │ Audio: 0-2   │       │ Audio: 3-5   │   │
│  │ Light: D,P,F │       │ Light: D,P,F │   │
│  │ Haptic: B,S  │       │ Haptic: B,S  │   │
│  │ Display: IC  │       │ Display: CS  │   │
│  └──────────────┘       └──────────────┘   │
│                                             │
│                REAR ROW                     │
│  ┌──────────────┐       ┌──────────────┐   │
│  │   ZONE 2     │       │   ZONE 3     │   │
│  │   REAR-LEFT  │       │  REAR-RIGHT  │   │
│  │              │       │              │   │
│  │ Audio: 6-7   │       │ Audio: 8-9   │   │
│  │ Light: D,R   │       │ Light: D,R   │   │
│  │ Haptic: B    │       │ Haptic: B    │   │
│  │ Display: SB  │       │ Display: SB  │   │
│  └──────────────┘       └──────────────┘   │
└────────────────────────────────────────────┘

Audio channel legend:     Light segment legend:
  0-2 = Front-Left LCR      D = Door panel
  3-5 = Front-Right LCR     P = Dash strip
  6-7 = Rear-Left LR        F = Footwell
  8-9 = Rear-Right LR       R = Roof strip

Haptic legend:            Display legend:
  B = Seat base             IC = Instrument Cluster
  S = Seat back             CS = Center Stack + passenger
                             SB = Seat-back display
```

## Zone Data Structure (Planned)

```lisp
(defstruct (zone
             (:constructor make-zone%))
  (id              0       :type (integer 0 3) :read-only t)
  (name            "driver" :type string        :read-only t)
  (audio-channels  nil     :type list           :read-only t)  ;; (0 1 2)
  (light-segments  nil     :type list           :read-only t)  ;; (:door :dash :footwell)
  (haptic-actuators nil    :type list           :read-only t)  ;; (:base :back)
  (display         nil     :type symbol         :read-only t)  ;; :instrument-cluster
  (seat-position   nil     :type (simple-array single-float (3)) :read-only t)  ;; center point
  (seat-orientation nil   :type (simple-array single-float (4)) :read-only t))  ;; quaternion
```

## Zone Properties

### Zone 0: Driver
| Property | Value |
|----------|-------|
| ID | 0 |
| Name | "driver" |
| Audio channels | 0 (L), 1 (C), 2 (R) |
| Light segments | Door panel, dash strip, footwell |
| Haptic actuators | Seat base, seat back |
| Display | Instrument cluster + HUD |
| Seat position (origin) | (-0.4, 1.0, 0.5) meters from vehicle center |
| Priority | HIGHEST — driver always has audio priority for safety |
| Safety zone | Yes — navigation prompts, alerts always play here |

### Zone 1: Front Passenger
| Property | Value |
|----------|-------|
| ID | 1 |
| Name | "front-passenger" |
| Audio channels | 3 (L), 4 (C), 5 (R) |
| Light segments | Door panel, dash strip, footwell |
| Haptic actuators | Seat base, seat back |
| Display | Center stack + passenger screen |
| Seat position | (0.4, 1.0, 0.5) |
| Priority | Normal |
| Safety zone | No |

### Zone 2: Rear-Left
| Property | Value |
|----------|-------|
| ID | 2 |
| Name | "rear-left" |
| Audio channels | 6 (L), 7 (R) |
| Light segments | Door panel, roof strip |
| Haptic actuators | Seat base only |
| Display | Seat-back display |
| Seat position | (-0.4, 0.0, 0.5) |
| Priority | Normal |
| Safety zone | No |

### Zone 3: Rear-Right
| Property | Value |
|----------|-------|
| ID | 3 |
| Name | "rear-right" |
| Audio channels | 8 (L), 9 (R) |
| Light segments | Door panel, roof strip |
| Haptic actuators | Seat base only |
| Display | Seat-back display |
| Seat position | (0.4, 0.0, 0.5) |
| Priority | Normal |
| Safety zone | No |

## Zone Groups

For convenience, zones can be addressed as groups:

| Group key | Zones included | Use case |
|-----------|---------------|----------|
| `:driver` | (0) | Solo driving focus |
| `:front-passenger` | (1) | Passenger DJ mode |
| `:rear-left` | (2) | Single rear passenger |
| `:rear-right` | (3) | Single rear passenger |
| `:front` | (0 1) | Front row experience |
| `:rear` | (2 3) | Rear row entertainment |
| `:left` | (0 2) | Left side spatial effect |
| `:right` | (1 3) | Right side spatial effect |
| `:all` | (0 1 2 3) | Full cabin immersion |

## Spatial Audio Routing (Planned API)

```lisp
;; Set focus: route audio to specific zones
(set-spatial-focus :driver)        ;; Zone 0 at 100%, others at 30%/20%
(set-spatial-focus :rear)          ;; Zones 2-3 at 80%, front at 20%
(set-spatial-focus :all)           ;; All zones at 80%

;; Per-zone volume control
(set-zone-volume 0 0.8)            ;; Driver zone to 80%
(set-zone-volume 2 0.5)            ;; Rear-left to 50%

;; Audio panning (spatial effect across zones)
(pan-audio :left-to-right :duration 3.0)  ;; Sound moves left→right over 3s
(pan-audio :front-to-rear :duration 2.0)  ;; Sound moves front→rear

;; Zone muting (emergency/safety)
(mute-zone 0)                      ;; Mute driver (safety: don't mute driver!)
(mute-zone 3)                      ;; Mute rear-right
```

## Lighting Per Zone (Planned API)

```lisp
;; Full cabin palette
(set-lighting-palette "neon-blue")      ;; All zones

;; Per-zone override
(set-zone-lighting 0 :r 0 :g 50 :b 255)   ;; Driver blue
(set-zone-lighting 2 :r 255 :g 100 :b 0)  ;; Rear-left orange

;; Dynamic lighting
(pulse-zone-lighting 3 :color "red" :duration 2.0)    ;; Rear-right pulses red
(beat-sync-lighting :bpm 128 :zones :all)             ;; All zones sync to BPM
```

## Haptic Per Zone (Planned API)

```lisp
;; Trigger haptic pattern per zone
(haptic-play 0 :beat-sync)          ;; Driver seat syncs to beat
(haptic-play 2 :gentle-pulse)       ;; Rear-left gentle pulse

;; Stop haptics
(haptic-stop 0)                     ;; Stop driver haptics
(haptic-stop :all)                  ;; Stop all haptics
```

## Safety Constraints

1. **Driver zone (0) must never be fully muted** — navigation prompts and alerts require audio.
2. **Driver haptics must be lower intensity** than passenger zones (safety: don't startle the driver).
3. **Lighting must not flash in driver's field of view** above 3 Hz (seizure safety).
4. **Rear displays must dim** when vehicle is in reverse (driver needs clear rear view).
5. **All creative effects pause** during parking maneuvers (camera/radar override).

## Future: Acoustic Model

When 3D spatial audio is implemented:
- Each zone has a head-related transfer function (HRTF) calibrated to the seat position
- Audio objects have 3D positions in cabin space
- The DSP renders per-channel based on object→listener geometry
- NVIDIA Thor's audio DSP handles the HRTF convolution (2000 TOPS available)

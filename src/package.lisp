(defpackage #:creative-os
  (:use #:cl #:alexandria #:serapeum)
  (:nicknames #:co)
  (:shadow #:position #:zone)
  (:export
   ;; -- CAR FRAME (the canonical snapshot) --
   #:car-frame
   #:make-car-frame
   #:car-frame-p
   #:car-frame-speed
   #:car-frame-location
   #:car-frame-mood
   #:car-frame-environment
   #:car-frame-timestamp
   #:car-frame-g-force-vector
   #:compute-car-frame

   ;; -- COMPOSABLE PREDICATES (vocabulary) --
   #:urban-p
   #:rural-p
   #:highway-p
   #:stressed-p
   #:creative-p
   #:calm-p
   #:speeding-p
   #:stopped-p
   #:cruising-p
   #:night-p
   #:day-p
   #:g-force-threshold-p
   #:in-straight-line-p

   ;; -- REGISTRY PATTERN --
   #:*scene-registry*
   #:define-scene
   #:find-scene
   #:list-scenes
   #:match-scene

   ;; -- TOY 1: THE MOOD DJ --
   #:set-spatial-focus
   #:mood-dj
   #:mood-dj-tick
   #:mood-dj-reset
   #:*mood-dj-current-zone*
   #:*mood-dj-return-delay*

   ;; -- INIT --
   #:init-kernel))


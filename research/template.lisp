;;; ────────────────────────────────────────────────
;;; research/template.lisp
;;; ────────────────────────────────────────────────
;;;
;;; Template for daily research journal entries.
;;; Copy this file and rename to YYYY-MM-DD.lisp.
;;;
;;; Usage from SBCL REPL:
;;;   (asdf:load-system :creative-os)
;;;   (use-package :creative-os)
;;;   (load "research/2026-05-08.lisp")
;;;
;;; ────────────────────────────────────────────────

(in-package :cl-user)

;; Ensure the core is loaded
(unless (find-package :creative-os)
  (asdf:load-system :creative-os))

(in-package :creative-os)


;;; ── [YYYY-MM-DD] — [Which question does this advance?] ───

;; --- Question under investigation ---
;; Q1: Metaphor? (kernel | grammar | inference | signal graph | ...)
;; Q2: Toy? (Mood DJ | Negotiating Zones | Scene Language | ...)

;; --- Key insight / thesis of the day ---


;; --- Experiments ---

;; Experiment: define a new scene
#+(or)
(define-scene :night-cruise
  :description "Late night highway drive, ambient neon palette."
  :environment :highway
  :mood :calm
  :bpm 85
  :audio-profile :ambient
  :spatial-focus :rear-seats
  :lighting-palette "neon-blue")

;; Experiment: test a predicate
#+(or)
(let ((frame (make-car-frame :speed 120 :location "urban-prague" :mood :creative :environment :urban)))
  (format t "~%Speeding? ~a" (speeding-p frame))
  (format t "~%Urban? ~a" (urban-p frame)))

;; Experiment: compose predicates into a rule
#+(or)
(let ((frame (make-car-frame :speed 80 :location "rural-bohemia" :mood :creative :environment :highway)))
  (format t "~%Should trigger night-cruise? ~a"
          (and (creative-p frame) (highway-p frame) (speeding-p frame))))


;; --- Notes for tomorrow ---
;; (what to explore next)


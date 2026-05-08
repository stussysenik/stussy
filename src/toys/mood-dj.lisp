;;; ────────────────────────────────────────────────
;;; toys/mood-dj.lisp — Toy #1: The Mood DJ
;;; ────────────────────────────────────────────────
;;;
;;; G-force sensor → spatial audio zone shift.
;;; Tests the core sense→act loop of the kernel metaphor.
;;; ‹ 80 lines target.
;;; ────────────────────────────────────────────────

(in-package #:creative-os)


;;; ── SPATIAL FOCUS ACTION ────────────────────────

(defun set-spatial-focus (zone)
  "Return a zone-routing volume table for the given zone group.
   Zone is one of: :driver, :rear-left, :rear-right, :front, :rear, :left, :right, :all.
   Returns a plist mapping zone keywords to volumes (0.0–1.0)."
  (ecase zone
    (:driver     '(:driver 1.0 :front-passenger 0.3 :rear-left 0.2 :rear-right 0.2))
    (:rear-left  '(:driver 0.2 :front-passenger 0.2 :rear-left 1.0 :rear-right 0.3))
    (:rear-right '(:driver 0.2 :front-passenger 0.2 :rear-left 0.3 :rear-right 1.0))
    (:front      '(:driver 0.9 :front-passenger 0.9 :rear-left 0.3 :rear-right 0.3))
    (:rear       '(:driver 0.2 :front-passenger 0.2 :rear-left 0.8 :rear-right 0.8))
    (:left       '(:driver 0.9 :front-passenger 0.2 :rear-left 0.9 :rear-right 0.2))
    (:right      '(:driver 0.2 :front-passenger 0.9 :rear-left 0.2 :rear-right 0.9))
    (:all        '(:driver 0.8 :front-passenger 0.8 :rear-left 0.8 :rear-right 0.8))))


;;; ── MOOD DJ PURE FUNCTION ───────────────────────

(defun mood-dj (frame &key (threshold 0.5) (default-zone :driver))
  "Given a car-frame with G-force data, return the spatial zone to route audio to.
   Lateral force > threshold → shift audio to opposite side.
   Below threshold → default zone (driver).
   REPL: (mood-dj (make-car-frame :g-force-vector #(0.8 0.1))) → :rear-left"
  (declare (type car-frame frame))
  (let ((gx (aref (car-frame-g-force-vector frame) 0)))
    (cond
      ((> gx threshold) :rear-left)
      ((< gx (- threshold)) :rear-right)
      (t default-zone))))


;;; ── STATEFUL MOOD DJ (TIMEOUT DEMO) ─────────────

(defvar *mood-dj-current-zone* :driver
  "Current zone the Mood DJ has set.")

(defvar *mood-dj-trigger-time* 0
  "Universal time when the last G-force threshold was crossed.")

(defvar *mood-dj-return-delay* 3
  "Seconds of straight-line driving before returning to driver zone.")

(defun mood-dj-tick (frame)
  "Stateful tick: process a car-frame, update zone if threshold crossed.
   Returns to :driver after *mood-dj-return-delay* seconds of straight driving.
   Returns the (possibly newly) active zone."
  (declare (type car-frame frame))
  (let* ((now (car-frame-timestamp frame))
         (gx (aref (car-frame-g-force-vector frame) 0))
         (default-zone :driver))
    (if (> (abs gx) 0.5)
        (progn
          (setf *mood-dj-trigger-time* now)
          (let ((new-zone (if (> gx 0.5) :rear-left :rear-right)))
            (setf *mood-dj-current-zone* new-zone)
            new-zone))
        (if (and (not (eq *mood-dj-current-zone* default-zone))
                 (> (- now *mood-dj-trigger-time*) *mood-dj-return-delay*))
            (progn
              (setf *mood-dj-current-zone* default-zone)
              default-zone)
            *mood-dj-current-zone*))))


(defun mood-dj-reset ()
  "Reset the Mood DJ state to defaults."
  (setf *mood-dj-current-zone* :driver
        *mood-dj-trigger-time* 0))

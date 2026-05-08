;;; ────────────────────────────────────────────────
;;; tests/test-mood-dj.lisp — Tests for Toy #1: The Mood DJ
;;; ────────────────────────────────────────────────
;;;
;;; Covers: g-force-threshold-p, in-straight-line-p,
;;;         mood-dj, set-spatial-focus, mood-dj-tick.
;;; ────────────────────────────────────────────────

(in-package #:cl-user)

(unless (find-package :creative-os)
  (asdf:load-system :creative-os))

(in-package #:creative-os)


;;; ── MINIMAL TEST HARNESS ────────────────────────

(defvar *tests-passed* 0)
(defvar *tests-failed* 0)
(defvar *current-test-name* nil)

(defmacro deftest (name &body body)
  `(progn
     (setf *current-test-name* ,name)
     (format t "~%  ~a... " ,name)
     (handler-case
         (progn ,@body
                (incf *tests-passed*)
                (format t "PASS"))
       (error (e)
         (incf *tests-failed*)
         (format t "FAIL~%    ~a" e)))))

(defun ok (condition msg)
  (unless condition
    (error "Assertion failed: ~a" msg)))

(defun run-tests ()
  "Run all tests and return summary."
  (setf *tests-passed* 0
        *tests-failed* 0)
  (format t "~%=== Mood DJ Tests ===")

  ;; — g-force-threshold-p —

  (deftest "g-force-threshold-p exceeds threshold X"
    (ok (g-force-threshold-p
         (make-car-frame :g-force-vector #(0.8 0.0 0.0))
         :threshold 0.5 :axis :x)
        "0.8 > 0.5 should return T"))

  (deftest "g-force-threshold-p below threshold X"
    (ok (not (g-force-threshold-p
              (make-car-frame :g-force-vector #(0.3 0.0 0.0))
              :threshold 0.5 :axis :x))
        "0.3 < 0.5 should return NIL"))

  (deftest "g-force-threshold-p exactly at threshold"
    (ok (not (g-force-threshold-p
              (make-car-frame :g-force-vector #(0.5 0.0 0.0))
              :threshold 0.5 :axis :x))
        "0.5 not > 0.5 should return NIL"))

  (deftest "g-force-threshold-p negative exceeds"
    (ok (g-force-threshold-p
         (make-car-frame :g-force-vector #(-0.9 0.0 0.0))
         :threshold 0.5 :axis :x)
        "|-0.9| > 0.5 should return T"))

  (deftest "g-force-threshold-p Y axis"
    (ok (g-force-threshold-p
         (make-car-frame :g-force-vector #(0.0 0.7 0.0))
         :threshold 0.5 :axis :y)
        "0.7 on Y axis should return T"))

  (deftest "g-force-threshold-p Z axis"
    (ok (g-force-threshold-p
         (make-car-frame :g-force-vector #(0.0 0.0 0.6))
         :threshold 0.5 :axis :z)
        "0.6 on Z axis should return T"))

  (deftest "g-force-threshold-p default (zero vector)"
    (ok (not (g-force-threshold-p (make-car-frame)))
        "Zero vector should not trigger threshold"))

  ;; — in-straight-line-p —

  (deftest "in-straight-line-p straight driving"
    (ok (in-straight-line-p
         (make-car-frame :g-force-vector #(0.05 0.1 0.0)))
        "0.05 lateral < 0.2 threshold should be straight"))

  (deftest "in-straight-line-p hard turn"
    (ok (not (in-straight-line-p
              (make-car-frame :g-force-vector #(0.6 0.1 0.0))))
        "0.6 lateral > 0.2 threshold should NOT be straight"))

  (deftest "in-straight-line-p custom threshold"
    (ok (in-straight-line-p
         (make-car-frame :g-force-vector #(0.4 0.0 0.0))
         :threshold 0.5)
        "0.4 < 0.5 threshold should be straight"))

  (deftest "in-straight-line-p default (zero vector)"
    (ok (in-straight-line-p (make-car-frame))
        "Zero vector should be in straight line"))

  ;; — mood-dj (pure) —

  (deftest "mood-dj rightward force → rear-left"
    (ok (eql :rear-left
             (mood-dj (make-car-frame :g-force-vector #(0.8 0.1 0.0))))
        "#(0.8 0.1) should return :rear-left"))

  (deftest "mood-dj leftward force → rear-right"
    (ok (eql :rear-right
             (mood-dj (make-car-frame :g-force-vector #(-0.7 0.0 0.0))))
        "#(-0.7) should return :rear-right"))

  (deftest "mood-dj straight → driver (default)"
    (ok (eql :driver
             (mood-dj (make-car-frame :g-force-vector #(0.1 0.0 0.0))))
        "Straight line should return :driver"))

  (deftest "mood-dj custom threshold"
    (ok (eql :rear-left
             (mood-dj (make-car-frame :g-force-vector #(0.4 0.0 0.0))
                      :threshold 0.3))
        "0.4 > 0.3 should trigger with custom threshold"))

  (deftest "mood-dj custom default zone"
    (ok (eql :all
             (mood-dj (make-car-frame :g-force-vector #(0.0 0.0 0.0))
                      :default-zone :all))
        "Custom default zone should be respected"))

  ;; — set-spatial-focus —

  (deftest "set-spatial-focus :driver"
    (let ((routing (set-spatial-focus :driver)))
      (ok (eql 1.0 (getf routing :driver))
          ":driver zone volume should be 1.0")))

  (deftest "set-spatial-focus :rear-left"
    (let ((routing (set-spatial-focus :rear-left)))
      (ok (eql 1.0 (getf routing :rear-left))
          ":rear-left zone volume should be 1.0")))

  (deftest "set-spatial-focus :rear-right"
    (let ((routing (set-spatial-focus :rear-right)))
      (ok (eql 1.0 (getf routing :rear-right))
          ":rear-right zone volume should be 1.0")))

  (deftest "set-spatial-focus :all"
    (let ((routing (set-spatial-focus :all)))
      (ok (and (eql 0.8 (getf routing :driver))
               (eql 0.8 (getf routing :front-passenger))
               (eql 0.8 (getf routing :rear-left))
               (eql 0.8 (getf routing :rear-right)))
          "All zones should be 0.8")))

  ;; — mood-dj-tick (stateful) —

  (deftest "mood-dj-tick triggers on G-force"
    (mood-dj-reset)
    (let ((frame (make-car-frame :g-force-vector #(0.8 0.0 0.0) :timestamp 100)))
      (ok (eql :rear-left (mood-dj-tick frame))
          "Should trigger :rear-left on rightward force")))

  (deftest "mood-dj-tick stays after trigger"
    (mood-dj-reset)
    (mood-dj-tick (make-car-frame :g-force-vector #(0.8 0.0 0.0) :timestamp 100))
    (let ((straight-frame (make-car-frame :g-force-vector #(0.0 0.0 0.0) :timestamp 101)))
      (ok (eql :rear-left (mood-dj-tick straight-frame))
          "Should stay at :rear-left right after trigger (no timeout yet)")))

  (deftest "mood-dj-tick returns to driver after timeout"
    (mood-dj-reset)
    (mood-dj-tick (make-car-frame :g-force-vector #(0.8 0.0 0.0) :timestamp 100))
    (let ((result (mood-dj-tick (make-car-frame :g-force-vector #(0.0 0.0 0.0) :timestamp 104))))
      (ok (eql :driver result)
          "Should return to :driver after 3+ seconds straight")))

  (deftest "mood-dj-tick resets state"
    (mood-dj-reset)
    (ok (eql :driver *mood-dj-current-zone*)
        "After reset, current zone should be :driver"))

  ;; — Existing predicates still work (regression) —

  (deftest "regression: make-car-frame backward compatible"
    (let ((frame (make-car-frame :speed 60 :mood :calm :environment :urban)))
      (ok (and (urban-p frame) (calm-p frame) (cruising-p frame))
          "make-car-frame without g-force-vector should still work")))

  (deftest "regression: match-scene still works"
    (let ((frame (make-car-frame :speed 50 :mood :creative :environment :urban :g-force-vector #(0.1 0.0 0.0))))
      (ok (scene-p (match-scene frame))
          "match-scene should still find scenes with extended car-frame")))

  ;; — Summary —
  (format t "~2%~a/~a tests passed~%"
          *tests-passed* (+ *tests-passed* *tests-failed*))
  (if (zerop *tests-failed*)
      (values :all-passed *tests-passed*)
      (values :failures *tests-failed*)))

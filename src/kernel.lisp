;;; ────────────────────────────────────────────────
;;; kernel.lisp — Creative OS spatial entertainment kernel
;;; ────────────────────────────────────────────────
;;;
;;; Layer 0: the canonical car-frame + composable predicates.
;;; Every higher layer reads from car-frame.
;;; ────────────────────────────────────────────────

(in-package #:creative-os)


;;; ── The Canonical CAR-FRAME ──────────────────────
;;;
;;; Pattern from breaking-research: compute once, use everywhere.
;;; This is the single source of truth for "what the car knows right now."
;;; Everything downstream (mood inference, scene selection, spatial routing)
;;; reads from this struct — never from raw sensors directly.

(defstruct (car-frame
             (:constructor make-car-frame%)
             (:predicate car-frame-p))
  (speed          0   :type integer :read-only t)
  (location       ""  :type string  :read-only t)
  (mood           nil :type symbol  :read-only t)
  (environment    nil :type symbol  :read-only t)
  (timestamp      0   :type integer :read-only t)
  (g-force-vector #(0.0 0.0 0.0) :type vector :read-only t))

(defun make-car-frame (&key (speed 0) (location "") (mood :calm) (environment :urban) (timestamp 0) (g-force-vector #(0.0 0.0 0.0)))
  "Public constructor with defaults."
  (make-car-frame% :speed speed :location location :mood mood :environment environment :timestamp timestamp :g-force-vector g-force-vector))

(defun compute-car-frame ()
  "Placeholder: in production this pulls from sensors/ROS2 bridge.
   Returns a car-frame representing current tick."
  (make-car-frame :speed 60 :location "urban-prague" :mood :calm :environment :urban :timestamp (get-universal-time)))


;;; ── COMPOSABLE PREDICATES ────────────────────────
;;;
;;; Pattern from breaking-research: small, pure, boolean functions
;;; that can be combined with AND/OR/NOT to express any condition.
;;; These are the "vocabulary" of the kernel.

;; --- Environment predicates ---

(defun urban-p (frame)
  "Is the car in an urban environment?"
  (declare (type car-frame frame))
  (eq (car-frame-environment frame) :urban))

(defun rural-p (frame)
  "Is the car in a rural environment?"
  (declare (type car-frame frame))
  (eq (car-frame-environment frame) :rural))

(defun highway-p (frame)
  "Is the car on a highway?"
  (declare (type car-frame frame))
  (eq (car-frame-environment frame) :highway))

;; --- Mood predicates ---

(defun stressed-p (frame)
  "Is the passenger experiencing stress?"
  (declare (type car-frame frame))
  (eq (car-frame-mood frame) :stressed))

(defun creative-p (frame)
  "Is the passenger in a creative state?"
  (declare (type car-frame frame))
  (eq (car-frame-mood frame) :creative))

(defun calm-p (frame)
  "Is the passenger in a calm state?"
  (declare (type car-frame frame))
  (eq (car-frame-mood frame) :calm))

;; --- Speed predicates ---

(defun speeding-p (frame &key (threshold 100))
  "Is the car above the speed threshold?"
  (declare (type car-frame frame) (type integer threshold))
  (> (car-frame-speed frame) threshold))

(defun stopped-p (frame &key (threshold 5))
  "Is the car moving below the threshold?"
  (declare (type car-frame frame) (type integer threshold))
  (< (car-frame-speed frame) threshold))

(defun cruising-p (frame &key (min 40) (max 90))
  "Is the car cruising at moderate speed?"
  (declare (type car-frame frame) (type integer min max))
  (<= min (car-frame-speed frame) max))

;; --- G-force predicates ---

(defun g-force-threshold-p (frame &key (threshold 0.5) (axis :x))
  "Does the G-force exceed threshold on the given axis?"
  (let ((v (car-frame-g-force-vector frame)))
    (> (abs (aref v (ecase axis
                      (:x 0)
                      (:y 1)
                      (:z 2))))
       threshold)))

(defun in-straight-line-p (frame &key (threshold 0.2))
  "Is the car driving straight? Lateral (X) G-force below threshold."
  (declare (type car-frame frame))
  (< (abs (aref (car-frame-g-force-vector frame) 0)) threshold))

;; --- Time-of-day predicates (placeholder) ---

(defun night-p (frame)
  "Is it night? Placeholder — real impl uses GPS+clock."
  (declare (ignore frame))
  nil)

(defun day-p (frame)
  "Is it daytime?"
  (declare (ignore frame))
  t)


;;; ── SCENE REGISTRY ───────────────────────────────
;;;
;;; Pattern from breaking-research: define-X + register-in-hash-table.
;;; Scenes encode creative configurations — the "what" the system outputs.
;;; The registry can be extended live without restart.

(defstruct (scene
             (:constructor make-scene%)
             (:predicate scene-p))
  (name        nil :type symbol :read-only t)
  (description ""  :type string :read-only t)
  (conditions  nil :type list   :read-only t)
  (action      nil :type list   :read-only t))

(defun make-scene (&key name description conditions action)
  "Public constructor."
  (make-scene% :name name :description description :conditions conditions :action action))

(defparameter *scene-registry*
  (make-hash-table :test 'eq :size 16)
  "Global registry of creative scenes. Key = scene name (symbol), value = scene struct.")

(defmacro define-scene (name &key description conditions action)
  "Define a creative scene and register it in *scene-registry*.
   CONDITIONS is a list of predicate symbols to AND together.
   ACTION is a property list of what to trigger."
  `(progn
     (let ((s (make-scene :name ',name :description ,description :conditions ',conditions :action ',action)))
       (setf (gethash ',name *scene-registry*) s)
       ',name)))

(defun find-scene (name)
  "Look up a scene by name."
  (gethash name *scene-registry*))

(defun list-scenes ()
  "Return all registered scene names."
  (hash-table-keys *scene-registry*))


;;; ── BUILT-IN SCENES ──────────────────────────────

(define-scene :night-cruise
  :description "Late night highway drive — ambient neon palette, rear-seat focus."
  :conditions (highway-p night-p calm-p)
  :action (:audio-profile :ambient :bpm 85 :spatial-focus :rear :lighting-palette "neon-blue"))

(define-scene :urban-rush
  :description "Busy city traffic — high-energy beats, driver-zone focus."
  :conditions (urban-p cruising-p creative-p)
  :action (:audio-profile :energetic :bpm 128 :spatial-focus :driver :lighting-palette "warm-amber"))

(define-scene :forest-unwind
  :description "Rural road, stressed passenger — calming narration, surround nature sounds."
  :conditions (rural-p stressed-p)
  :action (:audio-profile :narrative :bpm 60 :spatial-focus :all :lighting-palette "forest-green"))


;;; ── SCENE MATCHING ───────────────────────────────

(defun match-scene (frame)
  "Return the first scene whose conditions all hold for the given frame.
   Returns NIL if no scene matches."
  (declare (type car-frame frame))
  (loop :for scene :being :the :hash-values :of *scene-registry*
        :when (every (lambda (pred) (funcall pred frame))
                     (scene-conditions scene))
        :return scene))


;;; ── INIT ─────────────────────────────────────────

(defun init-kernel ()
  "Initialize the kernel. Returns diagnostics."
  (values (hash-table-count *scene-registry*)
          (hash-table-keys *scene-registry*)
          'ready))


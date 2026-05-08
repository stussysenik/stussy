;;; ────────────────────────────────────────────────
;;; init.lisp — One-shot setup for SBCL + Creative-OS
;;; ────────────────────────────────────────────────
;;;
;;; Load this file once to configure ASDF and load
;;; the creative-os system.
;;;
;;; From the shell:
;;;   sbcl --load init.lisp
;;;
;;; From the REPL:
;;;   (load "~/quicklisp/setup.lisp")
;;;   (load "init.lisp")
;;;
;;; ────────────────────────────────────────────────

(in-package :cl-user)

;; Ensure Quicklisp is available
#-quicklisp
(let ((setup (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname))))
  (when (probe-file setup)
    (load setup)))

;; Install dependencies if missing
(handler-case
    (ql:quickload '(:alexandria :serapeum) :verbose nil)
  (error ()
    (format t "~%WARNING: Could not load dependencies via Quicklisp.~%")
    (format t "Make sure Quicklisp is installed: https://www.quicklisp.org/beta/~%")))

;; Register the project with ASDF
(pushnew (truename "./") asdf:*central-registry* :test #'equal)

;; Load the system
(handler-case
    (progn
      (format t "~%Loading creative-os...~%")
      (asdf:load-system :creative-os)
      (format t "~%creative-os loaded.~%")
      (let ((sym (find-symbol "*SCENE-REGISTRY*" "CREATIVE-OS")))
        (format t "~d scenes defined~%"
                (hash-table-count (symbol-value sym))))
      (format t "~%Try: (use-package :creative-os)~%")
      (format t "     (in-package :creative-os)~%")
      (format t "     (init-kernel)~%~%"))
  (error (e)
    (format t "~%ERROR loading creative-os: ~a~%" e)
    (format t "~%Try manually in the REPL:~%")
    (format t "  (pushnew (truename \"./\") asdf:*central-registry* :test #'equal)~%")
    (format t "  (asdf:load-system :creative-os)~%")))


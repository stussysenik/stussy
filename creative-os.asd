(defsystem "creative-os"
  :description "Creative OS Orchestrator — spatial entertainment kernel for NVIDIA Thor vehicles"
  :version "0.1.0"
  :author "Senik"
  :license "All rights reserved"
  :depends-on ("alexandria"
               "serapeum")
  :serial t
  :components ((:module "src"
                :components ((:file "package")
                             (:file "kernel")
                             (:module "toys"
                              :components ((:file "mood-dj")))))))

(defsystem "weather-app"
  :description "A simple weather application built with nodgui."
  :author "mkennedy"
  :license "MIT"
  :version "0.1.0"
  :depends-on ("nodgui"
               "dexador"
               "com.inuoe.jzon"
               "quri")
  :pathname "src"
  :serial t
  :components ((:file "package")
               (:file "api")
               (:file "assets")
               (:file "gui")
               (:file "bundle")
               (:file "main"))
  :build-operation "program-op"
  :build-pathname "weather-app"
  :entry-point "weather-app:main"
  :in-order-to ((test-op (test-op "weather-app/tests"))))

(defsystem "weather-app/tests"
  :description "Tests for weather-app."
  :author "mkennedy"
  :license "MIT"
  :depends-on ("weather-app"
               "fiveam")
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "test-api")
               (:file "main"))
  :perform (test-op (op c)
                    (uiop:symbol-call :weather-app/tests :run-tests)))

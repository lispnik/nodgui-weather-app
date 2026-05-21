(in-package #:weather-app/tests)

(defun run-tests ()
  "Run the full weather-app test suite. Signals an error on failure."
  (let ((results (run 'weather-app-suite)))
    (explain! results)
    (unless (results-status results)
      (error "weather-app tests failed."))
    t))
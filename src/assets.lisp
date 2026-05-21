(in-package #:weather-app)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun %read-file-bytes (path)
    (with-open-file (in path :element-type '(unsigned-byte 8))
      (let ((bytes (make-array (file-length in) :element-type '(unsigned-byte 8))))
        (read-sequence bytes in)
        bytes))))

(defparameter *weather-icon-png*
  #.(%read-file-bytes
     (asdf:system-relative-pathname :weather-app "assets/weather-icon.png"))
  "PNG bytes for the application icon, baked into the FASL at compile time.")

(defun load-weather-icon ()
  "Build a nodgui photo-image from the embedded weather-icon PNG."
  (nodgui:make-image *weather-icon-png*))

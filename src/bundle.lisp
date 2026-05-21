(in-package #:weather-app)

(defparameter *bundle-icon-sizes*
  '((16  . "icon_16x16.png")
    (32  . "icon_16x16@2x.png")
    (32  . "icon_32x32.png")
    (64  . "icon_32x32@2x.png")
    (128 . "icon_128x128.png")
    (256 . "icon_128x128@2x.png")
    (256 . "icon_256x256.png")
    (512 . "icon_256x256@2x.png")
    (512 . "icon_512x512.png")
    (512 . "icon_512x512@2x.png")))

(defun %run (program &rest args)
  (uiop:run-program (cons program args)
                    :output t :error-output t))

(defun %ensure-empty-directory (path)
  (when (probe-file path) (uiop:delete-directory-tree path :validate t))
  (ensure-directories-exist path))

(defun %write-info-plist (path bundle-name bundle-id version executable icon-name)
  (with-open-file (out path :direction :output :if-exists :supersede)
    (format out "<?xml version=\"1.0\" encoding=\"UTF-8\"?>~%")
    (format out "<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">~%")
    (format out "<plist version=\"1.0\"><dict>~%")
    (loop for (key . value) in
          `(("CFBundleName"               . ,bundle-name)
            ("CFBundleDisplayName"        . ,bundle-name)
            ("CFBundleIdentifier"         . ,bundle-id)
            ("CFBundleVersion"            . ,version)
            ("CFBundleShortVersionString" . ,version)
            ("CFBundleExecutable"         . ,executable)
            ("CFBundleIconFile"           . ,icon-name)
            ("CFBundlePackageType"        . "APPL")
            ("LSMinimumSystemVersion"     . "10.14"))
          do (format out "  <key>~A</key><string>~A</string>~%" key value))
    (format out "  <key>NSHighResolutionCapable</key><true/>~%")
    (format out "</dict></plist>~%")))

(defun %build-icns (source-png output-icns)
  "Generate an .icns from SOURCE-PNG using sips + iconutil."
  (let ((iconset (uiop:ensure-directory-pathname
                  (uiop:with-temporary-file (:pathname p :keep t)
                    (concatenate 'string (namestring p) ".iconset")))))
    (unwind-protect
         (progn
           (%ensure-empty-directory iconset)
           (dolist (entry *bundle-icon-sizes*)
             (destructuring-bind (size . filename) entry
               (%run "sips"
                     "-z" (princ-to-string size) (princ-to-string size)
                     (namestring source-png)
                     "--out" (namestring (merge-pathnames filename iconset)))))
           (%run "iconutil" "--convert" "icns"
                 (namestring iconset)
                 "--output" (namestring output-icns)))
      (when (probe-file iconset)
        (uiop:delete-directory-tree iconset :validate t)))))

(defun %build-executable ()
  "Build the standalone weather-app binary in a fresh SBCL subprocess.
Required because SAVE-LISP-AND-DIE terminates the host Lisp."
  (%run "sbcl" "--non-interactive"
        "--eval" "(asdf:make \"weather-app\")"))

(defun build-bundle (&key
                       (bundle-name "Weather")
                       (bundle-id "com.swiftsensors.weather-app")
                       (version "0.1.0")
                       (executable-name "weather-app")
                       (output-dir (asdf:system-relative-pathname :weather-app "build/")))
  "Build a macOS .app bundle for weather-app.

Spawns a fresh SBCL to run `asdf:make :weather-app`, then wraps the
resulting standalone executable under OUTPUT-DIR/Weather.app with an
Info.plist and an .icns generated from assets/weather-icon.png."
  #-darwin
  (error "build-bundle is only supported on macOS.")
  (%build-executable)
  (ensure-directories-exist output-dir)
  (let* ((source-binary (asdf:output-file
                         'asdf:program-op
                         (asdf:find-system :weather-app)))
         (source-icon   (asdf:system-relative-pathname
                         :weather-app "assets/weather-icon.png"))
         (app-dir       (merge-pathnames
                         (format nil "~A.app/" bundle-name) output-dir))
         (contents      (merge-pathnames "Contents/" app-dir))
         (macos-dir     (merge-pathnames "MacOS/" contents))
         (resources-dir (merge-pathnames "Resources/" contents))
         (icns-name     "AppIcon")
         (icns-path     (merge-pathnames
                         (format nil "~A.icns" icns-name) resources-dir)))
    (%ensure-empty-directory app-dir)
    (ensure-directories-exist macos-dir)
    (ensure-directories-exist resources-dir)
    (uiop:copy-file source-binary
                    (merge-pathnames executable-name macos-dir))
    (%run "chmod" "+x" (namestring (merge-pathnames executable-name macos-dir)))
    (%build-icns source-icon icns-path)
    (%write-info-plist (merge-pathnames "Info.plist" contents)
                       bundle-name bundle-id version executable-name icns-name)
    (format t "~&Built bundle: ~A~%" (namestring app-dir))
    app-dir))

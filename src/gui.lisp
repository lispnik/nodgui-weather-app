(in-package #:weather-app)

(defun format-report (report)
  "Format a WEATHER-REPORT as a multi-line string for display."
  (with-output-to-string (s)
    (format s "~A, ~A~%~%"
            (weather-report-city report)
            (weather-report-country report))
    (format s "Temperature: ~,1F °C~%" (weather-report-temperature report))
    (format s "Wind:        ~,1F km/h~%" (weather-report-windspeed report))
    (format s "Conditions:  ~A" (weather-report-description report))))

(defun %tcl-brace-escape (text)
  "Backslash-escape characters that have meaning inside Tcl's {...} quoting."
  (with-output-to-string (out)
    (loop for ch across text do
      (when (find ch "\\{}") (write-char #\\ out))
      (write-char ch out))))

(defun set-canvas-text (canvas item-id text)
  "Update the text of canvas text item ITEM-ID."
  (nodgui:format-wish
   (format nil "~A itemconfigure ~A -text {~A}"
           (nodgui:widget-path canvas)
           item-id
           (%tcl-brace-escape text))))

(defun set-item-fill (canvas item-id color)
  "Set the -fill color of canvas item ITEM-ID."
  (nodgui:format-wish
   (format nil "~A itemconfigure ~A -fill ~A"
           (nodgui:widget-path canvas) item-id color)))

(defun handle-lookup (entry canvas status-id result-id)
  (let ((city (string-trim '(#\Space #\Tab #\Newline) (nodgui:text entry))))
    (cond
      ((zerop (length city))
       (set-canvas-text canvas status-id "Please enter a city name.")
       (set-canvas-text canvas result-id ""))
      (t
       (set-canvas-text canvas status-id (format nil "Looking up \"~A\"..." city))
       (set-canvas-text canvas result-id "")
       (handler-case
           (let ((report (fetch-current-weather city)))
             (cond
               (report
                (set-canvas-text canvas status-id "")
                (set-canvas-text canvas result-id (format-report report)))
               (t
                (set-canvas-text canvas status-id
                                 (format nil "Could not find weather for \"~A\"." city)))))
         (error (e)
           (set-canvas-text canvas status-id
                            (format nil "Error: ~A" e))))))))

(defparameter *bg-color* "#cce6ff")

(defun build-ui ()
  (nodgui:format-wish "tk appname Weather")
  (nodgui:wm-title nodgui:*tk* "Weather")
  (let* ((icon   (load-weather-icon))   ; 512x512 PNG
         (canvas (make-instance 'nodgui:canvas
                                :width 540 :height 560
                                :background *bg-color*
                                :highlightthickness 0))
         (entry  (make-instance 'nodgui:entry
                                :master canvas
                                :width 22)))
    (nodgui:format-wish (format nil "wm iconphoto . -default ~A" (nodgui:name icon)))
    (nodgui:pack canvas)
    (nodgui:create-image canvas 14 24 :image icon)
    ;; All static text is rendered as canvas text items so they sit
    ;; transparently on top of the sun image and sky-blue canvas.
    (let ((title-id  (nodgui:create-text canvas 270 16 "Weather"
                                         :anchor :center :font "Helvetica 22 bold"))
          (prompt-id (nodgui:create-text canvas  60 540 "City:" :anchor :w))
          (status-id (nodgui:create-text canvas 270  60
                                         "Enter a city and press \"Get Weather\"."
                                         :anchor :center))
          (result-id (nodgui:create-text canvas 270 100 ""
                                         :anchor :center :justify :center))
          (button-id (nodgui:create-text canvas 480 540 "Get Weather"
                                         :anchor :e :font "Helvetica 14 bold")))
      (dolist (id (list title-id prompt-id status-id result-id button-id))
        (set-item-fill canvas id "black"))
      (nodgui:create-window canvas 115 540 entry :anchor :w)
      (let ((trigger (lambda (&rest args)
                       (declare (ignore args))
                       (handle-lookup entry canvas status-id result-id))))
        (nodgui:itembind canvas button-id "<Button-1>" trigger)
        (nodgui:bind entry "<Return>" trigger))
      ;; Hand cursor on hover for the canvas-text button.
      (nodgui:format-wish
       (format nil "~A bind ~A <Enter> {~A configure -cursor hand2}"
               (nodgui:widget-path canvas) button-id (nodgui:widget-path canvas)))
      (nodgui:format-wish
       (format nil "~A bind ~A <Leave> {~A configure -cursor {}}"
               (nodgui:widget-path canvas) button-id (nodgui:widget-path canvas)))
      (nodgui:focus entry))))

(defun %ensure-gui-path ()
  "Make sure PATH contains the directories where Tk's `wish` is likely
to live. macOS strips Homebrew paths when an .app is opened via Launch
Services, which would otherwise prevent nodgui from finding `wish`."
  #+darwin
  (let ((path (or (uiop:getenv "PATH") "")))
    (dolist (dir '("/opt/homebrew/bin" "/usr/local/bin"))
      (unless (search dir path)
        (setf path (concatenate 'string dir ":" path))))
    (setf (uiop:getenv "PATH") path)))

(defun start ()
  "Open the weather-app window."
  (%ensure-gui-path)
  (nodgui:with-nodgui ()
    (build-ui)))
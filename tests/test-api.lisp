(in-package #:weather-app/tests)

(def-suite weather-app-suite
  :description "Tests for the weather-app system.")

(in-suite weather-app-suite)

(test weather-code-description-known-codes
  "Known WMO codes resolve to their documented descriptions."
  (is (string= "Clear sky"   (weather-code-description 0)))
  (is (string= "Overcast"    (weather-code-description 3)))
  (is (string= "Thunderstorm" (weather-code-description 95))))

(test weather-code-description-unknown-code
  "Unknown codes fall back to a generic description."
  (is (string= "Unknown conditions" (weather-code-description -1)))
  (is (string= "Unknown conditions" (weather-code-description 9999))))

(test weather-report-struct-roundtrip
  "WEATHER-REPORT accessors return the values supplied to the constructor."
  (let ((r (make-weather-report :city "Austin"
                                :country "United States"
                                :temperature 22.5
                                :windspeed 10.0
                                :weathercode 2
                                :description "Partly cloudy")))
    (is (string= "Austin"        (weather-report-city r)))
    (is (string= "United States" (weather-report-country r)))
    (is (= 22.5                  (weather-report-temperature r)))
    (is (= 10.0                  (weather-report-windspeed r)))
    (is (string= "Partly cloudy" (weather-report-description r)))))

(test geocode-city-returns-nil-when-no-results
  "When the geocoding API returns no hits, GEOCODE-CITY yields NIL."
  (let ((empty-response (make-hash-table :test 'equal)))
    (setf (gethash "results" empty-response) #())
    (cl:flet ((stub (url params)
                (declare (ignore url params))
                empty-response))
      (cl:let ((original (symbol-function 'weather-app::http-get-json)))
        (unwind-protect
             (progn
               (setf (symbol-function 'weather-app::http-get-json) #'stub)
               (is (null (geocode-city "Nowheresville"))))
          (setf (symbol-function 'weather-app::http-get-json) original))))))

(test fetch-current-weather-formats-coordinates-without-exponent-marker
  "Latitude/longitude must reach the forecast API as plain decimals,
not as CL's default '30.26715d0'-style printed double-floats."
  (cl:let ((captured-params nil))
    (cl:flet ((geocode-stub (city)
                (declare (ignore city))
                (values 30.26715d0 -97.74306d0 "Austin" "United States"))
              (http-stub (url params)
                (declare (ignore url))
                (setf captured-params params)
                (cl:let ((response (make-hash-table :test 'equal))
                         (current (make-hash-table :test 'equal)))
                  (setf (gethash "temperature" current) 20.0
                        (gethash "windspeed"  current) 5.0
                        (gethash "weathercode" current) 0
                        (gethash "current_weather" response) current)
                  response)))
      (cl:let ((orig-geocode (symbol-function 'weather-app::geocode-city))
               (orig-http (symbol-function 'weather-app::http-get-json)))
        (unwind-protect
             (progn
               (setf (symbol-function 'weather-app::geocode-city) #'geocode-stub
                     (symbol-function 'weather-app::http-get-json) #'http-stub)
               (fetch-current-weather "Austin")
               (cl:let ((lat (cdr (assoc "latitude" captured-params :test #'string=)))
                        (lon (cdr (assoc "longitude" captured-params :test #'string=))))
                 (is (stringp lat))
                 (is (stringp lon))
                 (is (null (search "d" lat))
                     "latitude string ~S must not contain a CL exponent marker" lat)
                 (is (null (search "d" lon))
                     "longitude string ~S must not contain a CL exponent marker" lon)))
          (setf (symbol-function 'weather-app::geocode-city) orig-geocode
                (symbol-function 'weather-app::http-get-json) orig-http))))))

(test fetch-current-weather-returns-nil-when-city-unknown
  "FETCH-CURRENT-WEATHER returns NIL when the city cannot be geocoded."
  (cl:flet ((stub (city)
              (declare (ignore city))
              (values nil nil nil nil)))
    (cl:let ((original (symbol-function 'weather-app::geocode-city)))
      (unwind-protect
           (progn
             (setf (symbol-function 'weather-app::geocode-city) #'stub)
             (is (null (fetch-current-weather "Nowheresville"))))
        (setf (symbol-function 'weather-app::geocode-city) original)))))
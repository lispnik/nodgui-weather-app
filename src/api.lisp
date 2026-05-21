(in-package #:weather-app)

(defparameter *geocoding-url* "https://geocoding-api.open-meteo.com/v1/search")
(defparameter *forecast-url* "https://api.open-meteo.com/v1/forecast")

(defstruct weather-report
  city
  country
  temperature
  windspeed
  weathercode
  description)

(defvar *weather-code-table*
  '((0 . "Clear sky")
    (1 . "Mainly clear")
    (2 . "Partly cloudy")
    (3 . "Overcast")
    (45 . "Fog")
    (48 . "Depositing rime fog")
    (51 . "Light drizzle")
    (53 . "Moderate drizzle")
    (55 . "Dense drizzle")
    (56 . "Light freezing drizzle")
    (57 . "Dense freezing drizzle")
    (61 . "Slight rain")
    (63 . "Moderate rain")
    (65 . "Heavy rain")
    (66 . "Light freezing rain")
    (67 . "Heavy freezing rain")
    (71 . "Slight snow fall")
    (73 . "Moderate snow fall")
    (75 . "Heavy snow fall")
    (77 . "Snow grains")
    (80 . "Slight rain showers")
    (81 . "Moderate rain showers")
    (82 . "Violent rain showers")
    (85 . "Slight snow showers")
    (86 . "Heavy snow showers")
    (95 . "Thunderstorm")
    (96 . "Thunderstorm with slight hail")
    (99 . "Thunderstorm with heavy hail")))

(defun weather-code-description (code)
  "Translate an Open-Meteo WMO weather CODE into a human-readable string."
  (or (cdr (assoc code *weather-code-table*))
      "Unknown conditions"))

(defun http-get-json (url params)
  "GET URL with PARAMS (alist) and parse the JSON response into a hash table."
  (let* ((query (quri:url-encode-params params))
         (full-url (format nil "~A?~A" url query))
         (body (dex:get full-url)))
    (com.inuoe.jzon:parse body)))

(defun get-first-result (results)
  "Pull the first geocoding result out of the API's hash-table response."
  (let ((arr (gethash "results" results)))
    (when (and arr (plusp (length arr)))
      (aref arr 0))))

(defun geocode-city (city)
  "Resolve CITY to (values latitude longitude name country).
Returns NIL when the city cannot be found."
  (let* ((response (http-get-json *geocoding-url*
                                  `(("name" . ,city)
                                    ("count" . "1")
                                    ("language" . "en")
                                    ("format" . "json"))))
         (hit (get-first-result response)))
    (when hit
      (values (gethash "latitude" hit)
              (gethash "longitude" hit)
              (gethash "name" hit)
              (gethash "country" hit)))))

(defun fetch-current-weather (city)
  "Fetch the current weather for CITY as a WEATHER-REPORT, or NIL if not found."
  (multiple-value-bind (lat lon name country) (geocode-city city)
    (unless lat
      (return-from fetch-current-weather nil))
    (let* ((response (http-get-json *forecast-url*
                                    `(("latitude" . ,(format nil "~F" lat))
                                      ("longitude" . ,(format nil "~F" lon))
                                      ("current_weather" . "true"))))
           (current (gethash "current_weather" response)))
      (unless current
        (return-from fetch-current-weather nil))
      (let ((code (truncate (gethash "weathercode" current))))
        (make-weather-report
         :city name
         :country country
         :temperature (gethash "temperature" current)
         :windspeed (gethash "windspeed" current)
         :weathercode code
         :description (weather-code-description code))))))
(defpackage #:weather-app/tests
  (:use #:cl #:fiveam)
  (:import-from #:weather-app
                #:weather-code-description
                #:weather-report
                #:make-weather-report
                #:weather-report-city
                #:weather-report-country
                #:weather-report-temperature
                #:weather-report-windspeed
                #:weather-report-description
                #:fetch-current-weather
                #:geocode-city)
  (:export #:run-tests
           #:weather-app-suite))
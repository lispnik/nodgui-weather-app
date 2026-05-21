(defpackage #:weather-app
  (:use #:cl)
  (:export #:main
           #:start
           #:geocode-city
           #:fetch-current-weather
           #:weather-report
           #:weather-report-city
           #:weather-report-country
           #:weather-report-temperature
           #:weather-report-windspeed
           #:weather-report-weathercode
           #:weather-report-description
           #:weather-code-description
           #:build-bundle))

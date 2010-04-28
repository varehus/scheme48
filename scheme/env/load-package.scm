; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

(define (ensure-loaded . structs)
  (force-output (current-output-port))		; avoid interleaved output
  (let ((out (current-noise-port)))
    (for-each (lambda (package)
		(display #\[ out)
		(display (package-name package) out)
		(compile-package package)
		(invoke-package package)
		(set-package-loaded?! package #t)
		;; do this lazily?
		(freeze-template! (package-visit-template package) package)
		(freeze-template! (package-invoke-template package) package)
		(walk-population check-structure
				 (package-clients package))
		(display #\] out)
		(newline out))
	      (collect-packages structs
				(lambda (package)
				  (not (package-loaded? package)))
				(lambda (struct phase) #t)))))

(define (invoke-package package)
  (invoke-package-template package package (package-invoke-template package)))

(define (visit-package package)
  (invoke-package-template package 
			   (comp-env-next-phase (package->environment package))
			   (package-visit-template package)))

(define (invoke-package-template package env template)
  (with-interaction-environment 
   package
   (lambda ()
     (invoke-closure
      (make-closure
       ;; #t means warn about undefined variables
       (link template env #t)
       (package-uid package))))))

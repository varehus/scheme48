; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.


; This file has to be loaded into the initial-image before any use of
; DEFINE-STRUCTURE.  Compare with alt/init-defpackage.scm.

; The procedure given to DEFINE-SYNTACTIC-TOWER-MAKER is called when
; a DEFINE-STRUCTURE form is evaluated.

(define-syntactic-tower-maker
  (let ((package-syntactic-tower
	 (*structure-ref packages 'package-syntactic-tower))
	(make-simple-interface
	  (*structure-ref interfaces 'make-simple-interface))
	(package (interaction-environment)))
    (lambda (clauses id)
      (if (null? clauses)
	  ;; (make-syntactic-tower eval-node (list scheme) id)
	  (package-syntactic-tower package)
	  (cons (*structure-ref evaluation 'eval-node)
		(delay
		  (let ((package (eval `(a-package ,(if id
							`(for-syntax ,id)
							'(for-syntax))
						   ,@clauses)
				       package)))
		    (ensure-loaded (make-structure package
						   (lambda ()
						     (make-simple-interface #f '()))
						   'for-syntax))
		    package)))))))

(define-reader read)


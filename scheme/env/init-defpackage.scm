; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.


; This file has to be loaded into the initial-image before any use of
; DEFINE-STRUCTURE.  Compare with alt/init-defpackage.scm.

; The procedure given to DEFINE-SYNTACTIC-TOWER-MAKER is called when
; a DEFINE-STRUCTURE form is evaluated.

(define-syntactic-tower-maker
  (let ((comp-env-tower
	  (*structure-ref compiler-envs 'comp-env-tower))
	(make-simple-interface
	  (*structure-ref interfaces 'make-simple-interface))
	(env (interaction-environment)))
    (lambda (clauses id)
	    (if (null? clauses)
		;; (make-syntactic-tower eval (list scheme) id)
		(comp-env-tower (package->environment env))
		(cons (*structure-ref evaluation 'eval-node)
		      (delay
			(let ((package (eval `(a-package ,(if id
							      `(for-syntax ,id)
							      '(for-syntax))
							 ,@clauses)
					     env)))
			  (ensure-loaded (make-structure package
							 (lambda ()
							   (make-simple-interface #f '()))
							 'for-syntax))
			  package)))))))

(define-reader read)


; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.


; This file has to be loaded into the initial-image before any use of
; DEFINE-STRUCTURE.  Compare with alt/init-defpackage.scm.

; The procedure given to DEFINE-SYNTACTIC-TOWER-MAKER is called when
; a DEFINE-STRUCTURE form is evaluated.

(define-syntactic-tower-maker
  (let ((package-syntactic-tower
	 (*structure-ref packages 'package-syntactic-tower))
	(package (interaction-environment)))
    (lambda (for-syntax-alist id)
      (cond
       ((not for-syntax-alist) 
	(vector (*structure-ref evaluation 'compile-syntax-node)
		(*structure-ref load-packages 'ensure-loaded)		  
		#f))
       ((null? for-syntax-alist)
	  ;; (make-syntactic-tower eval-node ensure-loaded (list scheme) id)
	(package-syntactic-tower package))
       (else
	(vector (*structure-ref evaluation 'compile-syntax-node)
		(*structure-ref load-packages 'ensure-loaded)		  
		(map (lambda (p)
		       (cons (car p)
			     (lambda ()
			       (map (lambda (struct)
				      (eval struct package))
				    (cdr p)))))
		     for-syntax-alist)))))))

(define-reader read)


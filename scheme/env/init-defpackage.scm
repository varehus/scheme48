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
      (if (null? for-syntax-alist)
	  ;; (make-syntactic-tower eval-node (list scheme) id)
	  (package-syntactic-tower package)
	  (cons (*structure-ref evaluation 'eval-node)
		(map (lambda (p)
		       (cons (car p)
			     (lambda ()
			       (let ((structures
				      (map (lambda (struct)
					     (eval struct package))
					   (cdr p))))
				 (for-each ensure-loaded structures)
				 structures))))
		     for-syntax-alist))))))

(define-reader read)


; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

(define-usual-macro 'syntax-rules
  (make-explicit-renaming-transformer/4
   (lambda (exp name? r c)
     (let ((%quote        (r 'quote))
	   (%cons         (r 'cons))
	   (%make-explicit-renaming-transformer/4 (r 'make-explicit-renaming-transformer/4)))
       
       (if (pair? (cdr exp))
	   (let ((subkeywords (cadr exp))
		 (rules (cddr exp)))
	     (if (and (list? subkeywords)
		      (every name? subkeywords))
		 (cond
		  ((process-rules exp name? r c)
		   => (lambda (code)
			`(,%make-explicit-renaming-transformer/4 ,code)))
		  (else exp))
		 exp))
	   exp)))))

(define (process-rules exp name? r c)
  (let ((%quote        (r 'quote))
	(%code-quote   (r 'code-quote))

	(%cons         (r 'cons))
	(%lambda       (r 'lambda))
	(%apply-rules  (r 'apply-rules))

	(%input        (r 'input))
	(%name?	       (r 'name?))
	(%rename       (r 'rename))
	(%compare      (r 'compare)))
    (cond
     ((compile-rules exp
		     (lambda (n)
		       (and (name? n)
			    (c n (r '...)))))
      => (lambda (compiled)
	   `(,%lambda (,%input ,%name? ,%rename ,%compare)
		      (,%apply-rules ,%input
				     (,%code-quote ,compiled)
				     ,%name?
				     ,%rename
				     ,%compare))))
     (else #f))))



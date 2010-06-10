; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

; Names (symbols) and generated names.

(define (name? thing)
  (or (symbol? thing)
      (generated? thing)))

; Generated names

; Generated names make lexically-scoped macros work.  They're the same
; as what Alan Bawden and Chris Hanson call "aliases".  The parent
; field is always another name (perhaps generated).  The parent chain
; provides an access path to the name's binding, should one ever be
; needed.  That is: If name M is bound to a transform T that generates
; name G as an alias for name N, then M is (generated-parent-name G),
; so we can get the binding of G by accessing the binding of N in T's
; environment of closure, and we get T by looking up M in the
; environment in which M is *used*.

(define-record-type generated :generated
  (make-generated name parent-phase token env parent-name)
  generated?
  (name        generated-name)
  ;; phase at which generated-parent-name was looked up
  (parent-phase generated-parent-phase) 
  (token       generated-token)
  ;; this is the definition environment of the parent
  (env	       generated-env)
  (parent-name generated-parent-name))

(define-record-discloser :generated
  (lambda (name)
    (list 'generated
	  (generated-name name)
	  (generated-parent-phase name)
	  (generated-uid name) (generated-env name)
	  (generated-parent-name name))))

(define (generate-name name parent-phase env parent-name)
  (make-generated name parent-phase (cons #f #f) env parent-name))

(define (generate-name-with-uid name parent-phase env parent-name uid) ;for bcomp/qualified.scm
  (make-generated name parent-phase (cons uid #f) env parent-name))

(define (generated-uid generated-name)
  (let ((token (generated-token generated-name)))
    (or (car token)
	(atomically
	 (let ((uid (provisional-car *generated-uid*)))
	   (provisional-set-car! *generated-uid* (+ uid 1))
	   (set-car! token uid)
	   uid)))))

(define *generated-uid* (list 0))

(define (name->symbol name)
  (if (symbol? name)
      name
      (string->symbol (string-append (symbol->string
				       (name->symbol (generated-name name)))
				     "##"
				     (number->string (generated-uid name))))))

(define (name-hash name)
  (cond ((symbol? name)
	 (string-hash (symbol->string name)))
	((generated? name)
	 (name-hash (generated-name name)))
	(else
	 (assertion-violation 'name-hash "invalid name" name))))

(define make-name-table
  (make-table-maker eq? name-hash))

; This is for the name normalization in package.scm:

(define (generated-hash p)
  (+ (* 11 (symbol-hash (car p)))
     (cdr p)))

(define (generated=? p1 p2)
  (and (eq? (car p1) (car p2))
       (eqv? (cdr p1) (cdr p2))))

(define make-generated-name-table
  (make-table-maker generated=? generated-hash))

(define (generated-name-table-set! table name val)
  (table-set! table (cons (generated-name name)
			  (generated-uid name))
	      val))

(define (generated-name-table-ref table name)
  (table-ref table (cons (generated-name name) (generated-uid name))))

; Used by QUOTE to turn generated names back into symbols

(define (desyntaxify thing)
  (cond ((or (boolean? thing) (null? thing) (number? thing)
	     (symbol? thing) (char? thing))
	 thing)
	((string? thing)
	 (make-immutable! thing))
	((generated? thing)
	 (desyntaxify (generated-name thing)))
	((pair? thing)
	 (make-immutable!
	  (cons (desyntaxify (car thing))
		(desyntaxify (cdr thing)))))
	((vector? thing)
	 (make-immutable!
	  (let ((new (make-vector (vector-length thing) #f)))
	    (let loop ((i 0))
	      (if (>= i (vector-length thing))
		  new
		  (begin
		    (vector-set! new i (desyntaxify (vector-ref thing i)))
		    (loop (+ i 1))))))))
	(else
	 (warning 'desyntaxify "invalid datum in quotation" thing)
	 thing)))


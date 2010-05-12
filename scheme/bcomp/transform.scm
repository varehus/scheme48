; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

; Transforms

; A transform represents a source-to-source rewrite rule: either a
; macro or an in-line procedure.

(define-record-type macro-transform :macro-transform
  (really-make-macro-transform xformer env id)
  macro-transform?
  (xformer   macro-transform-procedure)
  (env	     macro-transform-env)
  (id	     macro-transform-id))

(define-record-discloser :macro-transform
  (lambda (m) (list 'macro-transform (macro-transform-id m))))

(define (make-transform/macro thing env type id)
  (let ((type (if (or (pair? type)
		      (symbol? type))
		  (sexp->type type #t)
		  type)))
    (call-with-values
	(lambda ()
	  (if (pair? thing)
	      (values (car thing) (cdr thing))
	      (values thing #f)))
      (lambda (transformer aux-names)
	;; The usual old-style transformers take 3 args: exp rename compare.
	;; However, syntax-rules-generated transformers need a 4th arg, name?.
	;; Distinguish between the two kinds.
	(let ((proc
	       (cond
		((explicit-renaming-transformer/4? transformer)
		 (explicit-renaming-transformer/4-proc transformer))
		(else ; standard explicit-renaming transformers take only 3 args
		 (lambda (exp name? rename compare)
		   (transformer exp rename compare))))))
	  (make-immutable!
	   (really-make-macro-transform proc env id)))))))

; for backwards compatibility with the PreScheme compiler
(define (make-transform thing env type source id)
  (make-transform/macro thing env syntax-type id))

(define-record-type inline-transform :inline-transform
  (really-make-inline-transform xformer env type aux-names source id)
  inline-transform?
  (xformer   inline-transform-procedure)
  (env	     inline-transform-env)
  (type	     inline-transform-type)
  (aux-names inline-transform-aux-names) ;for reification
  (source    inline-transform-source)    ;for reification
  (id	     inline-transform-id))

(define-record-discloser :inline-transform
  (lambda (m) (list 'inline-transform (inline-transform-id m))))

(define (make-transform/inline xformer aux-names env type source id)
  (make-immutable!
   (really-make-inline-transform xformer env type aux-names source id)))

; See also: Rees, "Implementing Lexically Scoped Macros",
; Lisp Pointers VI(1), January-March 1993
(define (maybe-apply-macro-transform transform exp parent-name env-of-use env-of-use-phase)
  (let* ((token (cons #f #f))
	 (new-env (bind-aliases token transform env-of-use))
	 (rename (make-name-generator (macro-transform-env transform)
				      token
				      parent-name
				      env-of-use-phase))
	 (compare (make-keyword-comparator new-env)))
    (values ((macro-transform-procedure transform) exp name? rename compare)
	    new-env)))

(define (apply-inline-transform transform exp parent-name)
  (let* ((env (inline-transform-env transform))
	 (rename (make-name-generator env (cons #f #f) parent-name 0)))
    ((inline-transform-procedure transform) exp env rename)))

; Two keywords are the same if:
;  - they really are the same
;  - neither one is bound and they have the same symbol in the source
;  - they are bound to the same denotation (macro or location or ...)

(define (make-keyword-comparator environment)
  (lambda (name1 name2)
    (or (eqv? name1 name2)
	(and (name? name1)	; why might they not be names?
	     (name? name2)
	     (let ((v1 (lookup environment name1))
		   (v2 (lookup environment name2)))
	       (if v1
		   (and v2 (same-denotation? v1 v2))
		   (and (not v2)
			(equal? (name->source-name name1)
				(name->source-name name2)))))))))

; Get the name that appeared in the source.

(define (name->source-name name)
  (if (generated? name)
      (name->source-name (generated-name name))
      name))
				       
; The env-of-definition for macros defined at top-level is a package,
; and the package system will take care of looking up the generated
; names.

(define (bind-aliases token transform env-of-use)
  (let ((env-of-definition (macro-transform-env transform)))
    (if (compiler-env? env-of-definition)
	(let ((phase-of-use (comp-env-phase env-of-use)))
	  (if (not (= phase-of-use (comp-env-phase env-of-definition)))
	      (assertion-violation 'bind-aliases "phase mismatch" env-of-use env-of-definition))
	  (make-compiler-env
	   (lambda (name phase)
	     (if (not (= phase phase-of-use))
		 (assertion-violation 'bind-aliases "lookup phase mismatch" env-of-use env-of-definition phase))
	     (if (and (generated? name)
		      (eq? (generated-token name)
			   token))
		 (lookup env-of-definition (generated-name name))
		 (lookup env-of-use name)))
	   (lambda (name type . rest)
	     (assertion-violation 'bind-aliases "no definitions allowed" name))
	   #f
	   phase-of-use))
	env-of-use)))

; Generate names for bindings reached in ENV reached via PARENT-NAME.
; The names are cached to preserve identity if they are bound.  TOKEN
; is used to identify names made by this generator.

(define (make-name-generator env token parent-name parent-phase)
  (let ((alist '()))			;list of (symbol . generated)
    (lambda (name)
      (if (name? name)
	  (let ((probe (assq name alist)))
	    (if probe
		(cdr probe)
		(let ((new-name (make-generated name
						parent-phase
						token env parent-name)))
		  (set! alist (cons (cons name new-name)
				    alist))
		  new-name)))
	  (assertion-violation 'make-name-generator
			       "non-name argument to rename procedure"
			       name parent-name parent-phase)))))


; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

; Qualified names
; 
; A qualified name is a generated name that has been translated into a path.
; For example, if syntax A introduces a reference to procedure B, then the
; reference to B, as a qualified name, will be #(>> (A B)).  If B refers to
; C and is substituted in-line, then the reference to C is #(>> (A B C)).
; The binding for C can be located by going to the structure which supplies A,
; finding where it gets B from, and then looking up C there.

; The path is always relative to a base package at phase 0.  (Note
; that syntax bindings, even though they're bound to phase-1
; expressions, are bound to phase-0 identifiers.  See comments in
; package-undef.scm for details.)

; Each path element also contains a phase difference to its parent,
; and an optional uid.

; These can't be records because they the linker produces literals of them.

; Just like a generated name, a qualified name can also simply a symbol.

; `path' is a list of pairs of phase delta, name

; The phase is absolute; typically the last element has a phase that's
; irrelevant (and thus #f) - it's phase is determined through resolution.

; We follow the name to the path forward along the list.
(define (make-qualified path)
  (vector '>> path))

(define (qualified? thing)
  (and (vector? thing)
       (= (vector-length thing) 2)))

(define (qualified-path q) (vector-ref q 1))

(define (path-element-phase el) (vector-ref el 0))
(define (path-element-name el) (vector-ref el 1))
(define (path-element-uid el) (vector-ref el 2))

; uid may be #f
(define (make-path-element phase name uid)
  (vector phase name uid))

(define (qualified-root-name q)
  (if (qualified? q)
      (path-element-name (car (qualified-path q)))
      q))

; Convert an alias (generated name) to S-expression form ("qualified name").

; We expect the generated name's name (not the parent name) to be bound in env.
(define (name->qualified name env)
  (cond ((not (generated? name))
	 name)
	((let ((d0 (generic-lookup env name))
	       (d1 (generic-lookup env (generated-name name))))
	   (and d0 d1 (same-denotation? d0 d1)))
	 (generated-name name))   ;+++
	(else
	 ;; since name is bound in env, we need to shift down to find the parent
	 (make-qualified (generated->path name env)))))

; As an optimization, we elide intermediate steps in the lookup path
; when possible.  E.g.
;     #(>> (define-record-type define-accessors define-accessor record-ref))
; is replaced with
;     #(>> (define-record-type record-ref))

; We expect the generated name's name (not the parent name) to be bound in env.
(define (generated->path name env)
  (let loop ((name name) (env env) (phase (env-phase env)) (path '()))
    (if (generated? name)
	(let ((parent (generated-parent-name name))
	      (parent-phase (generated-parent-phase name)))
	  (if (and (environment-stable? env) 
		   (let ((b1 (generic-lookup env name))
			 (b2 (generic-lookup env parent)))
		     (and b1
			  b2
			  (or (same-denotation? b1 b2)
			      (and (binding? b1)
				   (binding? b2)
				   (let ((s1 (binding-static b1))
					 (s2 (binding-static b2)))
				     (or (and (inline-transform? s1)
					      (inline-transform? s2)
					      (eq? (inline-transform-env s1)
						   (inline-transform-env s2)))
					 (and (eq? s1 'syntax)
					      (eq? s2 'syntax)
					      (eq? (macro-transform-env (contents (binding-place b1)))
						   (macro-transform-env (contents (binding-place b2))))))))))))
	      (loop parent env phase path) ;+++
	      (loop parent (generated-env name) (generated-parent-phase name)
		    (cons (make-path-element phase (generated-name name) (generated-uid name))
			  path))))
	(cons (make-path-element phase name #f) path))))

; --------------------
; Convert a qualified name to an alias.

; Note that a roundtrip generated -> qualified -> generated does not
; preserve identity.

(define (qualified->name qualified env)
  (if (not (qualified? qualified))
      qualified
      (let* ((path (qualified-path qualified))
	     (first (car path)))	; can't be empty
	(let loop ((path (cdr path))	
		   (env env)
		   (generated 
		    (cond
		     ((path-element-uid first)
		      => (lambda (uid)
			   (generate-name-with-uid (path-element-name first)
						   (path-element-phase first)
						   env #f uid)))
		     (else (path-element-name first))))
		   (phase (path-element-phase first)))
	  (if (null? path)
	      generated
	      (let ((el (car path))
		    (env (get-qualified-env (env-bump-phase env (- phase (env-phase env)))
					    generated)))
		(loop (cdr path)
		      env
		      (generate-name-with-uid (path-element-name el) phase env generated 
					      (path-element-uid el))
		      (path-element-phase el))))))))

(define (get-qualified-env env parent)
  (let ((binding (generic-lookup env parent)))
    (if (binding? binding)
	(let ((static (binding-static binding)))
	  (cond ((inline-transform? static)
		 (inline-transform-env static))
		((eq? static 'syntax)
		 (macro-transform-env (contents (binding-place binding))))
		((structure? static)
		 static)
		(else
		 (assertion-violation 'get-qualified-env "invalid qualified reference"
				      env parent static))))
	(assertion-violation 'get-qualified-env "invalid qualified reference"
			     env parent binding))))


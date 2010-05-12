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
; The phase is the phase difference from the previous element to this one.
; We follow the name to the path forward along the list.
(define (make-qualified path)
  (vector '>> path))

(define (qualified? thing)
  (and (vector? thing)
       (= (vector-length thing) 2)))

(define (qualified-path q) (vector-ref q 1))

(define (path-element-phase-delta el) (vector-ref el 0))
(define (path-element-name el) (vector-ref el 1))
(define (path-element-uid el) (vector-ref el 2))

; uid may be #f
(define (make-path-element phase-delta name uid)
  (vector phase-delta name uid))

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
	 (make-qualified (generated->path name env '())))))

; As an optimization, we elide intermediate steps in the lookup path
; when possible.  E.g.
;     #(>> (define-record-type define-accessors define-accessor record-ref))
; is replaced with
;     #(>> (define-record-type record-ref))

; We expect the generated name's name (not the parent name) to be bound in env.
(define (generated->path name env path)
  (if (generated? name)
      (let ((parent (generated-parent-name name))
	    (level (generated-level name)))
	(if (and (environment-stable? env) 
		 (let ((b1 (generic-lookup env name))
		       ;; see comment in `name->qualified'
		       (b2 (generic-lookup (env-bump-phase env (- level)) parent)))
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
	    (generated->path parent env path) ;+++
	    (generated->path parent (generated-env name)
			     (cons (make-path-element level (generated-name name) (generated-uid name))
				   path))))
      (cons (make-path-element 0 name #f) path)))

; --------------------
; Convert a qualified name to an alias.

; Note that a roundtrip generated -> qualified -> generated does not
; preserve identity.

(define (qualified->name qualified env)
  (if (not (qualified? qualified))
      qualified
      (let recur ((path (reverse (qualified-path qualified))) ; can't be empty
		  (env env))
	(let ((el (car path)))
	  (let ((name (path-element-name el))
		(level (path-element-phase-delta el))
		(uid (path-element-uid el)))
	    (if (null? (cdr path))
		(generate-name-with-uid name level env #f uid)
		(let ((parent (recur (cdr path)
				     (env-bump-phase env (- level)))))
		  (generate-name-with-uid name level
					  (get-qualified-env (env-bump-phase (generated-env parent)
									     (generated-level parent))
							     (generated-name parent))
					  parent uid))))))))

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

  



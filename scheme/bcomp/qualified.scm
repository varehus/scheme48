; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

; Qualified names
; 
; A qualified name is a generated name that has been translated into a path.
; For example, if syntax A introduces a reference to procedure B, then the
; reference to B, as a qualified name, will be #(>> A B).  If B refers to
; C and is substituted in-line, then the reference to C is #(>> #(>> A B) C).
; The binding for C can be located by going to the structure which supplies A,
; finding where it gets B from, and then looking up C there.

; These can't be records because they are included in linked images.

(define (make-qualified transform-name level sym uid)
  (vector '>> transform-name level sym uid))

(define (qualified? thing)
  (and (vector? thing)
       (= (vector-length thing) 5)
       (eq? (vector-ref thing 0) '>>)))

(define (qualified-parent-name q) (vector-ref q 1))
; phase difference between parent name and symbol
(define (qualified-level q) (vector-ref q 2))
(define (qualified-symbol q) (vector-ref q 3))
(define (qualified-uid q) (vector-ref q 4))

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
	 (let ((level (generated-level name)))
	   ;; since name is bound in env, we need to shift down to find the parent
	   (make-qualified (qualify-parent (generated-parent-name name)
					   (env-bump-phase env (- level)))
			   level
			   (generated-name name)
			   (generated-uid name))))))

; As an optimization, we elide intermediate steps in the lookup path
; when possible.  E.g.
;     #(>> #(>> #(>> define-record-type define-accessors)
;              define-accessor)
;         record-ref)
; is replaced with
;     #(>> define-record-type record-ref)

; We expect the generated name's name (not the parent name) to be bound in env.
(define (qualify-parent name env)
  (let recur ((name name) (env env))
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
	      (recur parent env)	;+++
	      (make-qualified (recur parent (generated-env name))
			      level
			      (generated-name name)
			      (generated-uid name))))
	name)))

; --------------------
; Convert a qualified name #(>> parent-name symbol) to an alias.

; Note that a roundtrip generated -> qualified -> generated does not
; preserve identity.

(define (qualified->name qualified env)
  (let recur ((name qualified)
	      (env env))
    (if (qualified? name)
	(let* ((level (qualified-level name))
	       (parent (recur (qualified-parent-name name)
			      (env-bump-phase env (- level)))))
	  (generate-name-with-uid (qualified-symbol name)
				  level
				  (get-qualified-env (env-bump-phase (generated-env parent)
								     (generated-level parent))
						     (generated-name parent))
				  parent
				  (qualified-uid name)))
	(generate-name name 0 env #f))))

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

  



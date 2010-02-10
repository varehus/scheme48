; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

(define (compile-package package)
  (check-package-for-duplicates! package)
  (receive (expanded for-syntax) (expand-package package)
    (let ((name (package-name package))
	  (uid (package-uid package)))
      (set-package-invoke-template! package
				    (compile-forms ((get-optimizer
						     (package-optimizer-names package))
						    expanded
						    package)
						   name uid))
      (set-package-visit-template! package
				   (compile-syntax-forms for-syntax name uid)))))

; First we map down the FORMS+FILES, adding the filenames to ENV and
; scanning the forms.  Then we walk down the list of scanned forms and
; expand all the macros.
;
; All of the reversing in the second step makes it so that we process the
; forms in there original order, to keep any errors or warnings in as
; appropriate an order as possible, and then return them in their original
; order.

(define (expand-package package)
  (let ((env (package->environment package)))
    (call-with-values
     (lambda ()
       (package-source package))
     (lambda (forms+files transforms needs-primitives?)
       (for-each (lambda (name)
		   (define-usual-transform package name))
		 transforms)
       ((or (package-expander package)
	    expand-forms) ; default expander
	env
	(if needs-primitives?
	    `((#f . ,(define-primitives env))
	      . ,forms+files)
	    forms+files))))))
		    
; NAME is the name of one of the usual Scheme macros (AND, OR, COND, and so
; forth).  This adds the appropriate transform to PACKAGE.

(define (define-usual-transform package name)
  (let ((loc
	 (comp-env-define! (package->environment package)
			   name
			   syntax-type
			   'syntax)))
    (set-contents! loc
		   (make-transform/macro (usual-transform name)
					 package
					 syntax-type
					 `(usual-transform ',name)
					 name))))
    
; This adds definitions of all operators to ENV and returns a list of forms
; that define the closed-compiled versions of those operators that have such.
; It also adds a definition of ALL-OPERATORS to a vector of all the primitive
; operators, mostly for later use by the debugger to identify which primop
; caused an exception.

(define (define-primitives env)

  (define-operators env)

  (comp-env-define! env 'all-operators vector-type)
  
  (let ((all-operators-node (expand 'all-operators env))
	(vector-set!-node (make-node operator/literal (get-primop 'vector-set!)))
	(procs '())
	(index 0))

    (define (make-define-primitive-node name env)
      (make-node operator/define
		 `(define ,(expand name env)
		    ,(make-node operator/primitive-procedure
				`(primitive-procedure ,name)))))

    (define (make-register-primitive name index env)
      (make-node operator/call
		 (cons vector-set!-node
		       (list all-operators-node
			     (make-node operator/literal index)
			     (expand name env)))))

    (walk-primops (lambda (name type primop)
		    (comp-env-define! env name type primop)
		    (set! procs
			  (cons (make-define-primitive-node name env)
				(cons
				 (make-register-primitive name index env)
				 procs)))
		    (set! index (+ 1 index))))

    (set! procs
	  (cons
	   (make-node
	    operator/define
	    `(define ,all-operators-node
	       ,(make-node operator/call
			   (cons (make-node operator/literal 
					    (get-primop 'make-vector))
				 (list (make-node operator/literal
						  index))))))
	   procs))

    procs))

(define (define-operators env)
  (table-walk (lambda (name op)
		(let ((type (operator-type op)))
		  (if (not (eq? (operator-type op) 'leaf))
		      (comp-env-define! env name (operator-type op) op))))
	      operators-table))

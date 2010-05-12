; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.


; define-enumeration macro

(define-syntax define-enumeration
  (lambda (form rename compare)
    (let ((name (cadr form))
          (components (list->vector (caddr form)))
          (conc (lambda things
                  (string->symbol (apply string-append
                                         (map (lambda (thing)
                                                (if (symbol? thing)
                                                    (symbol->string thing)
                                                    thing))
                                              things)))))
          (%define (rename 'define))
          (%define-syntax (rename 'define-syntax))
          (%begin (rename 'begin))
          (%quote (rename 'quote))
	  (%cons (rename 'cons))
	  (%let (rename 'let))
	  (%lambda (rename 'lambda))
	  (%cond (rename 'cond))
	  (%if (rename 'if))
	  (%<1 (rename '<))
	  (%vector-ref (rename 'vector-ref))
	  (%+1 (rename '+))
	  (%else (rename 'else))
	  (%cadr (rename 'cadr))
	  (%caddr (rename 'caddr)))
      (let ((e-name (conc name '- 'enumeration))
            (count (vector-length components)))
        `(,%begin (,%define-syntax ,name
                    (,%cons (,%let ((components (,%quote ,components)))
                             (,%lambda (e r c)
                               (,%let ((key (,%cadr e)))
                                (,%cond ((c key (,%quote components))
					  (r (,%quote ,e-name)))
					 ((c key (,%quote enum))
					  (,%let ((which (,%caddr e)))
						(,%let loop ((i 0)) ;vector-posq
						       (,%if (,%<1 i ,count)
							     (,%if (c which (,%vector-ref components i))
								   i
								   (loop (,%+1 i 1)))
							     ;; (syntax-violation 'enum "unknown enumerand name"
							     ;;               `(,(cadr e) ,(car e) ,(caddr e)))
							     e))))
					(,%else e)))))
                          (,%quote (,e-name))))  ;Auxiliary binding
                  (,%define ,e-name (,%quote ,components))
                  (,%define ,(conc name '- 'count) ,count)))))
  (begin define define-syntax quote cons))


(define-syntax components
  (cons (lambda (e r c) `(,(cadr e) components))
        '()))

(define-syntax enum
  (cons (lambda (e r c) 
          (if (not (= (length e) 3))
              '(syntax-violation 'enum "wrong number of arguments for enum" e)
              `(,(cadr e) enum ,(caddr e))))
        '()))

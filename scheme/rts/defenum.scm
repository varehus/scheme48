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
          (%quote1 (rename 'quote 1))
	  (%cons1 (rename 'cons 1))
	  (%let1 (rename 'let 1))
	  (%lambda1 (rename 'lambda 1))
	  (%cond1 (rename 'cond 1))
	  (%if1 (rename 'if 1))
	  (%<1 (rename '< 1))
	  (%vector-ref1 (rename 'vector-ref 1))
	  (%+1 (rename '+ 1))
	  (%else1 (rename 'else 1))
	  (%cadr1 (rename 'cadr 1))
	  (%caddr1 (rename 'caddr 1)))
      (let ((e-name (conc name '- 'enumeration))
            (count (vector-length components)))
        `(,%begin (,%define-syntax ,name
                    (,%cons1 (,%let1 ((components (,%quote1 ,components)))
                             (,%lambda1 (e r c)
                               (,%let1 ((key (,%cadr1 e)))
                                (,%cond1 ((c key (,%quote1 components))
					  (r (,%quote1 ,e-name)))
					 ((c key (,%quote1 enum))
					  (,%let1 ((which (,%caddr1 e)))
						(,%let1 loop ((i 0)) ;vector-posq
						       (,%if1 (,%<1 i ,count)
							     (,%if1 (c which (,%vector-ref1 components i))
								   i
								   (loop (,%+1 i 1)))
							     ;; (syntax-violation 'enum "unknown enumerand name"
							     ;;               `(,(cadr e) ,(car e) ,(caddr e)))
							     e))))
					(,%else1 e)))))
                          (,%quote1 (,e-name))))  ;Auxiliary binding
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


(define-syntax enumerand->name
  (syntax-rules ()
    ((enumerand->name ?enumerand ?type)
     (vector-ref (components ?type) ?enumerand))))

(define-syntax name->enumerand
  (syntax-rules ()
    ((name->enumerand ?name ?type)
     (lookup-enumerand (components ?type) ?name))))

(define (lookup-enumerand components name)
  (let ((len (vector-length components)))
    (let loop ((i 0))                   ;vector-posq
      (if (>= i len)
          #f
          (if (eq? name (vector-ref components i))
              i
              (loop (+ i 1)))))))

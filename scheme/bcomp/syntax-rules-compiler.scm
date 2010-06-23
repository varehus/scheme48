; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

; Returns the a list of compiled rules.  'ellipsis?' is a predicate
; that matches ellipses.  Returns #F if an error is found.

(define (compile-rules form ellipsis?)
  (let ((subkeywords (cadr form)))
    (let loop ((rules (cddr form)) (compiled '()))
      (if (null? rules)
          (reverse compiled)
	  (cond
	   ((compile-rule (car rules) subkeywords ellipsis?)
	    => (lambda (c)
		 (loop (cdr rules) (cons c compiled))))
	   (else #f))))))

(define (compile-rule rule subkeywords ellipsis?)
  (let ((pattern (cdar rule))
        (template (cadr rule)))
    (receive (pattern vars)
        (compile-pattern pattern subkeywords ellipsis?)
      (if pattern
          (receive (template referenced)
              (compile-template template vars ellipsis?)
            (if referenced ; template may legitimately be #f
                (cons pattern template)
                #f))
	  #f))))
                        
(define (compile-pattern pattern subkeywords ellipsis?)
  (let label ((pattern pattern) (vars '()) (rank 0))
    (cond ((name? pattern)
           (if (memq pattern subkeywords)
               (values pattern vars)
               (let ((var (make-pattern-variable pattern rank)))
                 (values var (cons var vars)))))
          ((vector? pattern)
           (receive (patterns vars)
               (label (vector->list pattern) vars rank)
             (values (make-vector-marker patterns)
                     vars)))
          ((not (pair? pattern))
           (values pattern vars))
          ((not (and (pair? (cdr pattern))
                     (ellipsis? (cadr pattern))))
           (receive (head vars)
               (label (car pattern) vars rank)
             (receive (tail vars)
                 (label (cdr pattern) vars rank)
               (values (cons head tail) vars))))
          ((null? (cddr pattern))
           (receive (compiled ellipsis-vars)
               (label (car pattern)
                      '()
                      (+ rank 1))
             (values (make-ellipsis-form compiled ellipsis-vars)
                     (union ellipsis-vars vars))))
          (else
           (values #f '())))))

(define (compile-template template vars ellipsis?)
  (call-with-current-continuation
    (lambda (quit)
      (let label ((template template)
                  (rank 0)
                  (referenced '()))         ; pattern variables referenced
        (cond ((name? template)
               (let ((x (lookup-pattern-variable template vars)))
                 (cond ((not x)
                        (values template referenced))
                       ((<= (pattern-variable-rank x)
                            rank)
                        (values x (cons x referenced)))
                       (else
                        (quit #f #f)))))
              ((vector? template)
               (receive (templates referenced)
                   (label (vector->list template) rank referenced)
                 (values (make-vector-marker templates)
                         referenced)))
              ((not (pair? template))
               (values template referenced))
              (else
               (let ((count (count-ellipsis (cdr template) ellipsis?)))
                 (receive (head head-referenced)
                     (label (car template)
                            (+ rank count)
                            '())
                   (receive (tail referenced)
                       (label (list-tail (cdr template) count)
                              rank
                              (union head-referenced referenced))
                     (values (cons (make-ellipsis-template head
                                                           count
                                                           head-referenced
                                                           rank
                                                           quit)
                                   tail)
                             referenced))))))))))

; Utilities

(define (union x y)
  (cond ((null? x)
         y)
        ((member (car x) y)
         (union (cdr x) y))
        (else
         (union (cdr x) (cons (car x) y)))))

(define (filter p l)
  (let label ((l l))
    (cond ((null? l)
           '())
          ((p (car l))
           (cons (car l) (label (cdr l))))
          (else
           (label (cdr l))))))

(define (lookup-pattern-variable v vars)
  (cond ((null? vars)
         #f)
        ((eq? v (pattern-variable-name (car vars)))
         (car vars))
        (else
         (lookup-pattern-variable v (cdr vars)))))

(define (count-ellipsis template ellipsis?)
  (let loop ((template template) (count 0))
    (if (and (pair? template)
             (ellipsis? (car template)))
        (loop (cdr template) (+ count 1))
        count)))

(define (make-ellipsis-template template count referenced rank quit)
  (if (= count 0)
      template
      (let ((ellipsis-vars (filter (lambda (var)
                                     (< rank
                                        (pattern-variable-rank var)))
                                   referenced)))
        (if (null? ellipsis-vars)
            (quit #f #f #f)
            (do ((template template (make-ellipsis-form template ellipsis-vars))
                 (count count (- count 1)))
                ((= count 0)
                 template))))))


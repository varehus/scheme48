; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

(define-test-suite interfaces-tests)

(define-test-case interface-ref interfaces-tests
  (let ((int (make-simple-interface 'names-only '(foo bar baz))))
    (receive (base-name type) (interface-ref int 'foo)
      (check base-name => 'foo))
    (receive (base-name type) (interface-ref int 'bar)
      (check base-name => 'bar))
    (receive (base-name type) (interface-ref int 'baz)
      (check base-name => 'baz))
    (receive (base-name type) (interface-ref int 'bla)
      (check base-name => #f))))

; lis has pairs (name . base-name)
(define (check-interface-names int lis)
  (let ((actual '()))
    (for-each-declaration (lambda (name base-name type)
			    (set! actual (cons (cons name base-name) actual)))
			  int)
    (check-that actual
		(is (cut lset= equal? <> <>)
		    lis))))

(define-test-case for-each-declaration interfaces-tests
  (check-interface-names (make-simple-interface 'names-only '(foo bar baz))
			 '((foo . foo)
			   (bar . bar)
			   (baz . baz))))

(define-test-case compound interfaces-tests
  (let ((int1 (make-simple-interface 'int1 '(foo bar)))
	(int2 (make-simple-interface 'int2 '(bla baz))))
    (check-interface-names (make-compound-interface 'int int1 int2)
			   '((foo . foo)
			     (bar . bar)
			     (baz . baz)
			     (bla . bla)))))

(define-test-case prefix interfaces-tests
  (check-interface-names ((make-modified-interface-maker '((prefix foo:)))
			  (make-simple-interface 'int '(bla baz)))
			 '((foo:bla . bla)
			   (foo:baz . baz))))

(define-test-case prefix-prefix interfaces-tests
  (check-interface-names ((make-modified-interface-maker '((prefix foo:) (prefix bar:)))
			  (make-simple-interface 'int '(bla baz)))
			 '((bar:foo:bla . bla)
			   (bar:foo:baz . baz))))

(define-test-case expose interfaces-tests
  (check-interface-names ((make-modified-interface-maker '((expose bla)))
			  (make-simple-interface 'int '(bla baz)))
			 '((bla . bla))))

(define-test-case hide interfaces-tests
  (check-interface-names ((make-modified-interface-maker '((hide bla)))
			  (make-simple-interface 'int '(bla baz)))
			 '((baz . baz))))

(define-test-case alias interfaces-tests
  (check-interface-names ((make-modified-interface-maker '((alias (bla bam))))
			  (make-simple-interface 'int '(bla baz)))
			 '((bla . bla)
			   (bam . bla)
			   (baz . baz))))

(define-test-case rename interfaces-tests
  (check-interface-names ((make-modified-interface-maker '((rename (bla bam))))
			  (make-simple-interface 'int '(bla baz)))
			 '((bam . bla)
			   (baz . baz))))

(define-test-case rename-rename interfaces-tests
  (check-interface-names ((make-modified-interface-maker '((rename (bra bam)) (rename (bla bra))))
			  (make-simple-interface 'int '(bla baz)))
			 '((bam . bla)
			   (baz . baz))))

(define-test-case rename-prefix interfaces-tests
  (check-interface-names ((make-modified-interface-maker '((rename (foo:bla bam)) (prefix foo:)))
			  (make-simple-interface 'int '(bla baz)))
			 '((bam . bla)
			   (foo:baz . baz))))

(define-test-case rename-alias interfaces-tests
  (check-interface-names ((make-modified-interface-maker '((rename (bla bra)) (alias (bla bam))))
			  (make-simple-interface 'int '(bla baz)))
			 '((bam . bla)
			   (bra . bla)
			   (baz . baz))))

(define-test-case rename-hide interfaces-tests
  (check-interface-names ((make-modified-interface-maker '((rename (bla bra)) (hide baz)))
			  (make-simple-interface 'int '(bla baz)))
			 '((bra . bla))))


(define-test-case type interfaces-tests
  (let ((int (make-simple-interface 'int `(bla (baz ,:integer) ((foo bar) ,:string)))))
    (check-interface-names int '((bla . bla)
				 (baz . baz)
				 (foo . foo)
				 (bar . bar)))
    (receive (base-name type) (interface-ref int 'bla)
      (check type => undeclared-type))
    (receive (base-name type) (interface-ref int 'baz)
      (check type => :integer))
    (receive (base-name type) (interface-ref int 'foo)
      (check type => :string))
    (receive (base-name type) (interface-ref int 'bar)
      (check type => :string))))

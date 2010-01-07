; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

; backwards compatibility for PreScheme compiler

; Of course, this really creates a *syntactic* tower.
(define (make-reflective-tower _eval structs id)
  (assert (eq? _eval eval))
  (let recur ((level 1))
    (cons eval-node
	  (delay
	    (make-simple-package structs
				 #t ; unstable
				 (recur (+ level 1))
				 `(for-syntax ,level ,id))))))


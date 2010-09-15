; Copyright (c) 1993-2008 by Richard Kelsey and Jonathan Rees. See file COPYING.

; The real definitions are parachuted in to avoid a circular
; dependency between the compiler and the run-time system.

(define sr-stx-cdr 'to-be-parachuted) ; avoid name conflict when flatfloading
(define make-pattern-env 'to-be-parachuted)
(define match? 'to-be-parachuted)
(define rewrite 'to-be-parachuted)
(define sr-datum->syntax 'to-be-parachuted)

(define (parachute-syntax-rules! the-sr-stx-cdr the-st-datum->syntax
				 the-make-pattern-env the-match? the-rewrite)
  (set! sr-stx-cdr the-sr-stx-cdr)
  (set! sr-datum->syntax the-st-datum->syntax)
  (set! make-pattern-env the-make-pattern-env)
  (set! match? the-match?)
  (set! rewrite the-rewrite))



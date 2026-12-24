#!/bin/sh
#|
exec csi -s "$0" "$@"
|#

; Copyright (c) 2026 gh-nate
; SPDX-License-Identifier: MIT

(import
  (chicken bitwise)
  (chicken io)
  (chicken process)
  (chicken process-context)
  (chicken string)
  (scheme process-context))

(define (process-status rc)
  (define (wait-signaled? x) (not (zero? (bitwise-and x 127))))
  (define (wait-signal x) (bitwise-and x 127))
  (define (wait-exit-status x) (arithmetic-shift x -8))
  (if (wait-signaled? rc)
      (values #f (wait-signal rc))
      (values #t (wait-exit-status rc))))

(define (checked-run cmd)
  (let-values
    (((ok? code) (process-status (system cmd))))
    (if ok?
      (unless (zero? code) (exit code))
      (begin (print "Terminated via signal " code) (exit #f)))))

(define pn (program-name))

(cond ((substring-index "git-bs" pn)
       (let* ((args (command-line-arguments))
              (intermediate
                (string-append
                  "git blame -L"
                  (car args)
                  ",+1 "
                  (list-ref args 1))))
         (if (and (= (length args) 3) (string=? "-f" (list-ref args 2)))
           (checked-run
             (string-append
               "git show "
               (car (string-split
                      (read-string #f (open-input-pipe intermediate))))))
           (checked-run intermediate))))
      ((substring-index "git-new" pn)
       (let ((branch-name (car (command-line-arguments))))
         (checked-run (string-append "git switch -c " branch-name))
         (checked-run (string-append "git push -u origin " branch-name))))
      ((substring-index "git-supplant" pn)
       (let ((branch-name (car (command-line-arguments))))
         (checked-run
           (string-append
             "git push -d origin "
             (string-chomp
               (read-string
                 #f
                 (open-input-pipe "git rev-parse --abbrev-ref HEAD")))))
         (checked-run "git branch --unset-upstream")
         (checked-run (string-append "git branch -D " branch-name))
         (checked-run (string-append "git branch -M " branch-name))
         (checked-run
           (string-append
             "git push --force --set-upstream origin "
             branch-name))))
      ((substring-index "git-zap" pn)
       (let ((branch-name (car (command-line-arguments))))
         (checked-run (string-append "git branch -D " branch-name))
         (checked-run (string-append "git push -d origin " branch-name)))))

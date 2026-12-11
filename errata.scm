; Copyright (c) 2026 gh-nate
; SPDX-License-Identifier: MIT

(import
  (chicken file)
  (chicken file posix)
  (chicken process-context))

;

(define home (string-append (get-environment-variable "HOME") "/"))

;

(delete-file* (string-append home "/.config/git/config"))

;

(define bin (string-append home ".local/bin/"))
(for-each
  (lambda (f) (let ((fp (string-append bin f))) (delete-file* fp)))
  '("git-bs" "git-new" "git-supplant" "git-zap" "t" "u"))

;

(print "Done.")

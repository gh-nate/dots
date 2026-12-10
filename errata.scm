; Copyright (c) 2026 gh-nate
; SPDX-License-Identifier: MIT

(import
  (chicken file)
  (chicken file posix)
  (chicken process-context)
  (chicken string))

;

(define home (conc (get-environment-variable "HOME") "/"))
(define bin (conc home ".local/bin/"))

;

(delete-file* (conc home "/.config/git/config"))

;

(for-each
  (lambda (f)
    (let ((fp (conc bin f))) (if (symbolic-link? fp) (delete-file fp))))
  '("git-bs" "git-new" "git-supplant" "git-zap" "u"))

;

(delete-file* (conc bin "t"))

;

(print "Done.")

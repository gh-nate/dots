#!/bin/sh
#|
exec csi -s "$0" "$@"
|#

; Copyright (c) 2026 gh-nate
; SPDX-License-Identifier: MIT

(import
  (chicken io)
  (chicken process)
  (chicken process-context)
  (chicken string))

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
           (system*
             (string-append
               "git show "
               (car (string-split
                      (read-string #f (open-input-pipe intermediate))))))
           (system* intermediate))))
      ((substring-index "git-new" pn)
       (let ((branch-name (car (command-line-arguments))))
         (system* (string-append "git switch -c " branch-name))
         (system* (string-append "git push -u origin " branch-name))))
      ((substring-index "git-supplant" pn)
       (let ((branch-name (car (command-line-arguments))))
         (system*
           (string-append
             "git push -d origin "
             (string-chomp
               (read-string
                 #f
                 (open-input-pipe "git rev-parse --abbrev-ref HEAD")))))
         (system* "git branch --unset-upstream")
         (system* (string-append "git branch -D " branch-name))
         (system* (string-append "git branch -M " branch-name))
         (system*
           (string-append
             "git push --force --set-upstream origin "
             branch-name))))
      ((substring-index "git-zap" pn)
       (let ((branch-name (car (command-line-arguments))))
         (system* (string-append "git branch -D " branch-name))
         (system* (string-append "git push -d origin " branch-name)))))

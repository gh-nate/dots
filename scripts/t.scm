#!/bin/sh
#|
exec csi -s "$0" "$@"
|#

; Copyright (c) 2026 gh-nate
; SPDX-License-Identifier: MIT

(import
  (chicken pathname)
  (chicken process)
  (chicken process-context))

(define arg (car (command-line-arguments)))

(when (string=? arg "-e")
      (set! arg (list-ref (command-line-arguments) 1))
      (process-execute
        "tmux"
        (list "new"
              "-A"
              "-c"
              arg
              "-s"
              (pathname-file arg)
              (get-environment-variable "EDITOR")
              "+se nu")))

(process-execute
  "tmux"
  (list "new" "-A" "-c" arg "-s" (pathname-file arg)))

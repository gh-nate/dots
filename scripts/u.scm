#!/bin/sh
#|
exec csi -s "$0" "$@"
|#

; Copyright (c) 2026 gh-nate
; SPDX-License-Identifier: MIT

(import
  (chicken bitwise)
  (chicken file)
  (chicken process)
  (chicken process-context)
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

(cond ((file-exists? "/etc/arch-release") (checked-run "sudo pacman -Syu"))
      ((file-exists? "/etc/debian_version")
       (begin
         (checked-run "sudo apt-get update")
         (checked-run "apt list --upgradable")
         (checked-run "sudo apt-get upgrade")))
      ((file-exists? "/usr/bin/ujust")
       (begin
         (checked-run "flatpak update")
         (checked-run "ujust update-system")
         (checked-run "ujust update-firmware")))
      ((file-exists? "/etc/zshrc_Apple_Terminal")
       (begin
         (checked-run "nix-channel --update")
         (checked-run "nix-env --upgrade --dry-run")
         (print "Run `nix-env --upgrade` if desired."))))

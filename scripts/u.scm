#!/bin/sh
#|
exec csi -s "$0" "$@"
|#

; Copyright (c) 2026 gh-nate
; SPDX-License-Identifier: MIT

(import (chicken file) (chicken process))

(cond ((file-exists? "/etc/arch-release") (system* "sudo pacman -Syu"))
      ((file-exists? "/etc/debian_version")
       (begin
         (system* "sudo apt-get update")
         (system* "apt list --upgradable")
         (system* "sudo apt-get upgrade")))
      ((file-exists? "/etc/zshrc_Apple_Terminal")
       (begin
         (system* "nix-channel --update")
         (system* "nix-env --upgrade --dry-run")
         (print "Run `nix-env --upgrade` if desired."))))

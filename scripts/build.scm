#!/bin/sh
#|
exec csi -s "$0" "$@"
|#

; Copyright (c) 2026 gh-nate
; SPDX-License-Identifier: MIT

(import
  (chicken file)
  (chicken process)
  (chicken process-context)
  (chicken string))

(unless (file-exists? "/etc/arch-release") (error "Unsupported!"))

; Manually verified for
; - https://codeberg.org/opentmux/opentmux/archive/vX.Y.tar.gz
; - https://gameoftrees.org/releases/portable/got-portable-X.Y.Z.tar.gz

(if (or (file-exists? "got/got") (file-exists? "tmux"))
  (begin (system* "make uninstall") (system* "make clean") (exit)))

(system*
  ; No `sudo` when running in fresh container as root.
  (conc (if (file-exists? "/usr/bin/sudo") "sudo " "")
        "pacman --needed -S base-devel libbsd libevent libmd ncurses util-linux-libs zstd"))

(define sh-prefix "sh ")
(let ((autogen-sh "autogen.sh"))
  (if (file-exists? autogen-sh) (system* (conc sh-prefix autogen-sh))))
(system*
  (conc sh-prefix
        "configure --prefix="
        (get-environment-variable "HOME")
        "/.local"))
(system* "make -j")
(system* "make install")

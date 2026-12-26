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

(define arch-linux? (file-exists? "/etc/arch-release"))
(define secureblue? (file-exists? "/usr/bin/ujust"))
(unless (or arch-linux? secureblue?) (error "Unsupported!"))

; Manually verified for
; - https://codeberg.org/opentmux/opentmux/archive/vX.Y.tar.gz
; - https://gameoftrees.org/releases/portable/got-portable-X.Y.Z.tar.gz
; - https://git.sr.ht/~sircmpwn/vim-classic/archive/vX.Y.Z.tar.gz

(when (or (file-exists? "got/got")
          (file-exists? "tmux")
          (file-exists? "src/vim"))
      (checked-run "make uninstall")
      (checked-run "make clean")
      (exit))

(if arch-linux?
  (checked-run
    (string-append
      (if (file-exists? "/usr/bin/sudo") "sudo " "")
      "pacman --needed -S base-devel libbsd libevent libmd ncurses util-linux-libs zstd")))
(if secureblue?
  (system
    "rpm-ostree install --idempotent -A libbsd-devel libevent-devel libretls-devel libuuid-devel ncurses-devel"))

(define sh-prefix "sh ")
(let ((autogen-sh "autogen.sh"))
  (if (file-exists? autogen-sh)
    (checked-run (string-append sh-prefix autogen-sh))))
(checked-run
  (string-append
    sh-prefix
    "configure --prefix="
    (get-environment-variable "HOME")
    "/.local"
    (if (file-exists? "src/vim.h")
      " --disable-darwin --disable-smack --disable-selinux --disable-xsmp --disable-xsmp-interact --disable-netbeans --disable-channel --disable-rightleft --disable-arabic --disable-farsi --disable-gtktest --disable-icon-cache-update --disable-desktop-database-update --disable-largefile --disable-canberra --disable-libsodium --disable-acl --disable-gpm --disable-sysmouse --disable-nls"
      "")))
(checked-run "make -j")
(checked-run "make install")

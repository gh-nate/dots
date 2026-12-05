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
; - https://git.sr.ht/~sircmpwn/vim-classic/archive/vX.Y.Z.tar.gz

(when (or (file-exists? "got/got")
          (file-exists? "tmux")
          (file-exists? "src/vim"))
      (system* "make uninstall")
      (system* "make clean")
      (exit))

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
        "/.local"
        (if (file-exists? "src/vim.h")
          " --disable-darwin --disable-smack --disable-selinux --disable-xsmp --disable-xsmp-interact --disable-netbeans --disable-channel --disable-rightleft --disable-arabic --disable-farsi --disable-gtktest --disable-icon-cache-update --disable-desktop-database-update --disable-largefile --disable-canberra --disable-libsodium --disable-acl --disable-gpm --disable-sysmouse --disable-nls"
          "")))
(system* "make -j")
(system* "make install")

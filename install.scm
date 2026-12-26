; Copyright (c) 2026 gh-nate
; SPDX-License-Identifier: MIT

(import
  (chicken bitwise)
  (chicken file)
  (chicken file posix)
  (chicken process)
  (chicken process-context)
  (chicken string)
  (scheme process-context))

;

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

;

(define arch-linux? (file-exists? "/etc/arch-release"))
(define deb-linux? (file-exists? "/etc/debian_version"))
(define macOS? (file-exists? "/etc/zshrc_Apple_Terminal"))
(define secureblue? (file-exists? "/usr/bin/ujust"))

(unless (or arch-linux? deb-linux? macOS? secureblue?) (error "Unsupported!"))

;

(define (create-if-missing f)
  (unless (file-exists? f) (close-output-port (open-output-file f))))
(define home (get-environment-variable "HOME"))
(if secureblue?
  (checked-run "ujust toggle-user-motd")
  (create-if-missing (string-append home "/.hushlogin")))

;

(define bin (string-append home "/.local/bin"))
(create-directory bin #t)

;

(define (symlink src dst)
  (unless
    (and (symbolic-link? dst) (string=? src (read-symbolic-link dst)))
    (delete-file* dst)
    (create-symbolic-link src dst)))
(define usr-bin "/usr/bin")
(if arch-linux?
  (for-each
    (lambda (f)
      (symlink
        (string-append usr-bin "/chicken-" f)
        (string-append bin "/" f)))
    '("csc" "csi")))

(define (compile-to a b)
  (unless
    (and (file-exists? b) (file-executable? b))
    (checked-run
      (string-append (if arch-linux? "chicken-csc" "csc") " -o " b " " a))))
(define cwd (current-directory))
(define scripts (string-append cwd "/scripts"))
(for-each
  (lambda (f)
    (compile-to
      (string-append scripts "/" f ".scm")
      (string-append bin "/" f)))
  '("t" "u"))

;

(define taint? (member "--taint" (command-line-arguments)))

(define git "git")
(define usr-bin-git (string-append usr-bin "/" git))
(define missing-packages '())
(if (and (or arch-linux? deb-linux?) taint? (not (file-exists? usr-bin-git)))
  (set! missing-packages (cons git missing-packages)))

(let ((src (string-append scripts "/" git ".scm")))
  (for-each
    (lambda (s) (compile-to src (string-append bin "/" git "-" s)))
    '("bs" "new" "supplant" "zap")))

;

(let ((go "go"))
  (process "bash" (list "-c" (string-append "command -v " go)))
  (let-values
    ((r (process-wait)))
    (if (and (list-ref r 1) (zero? (list-ref r 2)))
      (checked-run (string-append go " telemetry off")))))

;

(define pacman-contrib "pacman-contrib")
(if (and arch-linux?
         (not (file-exists? "/usr/lib/systemd/system/paccache.timer")))
  (set! missing-packages (cons pacman-contrib missing-packages)))

;

(define dot-config (string-append home "/.config"))

(define tmux "tmux")
(let ((config-tmux-dir (string-append dot-config "/" tmux))
      (suffix (string-append "/" tmux ".conf")))
  (create-directory config-tmux-dir #t)
  (symlink (string-append cwd suffix) (string-append config-tmux-dir suffix)))

(if (and taint?
         (not (file-exists?
                (if macOS?
                  (string-append home "/.nix-profile/bin/" tmux)
                  (string-append usr-bin "/" tmux)))))
  (set! missing-packages
    (cons (if macOS? (string-append "nixpkgs." tmux) tmux) missing-packages)))

;

(define vim "vim")
(define dot-vim (string-append home "/." vim))
(create-directory dot-vim #t)

(define rc "rc")
(symlink (string-append cwd "/" rc "." vim) (string-append dot-vim "/" vim rc))

(let ((usr-bin-vim (string-append usr-bin "/" vim)))
  (if (and (or arch-linux? deb-linux?)
           taint?
           (not (file-exists?
                  (cond (arch-linux? usr-bin-vim)
                        (deb-linux? (string-append usr-bin-vim ".nox"))))))
    (set! missing-packages
      (cons (cond (arch-linux? vim) (deb-linux? (string-append vim "-nox")))
            missing-packages))))

;

(define linux? (or arch-linux? deb-linux? secureblue?))
(define zsh "zsh")
(define usr-bin-zsh (string-append usr-bin "/" zsh))
(if (and linux? (not (file-exists? usr-bin-zsh)))
  (set! missing-packages (cons zsh missing-packages)))

(if macOS?
  (let ((zprofile (string-append home "/.zprofile")))
    (delete-file* zprofile)
    (let ((out (open-output-file zprofile)))
      (display "export SHELL_SESSIONS_DISABLE=1" out)
      (newline out)
      (close-output-port out))))

(symlink (string-append cwd "/" rc "." zsh) (string-append home "/." zsh rc))

;

(define sudo "sudo")
; No `sudo` when running in fresh container as root.
(define linux-sudo-prefix
  (if (and (or arch-linux? deb-linux?)
           (file-exists? (string-append usr-bin "/" sudo))
           (string-append sudo " "))
    (else "")))
(unless
  (null? missing-packages)
  (let ((packages (string-intersperse missing-packages " ")))
    (if secureblue?
      (system (string-append "rpm-ostree install --idempotent -A " packages))
      (begin
        (checked-run
          (cond (arch-linux? (string-append linux-sudo-prefix "pacman -Syu"))
                (deb-linux? (string-append linux-sudo-prefix "apt-get update"))
                (macOS? "nix-channel --update")))
        (checked-run
          (string-append
            (cond (arch-linux? (string-append linux-sudo-prefix "pacman -S "))
                  (deb-linux?
                   (string-append linux-sudo-prefix "apt-get install "))
                  (macOS? "nix-env -iA ")))
          packages)))))

;

(if (file-exists? usr-bin-git)
  (let ((config-git-dir (string-append dot-config "/" git)))
    (create-directory config-git-dir #t)
    (create-if-missing (string-append config-git-dir "/config"))
    (for-each
      (lambda (name value)
        (checked-run (string-append git " config --global " name " " value)))
      '("alias.bl"
        "alias.br"
        "alias.co"
        "alias.ci"
        "alias.cy"
        "alias.di"
        "alias.fe"
        "alias.fresh"
        "alias.lol"
        "alias.mg"
        "alias.rb"
        "alias.se"
        "alias.st"
        "alias.u"
        "color.ui"
        "commit.verbose")
      '("'blame'"
        "'branch'"
        "'checkout'"
        "'commit'"
        "'cherry-pick'"
        "'diff'"
        "'fetch'"
        "'commit --amend --date=now'"
        "'log --oneline'"
        "'merge'"
        "'rebase'"
        "'push'"
        "'status'"
        "'pull --prune'"
        "false"
        "true"))))

(if (member pacman-contrib missing-packages)
  (for-each
    (lambda (cmd)
      (checked-run
        (string-append linux-sudo-prefix "systemctl " cmd " paccache.timer")))
    '("enable" "start")))

(when (or (member zsh missing-packages)
          (and (or arch-linux? deb-linux?)
               (file-exists? usr-bin-zsh)
               (not (substring-index zsh (get-environment-variable "SHELL")))))
      (checked-run (string-append "chsh -s " usr-bin-zsh))
      (print "Please run `history -c` and relogin."))

;

(print "Done.")

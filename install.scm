; Copyright (c) 2026 gh-nate
; SPDX-License-Identifier: MIT

(import
  (chicken file)
  (chicken file posix)
  (chicken process)
  (chicken process-context)
  (chicken string))

;

(define arch-linux? (file-exists? "/etc/arch-release"))
(define deb-linux? (file-exists? "/etc/debian_version"))
(define macOS? (file-exists? "/etc/zshrc_Apple_Terminal"))

(unless (or arch-linux? deb-linux? macOS?) (error "Unsupported!"))

;

(define (create-if-missing f)
  (unless (file-exists? f) (close-output-port (open-output-file f))))
(define home (get-environment-variable "HOME"))
(create-if-missing (conc home "/.hushlogin"))

;

(define bin (conc home "/.local/bin"))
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
    (lambda (f) (symlink (conc usr-bin "/chicken-" f) (conc bin "/" f)))
    '("csc" "csi")))

(define (compile-to a b)
  (unless
    (and (file-exists? b) (file-executable? b))
    (system* (conc (if arch-linux? "chicken-csc" "csc") " -o " b " " a))))
(define cwd (current-directory))
(define scripts (conc cwd "/scripts"))
(for-each
  (lambda (f) (compile-to (conc scripts "/" f ".scm") (conc bin "/" f)))
  '("t" "u"))

;

(define linux? (or arch-linux? deb-linux?))
(define taint? (member "--taint" (command-line-arguments)))

(define git "git")
(define usr-bin-git (conc usr-bin "/" git))
(define missing-packages '())
(if (and linux? taint? (not (file-exists? usr-bin-git)))
  (set! missing-packages (cons git missing-packages)))

(let ((src (conc scripts "/" git ".scm")))
  (for-each
    (lambda (s) (compile-to src (conc bin "/" git "-" s)))
    '("bs" "new" "supplant" "zap")))

;

(let ((go "go"))
  (process "bash" (list "-c" (conc "command -v " go)))
  (let-values
    ((r (process-wait)))
    (if (and (list-ref r 1) (zero? (list-ref r 2)))
      (system* (conc go " telemetry off")))))

;

(define pacman-contrib "pacman-contrib")
(if (and arch-linux?
         (not (file-exists? "/usr/lib/systemd/system/paccache.timer")))
  (set! missing-packages (cons pacman-contrib missing-packages)))

;

(define dot-config (conc home "/.config"))

(define tmux "tmux")
(let ((config-tmux-dir (conc dot-config "/" tmux))
      (suffix (conc "/" tmux ".conf")))
  (create-directory config-tmux-dir #t)
  (symlink (conc cwd suffix) (conc config-tmux-dir suffix)))

(if (and taint?
         (not (file-exists?
                (if macOS?
                  (conc home "/.nix-profile/bin/" tmux)
                  (conc usr-bin "/" tmux)))))
  (set! missing-packages
    (cons (if macOS? (conc "nixpkgs." tmux) tmux) missing-packages)))

;

(define vim "vim")
(define dot-vim (conc home "/." vim))
(create-directory dot-vim #t)

(define rc "rc")
(symlink (conc cwd "/" rc "." vim) (conc dot-vim "/" vim rc))
(let ((usr-bin-vim (conc usr-bin "/" vim)))
  (if (and linux?
           taint?
           (not (file-exists?
                  (cond (arch-linux? usr-bin-vim)
                        (deb-linux? (conc usr-bin-vim ".nox"))))))
    (set! missing-packages
      (cons (cond (arch-linux? vim) (deb-linux? (conc vim "-nox")))
            missing-packages))))

;

(define zsh "zsh")
(define usr-bin-zsh (conc usr-bin "/" zsh))
(if (and linux? (not (file-exists? usr-bin-zsh)))
  (set! missing-packages (cons zsh missing-packages)))

(if macOS?
  (let ((zprofile (conc home "/.zprofile")))
    (delete-file* zprofile)
    (let ((out (open-output-file zprofile)))
      (display "export SHELL_SESSIONS_DISABLE=1" out)
      (newline out)
      (close-output-port out))))

(symlink (conc cwd "/" rc "." zsh) (conc home "/." zsh rc))

;

(define sudo "sudo")
; No `sudo` when running in fresh container as root.
(define linux-sudo-prefix
  (if (and linux? (file-exists? (conc usr-bin "/" sudo))) (conc sudo " ") ""))
(unless
  (null? missing-packages)
  (system*
    (cond (arch-linux? (conc linux-sudo-prefix "pacman -Syu"))
          (deb-linux? (conc linux-sudo-prefix "apt-get update"))
          (macOS? "nix-channel --update")))
  (system*
    (conc (cond (arch-linux? (conc linux-sudo-prefix "pacman -S "))
                (deb-linux? (conc linux-sudo-prefix "apt-get install "))
                (macOS? "nix-env -iA "))
          (string-intersperse missing-packages " "))))

;

(if (file-exists? usr-bin-git)
  (let ((config-git-dir (conc dot-config "/" git)))
    (create-directory config-git-dir #t)
    (create-if-missing (conc config-git-dir "/config"))
    (for-each
      (lambda (name value)
        (system* (conc git " config --global " name " " value)))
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
        "true"))))

(if (member pacman-contrib missing-packages)
  (for-each
    (lambda (cmd)
      (system* (conc linux-sudo-prefix "systemctl " cmd " paccache.timer")))
    '("enable" "start")))

(when (or (member zsh missing-packages)
          (and linux?
               (file-exists? usr-bin-zsh)
               (not (substring-index zsh (get-environment-variable "SHELL")))))
      (system* (conc "chsh -s " usr-bin-zsh))
      (print "Please run `history -c` and relogin."))

;

(print "Done.")

" Copyright (c) 2026 gh-nate
" SPDX-License-Identifier: MIT

map q :checktime<Cr>
if has("extra_search")
  set hlsearch
endif

map K <Nop>

if has("syntax")
  syntax enable
endif
filetype plugin indent on

if has("viminfo")
  set viminfofile=NONE
endif

set autoread
set backspace=indent,eol,start
set splitbelow
set splitright
set nowrap

if executable("fzy")
  function! FzyCommand(choice_command, vim_command)
    try
      let output = system(a:choice_command . " | fzy ")
    catch /Vim:Interrupt/
      " Swallow errors from ^C, allow redraw! below
    endtry
    redraw!
    if v:shell_error == 0 && !empty(output)
      exec a:vim_command . ' ' . output
    endif
  endfunction

  nnoremap <leader>e :call FzyCommand("find . -type f", ":e")<cr>
  nnoremap <leader>s :call FzyCommand("find . -type f", ":sp")<cr>
  nnoremap <leader>t :call FzyCommand("find . -type f", ":tabe")<cr>
  nnoremap <leader>v :call FzyCommand("find . -type f", ":vs")<cr>
endif

runtime local.vim

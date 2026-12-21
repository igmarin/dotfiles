set rtp+=/opt/homebrew/opt/fzf
" --- Basics ---
set nocompatible
syntax on
filetype plugin indent on
set encoding=utf-8

" --- Line numbers ---
set number relativenumber      " hybrid: current line absolute, others relative

" --- Editing ---
set expandtab tabstop=2 shiftwidth=2 softtabstop=2
set autoindent smartindent
set backspace=indent,eol,start
set clipboard=unnamed          " use macOS clipboard
set mouse=a
set hidden                     " switch buffers without saving

" --- Search ---
set incsearch hlsearch ignorecase smartcase
nnoremap <silent> <Esc><Esc> :nohlsearch<CR>

" --- UI ---
set cursorline scrolloff=5 signcolumn=yes
set showmatch wildmenu wildmode=longest:full,full
set splitbelow splitright
set laststatus=2 noshowmode
set list listchars=tab:»\ ,trail:·

" --- Files ---
set noswapfile nobackup
set undofile undodir=~/.vim/undo   " persistent undo (mkdir -p ~/.vim/undo)
set updatetime=300
" Secret files: no undo history on disk (swap and backup are off above).
augroup secrets
  autocmd!
  autocmd BufReadPre,BufNewFile keys.zsh,*.env,.env,.env.*,*.pem,*.key,id_*,~/.ssh/* setlocal noundofile
augroup END

" --- Leader shortcuts ---
let mapleader = " "
nnoremap <leader>w :w<CR>
nnoremap <leader>q :q<CR>
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

" Relative numbers only in the focused window and in normal mode
augroup numbertoggle
  autocmd!
  autocmd BufEnter,FocusGained,InsertLeave * if &nu | set rnu   | endif
  autocmd BufLeave,FocusLost,InsertEnter   * if &nu | set nornu | endif
augroup END

" --- Plugins (vim-plug) ---
call plug#begin('~/.vim/plugged')
Plug 'junegunn/fzf', { 'do': { -> fzf#install() } }
Plug 'junegunn/fzf.vim'          " replaces CtrlP / Command-T
Plug 'tpope/vim-fugitive'        " git
Plug 'tpope/vim-surround'        " cs"' etc.
Plug 'tpope/vim-commentary'      " gcc to comment
Plug 'tpope/vim-sensible'        " sane defaults
Plug 'airblade/vim-gitgutter'    " git diff signs
Plug 'preservim/nerdtree'        " file tree (optional; netrw also works)
Plug 'itchyny/lightline.vim'     " light statusline
Plug 'sheerun/vim-polyglot'      " syntax for most languages
call plug#end()

" Plugin keys
nnoremap <C-p> :Files<CR>
nnoremap <leader>b :Buffers<CR>
nnoremap <leader>f :Rg<CR>
nnoremap <leader>n :NERDTreeToggle<CR>

" Key mappings for iVim
" Leader is set in vimrc (Space)
" Only adds new <leader> bindings — does NOT override any default Vim keys

" === File/Buffer Navigation ===
nnoremap <leader>w :w<CR>
nnoremap <leader>q :confirm qall<CR>
nnoremap <leader>x :call <SID>SaveQuitAll()<CR>

function! s:CloseTerminals() abort
  for buf in getbufinfo()
    if getbufvar(buf.bufnr, '&buftype') ==# 'terminal'
      execute buf.bufnr . 'bwipeout!'
    endif
  endfor
endfunction

" Wipe terminal jobs only when Vim is actually about to exit — i.e. the
" window being quit is the last non-terminal ("ordinary") window. Cleaning
" unconditionally on QuitPre would kill terminals on a single-window or
" aborted :q while Vim stays open; VimLeavePre fires too late to pre-empt the
" E947 "job still running" check that blocks :qall. The last-ordinary-window
" gate threads between both: no spurious kills, no E947 on a real :qall exit.
function! s:CloseTerminalsOnExit() abort
  let l:ordinary = 0
  for l:win in getwininfo()
    if getbufvar(l:win.bufnr, '&buftype') !=# 'terminal'
      let l:ordinary += 1
    endif
  endfor
  if l:ordinary <= 1
    call s:CloseTerminals()
  endif
endfunction

augroup ivim_terminal_cleanup
  autocmd!
  autocmd QuitPre * call s:CloseTerminalsOnExit()
augroup END

" :xall (<leader>x) does not fire QuitPre on every Vim version, so the gate
" above cannot pre-empt the E948 "job still running" abort for save-and-quit-
" all. Wipe terminals explicitly first. CloseTerminals is idempotent, so a
" QuitPre that *does* also fire afterwards is a harmless no-op.
function! s:SaveQuitAll() abort
  call s:CloseTerminals()
  xall
endfunction

" Exit insert mode when entering a non-modifiable buffer (e.g. via mouse
" click into netrw). Without this, the next keystroke errors with E21.
augroup ivim_stopinsert_unmodifiable
  autocmd!
  autocmd BufEnter,WinEnter * if !&modifiable && mode() =~# '^[iR]' | stopinsert | endif
augroup END
nnoremap <leader>bn :bnext<CR>
nnoremap <leader>bp :bprevious<CR>
nnoremap <leader>bd :bdelete<CR>
nnoremap <leader>bl :ls<CR>

" === File Explorer ===
function! s:ToggleExplorer() abort
  for win in range(1, winnr('$'))
    if getbufvar(winbufnr(win), '&filetype') ==# 'netrw'
      Lexplore
      return
    endif
  endfor
  Lexplore
endfunction
nnoremap <leader>e :call <SID>ToggleExplorer()<CR>

" --- Netrw file opening (global functions, called from after/ftplugin/netrw.vim) ---
" Build full path for file under cursor by walking up the netrw tree
function! IvimNetrwGetTreePath() abort
  let l:line = getline('.')
  let l:fname = substitute(l:line, '^[\| ]*', '', '')

  if l:fname =~# '^\s*$'
    return ''
  endif

  let l:prefix = matchstr(l:line, '^[\| ]*')
  let l:depth = count(l:prefix, '|')

  let l:parts = [l:fname]
  let l:target_depth = l:depth - 1
  let l:lnum = line('.') - 1
  while l:target_depth >= 0 && l:lnum >= 1
    let l:prev = getline(l:lnum)
    let l:prev_prefix = matchstr(l:prev, '^[\| ]*')
    let l:prev_depth = count(l:prev_prefix, '|')
    if l:prev_depth == l:target_depth
      let l:prev_name = substitute(l:prev, '^[\| ]*', '', '')
      if l:prev_name =~# '/$'
        call insert(l:parts, l:prev_name, 0)
        let l:target_depth -= 1
      endif
    endif
    let l:lnum -= 1
  endwhile

  return join(l:parts, '')
endfunction

" Open file in editor window, never in terminal or netrw
function! IvimNetrwOpenInEditor() abort
  if !exists('b:netrw_curdir')
    return
  endif
  let l:relpath = IvimNetrwGetTreePath()
  if empty(l:relpath)
    return
  endif

  let l:fullpath = simplify(b:netrw_curdir . '/' . l:relpath)

  " Let netrw handle directories (expand/collapse) and anything we can't read
  " as a regular file via its own <CR> handler, <Plug>NetrwLocalBrowseCheck.
  " Guard on netrw being loaded rather than on maparg(): the handler is a
  " buffer-local <Plug> mapping that maparg() cannot find by name (it returns
  " empty even for an existing <Plug> map), so the old maparg guard was always
  " false and directories never expanded. netrw#LocalBrowseCheck() exists
  " whenever netrw is active, so `normal <Plug>…` is safe (no E116) here.
  let l:netrw_active = exists('*netrw#LocalBrowseCheck')
  if isdirectory(l:fullpath) || !filereadable(l:fullpath)
    if l:netrw_active
      execute "normal \<Plug>NetrwLocalBrowseCheck"
    endif
    return
  endif

  " Find an editor window (not netrw, not terminal)
  let l:target = -1
  for w in range(1, winnr('$'))
    let l:bt = getbufvar(winbufnr(w), '&buftype')
    let l:ft = getbufvar(winbufnr(w), '&filetype')
    if l:bt !=# 'terminal' && l:ft !=# 'netrw'
      let l:target = w
      break
    endif
  endfor

  if l:target == -1
    vertical rightbelow new
    let l:target = winnr()
  endif

  execute l:target . 'wincmd w'
  execute 'edit ' . fnameescape(l:fullpath)
endfunction

" === Splits ===
nnoremap <leader>sv :vsplit<CR>
nnoremap <leader>sh :split<CR>
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l
nnoremap <leader>= <C-w>=

" === Search ===
nnoremap <leader>/ :nohlsearch<CR>

" Auto-clear hlsearch after a :s substitute. The substitute updates @/, so any
" leftover matches inside the replacement (e.g. :s/foo/foobar/g) keep glowing.
augroup ivim_substitute_nohl
  autocmd!
  autocmd CmdlineLeave : call s:ClearHlAfterSubstitute()
augroup END

function! s:ClearHlAfterSubstitute() abort
  if get(v:event, 'abort', 0)
    return
  endif
  " Match :[range]s[ubstitute] / :[range]sm[agic] / :[range]sno[magic]
  if getcmdline() =~# '\v^\s*[%.$0-9,;+''\-<>]*\s*%(s%[ubstitute]|sm%[agic]|sno%[magic])>'
    call timer_start(0, {-> execute('nohlsearch')})
  endif
endfunction

" Search in files — prompts for pattern, uses vimgrep + quickfix
function! s:SearchInFiles() abort
  let l:pattern = input('Search: ')
  if empty(l:pattern)
    return
  endif
  " Very-nomagic (\V) below: only the delimiter (/) and backslash are special.
  " A literal | must NOT be escaped here — \| is the alternation operator in
  " \V, so escaping it would turn 'a|b' into 'a OR b'.
  let l:escaped = escape(l:pattern, '/\')
  try
    execute 'vimgrep /\V' . l:escaped . '/ **/*'
    copen
  catch
    echohl WarningMsg
    echo 'No matches found for: ' . l:pattern
    echohl None
  endtry
endfunction
nnoremap <leader>sf :call <SID>SearchInFiles()<CR>

" === Quickfix ===
nnoremap <leader>co :copen<CR>
nnoremap <leader>cc :cclose<CR>
nnoremap ]q :cnext<CR>
nnoremap [q :cprevious<CR>

" === Clipboard (guarded) ===
if has('clipboard')
  vnoremap <leader>y "+y
  nnoremap <leader>y "+y
  nnoremap <leader>p "+p
  vnoremap <leader>p "+p
  nnoremap <leader>P "+P
  vnoremap <leader>P "+P
else
  nnoremap <leader>y :echo 'Clipboard not available: Vim compiled without +clipboard'<CR>
  vnoremap <leader>y :<C-u>echo 'Clipboard not available: Vim compiled without +clipboard'<CR>
  nnoremap <leader>p :echo 'Clipboard not available: Vim compiled without +clipboard'<CR>
  vnoremap <leader>p :<C-u>echo 'Clipboard not available: Vim compiled without +clipboard'<CR>
  nnoremap <leader>P :echo 'Clipboard not available: Vim compiled without +clipboard'<CR>
  vnoremap <leader>P :<C-u>echo 'Clipboard not available: Vim compiled without +clipboard'<CR>
endif

" === Select all ===
nnoremap <leader>a ggVG

" === Terminal (guarded) ===
if has('terminal')
  " Resolved once at load time: inside a function <sfile> is the function name,
  " and <script> needs Vim 8.2.4726 — before that it expands to nothing, which
  " would turn the rcfile into ./terminal.bashrc from whatever the cwd is.
  let s:terminal_rcfile = fnamemodify(resolve(expand('<sfile>:p')), ':h:h') . '/terminal.bashrc'

  function! s:OpenTerminal() abort
    " Move to a non-netrw, non-terminal window before opening
    for w in range(1, winnr('$'))
      let l:bt = getbufvar(winbufnr(w), '&buftype')
      let l:ft = getbufvar(winbufnr(w), '&filetype')
      if l:bt !=# 'terminal' && l:ft !=# 'netrw'
        execute w . 'wincmd w'
        break
      endif
    endfor
    " Use term_start() with a list to safely pass paths containing spaces
    " (Vim's :terminal splits the command on whitespace regardless of quoting)
    below new
    call term_start(['bash', '--init-file', s:terminal_rcfile], {
          \ 'curwin': 1,
          \ 'term_rows': 15,
          \ 'term_finish': 'close',
          \ })
  endfunction
  nnoremap <leader>t :call <SID>OpenTerminal()<CR>

  " Clean up netrw mouse mappings that leak into terminal buffers
  augroup ivim_terminal_mouse
    autocmd!
    autocmd TerminalOpen * silent! nunmap <buffer> <LeftMouse>
    autocmd TerminalOpen * silent! nunmap <buffer> <2-LeftMouse>
  augroup END
else
  nnoremap <leader>t :echo 'Terminal not available: Vim compiled without +terminal'<CR>
endif

" === Tabs ===
nnoremap <leader>Tn :tabnew<CR>
nnoremap <leader>Tc :tabclose<CR>

setlocal tabstop=4 shiftwidth=4 softtabstop=4 expandtab
setlocal cinoptions=l1,g0,:0

setlocal omnifunc=ccomplete#Complete
" Before 9.2.1540 ccomplete can run Ex commands from a crafted tags file or tags
" path (last fix: CVE-2026-154491), so older Vims only get it on <C-x><C-o>.
let b:ivim_complete_triggers = has('patch-9.2.1540') ? ['.', '->', '::'] : []

" Revert setlocal options and clear iVim buffer state on filetype change so
" they don't leak into the next filetype loaded in this buffer.
let b:undo_ftplugin = get(b:, 'undo_ftplugin', '') . '|setlocal ts< sw< sts< et< cino< ofu<|unlet! b:ivim_complete_triggers'

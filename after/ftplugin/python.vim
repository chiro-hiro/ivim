setlocal tabstop=4 shiftwidth=4 softtabstop=4 expandtab
setlocal textwidth=88
setlocal colorcolumn=88

if has('python3')
  setlocal omnifunc=python3complete#Complete
  " Before 9.2.0699 python3complete can execute code from the buffer (last fix:
  " CVE-2026-57456), so older Vims only get it on <C-x><C-o>.
  let b:ivim_complete_triggers = has('patch-9.2.0699') ? ['.'] : []
else
  setlocal omnifunc=syntaxcomplete#Complete
  let b:ivim_complete_triggers = ['.']
endif

" Revert setlocal options and clear iVim buffer state on filetype change.
let b:undo_ftplugin = get(b:, 'undo_ftplugin', '') . '|setlocal ts< sw< sts< et< tw< cc< ofu<|unlet! b:ivim_complete_triggers'

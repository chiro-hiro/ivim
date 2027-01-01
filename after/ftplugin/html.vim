setlocal tabstop=2 shiftwidth=2 softtabstop=2 expandtab

setlocal omnifunc=htmlcomplete#CompleteTags
" Inside <style> / style="" this calls csscomplete, which before 9.2.1342 can run
" a shell command from a crafted @import (GHSA-pp46-p33v-78rf), so older Vims
" only get it on <C-x><C-o>.
let b:ivim_complete_triggers = has('patch-9.2.1342') ? ['<', '/', ' '] : []

" Revert setlocal options and clear iVim buffer state on filetype change.
let b:undo_ftplugin = get(b:, 'undo_ftplugin', '') . '|setlocal ts< sw< sts< et< ofu<|unlet! b:ivim_complete_triggers'

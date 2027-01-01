# iVim terminal — Tokyo Night prompt

# Prevent infinite recursion if ~/.bashrc ends up sourcing us back.
# Deliberately NOT exported: the guard only needs to protect the current
# bash process from re-sourcing itself during ~/.bashrc loading. Exporting
# would leak the flag to every child process the user spawns, which
# subprocesses could introspect to detect the iVim terminal context.
if [ -n "${_IVIM_TERMINAL_SOURCED:-}" ]; then
  return 0 2>/dev/null || exit 0
fi
_IVIM_TERMINAL_SOURCED=1

# Resolve git's absolute path BEFORE sourcing /etc/profile or ~/.bashrc so
# PATH manipulation in those files cannot substitute a malicious git binary
# that would then be invoked on every prompt redraw. If git is not on PATH
# at source-time we deliberately leave _IVIM_GIT empty — falling back to
# bare `git` would route every prompt through whatever profile scripts
# subsequently added to PATH, defeating the hardening.
_IVIM_GIT="$(command -v git 2>/dev/null || true)"

# macOS only: sourcing /etc/profile pulls in /etc/bashrc → /etc/bashrc_Apple_Terminal,
# which runs Terminal.app's per-session save/restore. That machinery prints
# "Restored session: $(date ...)", installs an update_terminal_cwd PROMPT_COMMAND
# and an EXIT trap, and is the *only* thing in this terminal that calls `date`.
# For an ephemeral editor-embedded terminal it is pure noise, and on a BSD/GNU
# date mismatch (a stale ~/.bash_sessions file, or GNU coreutils ahead of
# /bin/date in PATH) its `date` call fails with "date: illegal time format".
# Marking the session already-initialised skips the whole block; harmless no-op
# on Linux (the variable is simply unused).
export SHELL_SESSION_DID_INIT=1

# Source system and user profile for full environment
[ -f /etc/profile ] && source /etc/profile
[ -f ~/.bashrc ] && source ~/.bashrc

# Tokyo Night prompt
# Green: user | Cyan: host | Blue: directory | Purple: git branch | Purple: prompt
__tn_git_branch() {
  [ -z "$_IVIM_GIT" ] && return
  local branch
  # symbolic-ref also names a branch that has no commits yet, where
  # `rev-parse --abbrev-ref` prints "HEAD" as if it were detached.
  branch="$("$_IVIM_GIT" symbolic-ref --quiet --short HEAD 2>/dev/null)"
  if [ -z "$branch" ]; then
    # Detached HEAD — show short SHA (empty outside a repository)
    branch="$("$_IVIM_GIT" rev-parse --short HEAD 2>/dev/null)"
    [ -z "$branch" ] && return
    branch="detached:${branch}"
  fi
  printf ' \001\e[35m\002 %s\001\e[0m\002' "$branch"
}

PS1='\[\e[32m\]\u\[\e[0m\]@\[\e[36m\]\h \[\e[34m\]\w\[\e[0m\]$(__tn_git_branch) \[\e[35m\]❯\[\e[0m\] '

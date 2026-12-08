# Detect OS type.
# Used for OS-specifc settings.
local OS_TYPE=$(uname)

# Alias definitions.
# `ls` aliases.
alias ls="ls -lhG"
alias la="ls -a"

if [[ "$OS_TYPE" == "Linux" ]]; then
  alias ls="ls -lh --color=auto"  
fi

# Map `code` to VS-Code.
if [[ "$OS_TYPE" == "Darwin" ]]; then
  alias code="/Applications/Visual\ Studio\ Code.app/Contents/Resources/app/bin/code"
fi

# `claude` aliases.
alias claude-d="claude --dangerously-skip-permissions"

# Make sure `python` is mapped to `python3`.
alias python="python3"

# `git` aliases
alias gl="git log"
alias gs="git status"

# `npm` aliases
# See all globally installed npm packages
alias npml="npm list -g --depth=0 --json"

# Start and attach to a new tmux session or attach to an existing one.
# This will always open tmux by default, without leaving orphan sessions.

if command -v tmux &> /dev/null && [ -z "$TMUX" ]; then
  tmux attach || exec tmux new-session
  exit
fi

# Custom commands.
# Get process from full-format `ps` snapshot.
peg() {
  ps -ef | grep $1
}

if [[ "$OS_TYPE" == "Darwin" ]]; then
# URL-encode a string (UTF-8 safe).
  _urlencode() {
      setopt localoptions nomultibyte
      local s=$1 out="" c i
      for (( i = 1; i <= ${#s}; i++ )); do
          c=${s[i]}
          case $c in
              [a-zA-Z0-9.~_-]) out+=$c ;;
              *) out+=$(printf '%%%02X' "'$c") ;;
          esac
      done
      print -r -- $out
  }
  
  # Open a URL, or a Google search with -s, in the default browser.
  google() {
      if [[ $1 == -s ]]; then
          shift
          (( $# )) || { echo "Usage: google -s QUERY" >&2; return 2; }
          open "https://www.google.com/search?q=$(_urlencode "$*")"
      elif (( $# == 1 )); then
          local url=$1
          [[ $url == *://* ]] || url="https://$url"
          open "$url"
      else
          echo "Usage: google URL | google -s QUERY" >&2
          return 2
      fi
  }
fi

# Copy `find-grep` Emacs interactive command.
find-grep() {
  if [ $# -lt 1 ] || [ -z "$1" ]; then
      echo "Usage: find-grep PATTERN [DIR...]" >&2
      return 2
  fi
  local pattern=$1
  shift
  [ $# -eq 0 ] && set -- .
  grep -rnHI --color=auto \
          --exclude-dir=.git --exclude-dir=node_modules \
          -e "$pattern" -- "$@"
}

# Use `prettier` from the CLI when installed through VS-Code.
prettier() {
  local -a paths
  paths=(
    "$HOME"/.vscode{,-server}/extensions/*/node_modules/prettier/bin/prettier.cjs(N)
  )

  if (( ${#paths} == 0 )); then
    echo "Prettier not found" >&2
    return 1
  fi

  node "${paths[-1]}" "$@"
}

# Run a reverse ssh tunnel from within a VM to the host.
# Use to forward ports from the VM to the host, example: `rssh 5173 npm run dev`.
rssh() {
    local -a ports=()
    local -a forwards=()

    # Collect ports
    while [[ $# -gt 0 && "$1" =~ ^[0-9]+$ ]]; do
        ports+=("$1")
        shift
    done

    # Optional separator
    [[ "${1:-}" == "--" ]] && shift

    if (( ${#ports[@]} == 0 || $# == 0 )); then
        echo "Usage: rssh <port> [port...] [--] <command...>" >&2
        return 1
    fi

    [[ -n "$SSH_CONNECTION" ]] || {
        echo "No SSH connection detected" >&2
        return 1
    }

    local host_ip="${SSH_CONNECTION%% *}"
    local host_user="paolo"
    local target="${host_user}@${host_ip}"

    # Build reverse forwarding arguments
    local port
    for port in "${ports[@]}"; do
        forwards+=(
            -R "127.0.0.1:${port}:127.0.0.1:${port}"
        )
    done

    # Verify authentication
    ssh -o StrictHostKeyChecking=accept-new \
        -o BatchMode=yes \
        -o ConnectTimeout=5 \
        "$target" true || return 1

    # Start all tunnels using a single SSH connection
    ssh -NT \
        -o BatchMode=yes \
        -o StrictHostKeyChecking=accept-new \
        -o ExitOnForwardFailure=yes \
        "${forwards[@]}" \
        "$target" &

    local tunnel_pid=$!

    {
        "$@"
    } always {
        kill "$tunnel_pid" 2>/dev/null || true
        wait "$tunnel_pid" 2>/dev/null || true
    }
}

# Run once on the host to let a VM use rssh.
rssh-authorize() {
    local vm="$1"
    [[ -n "$vm" ]] || {
        echo "Usage: rssh-authorize user@vm" >&2
        return 1
    }

    # Get the VM's public key, creating one if needed
    local pubkey
    pubkey="$(ssh "$vm" '
        mkdir -p ~/.ssh && chmod 700 ~/.ssh
        [ -f ~/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519
        cat ~/.ssh/id_ed25519.pub
    ')" || return 1

    [[ -n "$pubkey" ]] || {
        echo "Could not get the VM's public key" >&2
        return 1
    }

    # This key can open tunnels, but can't get a shell on the host
    local entry="command=\"true\",restrict,port-forwarding $pubkey"
    local auth="$HOME/.ssh/authorized_keys"

    mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
    touch "$auth" && chmod 600 "$auth"
    grep -qxF -- "$entry" "$auth" || print -r -- "$entry" >> "$auth"

    echo "Authorized $vm for rssh"
}

# Unlock Github's GPG sign key un headless VMs
unlock-gpg() {
    export GPG_TTY=$(tty)
    echo "test" | gpg --clearsign
}

# Automatically delete the local copy of merged branches.
git-delete-merged-branches() {
    git checkout main || return 1
    git fetch --prune origin || return 1

    # Squash-and-merge: delete branches whose remote branch is gone
    git for-each-ref --format='%(refname:short) %(upstream:track)' refs/heads \
        | awk '$2 == "[gone]" {print $1}' \
        | while read -r branch; do git branch -D "$branch"; done

    # Normal merges: delete branches already merged into main
    git branch --merged main --format='%(refname:short)' \
        | grep -vx 'main' \
        | while read -r branch; do git branch -d "$branch"; done
}

# TAB complete system init.
autoload -Uz compinit && compinit -C

# Shell TAB completions.
# `bun` completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# Custom prompt.
PROMPT='%n@%m %F{15}%1~%f %# '

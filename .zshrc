fpath+=~/.oh-my-zsh/custom/plugins/zsh-completions/src
fpath+=/opt/homebrew/share/zsh/site-functions

plugins=(
  aliases
  aws
  brew
  bun
  common-aliases
  fzf
  gh
  golang
  isodate
  jsontools
  # macos
  mise
  npm
  python
  rust
  starship
  tailscale
  xcode
  zoxide
  zsh-interactive-cd
  # 3rd party
  fzf-tab
  # history-substring-search
  zsh-autosuggestions
  zsh-better-npm-completion
  zsh-syntax-highlighting # always last
)

zstyle ':fzf-tab:*' use-fzf-default-opts yes

# https://github.com/ohmyzsh/ohmyzsh/wiki/Settings
DISABLE_AUTO_UPDATE="true"
DISABLE_MAGIC_FUNCTIONS="true"
DISABLE_COMPFIX="true"
source $ZSH/oh-my-zsh.sh

# Disable XON/XOFF flow control to allow Ctrl-S usage
stty -ixon

bindkey -e  # (default) emacs
bindkey "^[[1;3D" backward-word  # Alt + Left
bindkey "^[[1;3C" forward-word   # Alt + Right
bindkey \^U backward-kill-line   # Ctrl + u

# Allow Ctrl-z to toggle between suspend and resume
function Resume {
  fg
  zle push-input
  BUFFER=""
  zle accept-line
}
zle -N Resume
bindkey "^Z" Resume

COMPLETION_WAITING_DOTS=true
SAVEHIST=10000000
HISTSIZE=10000000
HIST_STAMPS="yyyy/mm/dd"
HISTORY_IGNORE="(ls|cd|pwd|exit|z)*"

setopt CHASE_LINKS             # Follow symbolic links
setopt COMBINING_CHARS         # Properly display Unicode combining characters (like accents)
setopt EXTENDED_HISTORY        # Save timestamp and duration for each command in history
setopt HIST_FIND_NO_DUPS       # When searching history, skip duplicates
setopt HIST_IGNORE_ALL_DUPS    # Delete older duplicate entries from history
setopt HIST_IGNORE_DUPS        # Don't record a command that was just recorded
setopt HIST_IGNORE_SPACE       # Don't record commands that start with space
setopt HIST_NO_STORE           # Don't store history or fc commands in history
setopt HIST_REDUCE_BLANKS      # Remove unnecessary blanks from commands in history
setopt HIST_SAVE_NO_DUPS       # Don't write duplicate entries to history file
setopt INC_APPEND_HISTORY_TIME # Add commands to history file incrementally with timestamp
unsetopt SHARE_HISTORY         # Don't share history between different shell sessions
unset zle_bracketed_paste      # Disable paste highlight

unalias lsr # https://tangled.sh/@rockorager.dev/lsr
alias bunst='bun run start'
alias chrome="/Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome"
alias emptytrash="osascript -e 'tell application \"Finder\" to empty the trash'"
alias fixopenwith='/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -kill -r -domain local -domain system -domain user'
alias flushdns='sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder'
alias gdu='gdu-go'
alias genpass="python3 -c \"import random as r, string as s; p1=''.join(r.choices(s.ascii_lowercase,k=6)); p2=''.join(r.sample(r.choices(s.ascii_lowercase,k=5)+r.choices(s.ascii_uppercase,k=1),6)); p3=''.join(r.sample(r.choices(s.ascii_lowercase,k=5)+r.choices(s.digits,k=1),6)); print(f'{p1}-{p2}-{p3}')\""
alias hist='history | fzf'
alias imgcat='kitten icat'
alias ip='curl https://checkip.global.api.aws'
alias ips="ifconfig | grep broadcast | awk '{print \$2}' | head -n 1"
alias l='eza  --classify --long --header --git --time-style=long-iso --no-permissions --no-user --icons=never'
alias la='eza --classify --long --header --git --time-style=long-iso --no-permissions --no-user --icons=never --all'
alias ll='eza --classify --long --header --git --time-style=long-iso --octal-permissions --bytes --icons=always'
alias lg='lazygit'
alias multipull='find . -mindepth 1 -maxdepth 1 -type d | while read -r dir; do echo "\033[32mUpdating:\033[0m $dir\n$(git -C "$dir" remote get-url origin 2>/dev/null || echo "No remote for $dir")"; git -C "$dir" pull || echo "Failed $dir"; echo; done'
alias nb='newsboat'
alias neofetch='hyfetch'
alias node_modules='find . -name "node_modules" -type d -prune -print | xargs du -chs'
alias notahoe='open "$HOME/Code/stop-tahoe-update/profiles/deferral-90days.mobileconfig"; sleep 2; open "x-apple.systempreferences:com.apple.preferences.configurationprofiles"'
alias o='open_command $PWD'
alias preview='open -a Preview'
alias pp_xml="python3 -c 'import sys; import xml.dom.minidom; s=sys.stdin.read(); print(xml.dom.minidom.parseString(s).toprettyxml(indent=\"  \"))'"
alias serve='python3 -m http.server 3001'
alias speedtest='networkQuality -s'
alias stopwatch='START=$SECONDS; while true; do echo -ne "\r$(date -u -r $((SECONDS - START)) +%H:%M:%S)"; sleep 1; done'
alias tailscale='/Applications/Tailscale.app/Contents/MacOS/Tailscale'
alias todo="grep --color=always --exclude-dir={.git,node_modules,.next,venv} -RIin -E '(//|#)\s?(TODO|FIXM?E?):?' . | sed -e 's/:[ \t]*/:/g'"
alias tree='eza --tree -D'
alias ytdl='yt-dlp -t mp4 --id --cookies-from-browser safari'
alias :q="exit"
alias :wq="exit"
alias vim="~/.local/bin/vim"

function loadenv() {
  set -a
  for f in .env .env.development .env.local .env.development.local; do
    if [ -f "$f" ]; then
      echo "Loading $f:"
      grep -E '^[A-Za-z_][A-Za-z0-9_]*=' "$f" | cut -d= -f1 | while read -r var; do
        source "$f"
        eval "echo \"  $var=\$$var\""
      done
    fi
  done
  set +a
}

function git_branch_dev() {
  command git rev-parse --git-dir &>/dev/null || return
  local branch
  for branch in dev devel develop development; do
    if command git show-ref -q --verify refs/heads/$branch; then
      echo $branch
      return 0
    fi
  done
  echo develop
  return 1
}

function git_branch_main() {
  command git rev-parse --git-dir &>/dev/null || return
  local remote ref
  for ref in refs/{heads,remotes/{origin,upstream}}/{main,trunk,mainline,default,stable,master}; do
    if command git show-ref -q --verify $ref; then
      echo ${ref:t}
      return 0
    fi
  done
  for remote in origin upstream; do
    ref=$(command git rev-parse --abbrev-ref $remote/HEAD 2>/dev/null)
    if [[ $ref == $remote/* ]]; then
      echo ${ref#"$remote/"}; return 0
    fi
  done
  echo master
  return 1
}

alias g='git'
alias ga='git add'
alias gb='git branch'
alias gc='git commit'
alias gcl='git clone --recurse-submodules'
alias gd='git diff'
alias gl='git pull'
alias gp='git push'
alias gst='git status'
alias gsw='git switch'
alias gswd='git switch $(git_branch_dev)'
alias gswm='git switch $(git_branch_main)'
alias glg='git log --stat'
alias glgg='git log --graph'
alias glol='git log --graph --pretty="%Cred%h%Creset -%C(auto)%d%Creset %s %Cgreen(%ad) %C(bold blue)<%an>%Creset"'
alias gnew='git log $(git show-branch -a 2>/dev/null | grep '\''\*'\'' | grep -v "$(git rev-parse --abbrev-ref HEAD)" | head -n1 | sed '\''s/.*\[\([^]~^]*\).*/\1/'\'')..HEAD --oneline --no-decorate'

termsize() {
  local width=$(tput cols)
  local height=$(tput lines)
  echo "$width x $height"
}
yy() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd < "$tmp"
  [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}
gif2mp4() {
  [ $# -lt 1 ] && echo "Usage: gif2mp4 <input.gif> [output.mp4]" && return 1
  [[ ! -f "$1" ]] && echo "Error: '$1' does not exist." && return 1
  output=${2:-"${1%.*}.mp4"}
  ffmpeg -i "$1" -movflags faststart -pix_fmt yuv420p -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" "$output"
}
mov2mp4() {
  [ $# -lt 1 ] && echo "Usage: mov2mp4 <input.mov> [output.mp4]" && return 1
  [[ ! -f "$1" ]] && echo "Error: '$1' does not exist." && return 1
  local output="${2:-"${1%.*}.mp4"}"
  ffmpeg -i "$1" -c:v libx264 -pix_fmt yuv420p -c:a aac -movflags +faststart "$output"
}
resize_video() {
  [[ $# -lt 2 ]] && echo "Usage: resize_video <input> <width> [output]" && return 1
  [[ ! -f "$1" ]] && echo "Error: '$1' does not exist." && return 1
  output="${3:-${1%.*}_$2.${1##*.}}"
  ffmpeg -i "$1" -filter:v "scale=$2:-1" -c:a copy "$output"
}
extract_audio() {
  [ $# -lt 1 ] && echo "Usage: extract_audio <input.mp4> [output.aac]" && return 1
  [[ ! -f "$1" ]] && echo "Error: '$1' does not exist." && return 1
  output=${2:-"${1%.*}.aac"}
  ffmpeg -i "$1" -vn -acodec copy "$output"
}
concatmp3() {
  find . -name "*.mp3" | sort | xargs -I{} echo "file '{}'" > files.txt
  ffmpeg -f concat -safe 0 -i files.txt -c copy output.mp3
  rm files.txt
}
mp3time() {
  ffmpeg -i "$1" 2>&1 | sed -nE "s/.*Duration: ([0-9]{2}:[0-9]{2}:[0-9]{2})\..*/\1/p"
}
sec2hms() {
    local s=$1
    [[ -z "$s" ]] || [[ ! "$s" =~ ^[0-9]+$ ]] && { echo "Usage: sec2hms <seconds>"; return 1; }

    local h=$((s / 3600))
    local m=$(( (s % 3600) / 60 ))
    local sec=$((s % 60))

    (( h )) && printf "%d:%02d:%02d\n" $h $m $sec || printf "%02d:%02d\n" $m $sec
}
viewmail() {
  python3 - <<'EOF' "$1"
import sys, subprocess, email, email.policy as p
from email.utils import parsedate_to_datetime

m = email.message_from_file(open(sys.argv[1]), policy=p.default)

# Convert Date to local time if possible
date_hdr = m.get("date","")
try:
    dt = parsedate_to_datetime(date_hdr).astimezone()  # convert to local timezone
    date_str = dt.strftime("%a, %d %b %Y %H:%M:%S %z")
except:
    date_str = date_hdr

print(f"To: {m.get('to','')}")
print(f"From: {m.get('from','')}")
print(f"Date: {date_str}")
print(f"Subject: {m.get('subject','')}\n")

b = m.get_body(preferencelist=('plain','html'))
c = b.get_content()
ct = b.get_content_type()
if ct == 'text/plain':
    print(c)
else:
    print(subprocess.run(['w3m','-dump','-T','text/html'], input=c.encode(), stdout=subprocess.PIPE).stdout.decode())
EOF
}


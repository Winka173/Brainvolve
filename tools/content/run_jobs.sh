#!/usr/bin/env bash
# Run Codex on every job folder that has prompt.txt and neither a done nor a
# running marker. Several runners can share folders safely.
# Usage: bash tools/content/run_jobs.sh <parallel> [<glob under build/, default content-jobs/*/*>]
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
C="/c/Users/Winka/.vscode/extensions/openai.chatgpt-26.1212.42035-win32-x64/bin/windows-x86_64/codex.exe"
P="${1:-4}"
GLOB="${2:-content-jobs/*/*}"
run() {
  local dir="$1"
  cd "$dir" || return
  [ -f done ] && return
  ( set -o noclobber; echo "$$" > running ) 2>/dev/null || return
  "$C" exec --skip-git-repo-check --sandbox workspace-write - < prompt.txt > codex.log 2>&1
  echo "$(date +%H:%M) done" > done
  rm -f running
  echo "finished $dir"
}
export -f run
export C
ls -d "$ROOT"/build/$GLOB 2>/dev/null | while read -r d; do
  [ -f "$d/prompt.txt" ] && [ ! -f "$d/done" ] && [ ! -f "$d/running" ] && echo "$d"
done | xargs -P "$P" -I{} bash -c 'run "{}"'

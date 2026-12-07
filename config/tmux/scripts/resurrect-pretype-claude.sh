#!/usr/bin/env bash
# resurrect-pretype-claude.sh: after a tmux-resurrect restore, type each saved
# Claude Code pane's resume command into that pane WITHOUT pressing Enter, so a
# human decides whether to resume it.
#
# Wired up as @resurrect-hook-post-restore-all in config/tmux/tmux.conf. Claude
# is deliberately not in @resurrect-processes: that would run it straight away.
#
#   resurrect-pretype-claude.sh [save-file]    # default: resurrect's "last" save

set -euo pipefail

save_file="${1:-}"
if [[ -z "$save_file" ]]; then
    # Same lookup as tmux-resurrect's helpers.sh: @resurrect-dir, else
    # ~/.tmux/resurrect if it exists, else the XDG data dir.
    dir="$(tmux show-option -gqv @resurrect-dir)"
    if [[ -z "$dir" ]]; then
        if [[ -d "$HOME/.tmux/resurrect" ]]; then
            dir="$HOME/.tmux/resurrect"
        else
            dir="${XDG_DATA_HOME:-$HOME/.local/share}/tmux/resurrect"
        fi
    fi
    dir="${dir/#\~/$HOME}"
    save_file="$dir/last"
fi
[[ -r "$save_file" ]] || { echo "resurrect-pretype-claude.sh: no save file at $save_file" >&2; exit 0; }

# pane lines are tab-separated:
#   pane session window win_active win_flags pane_index title :dir pane_active cmd :full_command
while IFS=$'\t' read -r kind session window _ _ pane _ _ _ pcmd full; do
    [[ "$kind" == "pane" && "$pcmd" == "claude" ]] || continue
    target="${session}:${window}.${pane}"
    # Only type at a bare shell prompt: never into a pane already running something.
    now="$(tmux display -p -t "$target" '#{pane_current_command}' 2>/dev/null)" \
        || { echo "resurrect-pretype-claude.sh: pane $target is gone" >&2; continue; }
    [[ "$now" == bash || "$now" == zsh || "$now" == sh || "$now" == fish ]] || continue

    # The full command is argv as ps saw it (`claude ...`, or an old
    # `/path/claude_code/claude ...`). It can also be a child of claude (an MCP
    # server), which has no claude args worth keeping.
    full="${full#:}"
    args=""
    if [[ "$full" =~ (^|/)claude(\ (.*))?$ ]]; then args="${BASH_REMATCH[3]}"; fi

    bin="claude"
    # claude-with passes a temp --mcp-config that a reboot deletes; drop it and
    # let claude-with ask again.
    if [[ "$args" =~ --mcp-config\ ([^ ]+) ]] && [[ ! -e "${BASH_REMATCH[1]}" ]]; then
        args="${args/--mcp-config ${BASH_REMATCH[1]}/}"
        args="${args/--strict-mcp-config/}"
        args="$(echo $args)"
        bin="claude-with"
    fi

    # A pane started as plain `claude` has no session id on its command line;
    # --continue picks up the most recent session in the pane's directory.
    case " $args " in
        *" --resume "*|*" -r "*|*" --continue "*|*" -c "*) cmd="$bin $args" ;;
        *) cmd="$bin --continue${args:+ $args}" ;;
    esac

    tmux send-keys -t "$target" -l "$cmd"
done < "$save_file"

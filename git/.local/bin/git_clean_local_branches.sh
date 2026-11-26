#!/usr/bin/env bash

# Examples of call:
# git_clean_local_branches.sh
# => targets origin as the remote reference
#
# git_clean_local_branches.sh my-remote
# => targets my-remote as the remote reference
#
# git_clean_local_branches.sh --confirm [my-remote]
# => asks for confirmation before deleting each branch (-c also works)
# => asks twice more before force-deleting an unmerged branch
# => requires the branch name if the default dictionary is unavailable or has no suitable words
#
# git_clean_local_branches.sh --confirm --dictionary /path/to/words [my-remote]
# => uses a custom dictionary for the force-delete confirmation word (-d also works)

remote=origin
confirm=false
remote_set=false
dictionary=/usr/share/dict/words
dictionary_set=false
dictionary_pending=false
force_delete_word=""

confirm_force_delete() {
    local branch=$1 answer word=${force_delete_word:-$1}

    read -r -p "Force-delete branch '$branch'? This can discard unmerged commits. [y/N] " answer || return 1
    case "$answer" in
        [yY]|[yY][eE][sS]) ;;
        *) return 1 ;;
    esac

    IFS= read -r -p "Are you sure? Type '$word' to force-delete '$branch': " answer || return 1
    if [[ $answer != "$word" ]]; then
        printf 'The confirmation text did not match. Branch kept: %s\n' "$branch" >&2
        return 1
    fi
}

for argument in "$@"; do
    if "$dictionary_pending"; then
        if [[ -z "$argument" ]]; then
            printf 'Dictionary path must not be empty.\n' >&2
            exit 1
        fi
        dictionary=$argument
        dictionary_set=true
        dictionary_pending=false
        continue
    fi

    case "$argument" in
        -c|--confirm)
            confirm=true
            ;;
        -d|--dictionary)
            dictionary_pending=true
            ;;
        -*)
            printf 'Unknown option: %s\n' "$argument" >&2
            exit 1
            ;;
        *)
            if "$remote_set"; then
                printf 'Specify only one remote.\n' >&2
                exit 1
            fi
            remote=$argument
            remote_set=true
            ;;
    esac
done

if "$dictionary_pending"; then
    printf 'Option -d/--dictionary requires a path.\n' >&2
    exit 1
fi

if "$confirm"; then
    if ! force_delete_word=$(set -o pipefail; rg '^[A-Za-z]{8,12}$' -- "$dictionary" | shuf -n 1) ||
        [[ -z "$force_delete_word" ]]; then
        if "$dictionary_set"; then
            printf 'Cannot select a confirmation word from dictionary: %s\n' "$dictionary" >&2
            printf 'Use a readable file with at least one 8-to-12-letter word.\n' >&2
            exit 1
        fi
        force_delete_word=""
        printf 'Warning: Cannot select a word from the default dictionary: %s\n' "$dictionary" >&2
        printf 'Type the exact branch name to confirm force deletion instead.\n' >&2
    fi
fi

# update remote branches and prune all remote references that do not exist anymore
git fetch "$remote" --prune || exit $?

# identify all branches that are "gone" (aka deleted in remote)
mapfile -t branches < <(git branch -vv | rg 'gone]' | awk '!/^[+*]/ {print $1}')

if ! "$confirm"; then
    if ((${#branches[@]})); then
        git branch -d "${branches[@]}"
    fi
    exit $?
fi

status=0
for branch in "${branches[@]}"; do
    if read -r -p "Delete branch '$branch'? [y/N] " answer; then
        case "$answer" in
            [yY]|[yY][eE][sS])
                # Use a fixed locale to recognize only the unmerged-branch error.
                if output=$(LC_ALL=C git branch -d -- "$branch" 2>&1); then
                    printf '%s\n' "$output"
                else
                    delete_status=$?
                    printf '%s\n' "$output" >&2
                    if [[ $'\n'$output$'\n' == *$'\n'"error: the branch '$branch' is not fully merged"$'\n'* ]] &&
                        confirm_force_delete "$branch"; then
                        git branch -D -- "$branch" || status=$?
                    else
                        status=$delete_status
                    fi
                fi
                ;;
        esac
    fi
done
exit "$status"

#!/bin/sh
# Updates, builds, and installs this nnn fork to $PREFIX, links its plugins,
# replaces a brew nnn, and creates the fish function nnn-update if it is missing.
#
#   ./sync.sh        Read-only: resets the branch to its copy on origin. For a new
#                    machine: git clone -b custom https://github.com/krykra7/nnn.git
#   ./sync.sh --dev  Rebases the branch onto upstream nnn, then pushes master and
#                    the branch to origin.
#
# Other arguments go to make, for example: ./sync.sh --dev O_NERD=1

# sh reads a script while it runs it; the braces make it read all of it first,
# because the git update can change this file.
{
set -eu

cd "$(dirname "$0")"
repo=$(pwd)
PREFIX=${PREFIX:-$HOME/.local}
cfg=${XDG_CONFIG_HOME:-$HOME/.config}
dev=0
if [ "${1:-}" = "--dev" ]; then
    dev=1
    shift
fi

if [ "$dev" = 1 ]; then
    git remote get-url upstream >/dev/null 2>&1 \
        || git remote add upstream https://github.com/jarun/nnn.git
    git fetch upstream
    git rebase --autostash upstream/master
else
    # The dev machine force-pushes after each rebase, so a pull cannot fast-forward.
    # Reset instead, but only when this clone has nothing of its own to lose.
    if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
        echo "Uncommitted changes here, not updating. Commit or stash them first." >&2
        exit 1
    fi
    if [ "$(git rev-parse HEAD)" != "$(git rev-parse '@{u}')" ]; then
        echo "Local commits that are not on origin, not updating." >&2
        exit 1
    fi
    git fetch origin
    git reset --hard '@{u}'
fi

make clean
make PREFIX="$PREFIX" "$@" install

# Removed only after the build works, so a failed build leaves the old nnn.
if command -v brew >/dev/null 2>&1 && brew list --formula nnn >/dev/null 2>&1; then
    brew uninstall nnn
fi

# nnn reads plugins from here, so a link makes repo edits live at once.
plugdir="$cfg/nnn/plugins"
if [ ! -L "$plugdir" ]; then
    if [ -e "$plugdir" ]; then
        backup="$plugdir.bak.$(date +%Y%m%d%H%M%S)"
        mv "$plugdir" "$backup"
        echo "Moved the old plugins to $backup"
    fi
    mkdir -p "$cfg/nnn"
    ln -s "$repo/plugins" "$plugdir"
fi

mkdir -p "$cfg/fish/completions"
ln -sf "$repo/misc/auto-completion/fish/nnn.fish" "$cfg/fish/completions/nnn.fish"

fn="$cfg/fish/functions/nnn-update.fish"
if [ ! -e "$fn" ]; then
    mkdir -p "$cfg/fish/functions"
    printf '%s\n' \
        "function nnn-update --description 'Update, build, and install the nnn fork'" \
        "    '$repo/sync.sh' \$argv" \
        "end" > "$fn"
    echo "Created $fn"
fi

echo "Installed: $("$PREFIX/bin/nnn" -V) in $PREFIX/bin"
case ":$PATH:" in
    *":$PREFIX/bin:"*) ;;
    *) echo "$PREFIX/bin is not on PATH. In fish: fish_add_path $PREFIX/bin" ;;
esac

if [ "$dev" = 1 ]; then
    # The rebase rewrites the branch, so it needs a force push. --force-with-lease
    # refuses if origin has commits that are missing here.
    git push origin upstream/master:master
    git push -u --force-with-lease origin "$(git symbolic-ref --short HEAD)"
fi
exit
}

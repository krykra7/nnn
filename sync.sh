#!/bin/sh
# Rebases the current branch onto upstream nnn, builds it, installs it to $PREFIX,
# links the plugins, and pushes master and the branch to origin.
# Extra arguments go to make, for example: ./sync.sh O_NERD=1

# sh reads a script while it runs it; the braces make it read all of it first,
# because the rebase can change this file.
{
set -eu

cd "$(dirname "$0")"
repo=$(pwd)
PREFIX=${PREFIX:-$HOME/.local}
cfg=${XDG_CONFIG_HOME:-$HOME/.config}

git remote get-url upstream >/dev/null 2>&1 \
    || git remote add upstream https://github.com/jarun/nnn.git
git fetch upstream
git rebase --autostash upstream/master

make clean
make PREFIX="$PREFIX" "$@" install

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

echo "Installed: $("$PREFIX/bin/nnn" -V) in $PREFIX/bin"

# The rebase rewrites the branch, so it needs a force push. --force-with-lease
# refuses if origin has commits that are missing here.
branch=$(git symbolic-ref --short HEAD)
git push origin upstream/master:master
git push -u --force-with-lease origin "$branch"
exit
}

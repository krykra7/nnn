#!/bin/sh
# Rebases the current branch onto upstream nnn, builds it, installs it to $PREFIX,
# and links the plugins. Extra arguments go to make, for example: ./sync.sh O_NERD=1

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
exit
}

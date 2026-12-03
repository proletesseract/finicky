#!/bin/bash
set -euo pipefail

candidate=$1
target=$2
backup_dir=$3
stage=/Applications/.Finicky-local-staged.app
previous="$backup_dir/Finicky-v4.2.2.previous"
old_moved=0

[[ "$target" == /Applications/Finicky.app ]]
[[ -d "$candidate/Contents/MacOS" ]]
[[ -f "$backup_dir/Finicky-v4.2.2.zip" ]]
[[ -f "$backup_dir/finicky-config.js" ]]
[[ ! -e "$stage" && ! -e "$previous" ]]
/usr/bin/codesign --verify --deep --strict "$candidate"
/usr/bin/cmp "$HOME/.finicky.js" "$backup_dir/finicky-config.js"

rollback() {
    status=$?
    trap - ERR
    if [[ "$old_moved" == 1 ]]; then
        if [[ -e "$target" ]]; then
            /bin/mv "$target" "$backup_dir/Finicky-main-failed"
        fi
        /bin/mv "$previous" "$target"
        /usr/bin/open -g -a "$target" || true
        echo 'Installation failed; original Finicky restored.' >&2
    fi
    exit "$status"
}
trap rollback ERR

/usr/bin/ditto "$candidate" "$stage"
/usr/bin/codesign --verify --deep --strict "$stage"
/usr/bin/osascript -e 'with timeout of 30 seconds' -e 'tell application id "se.johnste.finicky" to quit' -e 'end timeout'
/bin/mv "$target" "$previous"
old_moved=1
/bin/mv "$stage" "$target"
/usr/bin/codesign --verify --deep --strict "$target"
/usr/bin/cmp "$HOME/.finicky.js" "$backup_dir/finicky-config.js"
/usr/bin/open -g -a "$target"
trap - ERR
echo 'Installed and launched local Finicky main (4a38875); original app and configuration preserved in backup directory.'

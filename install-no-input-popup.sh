#!/usr/bin/env bash
# Installer for the "No Input Source Popup" GNOME Shell extension.
# Target: GNOME Shell 45+ (Zorin OS 18 uses GNOME 46).
# Usage:  ./install-no-input-popup.sh            (install)
#         ./install-no-input-popup.sh uninstall  (remove)

set -euo pipefail

UUID="no-input-popup@joei"
DEST="$HOME/.local/share/gnome-shell/extensions/$UUID"

if [ "$(id -u)" -eq 0 ]; then
    echo "Do not run this script as root." >&2
    exit 1
fi

enabled_list() {
    gsettings get org.gnome.shell enabled-extensions
}

if [ "${1:-}" = "uninstall" ]; then
    current="$(enabled_list)"
    new="$(printf '%s' "$current" | sed "s/, '$UUID'//; s/'$UUID', //; s/'$UUID'//")"
    [ "$new" = "[]" ] && new="@as []"
    gsettings set org.gnome.shell enabled-extensions "$new"
    rm -rf "$DEST"
    echo "Removed. Log out and log in again to apply."
    exit 0
fi

# Check the GNOME Shell version (needs 45 or newer)
if ! command -v gnome-shell >/dev/null 2>&1; then
    echo "gnome-shell not found." >&2
    exit 1
fi
shell_major="$(gnome-shell --version | grep -oE '[0-9]+' | head -n1)"
if [ "$shell_major" -lt 45 ]; then
    echo "GNOME Shell $shell_major is too old for this script (need 45+)." >&2
    exit 1
fi

mkdir -p "$DEST"

cat > "$DEST/metadata.json" <<'EOF'
{
  "uuid": "no-input-popup@joei",
  "name": "No Input Source Popup",
  "description": "Switch keyboard layout without showing the popup.",
  "shell-version": ["45", "46", "47", "48"]
}
EOF

cat > "$DEST/extension.js" <<'EOF'
import Gio from 'gi://Gio';
import Meta from 'gi://Meta';
import Shell from 'gi://Shell';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as Keyboard from 'resource:///org/gnome/shell/ui/status/keyboard.js';

const SCHEMA = 'org.gnome.desktop.wm.keybindings';

export default class NoInputPopup extends Extension {
    enable() {
        this._mgr = Keyboard.getInputSourceManager();
        this._settings = new Gio.Settings({schema_id: SCHEMA});
        this._rebind(
            () => this._cycle(1),
            () => this._cycle(-1));
    }

    disable() {
        // Restore the original handlers (with popup)
        const mgr = this._mgr;
        const handler = (d, w, b) => mgr._switchInputSource(d, w, b);
        this._rebind(handler, handler);
        this._mgr = null;
        this._settings = null;
    }

    _rebind(forward, backward) {
        Main.wm.removeKeybinding('switch-input-source');
        Main.wm.removeKeybinding('switch-input-source-backward');

        const fwdId = Main.wm.addKeybinding('switch-input-source',
            this._settings, Meta.KeyBindingFlags.NONE,
            Shell.ActionMode.ALL, forward);
        const bwdId = Main.wm.addKeybinding('switch-input-source-backward',
            this._settings, Meta.KeyBindingFlags.NONE,
            Shell.ActionMode.ALL, backward);

        this._mgr._keybindingAction = fwdId;
        if ('_keybindingActionBackward' in this._mgr)
            this._mgr._keybindingActionBackward = bwdId;
    }

    _cycle(step) {
        const mgr = this._mgr;
        const keys = Object.keys(mgr._inputSources)
            .map(Number).sort((a, b) => a - b);
        if (keys.length < 2)
            return;

        const current = mgr._currentSource ? mgr._currentSource.index : keys[0];
        let pos = keys.indexOf(current);
        if (pos < 0)
            pos = 0;

        const next = keys[(pos + step + keys.length) % keys.length];
        mgr._inputSources[next].activate(true);
    }
}
EOF

# Add to the enabled list so it loads at the next login
gsettings set org.gnome.shell disable-user-extensions false
current="$(enabled_list)"
case "$current" in
    *"'$UUID'"*) ;;
    "@as []")    gsettings set org.gnome.shell enabled-extensions "['$UUID']" ;;
    *)           gsettings set org.gnome.shell enabled-extensions "${current%]}, '$UUID']" ;;
esac

echo "Installed to: $DEST"
echo "Now log out and log in again (Wayland) to activate it."

# Add Homebrew's bin dirs, which mise installs brew packages into but never adds to PATH.
# Add ~/.local/bin, where mise and other user-installed binaries live.
# -g sets it for this session only (instead of a universal variable), and duplicates are skipped automatically.
fish_add_path -g /opt/homebrew/bin /opt/homebrew/sbin ~/.local/bin

# Use neovim as the default editor for git, jj, and other tools that open an editor. -x exports it to child processes.
set -gx EDITOR nvim

# Added by OrbStack: command-line tools and integration. Errors are silenced so a missing OrbStack doesn't break startup.
source ~/.orbstack/shell/init2.fish 2>/dev/null || true

if status is-interactive
    # Disable the default fish welcome message.
    set -g fish_greeting

    # Activate mise with a prompt hook, so tool versions switch automatically when changing directories.
    mise activate fish | source

    # Set up fzf key bindings: Ctrl-R (history), Ctrl-T (files), Alt-C (cd into directory).
    if type -q fzf
        fzf --fish | source
    end
else
    # Non-interactive shells (scripts, editors spawning commands) get mise shims on PATH instead, which is cheaper than full activation.
    mise activate fish --shims | source
end

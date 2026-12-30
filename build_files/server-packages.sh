#!/usr/bin/bash

set -eoux pipefail

echo "::group:: ===$(basename "$0")==="

SERVER_PACKAGES=(
    binutils
    bootc
    clevis
    clevis-dracut
    clevis-udisks2
    clevis-systemd
    erofs-utils
    firefox
    firefox-langpacks
    freeipa-client
    gqrx
    just
    jq
    rclone
    sbsigntools
    skopeo
    socat
    tmux
    udica
    yq
)

# printer packages
SERVER_PACKAGES+=(
    avahi
    cups
    cups-filters
    cups-ipp-utils
    ipp-usb
    nss-mdns
)

REMOVE_PACKAGES=(
  bluefin-backgrounds
  bluefin-cli-logos
  bluefin-faces
  bluefin-fastfetch
  bluefin-schemas
  gnome-shell-extension-tailscale-gnome-qs
  tailscale
  ublue-bling
  ublue-brew
  ublue-fastfetch
  ublue-motd
)

dnf5 remove -y --skip-unavailable "${REMOVE_PACKAGES[@]}" || true

dnf5 install -y --skip-unavailable --allowerasing "${SERVER_PACKAGES[@]}"

# The superior default editor
dnf5 swap -y nano-default-editor vim-default-editor || true
dnf5 swap -y generic-logos fedora-logos || true

# Install bpbeatty-signing alongside ublue-os-signing (allowing shared policy.json and toolbx-images files)
rpm -ivh --replacefiles --nosignature /ctx/rpms/config/bpbeatty-signing*.rpm

# Merge ublue-os and bpbeatty policy.json so both registries verify signatures
jq -s '
  .[0] as $ublue | .[1] as $bp |
  $bp | .transports.docker = ($ublue.transports.docker + $bp.transports.docker)
' /usr/share/ublue-os/signing/usr/etc/containers/policy.json \
  /usr/share/bpbeatty/signing/usr/etc/containers/policy.json \
  > /etc/containers/policy.json

cp /etc/containers/policy.json /usr/etc/containers/policy.json

# TMUX config
tee /etc/tmux.conf <<'EOF'
# https://www.rushiagr.com/blog/2016/06/16/everything-you-need-to-know-about-tmux-copy-pasting-ubuntu/
set -g prefix C-a
bind C-a send-prefix
unbind C-b

set -g history-limit 10000
set -g allow-rename off

bind-key j command-prompt -p "join pane from:" "join-pane -s '%%'"
bind-key s command-prompt -p "send pane to:" "join-pane -t '%%'"

set-window-option -g mode-keys vi

bind P paste-buffer
bind-key -Tcopy-mode-vi v send -X begin-selection
bind-key -Tcopy-mode-vi y send -X copy-selection
bind-key -Tcopy-mode-vi r send -X rectangel-toggle
bind-key -Tcopy-mode-vi y send -X copy-pipe "xclip -sel clip -i"
# bind-key -t vi-copy 'v' begin-selection
# bind-key -t vi-copy 'y' copy-selection
# bind-key -t vi-copy 'r' rectangle-toggle
# bind -t vi-copy y copy-pipe "xclip -sel clip -i"

# split pane
bind | split-window -h
bind - split-window -v

# window move vi
bind -r C-h select-window -t :-
bind -r C-l select-window -t :+

bind h select-pane -L
bind j select-pane -D
bind k select-pane -U
bind l select-pane -R

bind -r L resize-pane -R 8
bind -r H resize-pane -L 8
bind -r K resize-pane -U 8
bind -r J resize-pane -D 8

# Customize status line
set-option -g status-style bg=default
set-option -g status-style fg=colour240
set -g status-right '|%Y-%m-%d %H:%M|'
EOF

echo "::endgroup::"

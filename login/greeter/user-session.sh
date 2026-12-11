#!/bin/sh
# The command the login screen hands greetd (sync.sh copies it to /var/lib/qs-greeter). One word on purpose:
# greetd 0.10 joins the command with plain spaces before running it through sh, so a quoted `sh -c '<script>'`
# falls apart. Runs as you, with $HOME set by greetd. tsukiyo has a single desktop, so this is plain Hyprland.
exec start-hyprland

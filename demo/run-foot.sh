#!/bin/sh
# Launch foot with the demo yazi config. record.sh runs this under `script`,
# because foot needs a terminal it can write to.
DEMO_DIR=$(cd "$(dirname "$0")" && pwd)
YAZI_CONFIG_HOME="$DEMO_DIR/config"
REMEMBER_PANE_STATE="$DEMO_DIR/state/remember-pane"
export YAZI_CONFIG_HOME REMEMBER_PANE_STATE

# Point the demo config at this repo's plugin. The link is made here, not
# committed: `ya pkg` refuses to install a repo containing directory symlinks.
mkdir -p "$YAZI_CONFIG_HOME/plugins"
ln -sfn ../../.. "$YAZI_CONFIG_HOME/plugins/remember-pane.yazi"

# Opaque background (foot's default alpha is 1.0) so the desktop can't show
# through the recording.
exec foot -c /dev/null \
	-T remember-pane-demo \
	-o font='JetBrainsMono Nerd Font:size=18' \
	-o pad=14x14 \
	-D "$DEMO_DIR/samples/workspace" \
	bash --rcfile "$DEMO_DIR/config/shellrc" -i

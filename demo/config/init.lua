-- Demo config: use an isolated state file, set by run-foot.sh.
require("remember-pane"):setup {
	path = os.getenv("REMEMBER_PANE_STATE"),
}

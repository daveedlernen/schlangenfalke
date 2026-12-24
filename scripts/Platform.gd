class_name Platform
extends RefCounted

# True when the game is running in a browser, false when it's running on your
# own machine. Set once at startup. Anything that has to differ between the two
# checks this.
static var in_browser: bool = OS.has_feature("web")

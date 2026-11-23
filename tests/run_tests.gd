# run_tests.gd — minimal headless test runner.
#
# HOW TO RUN (from the project folder):
#   godot --headless --path . -s res://tests/run_tests.gd
# The process exits with code 0 if every test passed, 1 otherwise, so a
# build script (tools/build_web.ps1) can refuse to export a broken build.
#
# WHY A HOME-MADE RUNNER
#   Godot has good third-party test frameworks (GUT, gdUnit4), but each is
#   an addon to install and learn. For now a ~60-line runner is enough and
#   has no dependencies. If tests grow complex we can switch, and record
#   that in the devlog.
#
# HOW IT WORKS
#   `-s script` tells Godot to run this script *instead of* the main scene.
#   The script must extend SceneTree: the object that owns the whole node
#   tree and the main loop. _initialize() is called once at startup.
#   Every tests/test_*.gd file is a script with functions named test_*.
#   Each test function receives this runner `t` and calls t.check(...).

extends SceneTree

var _failures := 0
var _checks := 0
var _current_test := ""


func _initialize() -> void:
	# call_deferred runs _run_all on the next idle moment, once the tree is
	# fully up. _run_all uses `await`, which a plain _initialize can't wait for.
	_run_all.call_deferred()


## Every tests/test_*.gd file is a suite; new files are picked up automatically.
func _find_test_files() -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at("res://tests"):
		if file.begins_with("test_") and file.ends_with(".gd"):
			found.append("res://tests/" + file)
	found.sort()
	return found


func _run_all() -> void:
	for path in _find_test_files():
		var suite = load(path).new()
		for method in suite.get_method_list():
			var name: String = method.name
			if not name.begins_with("test_"):
				continue
			_current_test = "%s :: %s" % [path.get_file(), name]
			var failures_before := _failures
			# `await` lets a test wait for frames (e.g. for _ready to run).
			await suite.call(name, self)
			print("%s  %s" % ["PASS" if _failures == failures_before else "FAIL", _current_test])
	print("\n%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


## Record one assertion. Prints a message only when it fails.
func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("    ✗ %s" % message)

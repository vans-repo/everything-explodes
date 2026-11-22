# test_project_setup.gd — Phase 0 checks on the project's foundations.
#
# These guard the decisions in CLAUDE.md "Tech stack": if someone changes
# the renderer or breaks the main scene, the build script stops before
# producing a web build that would fail on a phone.
#
# `extends RefCounted`: a plain object that frees itself when no longer
# used. Test suites don't need to be nodes in the scene tree.

extends RefCounted


func test_uses_compatibility_renderer(t) -> void:
	# The web export only supports the Compatibility (OpenGL/WebGL 2) renderer.
	t.check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility",
			"desktop renderer must be gl_compatibility")
	t.check(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile") == "gl_compatibility",
			"mobile renderer must be gl_compatibility")


func test_supports_both_orientations(t) -> void:
	# GDD §3.3: portrait and landscape. 6 = SCREEN_SENSOR (follow the device).
	t.check(ProjectSettings.get_setting("display/window/handheld/orientation") == 6,
			"handheld orientation must follow the sensor")
	t.check(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand",
			"stretch aspect must be 'expand' so any screen shape is filled")


func test_no_csharp(t) -> void:
	# Godot 4 C# projects can't export to the web (CLAUDE.md).
	t.check(not FileAccess.file_exists("res://project.csproj"), "no C# project file")
	t.check(not ProjectSettings.has_setting("dotnet/project/assembly_name")
			or str(ProjectSettings.get_setting("dotnet/project/assembly_name")) == "",
			"no .NET assembly configured")


func test_main_scene_loads_and_runs(t) -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	t.check(ResourceLoader.exists(path), "main scene exists: %s" % path)
	var packed: PackedScene = load(path)
	t.check(packed != null, "main scene loads")
	if packed == null:
		return
	var scene := packed.instantiate()
	t.root.add_child(scene)
	# Wait one frame so _ready() has run and the info label is filled in.
	await t.process_frame
	var info: Label = scene.get_node_or_null("Center/Stack/Info")
	t.check(info != null, "main scene has its Info label")
	if info:
		t.check(info.text.contains("Renderer: gl_compatibility"),
				"info label reports the renderer (got: %s)" % info.text)
	scene.queue_free()


func test_folder_layout_exists(t) -> void:
	# Suggested layout from CLAUDE.md.
	for dir in ["core", "actors", "hazards", "detection", "levels",
			"generation", "fx", "ui", "audio", "tests"]:
		t.check(DirAccess.dir_exists_absolute("res://" + dir), "folder res://%s exists" % dir)

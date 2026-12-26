@tool
extends EditorPlugin

var exportador: Exportador

func _enter_tree() -> void:
	exportador = Exportador.new()
	add_export_plugin(exportador)

func _exit_tree() -> void:
	remove_export_plugin(exportador)
	exportador = null

class Exportador extends EditorExportPlugin:
	const ORIGEM := "res://addons/liveshot/LiveShotCam.kt.txt"
	const PASTA := "res://android/build/src/main/java/com/felipe/liveshot"

	func _get_name() -> String:
		return "LiveShotCam"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		if not DirAccess.dir_exists_absolute("res://android/build/src"):
			push_error("LiveShot: instale o modelo de build do Android (menu Projeto) antes de exportar.")
			return
		DirAccess.make_dir_recursive_absolute(PASTA)
		var f := FileAccess.open(PASTA + "/LiveShotCam.kt", FileAccess.WRITE)
		f.store_string(FileAccess.get_file_as_string(ORIGEM))
		f.close()

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray([
			"androidx.camera:camera-core:1.4.2",
			"androidx.camera:camera-camera2:1.4.2",
			"androidx.camera:camera-lifecycle:1.4.2",
			"com.google.guava:listenablefuture:1.0",
		])

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return "<meta-data android:name=\"org.godotengine.plugin.v2.LiveShotCam\" android:value=\"com.felipe.liveshot.LiveShotCam\" />\n"

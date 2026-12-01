@tool
extends EditorPlugin
## 안드로이드로 내보낼 때 자동 업데이트 플러그인(AAR)과 플레이 인앱 업데이트 라이브러리를 넣어요.
## 쓰려면 내보내기 설정에서 "Use Gradle Build"를 켜야 해요.

const PLAY_APP_UPDATE_VERSION := "2.1.0"

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = DdongUpdateExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class DdongUpdateExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "DdongUpdate"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["ddong_update/bin/ddong-update-release.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.google.android.play:app-update:%s" % PLAY_APP_UPDATE_VERSION])

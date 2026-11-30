@tool
extends EditorPlugin
## 안드로이드로 내보낼 때 클라우드 저장 플러그인(AAR)과 Play 게임즈 SDK를 넣어요.
## scripts/cloud_config.gd 의 PROJECT_ID 가 비어 있으면 아무것도 넣지 않아요 (지금 빌드와 똑같아요).
## 쓰려면 내보내기 설정에서 "Use Gradle Build"를 켜야 해요.

const CloudConfig := preload("res://scripts/cloud_config.gd")

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = DdongPgsExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class DdongPgsExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "DdongPgs"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid and CloudConfig.enabled()

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["ddong_pgs/bin/ddong-pgs-release.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.google.android.gms:play-services-games-v2:%s" % CloudConfig.PGS_SDK_VERSION])

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return "\n" + CloudConfig.manifest_meta() + "\n"

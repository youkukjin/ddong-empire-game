@tool
extends EditorPlugin
## 안드로이드로 내보낼 때 광고 플러그인(AAR)과 애드몹 SDK를 넣어요.
## 쓰려면 내보내기 설정에서 "Use Gradle Build"를 켜야 해요.

const AdConfig := preload("res://scripts/ad_config.gd")

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = DdongAdMobExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class DdongAdMobExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "DdongAdMob"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["ddong_admob/bin/ddong-admob-release.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.google.android.gms:play-services-ads:%s" % AdConfig.ADMOB_SDK_VERSION])

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		# 애드몹 앱 ID가 없으면 앱이 켜지자마자 멈춰요. 지금은 구글 공식 시험용 앱 ID예요.
		return "\n<meta-data android:name=\"com.google.android.gms.ads.APPLICATION_ID\" android:value=\"%s\"/>\n" % AdConfig.app_id()

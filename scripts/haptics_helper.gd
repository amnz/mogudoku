class_name HapticsHelper
extends RefCounted

static var _initialized: bool = false
static var _android_vibrator = null
static var _vib_effect_cls = null
static var _vib_attrs = null
static var _use_vib_effect: bool = false


static func _ensure_init() -> void:
	if _initialized:
		return
	_initialized = true
	if OS.get_name() != "Android":
		return
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var android_runtime: Object = Engine.get_singleton("AndroidRuntime")
	if android_runtime == null:
		return
	var activity = android_runtime.getActivity()
	if activity == null:
		return
	var vib = activity.getSystemService("vibrator")
	if vib == null:
		return
	if not vib.hasVibrator():
		return
	_android_vibrator = vib
	var ver: JavaClass = JavaClassWrapper.wrap("android.os.Build$VERSION")
	var sdk: int = int(ver.SDK_INT) if ver != null else 0
	if sdk >= 26:
		_vib_effect_cls = JavaClassWrapper.wrap("android.os.VibrationEffect")
		if _vib_effect_cls != null:
			_use_vib_effect = true
	if sdk >= 33:
		var va_cls: JavaClass = JavaClassWrapper.wrap("android.os.VibrationAttributes")
		if va_cls != null:
			_vib_attrs = va_cls.createForUsage(va_cls.USAGE_MEDIA)


static func vibrate(duration_ms: int, amplitude: int = -1) -> void:
	var ms: int = maxi(1, duration_ms)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if(typeof navigator!=='undefined'&&navigator.vibrate){navigator.vibrate(%d);}" % [ms], true)
		return
	_ensure_init()
	if _android_vibrator != null:
		if _use_vib_effect and _vib_effect_cls != null:
			var amp: int = clampi(amplitude, 1, 255) if amplitude >= 1 else -1
			var effect = _vib_effect_cls.createOneShot(ms, amp)
			if effect != null:
				if _vib_attrs != null:
					_android_vibrator.vibrate(effect, _vib_attrs)
				else:
					_android_vibrator.vibrate(effect)
				return
		_android_vibrator.vibrate(ms)
		return
	Input.vibrate_handheld(ms)

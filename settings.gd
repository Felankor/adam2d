class_name Settings
extends RefCounted

static var PATH: String = DevData.p("settings.cfg")
# The game is designed for a 1920x1080 virtual screen. Godot scales it to
# the real window, so 1080p, 2K (1440p) and 4K monitors all look sharp.
const WORLD_SIZE := Vector2(1920, 1080)
const VIEW_ZOOM := 0.6     # default zoom and the size of the play area (0.6 = 3200x1800, was 0.75 = 2560x1440)
const ZOOM_MIN := 0.4      # mouse-wheel zoom limits
const ZOOM_MAX := 1.5

# The part of the map the camera actually shows.
static func view_rect() -> Rect2:
	var size := WORLD_SIZE / VIEW_ZOOM
	return Rect2((WORLD_SIZE - size) * 0.5, size)

static var fullscreen: bool = false
static var volume: float = 1.0
static var sfx_volume: float = 1.0
static var muted: bool = false
static var music_volume: float = 0.5
static var shake_scale: float = 1.0     # 0 = no screen shake, 1 = full
static var flash_scale: float = 1.0     # 0 = no screen flashes, 1 = full
static var menu_scale: float = 0.85   # size of the menu windows (castle, pause ...), 0.6 - 1.2
static var menu_font: String = "pixelify"   # font of the menus, one of HudFonts.IDS; read when a menu is built
static var hud_scale: float = 1.0     # size of the HUD (bars, skills, minimap), 0.6 - 1.6
static var laser_sight: bool = false  # a red aim line from the castle along the mouse (a visual aid)
static var autosave: bool = true      # save automatically at the start of every wave
static var language: String = ""      # "en" or "tr"; empty = pick from the system language
static var _window_sized: bool = false
# The window size in windowed mode: 0 = automatic (92% of the screen), then 720p, 1080p, 1440p and 4K. A size the screen cannot hold is shrunk to fit.
const RES_SIZES := [Vector2i(0, 0), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const RES_NAMES := ["Auto", "1280x720 (720p)", "1920x1080 (1080p)", "2560x1440 (1440p)", "3840x2160 (4K)"]
static var resolution: int = 0
static var _res_dirty: bool = false

static func load_and_apply() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		fullscreen = cfg.get_value("display", "fullscreen", false)
		resolution = clampi(int(cfg.get_value("display", "resolution", 0)), 0, RES_SIZES.size() - 1)
		volume = cfg.get_value("audio", "volume", 1.0)
		sfx_volume = cfg.get_value("audio", "sfx_volume", 1.0)
		muted = cfg.get_value("audio", "muted", false)
		autosave = bool(cfg.get_value("game", "autosave", true))
		laser_sight = bool(cfg.get_value("game", "laser_sight", false))
		music_volume = clampf(float(cfg.get_value("audio", "music_volume", 0.5)), 0.0, 1.0)
		shake_scale = clampf(float(cfg.get_value("display", "shake", 1.0)), 0.0, 1.0)
		flash_scale = clampf(float(cfg.get_value("display", "flash", 1.0)), 0.0, 1.0)
		language = str(cfg.get_value("ui", "language", ""))
		hud_scale = clampf(float(cfg.get_value("ui", "hud_scale", 1.0)), 0.6, 1.6)
		menu_scale = clampf(float(cfg.get_value("ui", "menu_scale", 0.85)), 0.6, 1.2)
		var mf := str(cfg.get_value("ui", "menu_font", "pixelify"))
		if mf == "classic":
			mf = "game"
		menu_font = mf if HudFonts.IDS.has(mf) else "pixelify"
	Keybinds.load_from(cfg)
	HudLayout.load_from(cfg)
	if language == "":
		language = "tr" if OS.get_locale_language() == "tr" else "en"
	Loc.setup(language)
	PixelUI.refresh_theme_font()
	DisplayServer.window_set_title("Castle in the Sky")
	apply_scaling()
	apply()

static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)       # keeps what other parts of the game stored in the file (HUD layout slots)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "resolution", resolution)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "muted", muted)
	cfg.set_value("game", "autosave", autosave)
	cfg.set_value("game", "laser_sight", laser_sight)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("display", "shake", shake_scale)
	cfg.set_value("display", "flash", flash_scale)
	cfg.set_value("ui", "language", language)
	cfg.set_value("ui", "hud_scale", hud_scale)
	cfg.set_value("ui", "menu_scale", menu_scale)
	cfg.set_value("ui", "menu_font", menu_font)
	for a in Keybinds.ORDER:
		cfg.set_value("keys", a, Keybinds.get_key(a))
	cfg.set_value("keys", "ver", 2)
	HudLayout.save_to(cfg)
	cfg.save(PATH)

static func apply_scaling() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var win := tree.root
	win.content_scale_size = Vector2i(int(WORLD_SIZE.x), int(WORLD_SIZE.y))
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

# Picks a window size (see RES_SIZES): leaves fullscreen and resizes the window.
static func set_resolution(i: int) -> void:
	resolution = clampi(i, 0, RES_SIZES.size() - 1)
	_res_dirty = true
	if resolution > 0:
		fullscreen = false
	apply()
	save()

static func apply() -> void:
	if DevData.active():
		# test runs (--dev) open in a small window, never full screen, so they do not take over the monitor
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		if not _window_sized:
			_window_sized = true
			var scr := DisplayServer.screen_get_size()
			var sz := Vector2i(1600, 900)
			DisplayServer.window_set_size(sz)
			DisplayServer.window_set_position(DisplayServer.screen_get_position() + (scr - sz) / 2)
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
		AudioServer.set_bus_mute(0, muted)
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		if not _window_sized or _res_dirty:
			_window_sized = true
			_res_dirty = false
			var screen := DisplayServer.screen_get_size()
			var w := int(screen.x * 0.92)
			var h := int(w * 9.0 / 16.0)
			if h > int(screen.y * 0.88):              # keep the title bar and taskbar on screen
				h = int(screen.y * 0.88)
				w = int(h * 16.0 / 9.0)
			if resolution > 0:
				var want: Vector2i = RES_SIZES[resolution]
				var fit := minf(1.0, minf(float(screen.x) / float(want.x), float(screen.y - 80) / float(want.y)))
				w = int(want.x * fit)
				h = int(want.y * fit)
			DisplayServer.window_set_size(Vector2i(w, h))
			DisplayServer.window_set_position(DisplayServer.screen_get_position() + (screen - Vector2i(w, h)) / 2)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, muted)

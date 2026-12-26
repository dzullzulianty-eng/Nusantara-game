# Layar muat dengan bilah kemajuan dan tips
extends CanvasLayer
const T = preload("res://scripts/ui/ui_theme.gd")
const TIPS := ["Bangun Balai Kerajaan agar bisa naik zaman.", "Ketapel sangat ampuh melawan bangunan musuh.", "Atur Titik Kumpul agar pasukan baru langsung berbaris.", "Tombol Nganggur mencari penduduk tanpa tugas.", "Menara Pengawas memanah musuh secara otomatis."]
var root: Control
var bar := ProgressBar.new()
var status: Label

func _ready() -> void:
	layer = 10
	root = T.backdrop(self, 0.35)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	root.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.offset_top = -190
	col.offset_bottom = -32
	status = T.text(col, "Memuat…", 28, T.GOLD)
	bar.custom_minimum_size = Vector2(640, 22)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	col.add_child(bar)
	T.text(col, "Tips: " + TIPS.pick_random(), 20)

# beri dua frame agar layar sempat tergambar sebelum kerja berat
func step(value: float, info: String) -> void:
	bar.value = value
	status.text = info
	await get_tree().process_frame
	await get_tree().process_frame

func finish() -> void:
	bar.value = 100
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)

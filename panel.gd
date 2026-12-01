# computer.gd — корень сцены computer.tscn
extends Panel

# Сообщаем Main, что компьютер нужно закрыть
signal closed

@onready var output: RichTextLabel = $MarginContainer/VBoxContainer/Output
@onready var input: LineEdit = $MarginContainer/VBoxContainer/Input
@onready var close_button: Button = $MarginContainer/VBoxContainer/CloseButton

# Таблица команд: имя -> функция.
# Новая команда = одна строка здесь + одна функция ниже
var commands: Dictionary = {}

func _ready() -> void:
	_apply_style()  # сначала оформление
	commands = {
		"help": _cmd_help,
		"clear": _cmd_clear,
		"echo": _cmd_echo,
		"exit": _cmd_exit,
	}
	close_button.pressed.connect(func(): closed.emit())
	input.text_submitted.connect(_on_input_submitted)  # срабатывает по Enter
	input.grab_focus()  # курсор сразу в строке ввода
	_print_line("[color=green]Терминал запущен. Введи help[/color]")

# Растягиваем на весь экран и красим в чёрный терминал
func _apply_style() -> void:
	# Полный прямоугольник кодом: терминал занимает весь экран Main
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Чёрный фон панели
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color.BLACK
	add_theme_stylebox_override("panel", bg)

	# Моноширинный шрифт. Если Consolas нет, возьмётся запасной
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Consolas", "Courier New", "monospace"])

	output.add_theme_font_override("normal_font", font)
	output.add_theme_font_size_override("normal_font_size", 28)
	output.add_theme_color_override("default_color", Color(0.2, 1.0, 0.3))

	var input_bg := StyleBoxFlat.new()
	input_bg.bg_color = Color(0.05, 0.05, 0.05)
	input.add_theme_stylebox_override("normal", input_bg)
	input.add_theme_stylebox_override("focus", input_bg)
	input.add_theme_font_override("font", font)
	input.add_theme_font_size_override("font_size", 28)
	input.add_theme_color_override("font_color", Color(0.2, 1.0, 0.3))
	input.placeholder_text = "> введи команду"

func _on_input_submitted(text: String) -> void:
	input.clear()
	input.grab_focus()  

	var line := text.strip_edges()
	if line.is_empty():
		return

	_print_line("> " + line)  

	var parts := line.split(" ", false)
	var cmd := parts[0].to_lower()
	var args := parts.slice(1)

	if commands.has(cmd):
		commands[cmd].call(args)  
	else:
		_print_line("[color=red]Неизвестная команда: %s[/color]" % cmd)

func _print_line(text: String) -> void:
	output.append_text(text + "\n")  


func _cmd_help(_args: PackedStringArray) -> void:
	_print_line("Доступно: " + ", ".join(PackedStringArray(commands.keys())))

func _cmd_clear(_args: PackedStringArray) -> void:
	output.clear()

func _cmd_echo(args: PackedStringArray) -> void:
	_print_line(" ".join(args))

func _cmd_exit(_args: PackedStringArray) -> void:
	closed.emit()  # Main закроет сцену

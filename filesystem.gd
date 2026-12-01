class_name VirtualFS
extends Node

class FSNode:
	var name: String
	var is_file: bool
	var content: String = ""
	var children: Array[FSNode] = []
	var size: int = 0

	func _init(p_name: String, p_is_file: bool, p_content: String = "") -> void:
		name = p_name
		is_file = p_is_file
		content = p_content
		size = p_content.length()


var root: FSNode


func _ready() -> void:
	root = FSNode.new("/", false)
	_build()


func _build() -> void:
	var home := _dir(root, "home")
	var user := _dir(home, "user")
	var docs := _dir(user, "documents")

	_file(docs, "mission.log", "[CLASSIFIED]\nTarget: SECTOR-01\nStatus: ACTIVE")
	_file(docs, "notes.txt", "Check LAUNDROMAT first.")

	# Папка с заданиями.
	var tasks := _dir(docs, "tasks")
	_file(tasks, "task_01.txt",
		"SECTOR-01 — FIRST STEPS\n\n" +
		"Objective: Access the laundromat host.\n\n" +
		"1. Connect to the host using its address.\n" +
		"2. Hack the host to bypass its security.\n" +
		"3. Retrieve the employee records using dump.\n\n" +
		"Status: ACTIVE")

	var downloads := _dir(user, "downloads")
	_file(downloads, "exploit_v2.bin", "[ENCRYPTED DATA]")

	var etc := _dir(root, "etc")
	_file(etc, "hosts", "127.0.0.1 localhost\n7F:2A:91 SECTOR-01")

	var log_dir := _dir(_dir(root, "var"), "log")
	_file(log_dir, "system.log", "[BOOT] System initialized")


func _dir(parent: FSNode, name: String) -> FSNode:
	var n := FSNode.new(name, false)
	parent.children.append(n)
	return n


func _file(parent: FSNode, name: String, content: String) -> FSNode:
	var n := FSNode.new(name, true, content)
	parent.children.append(n)
	return n


func get_fs_node(path: String) -> FSNode:
	if path == "/":
		return root

	var parts := path.trim_prefix("/").split("/", false)
	var cur := root

	for p in parts:
		var found: FSNode = null

		for c in cur.children:
			if c.name == p:
				found = c
				break

		if found == null:
			return null

		cur = found

	return cur


func write_file(path: String, new_content: String) -> bool:
	var node := get_fs_node(path)   

	if node == null or not node.is_file:
		return false

	node.content = new_content
	node.size = new_content.length()
	return true

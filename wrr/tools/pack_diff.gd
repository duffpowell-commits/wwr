extends SceneTree
## What really differs between two exported builds, file by file. For showing that a test copy is the pull request's own build
## and nothing more.
## godot --headless --path . --script tools/pack_diff.gd -- /path/a/index.pck /path/b/index.pck
## Exit code: 0 = the same but for node ids, 1 = something differs, 2 = couldn't read them. Compares the page and engine files beside
## the packs too.
## Godot gives every node of an imported model a random id each time it imports (node_ids), so two exports of the very same
## commit never match byte for byte. Those files are unpacked and compared with the ids blanked, and counted apart.
const IDS := "node_ids"

func _init() -> void:
	var paths := OS.get_cmdline_user_args()
	if paths.size() != 2:
		print("Give it two .pck files."); quit(2); return
	var packs := [files(paths[0]), files(paths[1])]
	if packs.any(func(p): return p.is_empty()):
		quit(2); return
	var only := [[], []]
	for side in 2:
		for f in packs[side]:
			if not packs[1 - side].has(f): only[side].append(f)
	var same := 0
	var ids := []
	var changed := []
	for f in packs[0]:
		if not packs[1].has(f): continue
		var a := bytes(paths[0], packs[0][f])
		var b := bytes(paths[1], packs[1][f])
		if a == b:
			same += 1
			continue
		if f.ends_with(".scn"):
			a = blank(unpacked(a)); b = blank(unpacked(b))
			if a == b:
				ids.append(f)
				continue
		var n := absi(a.size() - b.size())
		for i in mini(a.size(), b.size()): n += int(a[i] != b[i])
		changed.append("%s (%d and %d bytes, %d differ)" % [f, a.size(), b.size(), n])
	print("%d files and %d files" % [packs[0].size(), packs[1].size()])
	print("SAME, byte for byte: %d" % same)
	print("SAME but for Godot's random node ids: %d" % ids.size())
	for side in 2:
		print("ONLY in the %s: %d" % [["first", "second"][side], only[side].size()])
		for f in only[side]: print("  ", f)
	print("CHANGED: %d" % changed.size())
	for f in changed: print("  ", f)
	var around := wrapper(paths[0], paths[1])
	print("AROUND the packs (page, engine): %d differ" % around.size())
	for f in around: print("  ", f)
	quit(int(not (changed.is_empty() and only[0].is_empty() and only[1].is_empty() and around.is_empty())))

## The other files beside each pack (the page, the engine) that aren't the same in both folders.
static func wrapper(a: String, b: String) -> Array:
	var out := []
	var seen := {}
	for side in [a, b]:
		for f in DirAccess.get_files_at(side.get_base_dir()):
			if f.ends_with(".pck") or seen.has(f): continue
			seen[f] = true
			var x := a.get_base_dir().path_join(f)
			var y := b.get_base_dir().path_join(f)
			if not FileAccess.file_exists(x) or not FileAccess.file_exists(y):
				out.append(f + " (only in one)")
			elif FileAccess.get_sha256(x) != FileAccess.get_sha256(y):
				out.append(f)
	return out

## path -> [offset, size]
static func files(pck: String) -> Dictionary:
	var d := FileAccess.open(pck, FileAccess.READ)
	if d == null or d.get_buffer(4).get_string_from_ascii() != "GDPC":
		print("Not a Godot pack: ", pck)
		return {}
	var version := d.get_32()
	d.get_buffer(12)  # the engine's version
	d.get_32()  # flags
	var base := d.get_64()
	if version >= 3:
		d.seek(d.get_64())
	else:
		d.get_buffer(64)
	var out := {}
	for i in d.get_32():
		var f := d.get_buffer(d.get_32()).get_string_from_utf8()
		var at := d.get_64()
		var size := d.get_64()
		d.get_buffer(16)  # md5
		d.get_32()
		out[f] = [base + at, size]
	return out

static func bytes(pck: String, where: Array) -> PackedByteArray:
	var d := FileAccess.open(pck, FileAccess.READ)
	d.seek(where[0])
	return d.get_buffer(where[1])

## A compressed resource as it was before it was compressed.
static func unpacked(d: PackedByteArray) -> PackedByteArray:
	if d.slice(0, 4).get_string_from_ascii() != "RSCC":
		return d
	var mode := d.decode_u32(4)
	var block := d.decode_u32(8)
	var total := d.decode_u32(12)
	var n := total / block + 1
	var at := 16 + n * 4
	var out := PackedByteArray()
	for i in n:
		var packed := d.decode_u32(16 + i * 4)
		var want: int = block if i < n - 1 else total % block
		if want > 0:
			out.append_array(d.slice(at, at + packed).decompress(want, mode))
		at += packed
	return out

## The same bytes with every random node id set to 0: the name, its type (32, a list of whole numbers), how many, then them.
static func blank(d: PackedByteArray) -> PackedByteArray:
	var name := IDS.to_ascii_buffer()
	var at := d.find(name[0])
	while at >= 0:
		if d.slice(at, at + name.size()) == name and d.decode_u32(at + name.size() + 1) == 32:
			var n := d.decode_u32(at + name.size() + 5)
			for i in range(at + name.size() + 9, at + name.size() + 9 + n * 4):
				d[i] = 0
			return d
		at = d.find(name[0], at + 1)
	return d

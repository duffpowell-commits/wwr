@tool
extends GLTFDocumentExtension
## KHR_mesh_quantization only allows integer (normalized) vertex data plus the matching node
## transforms. Godot's accessor decoder already reads those types; it just refuses files that list
## the extension as required. Declaring it here lets the importer through. No runtime code.

func _get_supported_extensions() -> PackedStringArray:
	return PackedStringArray(["KHR_mesh_quantization"])

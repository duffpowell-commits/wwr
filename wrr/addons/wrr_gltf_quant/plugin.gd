@tool
extends EditorPlugin
## Import-time only: registers the KHR_mesh_quantization glTF extension (see quant_ext.gd).

var _ext: GLTFDocumentExtension

func _enter_tree() -> void:
	_ext = preload("res://addons/wrr_gltf_quant/quant_ext.gd").new()
	GLTFDocument.register_gltf_document_extension(_ext, true)

func _exit_tree() -> void:
	if _ext:
		GLTFDocument.unregister_gltf_document_extension(_ext)

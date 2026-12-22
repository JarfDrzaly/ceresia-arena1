extends RefCounted
## Finds a portrait picture by id. A real picture at res://art/portraits/<id>.png
## wins. Without one, the dialogue box draws the placeholder from dialogue.json
## (a colored square with a letter).

const FOLDER := "res://art/portraits/"

static var _cache := {}


## The picture for `id`, or null when there is only a placeholder.
static func texture(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var tex: Texture2D = null
	var path := FOLDER + id + ".png"
	if ResourceLoader.exists(path):
		tex = load(path)
	elif FileAccess.file_exists(path):
		# Not imported by the editor yet: read the file directly.
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img:
			tex = ImageTexture.create_from_image(img)
	_cache[id] = tex
	return tex

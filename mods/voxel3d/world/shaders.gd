extends RefCounted

## One shader for each code, whichever stage asks. A shader is compiled the first
## time it is drawn, a tenth of a second each, so the stage of a battle wears
## what that of the world has already drawn.

static var _made: Dictionary = {}


static func of(code: String) -> Shader:
	if not _made.has(code):
		var shader := Shader.new()
		shader.code = code
		_made[code] = shader
	return _made[code]


static func material(code: String) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = of(code)
	return out

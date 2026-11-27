package camera;

import pages.ModchartEditor;
import camera.Modifier;

typedef ModifierDefinition = {
	var id:String;
	var displayName:String;
	var defaultValue:Float;
	var apply:(value:Float, state:ModchartEditor) -> Void;
}

/**
 * Registry and manager for camera modifiers, inspired by ModTable in fnf-modcharting-tools.
 */
class ModifierRegistry
{
	public static var modifiers:Map<String, Modifier> = new Map();
	public static var definitions:Map<String, ModifierDefinition> = new Map();
	public static var keysArray:Array<String> = [];

	public static function add(mod:Modifier, ?apply:(value:Float, state:ModchartEditor) -> Void):Modifier
	{
		if (!keysArray.contains(mod.tag)) {
			keysArray.push(mod.tag);
		}
		modifiers.set(mod.tag, mod);

		var applyFunc = apply;
		if (applyFunc == null)
		{
			applyFunc = function(value:Float, state:ModchartEditor) {
				if (state != null && state.editorPreview != null)
					state.editorPreview.setModifier(mod.tag, value);
			};
		}

		definitions.set(mod.tag, {
			id: mod.tag,
			displayName: mod.name,
			defaultValue: mod.baseValue,
			apply: applyFunc
		});

		return mod;
	}

	public static function register(id:String, displayName:String, defaultValue:Float = 0.0, ?apply:(value:Float, state:ModchartEditor) -> Void):Modifier
	{
		var mod = new Modifier(id, displayName, defaultValue);
		return add(mod, apply);
	}

	public static function get(id:String):Modifier
	{
		if (id == null) return null;
		var m = modifiers.get(id);
		if (m != null) return m;
		var lower = id.toLowerCase();
		if (lower != id)
		{
			m = modifiers.get(lower);
			if (m != null) return m;
		}
		for (key in modifiers.keys())
		{
			if (key.toLowerCase() == lower) return modifiers.get(key);
		}
		return null;
	}

	public static function applyModifier(id:String, value:Float, state:ModchartEditor):Void
	{
		var mod = get(id);
		if (mod != null)
			mod.currentValue = value;

		if (definitions.exists(id))
			definitions.get(id).apply(value, state);
	}

	public static function getDefaultValue(id:String):Float
	{
		var mod = get(id);
		if (mod != null)
			return mod.baseValue;
		if (definitions.exists(id))
			return definitions.get(id).defaultValue;
		return 0.0;
	}

	public static function clear():Void
	{
		modifiers.clear();
		definitions.clear();
	}
}

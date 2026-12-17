package camera;

import pages.ModchartEditor;
import camera.Modifier;

typedef ModifierDefinition = {
	var id:String;
	var displayName:String;
	var defaultValue:Float;
	var apply:(value:Float, state:ModchartEditor) -> Void;
}

class ModifierRegistry
{
	public static var modifiers:Map<String, Modifier> = new Map();
	public static var definitions:Map<String, ModifierDefinition> = new Map();
	public static var keysArray:Array<String> = [];
	public static var transformList:Array<Modifier> = [];
	static var lowerMap:Map<String, Modifier> = new Map();

	public static function add(mod:Modifier, ?apply:(value:Float, state:ModchartEditor) -> Void):Modifier
	{
		var isNew = !modifiers.exists(mod.tag);
		if (isNew) {
			keysArray.push(mod.tag);
			if (mod.hasTransform) transformList.push(mod);
		}
		modifiers.set(mod.tag, mod);
		lowerMap.set(mod.lowerTag, mod);

		var applyFunc = apply != null ? apply : function(value:Float, state:ModchartEditor) {
			if (state != null && state.editorPreview != null)
				state.editorPreview.setModifier(mod.tag, value);
		};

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
		return add(new Modifier(id, displayName, defaultValue), apply);
	}

	public static function get(id:String):Modifier
	{
		if (id == null) return null;
		var m = modifiers.get(id);
		return m != null ? m : lowerMap.get(id.toLowerCase());
	}

	public static function applyModifier(id:String, value:Float, state:ModchartEditor):Void
	{
		var mod = get(id);
		if (mod != null)
			mod.currentValue = value;

		var def = definitions.get(id);
		if (def != null)
			def.apply(value, state);
	}

	public static function getDefaultValue(id:String):Float
	{
		var mod = get(id);
		if (mod != null) return mod.baseValue;
		var def = definitions.get(id);
		return def != null ? def.defaultValue : 0.0;
	}

	public static function clear():Void
	{
		modifiers.clear();
		definitions.clear();
		lowerMap.clear();
		keysArray.resize(0);
		transformList.resize(0);
	}
}

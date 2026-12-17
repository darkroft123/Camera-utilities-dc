package camera;

class CameraEventData
{
	public var values:Map<String, Float> = new Map<String, Float>();
	var lowerValues:Map<String, Float> = new Map<String, Float>();

	public var targetX:Float = 0.0;
	public var targetY:Float = 0.0;
	public var hasTween:Bool = false;

	public function new() {}

	public function get(id:String, def:Float = 0.0):Float
	{
		var v = values.get(id);
		if (v != null) return v;
		var lv = lowerValues.get(id.toLowerCase());
		return lv != null ? lv : def;
	}

	public inline function getLower(lowerId:String, def:Float = 0.0):Float
	{
		var lv = lowerValues.get(lowerId);
		return lv != null ? lv : def;
	}

	public inline function set(id:String, val:Float):Void
	{
		values.set(id, val);
		lowerValues.set(id.toLowerCase(), val);
	}

	public inline function setWithLower(id:String, lowerId:String, val:Float):Void
	{
		values.set(id, val);
		lowerValues.set(lowerId, val);
	}

	public inline function clear():Void
	{
		values.clear();
		lowerValues.clear();
	}
}

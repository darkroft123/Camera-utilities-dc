package camera;

/**
 * Stores evaluated modifier values and targets dynamically.
 * Follows the dynamic modifier pattern from fnf-modcharting-tools without hardcoded variables.
 */
class CameraEventData
{
	public var values:Map<String, Float> = new Map<String, Float>();

	public var targetX:Float = 0.0;
	public var targetY:Float = 0.0;
	public var singOffsetX:Float = 0.0;
	public var singOffsetY:Float = 0.0;
	public var singAngle:Float = 0.0;
	public var singAngleOffset:Float = 0.0;

	public var hasTween:Bool = false;
	public var hasPosTween:Bool = false;
	public var hasZoomTween:Bool = false;

	public function new() {}

	public inline function get(id:String, def:Float = 0.0):Float
	{
		return values.exists(id) ? values.get(id) : def;
	}

	public inline function set(id:String, val:Float):Void
	{
		values.set(id, val);
	}

	public inline function clear():Void
	{
		values.clear();
	}
}

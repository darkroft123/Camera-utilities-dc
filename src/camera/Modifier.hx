package camera;

typedef CameraTransformContext = {
	var offsetX:Float;
	var offsetY:Float;
	var zoom:Float;
	var defaultCamZoom:Float;
	var angle:Float;
	var alpha:Float;
	var scaleX:Float;
	var scaleY:Float;
	var stopFollow:Bool;
	var perlin:Float;
	var perlinSpeed:Float;
	var perlinX:Float;
	var perlinY:Float;
	var perlinAngle:Float;
	var time:Float;
}

class Modifier
{
	public var tag:String;
	public var lowerTag:String;
	public var name:String;
	public var baseValue:Float;
	public var currentValue:Float;
	public var autoReturn:Bool;
	public var hasTransform:Bool;
	var _onApply:(val:Float, ctx:CameraTransformContext)->Void;

	public function new(
		tag:String,
		?name:String,
		baseValue:Float = 0.0,
		autoReturn:Bool = false,
		?onApply:(val:Float, ctx:CameraTransformContext)->Void
	)
	{
		this.tag = tag;
		this.lowerTag = tag.toLowerCase();
		this.name = name != null ? name : tag;
		this.baseValue = baseValue;
		this.currentValue = baseValue;
		this.autoReturn = autoReturn;
		this._onApply = onApply;
		this.hasTransform = (onApply != null);
	}

	public inline function reset():Void
	{
		currentValue = baseValue;
	}

	public inline function applyTransform(val:Float, ctx:CameraTransformContext):Void
	{
		if (_onApply != null)
			_onApply(val, ctx);
	}
}

package atoms;

class EaseUtils
{
	public static var _cache:Map<String, (Float)->Float> = new Map();

	public static function fromName(name:String):(Float) -> Float
	{
		if (name == null) return flixel.tweens.FlxEase.linear;
		var lowerName = name.toLowerCase();
		if (_cache.exists(lowerName)) return _cache.get(lowerName);

		var ease = switch (lowerName)
		{
			case "quadin": flixel.tweens.FlxEase.quadIn;
			case "quadout": flixel.tweens.FlxEase.quadOut;
			case "quadinout": flixel.tweens.FlxEase.quadInOut;
			case "cubicin" | "cubein": flixel.tweens.FlxEase.cubeIn;
			case "cubicout" | "cubeout": flixel.tweens.FlxEase.cubeOut;
			case "cubicinout" | "cubeinout": flixel.tweens.FlxEase.cubeInOut;
			case "quartin": flixel.tweens.FlxEase.quartIn;
			case "quartout": flixel.tweens.FlxEase.quartOut;
			case "quartinout": flixel.tweens.FlxEase.quartInOut;
			case "quintin": flixel.tweens.FlxEase.quintIn;
			case "quintout": flixel.tweens.FlxEase.quintOut;
			case "quintinout": flixel.tweens.FlxEase.quintInOut;
			case "expoin": flixel.tweens.FlxEase.expoIn;
			case "expoout": flixel.tweens.FlxEase.expoOut;
			case "expoinout": flixel.tweens.FlxEase.expoInOut;
			case "sinein": flixel.tweens.FlxEase.sineIn;
			case "sineout": flixel.tweens.FlxEase.sineOut;
			case "sineinout": flixel.tweens.FlxEase.sineInOut;
			case "backin": flixel.tweens.FlxEase.backIn;
			case "backout": flixel.tweens.FlxEase.backOut;
			case "backinout": flixel.tweens.FlxEase.backInOut;
			case "bouncein": flixel.tweens.FlxEase.bounceIn;
			case "bounceout": flixel.tweens.FlxEase.bounceOut;
			case "bounceinout": flixel.tweens.FlxEase.bounceInOut;
			case "circin":
				function(t:Float):Float {
					if (t <= 0.0) return 0.0;
					if (t >= 1.0) return 1.0;
					var inner = 1.0 - t * t;
					return -(Math.sqrt(inner > 0 ? inner : 0) - 1.0);
				};
			case "circout":
				function(t:Float):Float {
					if (t <= 0.0) return 0.0;
					if (t >= 1.0) return 1.0;
					var diff = t - 1.0;
					var inner = 1.0 - diff * diff;
					return Math.sqrt(inner > 0 ? inner : 0);
				};
			case "circinout":
				function(t:Float):Float {
					if (t <= 0.0) return 0.0;
					if (t >= 1.0) return 1.0;
					if (t <= 0.5) {
						var inner = 1.0 - t * t * 4.0;
						return (Math.sqrt(inner > 0 ? inner : 0) - 1.0) / -2.0;
					} else {
						var diff = t * 2.0 - 2.0;
						var inner = 1.0 - diff * diff;
						return (Math.sqrt(inner > 0 ? inner : 0) + 1.0) / 2.0;
					}
				};
			case "elasticin": flixel.tweens.FlxEase.elasticIn;
			case "elasticout": flixel.tweens.FlxEase.elasticOut;
			case "elasticinout": flixel.tweens.FlxEase.elasticInOut;
			case "smoothstepin": flixel.tweens.FlxEase.smoothStepIn;
			case "smoothstepout": flixel.tweens.FlxEase.smoothStepOut;
			case "smoothstepinout": flixel.tweens.FlxEase.smoothStepInOut;
			case "smootherstepin": flixel.tweens.FlxEase.smootherStepIn;
			case "smootherstepout": flixel.tweens.FlxEase.smootherStepOut;
			case "smootherstepinout": flixel.tweens.FlxEase.smootherStepInOut;
			case "classic":
				var _classicMax:Float = 1 - Math.pow(1 - 0.04, 60);
				function(t:Float) return (1 - Math.pow(1 - 0.04, t * 60)) / _classicMax;
			default: flixel.tweens.FlxEase.linear;
		}
		_cache.set(lowerName, ease);
		return ease;
	}

	public static var list:Array<String> = [
		"linear", "quadOut", "quadIn", "quadInOut", "cubicOut", "cubicIn", "cubicInOut", "cubeOut", "cubeIn", "cubeInOut",
		"quartOut", "quartIn", "quartInOut", "quintOut", "quintIn", "quintInOut",
		"sineOut", "sineIn", "sineInOut", "expoOut", "expoIn", "expoInOut",
		"backOut", "backIn", "backInOut", "bounceOut", "bounceIn", "bounceInOut",
		"circOut", "circIn", "circInOut", "elasticOut", "elasticIn", "elasticInOut",
		"smoothStepOut", "smoothStepIn", "smoothStepInOut", "smootherStepOut", "smootherStepIn", "smootherStepInOut",
		"classic"
	];
}

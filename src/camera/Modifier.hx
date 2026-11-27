package camera;

/**
 * Modifier sub-value class following the fnf-modcharting-tools / Modifier.hx architecture.
 * Can carry numeric values, optional names, and auto-return flags.
 */
class ModifierSubValue
{
	public var value:Float = 0.0;
	public var baseValue:Float = 0.0;
	public var name:String = null;
	public var autoReturn:Bool = false;

	public function new(value:Float = 0.0, ?autoReturn:Bool = false)
	{
		this.value = value;
		this.baseValue = value;
		this.autoReturn = autoReturn;
	}
}

/**
 * Base modifier class inspired directly by fnf-modcharting-tools (modcharting.Modifier.hx).
 * Manages tag, name, currentValue, baseValue, and dynamic subValues.
 */
class Modifier
{
	public var tag:String = '';
	public var name:String = '';
	public var baseValue:Float = 0.0;
	public var currentValue:Float = 0.0;
	public var autoReturn:Bool = false;
	public var subValues:Map<String, ModifierSubValue> = new Map<String, ModifierSubValue>();

	public function new(tag:String, ?name:String, baseValue:Float = 0.0, ?autoReturn:Bool = false)
	{
		this.tag = tag;
		this.name = (name != null) ? name : tag;
		this.baseValue = baseValue;
		this.currentValue = baseValue;
		this.autoReturn = autoReturn;
		setupSubValues();
	}

	public function setupSubValues():Void {}

	public function createSubMod(name:String, startVal:Float = 0.0):Void
	{
		subValues.set(name, new ModifierSubValue(startVal));
	}

	public function getSub(key:String, ?altKey:String, def:Float = 0.0):Float
	{
		if (subValues.exists(key)) return subValues.get(key).value;
		if (altKey != null && subValues.exists(altKey)) return subValues.get(altKey).value;
		return def;
	}

	public function setSub(key:String, val:Float):Void
	{
		if (subValues.exists(key)) {
			subValues.get(key).value = val;
		} else {
			subValues.set(key, new ModifierSubValue(val));
		}
	}

	public function hasActiveSubValues():Bool
	{
		for (sub in subValues) {
			if (sub.value != sub.baseValue) return true;
		}
		return false;
	}

	public function reset():Void
	{
		currentValue = baseValue;
		for (sub in subValues)
			sub.value = sub.baseValue;
	}
}

// -------------------------------------------------------------
// Dedicated Modifier Classes (following fnf-modcharting-tools)
// -------------------------------------------------------------

class CameraZoomModifier extends Modifier
{
	public function new(tag:String = "cameraZoom")
	{
		super(tag, "Camera Zoom", 1.0);
	}
}

class CameraBumpModifier extends Modifier
{
	public function new(tag:String = "cameraBump")
	{
		super(tag, "Camera Bump", 0.0, true);
	}
}

class CameraBumpXModifier extends Modifier
{
	public function new(tag:String = "cameraBumpX")
	{
		super(tag, "Camera Bump X", 0.0, true);
	}
}

class CameraBumpYModifier extends Modifier
{
	public function new(tag:String = "cameraBumpY")
	{
		super(tag, "Camera Bump Y", 0.0, true);
	}
}

class CameraBumpAngleModifier extends Modifier
{
	public function new(tag:String = "cameraBumpAngle")
	{
		super(tag, "Camera Bump Angle", 0.0, true);
	}
}

class ShakeBumpModifier extends Modifier
{
	public function new(tag:String = "shakeBump")
	{
		super(tag, "Shake Bump", 0.0, true);
	}
}

class CameraCenterModifier extends Modifier
{
	public function new(tag:String = "cameracenter")
	{
		super(tag, "Camera Center", 1.0);
	}
}

class FollowChartModifier extends Modifier
{
	public function new(tag:String = "followChart")
	{
		super(tag, "Follow Chart", 0.0);
	}
}

class TurnDadModifier extends Modifier
{
	public function new(tag:String = "turnDad")
	{
		super(tag, "Turn Dad", 0.0);
	}
}

class TurnBfModifier extends Modifier
{
	public function new(tag:String = "turnBf")
	{
		super(tag, "Turn BF", 0.0);
	}
}

class TrackSingModifier extends Modifier
{
	public function new(tag:String = "trackSingDirections")
	{
		var dispName = (tag == "trackSingDirections_dad") ? "Track Dad Singing" : ((tag == "trackSingDirections_bf") ? "Track BF Singing" : "Track Both Singing");
		super(tag, dispName, 0.0);
	}
}

class CameraFlyModifier extends Modifier
{
	public function new(tag:String = "cameraFly")
	{
		super(tag, "Camera Fly (Infinity)", 0.0);
	}
}

class CameraAngleModifier extends Modifier
{
	public function new(tag:String = "cameraAngle")
	{
		super(tag, "Camera Angle", 0.0);
	}
}

class CameraPosXModifier extends Modifier
{
	public function new(tag:String = "cameraPosX")
	{
		super(tag, "Camera Position X", 0.0);
	}
}

class CameraPosYModifier extends Modifier
{
	public function new(tag:String = "cameraPosY")
	{
		super(tag, "Camera Position Y", 0.0);
	}
}

class CameraPerlinModifier extends Modifier
{
	public function new(tag:String = "cameraPerlin")
	{
		super(tag, "Camera Perlin (Global)", 0.0);
	}
}

class CameraPerlinSpeedModifier extends Modifier
{
	public function new(tag:String = "cameraPerlinSpeed")
	{
		super(tag, "Camera Perlin Speed", 0.0);
	}
}

class CameraPerlinXModifier extends Modifier
{
	public function new(tag:String = "cameraPerlinX")
	{
		super(tag, "Camera Perlin X", 0.0);
	}
}

class CameraPerlinYModifier extends Modifier
{
	public function new(tag:String = "cameraPerlinY")
	{
		super(tag, "Camera Perlin Y", 0.0);
	}
}

class CameraPerlinAngleModifier extends Modifier
{
	public function new(tag:String = "cameraPerlinAngle")
	{
		super(tag, "Camera Perlin Angle", 0.0);
	}
}

class StopFollowModifier extends Modifier
{
	public function new(tag:String = "stopFollow")
	{
		super(tag, "Stop Follow", 0.0);
	}
}

class CameraScaleModifier extends Modifier
{
	public function new(tag:String = "cameraScale")
	{
		super(tag, "Camera Scale", 1.0);
	}
}

class CameraScaleXModifier extends Modifier
{
	public function new(tag:String = "cameraScaleX")
	{
		super(tag, "Camera Scale X", 1.0);
	}
}

class CameraScaleYModifier extends Modifier
{
	public function new(tag:String = "cameraScaleY")
	{
		super(tag, "Camera Scale Y", 1.0);
	}
}

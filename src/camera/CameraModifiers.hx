package camera;

import flixel.FlxG;
import camera.Modifier;
import camera.ModifierRegistry;

class CameraModifiers
{
	static inline function tri(v:Float):Float
	{
		var f = v - Math.floor(v);
		return 1.0 - Math.abs(f * 2.0 - 1.0) * 2.0;
	}

	static inline function reg(
		tag:String,
		name:String,
		baseValue:Float = 0.0,
		autoReturn:Bool = false,
		?onApply:(val:Float, ctx:CameraTransformContext)->Void
	):Void
	{
		ModifierRegistry.add(new Modifier(tag, name, baseValue, autoReturn, onApply));
	}

	public static function init():Void
	{
		if (ModifierRegistry.keysArray.length > 0) return;

		var shakeBumpFn = (v:Float, c:CameraTransformContext) -> {
			var mag = v * 15.0;
			c.offsetX += Math.sin(v + 1.0) * mag;
			c.offsetY += Math.cos(v + 1.0) * mag;
		};
		var shakeRandomFn = (v:Float, c:CameraTransformContext) -> {
			var mag = v * 15.0;
			c.offsetX += FlxG.random.float(-1.0, 1.0) * mag;
			c.offsetY += FlxG.random.float(-1.0, 1.0) * mag;
		};

		// 1. Main transforms
		reg("cameraZoom", "Camera Zoom", 1.0, false, (v, c) -> c.zoom += (v - 1.0) * c.defaultCamZoom);
		reg("cameraPosX", "Camera Position X", 0.0, false, (v, c) -> c.offsetX += v);
		reg("cameraPosY", "Camera Position Y", 0.0, false, (v, c) -> c.offsetY += v);
		reg("cameraAngle", "Camera Angle", 0.0, false, (v, c) -> c.angle += v);
		reg("cameraAlpha", "Camera Alpha", 1.0, false, (v, c) -> c.alpha = v);

		// 2. Bumps
		reg("cameraBump", "Camera Bump", 0.0, true, (v, c) -> c.zoom += v);
		reg("cameraBumpX", "Camera Bump X", 0.0, true, (v, c) -> c.offsetX += v);
		reg("cameraBumpY", "Camera Bump Y", 0.0, true, (v, c) -> c.offsetY += v);
		reg("cameraBumpAngle", "Camera Bump Angle", 0.0, true, (v, c) -> c.angle += v);
		reg("shakeBump", "Shake Bump", 0.0, true, shakeBumpFn);
		reg("shakebumpmodifier", "Shake Bump", 0.0, true, shakeBumpFn);

		// 3. Track sing directions
		reg("trackSingDirections", "Track Both Singing");
		reg("trackSingDirections_dad", "Track Dad Singing");
		reg("trackSingDirections_bf", "Track BF Singing");

		// 4. Perlins
		reg("cameraPerlin", "Camera Perlin (Global)", 0.0, false, (v, c) -> c.perlin += v);
		reg("cameraPerlinSpeed", "Camera Perlin Speed", 0.0, false, (v, c) -> c.perlinSpeed = v);
		reg("cameraPerlinX", "Camera Perlin X", 0.0, false, (v, c) -> c.perlinX += v);
		reg("cameraPerlinY", "Camera Perlin Y", 0.0, false, (v, c) -> c.perlinY += v);
		reg("cameraPerlinAngle", "Camera Perlin Angle", 0.0, false, (v, c) -> c.perlinAngle += v);

		// 5. Shakes
		reg("shakeIn", "Shake In", 0.0, false, shakeRandomFn);
		reg("shakeOut", "Shake Out", 0.0, true, shakeRandomFn);

		// 6. Focus & targets
		reg("cameracenter", "Camera Center", 1.0);
		reg("followChart", "Follow Chart", 0.0);
		reg("turnDad", "Turn Dad", 0.0);
		reg("turnBf", "Turn BF", 0.0);
		reg("stopFollow", "Stop Follow", 0.0, false, (v, c) -> if (v >= 0.5) c.stopFollow = true);

		// 7. Fly & viewport scale
		reg("cameraFly", "Camera Fly (Infinity)", 0.0, false, (v, c) -> {
			c.offsetX += Math.sin(c.time * 2.0) * 50.0 * v;
			c.offsetY += Math.sin(c.time * 4.0) * 25.0 * v;
		});
		reg("cameraOrbit", "Camera Orbit", 0.0, false, (v, c) -> {
			c.offsetX += Math.cos(c.time * 2.0) * 55.0 * v;
			c.offsetY += Math.sin(c.time * 2.0) * 40.0 * v;
		});
		reg("cameraSpiral", "Camera Spiral", 0.0, false, (v, c) -> {
			var r = (0.6 + 0.4 * Math.sin(c.time * 1.2)) * 60.0 * v;
			c.offsetX += Math.cos(c.time * 2.8) * r;
			c.offsetY += Math.sin(c.time * 2.8) * r;
		});
		reg("cameraZigzag", "Camera Zigzag", 0.0, false, (v, c) -> {
			c.offsetX += tri(c.time * 0.8) * 60.0 * v;
			c.offsetY += tri(c.time * 1.6) * 25.0 * v;
		});
		reg("cameraFloat", "Camera Float", 0.0, false, (v, c) -> {
			c.offsetX += Math.sin(c.time * 1.1) * 15.0 * v;
			c.offsetY += Math.sin(c.time * 2.2) * 45.0 * v;
		});
		reg("cameraPendulum", "Camera Pendulum", 0.0, false, (v, c) -> {
			c.offsetX += Math.sin(c.time * 1.8) * 70.0 * v;
			c.offsetY += Math.abs(Math.cos(c.time * 1.8)) * 18.0 * v;
		});
		reg("cameraScale", "Camera Scale", 1.0, false, (v, c) -> {
			c.scaleX *= v;
			c.scaleY *= v;
		});
		reg("cameraScaleX", "Camera Scale X", 1.0, false, (v, c) -> c.scaleX *= v);
		reg("cameraScaleY", "Camera Scale Y", 1.0, false, (v, c) -> c.scaleY *= v);
	}
}

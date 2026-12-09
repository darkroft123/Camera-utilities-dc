package camera.utilities;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import camera.utilities.PerlinNoise;

/**
 * Encapsulates runtime camera offset and noise states.
 */
class CameraTransformState
{
	public var perlinNoise:PerlinNoise = new PerlinNoise();
	public var perlinX:Float = 0.0;
	public var perlinY:Float = 0.0;
	public var perlinZ:Float = 0.0;
	public var currentSingOffsetX:Float = 0.0;
	public var currentSingOffsetY:Float = 0.0;
	public var currentSingAngle:Float = 0.0;
	public var lastOffsetX:Float = 0.0;
	public var lastOffsetY:Float = 0.0;
	public var lastExtraZoom:Float = 0.0;
	public var lastExtraAngle:Float = 0.0;
	public var lerpSpeed:Float = 0.04;

	public function new(lerpSpeed:Float = 0.04)
	{
		this.lerpSpeed = lerpSpeed;
	}

	public function reset():Void
	{
		perlinX = perlinY = perlinZ = 0.0;
		currentSingOffsetX = currentSingOffsetY = currentSingAngle = 0.0;
		lastOffsetX = lastOffsetY = 0.0;
		lastExtraZoom = lastExtraAngle = 0.0;
	}
}

/**
 * Universal camera utility functions following the fnf-modcharting-tools / ModchartUtil.hx pattern.
 */
class CameraUtilities
{
	public static function timeToStr(ms:Float):String
	{
		if (ms < 0) ms = 0;
		var totalSeconds:Int = Std.int(ms / 1000);
		var minutes:Int = Std.int(totalSeconds / 60);
		var seconds:Int = totalSeconds % 60;
		return minutes + ":" + (seconds < 10 ? "0" + seconds : Std.string(seconds));
	}

	public static function getCamTarget(char:Dynamic):Dynamic
	{
		if (char == null) return null;
		if (Std.isOfType(char, game.Character)) {
			return (cast(char, game.Character)).getCameraCharacter();
		}
		try {
			var fn = Reflect.field(char, "getCameraCharacter");
			if (fn != null && Reflect.isFunction(fn)) {
				var res = Reflect.callMethod(char, fn, []);
				if (res != null) return res;
			}
		} catch(e:Dynamic) {}
		try {
			var fn = Reflect.field(char, "getMainCharacter");
			if (fn != null && Reflect.isFunction(fn)) {
				var res = Reflect.callMethod(char, fn, []);
				if (res != null) return res;
			}
		} catch(e:Dynamic) {}
		return char;
	}

	public static function getCharacterMidpoint(char:Dynamic):FlxPoint
	{
		if (char == null) return FlxPoint.get(0, 0);
		if (Std.isOfType(char, FlxSprite)) {
			var spr:FlxSprite = cast char;
			return FlxPoint.get(spr.x + spr.width * 0.5, spr.y + spr.height * 0.5);
		}
		try {
			var fn = Reflect.field(char, "getMidpoint");
			if (fn != null && Reflect.isFunction(fn)) {
				return Reflect.callMethod(char, fn, []);
			}
		} catch(e:Dynamic) {}
		var x:Float = Reflect.hasField(char, "x") ? Reflect.field(char, "x") : 0.0;
		var y:Float = Reflect.hasField(char, "y") ? Reflect.field(char, "y") : 0.0;
		return FlxPoint.get(x, y);
	}

	static final ZERO_OFFSET:Array<Float> = [0.0, 0.0];
	static var _camOffsetScratch:Array<Float> = [0.0, 0.0];
	static var _singOffsetScratch:{x:Float, y:Float, angle:Float} = {x: 0.0, y: 0.0, angle: 0.0};

	public static function getCharacterCameraOffset(char:Dynamic):Array<Float>
	{
		if (char == null) return ZERO_OFFSET;
		if (Std.isOfType(char, game.Character)) {
			var off = (cast(char, game.Character)).cameraOffset;
			if (off != null) {
				_camOffsetScratch[0] = off[0];
				_camOffsetScratch[1] = off[1];
				return _camOffsetScratch;
			}
			return ZERO_OFFSET;
		}
		var off:Dynamic = Reflect.getProperty(char, "cameraOffset");
		if (off == null) off = Reflect.getProperty(char, "cameraPosition");
		if (off != null) {
			_camOffsetScratch[0] = (off[0] != null) ? off[0] : 0.0;
			_camOffsetScratch[1] = (off[1] != null) ? off[1] : 0.0;
			return _camOffsetScratch;
		}
		return ZERO_OFFSET;
	}

	public static function getSectionAtStep(song:Dynamic, curStep:Float):Int
	{
		if (song == null) return 0;
		var notes:Array<Dynamic> = Reflect.hasField(song, "notes") ? Reflect.field(song, "notes") : song.notes;
		if (notes == null || notes.length == 0) return 0;

		var accumulatedSteps:Float = 0.0;
		for (i in 0...notes.length) {
			var sec = notes[i];
			var secSteps:Float = (sec != null && sec.lengthInSteps > 0) ? sec.lengthInSteps : 16.0;
			accumulatedSteps += secSteps;
			if (accumulatedSteps > curStep) {
				return i;
			}
		}
		return notes.length - 1;
	}

	public static function getSingOffset(char:Dynamic, trackVal:Float):{x:Float, y:Float, angle:Float}
	{
		_singOffsetScratch.x = 0.0;
		_singOffsetScratch.y = 0.0;
		_singOffsetScratch.angle = 0.0;
		if (char == null || trackVal < 0.5) return _singOffsetScratch;

		var trackChar = getCamTarget(char);
		var animName = '';
		if (Std.isOfType(trackChar, game.Character)) {
			animName = (cast(trackChar, game.Character)).curAnimName().toLowerCase();
		} else {
			try { animName = trackChar.curAnimName().toLowerCase(); } catch(e:Dynamic) {
				try { animName = trackChar.animation.curAnim.name.toLowerCase(); } catch(e2:Dynamic) {
					try { animName = trackChar.animation.name.toLowerCase(); } catch(e3:Dynamic) {}
				}
			}
		}

		var isCNE = (trackVal >= 1.5);
		var offsetSing:Float = isCNE ? 30.0 : 50.0;
		var tilt:Float = isCNE ? 2.0 : 0.0;

		if (animName.indexOf('singleft') != -1) {
			_singOffsetScratch.x -= offsetSing;
			_singOffsetScratch.angle -= tilt;
		} else if (animName.indexOf('singright') != -1) {
			_singOffsetScratch.x += offsetSing;
			_singOffsetScratch.angle += tilt;
		} else if (animName.indexOf('singup') != -1) {
			_singOffsetScratch.y -= offsetSing;
		} else if (animName.indexOf('singdown') != -1) {
			_singOffsetScratch.y += offsetSing;
		}

		return _singOffsetScratch;
	}

	public static function getChartCameraTarget(boyfriend:Dynamic, dad:Dynamic, gf:Dynamic, stage:Dynamic, song:Dynamic,
		curStep:Float, followChart:Float = 0.0, centerCamera:Bool = true, turnDad:Float = 0.0, turnBf:Float = 0.0):FlxPoint
	{
		if (dad == null && boyfriend == null) {
			return FlxPoint.get(FlxG.width * 0.5, FlxG.height * 0.5);
		}

		var mainBf = getCamTarget(boyfriend);
		var mainDad = getCamTarget(dad);

		var bfMid = getCharacterMidpoint(mainBf);
		var dadMid = getCharacterMidpoint(mainDad);

		var bfOff = getCharacterCameraOffset(mainBf);
		var bfOffX:Float = bfOff[0];
		var bfOffY:Float = bfOff[1];
		var dadOff = getCharacterCameraOffset(mainDad);
		var dadOffX:Float = dadOff[0];
		var dadOffY:Float = dadOff[1];

		var p1StageX:Float = 0.0;
		var p1StageY:Float = 0.0;
		var p2StageX:Float = 0.0;
		var p2StageY:Float = 0.0;
		var gfStageX:Float = 0.0;
		var gfStageY:Float = 0.0;

		if (stage != null) {
			if (Std.isOfType(stage, game.StageGroup)) {
				var stg:game.StageGroup = cast stage;
				if (stg.p1_Cam_Offset != null) { p1StageX = stg.p1_Cam_Offset.x; p1StageY = stg.p1_Cam_Offset.y; }
				if (stg.p2_Cam_Offset != null) { p2StageX = stg.p2_Cam_Offset.x; p2StageY = stg.p2_Cam_Offset.y; }
				if (stg.gf_Cam_Offset != null) { gfStageX = stg.gf_Cam_Offset.x; gfStageY = stg.gf_Cam_Offset.y; }
			} else {
				var p1CamOff:Dynamic = Reflect.getProperty(stage, "p1_Cam_Offset");
				if (p1CamOff != null) { p1StageX = p1CamOff.x; p1StageY = p1CamOff.y; }
				var p2CamOff:Dynamic = Reflect.getProperty(stage, "p2_Cam_Offset");
				if (p2CamOff != null) { p2StageX = p2CamOff.x; p2StageY = p2CamOff.y; }
				var gfCamOff:Dynamic = Reflect.getProperty(stage, "gf_Cam_Offset");
				if (gfCamOff != null) { gfStageX = gfCamOff.x; gfStageY = gfCamOff.y; }
			}
		}

		var bfTargetX = bfMid.x - 100 + p1StageX + bfOffX;
		var bfTargetY = bfMid.y - 100 + p1StageY + bfOffY;

		var dadTargetX = dadMid.x + 150 + p2StageX + dadOffX;
		var dadTargetY = dadMid.y - 100 + p2StageY + dadOffY;

		var centerTargetX = (bfTargetX + dadTargetX) * 0.5;
		var centerTargetY = (bfTargetY + dadTargetY) * 0.5;

		bfMid.put();
		dadMid.put();

		var defaultTargetX = centerCamera ? centerTargetX : bfTargetX;
		var defaultTargetY = centerCamera ? centerTargetY : bfTargetY;

		if (followChart >= 0.5) {
			var notes:Array<Dynamic> = (song != null && Reflect.hasField(song, "notes")) ? Reflect.field(song, "notes") : (song != null ? song.notes : null);
			if (notes != null && notes.length > 0) {
				var secIdx = getSectionAtStep(song, curStep);
				var secData = notes[secIdx];
				var mustHit:Bool = (secData != null && Reflect.hasField(secData, "mustHitSection")) ? (Reflect.field(secData, "mustHitSection") == true) : true;
				var isGf:Bool = (secData != null && Reflect.hasField(secData, "gfSection") && Reflect.field(secData, "gfSection") == true);

				if (isGf && gf != null) {
					var mainGf = getCamTarget(gf);
					var gfMid = getCharacterMidpoint(mainGf);
					var gfOff = getCharacterCameraOffset(mainGf);
					defaultTargetX = gfMid.x + gfOff[0] + gfStageX;
					defaultTargetY = gfMid.y + gfOff[1] + gfStageY;
					gfMid.put();
				} else if (mustHit) {
					defaultTargetX = bfTargetX;
					defaultTargetY = bfTargetY;
				} else {
					defaultTargetX = dadTargetX;
					defaultTargetY = dadTargetY;
				}
			}
		}

		var targetX = defaultTargetX;
		var targetY = defaultTargetY;

		if (centerCamera && followChart < 0.5) {
			targetX = centerTargetX;
			targetY = centerTargetY;
		}

		if (turnDad > 0.0) {
			targetX = FlxMath.lerp(targetX, dadTargetX, turnDad);
			targetY = FlxMath.lerp(targetY, dadTargetY, turnDad);
		}
		if (turnBf > 0.0) {
			targetX = FlxMath.lerp(targetX, bfTargetX, turnBf);
			targetY = FlxMath.lerp(targetY, bfTargetY, turnBf);
		}

		return FlxPoint.get(targetX, targetY);
	}

	/**
	 * Shared camera transform function handling scale, scroll, zoom, angle, perlin noise, and shake bumps.
	 */
	public static function applyCameraTransform(
		cam:FlxCamera,
		get:(id:String, def:Float)->Float,
		targetX:Float, targetY:Float,
		singOffsetX:Float, singOffsetY:Float, singAngle:Float,
		state:CameraTransformState,
		elapsed:Float, defaultCamZoom:Float, cameraZoomSpeed:Float,
		updateCamPosition:Bool = true,
		snapImmediate:Bool = false
	):Void
	{
		var singLerpVal = 0.15 * elapsed * 60;
		if (singLerpVal > 1) singLerpVal = 1;
		state.currentSingOffsetX = FlxMath.lerp(state.currentSingOffsetX, singOffsetX, singLerpVal);
		state.currentSingOffsetY = FlxMath.lerp(state.currentSingOffsetY, singOffsetY, singLerpVal);
		state.currentSingAngle = FlxMath.lerp(state.currentSingAngle, singAngle, singLerpVal);
		
		var scaleMultX = get("cameraScale", 1.0) * get("cameraScaleX", 1.0);
		var scaleMultY = get("cameraScale", 1.0) * get("cameraScaleY", 1.0);
		if (scaleMultX <= 0.001) scaleMultX = 0.001;
		if (scaleMultY <= 0.001) scaleMultY = 0.001;
		var targetW = Std.int(Math.max(1, Math.round(FlxG.width * scaleMultX)));
		var targetH = Std.int(Math.max(1, Math.round(FlxG.height * scaleMultY)));

		if (cam.width != targetW || cam.height != targetH) {
			var prevW = cam.width;
			var prevH = cam.height;
			cam.setSize(targetW, targetH);
			cam.scroll.x += (prevW - targetW) * 0.5;
			cam.scroll.y += (prevH - targetH) * 0.5;
		}

		if (updateCamPosition)
		{
			cam.x = (FlxG.width - targetW) * 0.5;
			cam.y = (FlxG.height - targetH) * 0.5;
		}

		var desiredScrollX = (targetX - targetW * 0.5);
		var desiredScrollY = (targetY - targetH * 0.5);

		var baseScrollX = cam.scroll.x - state.lastOffsetX;
		var baseScrollY = cam.scroll.y - state.lastOffsetY;

		var stopFollow = get("stopFollow", 0.0);
		var lerpVal:Float = snapImmediate ? 1.0 : ((stopFollow >= 0.5) ? 0.0 : (state.lerpSpeed * elapsed * 60));
		if (lerpVal > 1) lerpVal = 1;
		
		var perlinOffsetX:Float = 0.0;
		var perlinOffsetY:Float = 0.0;
		var perlinOffsetAngle:Float = 0.0;

		var globalPerlin = get("cameraPerlin", 0.0);
		var perlinX = get("cameraPerlinX", 0.0);
		var perlinY = get("cameraPerlinY", 0.0);
		var perlinAngle = get("cameraPerlinAngle", 0.0);

		if (globalPerlin > 0 || perlinX > 0 || perlinY > 0 || perlinAngle > 0) {
			var pSpeed:Float = get("cameraPerlinSpeed", 0.0);
			if (pSpeed <= 0) pSpeed = 1.5;
			state.perlinX += elapsed * Math.random() * pSpeed;
			state.perlinY += elapsed * Math.random() * pSpeed;
			state.perlinZ += elapsed * Math.random() * pSpeed;

			var rangeX:Float = (globalPerlin * 0.08 * FlxG.width);
			if (perlinX > 0) rangeX += (perlinX <= 1.0) ? (perlinX * FlxG.width) : perlinX;

			var rangeY:Float = (globalPerlin * 0.08 * FlxG.height);
			if (perlinY > 0) rangeY += (perlinY <= 1.0) ? (perlinY * FlxG.height) : perlinY;

			var rangeAngle:Float = (globalPerlin * 10.0) + perlinAngle;

			perlinOffsetX = (-0.5 + state.perlinNoise.perlin(state.perlinX, 0, 0)) * rangeX;
			perlinOffsetY = (-0.5 + state.perlinNoise.perlin(0, state.perlinY, 0)) * rangeY;
			perlinOffsetAngle = (-0.5 + state.perlinNoise.perlin(0, 0, state.perlinZ)) * rangeAngle;
		}

		var shakeOffsetX:Float = 0.0;
		var shakeOffsetY:Float = 0.0;
		var shake = get("shakebumpmodifier", 0.0) + get("shakeBump", 0.0);
		if (shake != 0.0) {
			shakeOffsetX = Math.sin(shake + 1.0) * (shake * 15.0);
			shakeOffsetY = Math.cos(shake + 1.0) * (shake * 15.0);
		}

		var currentOffsetX = get("cameraPosX", 0.0) + get("cameraBumpX", 0.0) + state.currentSingOffsetX + perlinOffsetX + shakeOffsetX;
		var currentOffsetY = get("cameraPosY", 0.0) + get("cameraBumpY", 0.0) + state.currentSingOffsetY + perlinOffsetY + shakeOffsetY;

		cam.scroll.x = FlxMath.lerp(baseScrollX, desiredScrollX, lerpVal) + currentOffsetX;
		cam.scroll.y = FlxMath.lerp(baseScrollY, desiredScrollY, lerpVal) + currentOffsetY;
		
		state.lastOffsetX = currentOffsetX;
		state.lastOffsetY = currentOffsetY;

		var zoomLerp:Float = snapImmediate ? 1.0 : ((elapsed * 3) * cameraZoomSpeed);
		if (zoomLerp > 1.0) zoomLerp = 1.0;
		if (zoomLerp < 0.0) zoomLerp = 0.0;
		var currentExtraZoom = (get("cameraZoom", 1.0) - 1.0) * defaultCamZoom + get("cameraBump", 0.0);
		var baseZoom = cam.zoom - state.lastExtraZoom;
		
		cam.zoom = FlxMath.lerp(baseZoom, defaultCamZoom, zoomLerp) + currentExtraZoom;
		state.lastExtraZoom = currentExtraZoom;

		var currentExtraAngle = get("cameraAngle", 0.0) + get("cameraBumpAngle", 0.0) + state.currentSingAngle + perlinOffsetAngle;
		var baseAngle = cam.angle - state.lastExtraAngle;
		
		cam.angle = FlxMath.lerp(baseAngle, 0, zoomLerp) + currentExtraAngle;
		state.lastExtraAngle = currentExtraAngle;
	}
}

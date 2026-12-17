package camera.utilities;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import camera.Modifier.CameraTransformContext;
import camera.ModifierRegistry;
import camera.utilities.PerlinNoise;
import game.Character;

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

	public var ctx:CameraTransformContext = {
		offsetX: 0.0, offsetY: 0.0, zoom: 0.0, defaultCamZoom: 1.0,
		angle: 0.0, alpha: 1.0, scaleX: 1.0, scaleY: 1.0, stopFollow: false,
		perlin: 0.0, perlinSpeed: 0.0, perlinX: 0.0, perlinY: 0.0, perlinAngle: 0.0, time: 0.0
	};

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

class CameraUtilities
{
	static final ZERO_OFFSET:Array<Float> = [0.0, 0.0];
	static var _camOffsetScratch:Array<Float> = [0.0, 0.0];
	static var _singOffsetScratch:{x:Float, y:Float, angle:Float} = {x: 0.0, y: 0.0, angle: 0.0};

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
		if (Std.isOfType(char, Character))
			return (cast char : Character).getCameraCharacter();

		var fn = Reflect.field(char, "getCameraCharacter");
		if (fn != null && Reflect.isFunction(fn)) {
			var res = Reflect.callMethod(char, fn, []);
			if (res != null) return res;
		}
		fn = Reflect.field(char, "getMainCharacter");
		if (fn != null && Reflect.isFunction(fn)) {
			var res = Reflect.callMethod(char, fn, []);
			if (res != null) return res;
		}
		return char;
	}

	public static function getCharacterMidpoint(char:Dynamic):FlxPoint
	{
		if (char == null) return FlxPoint.get(0, 0);
		if (Std.isOfType(char, FlxSprite)) {
			var spr:FlxSprite = cast char;
			return FlxPoint.get(spr.x + spr.width * 0.5, spr.y + spr.height * 0.5);
		}
		var fn = Reflect.field(char, "getMidpoint");
		if (fn != null && Reflect.isFunction(fn))
			return Reflect.callMethod(char, fn, []);
		var x:Dynamic = Reflect.field(char, "x");
		var y:Dynamic = Reflect.field(char, "y");
		return FlxPoint.get(x != null ? x : 0.0, y != null ? y : 0.0);
	}

	public static function getCharacterCameraOffset(char:Dynamic):Array<Float>
	{
		if (char == null) return ZERO_OFFSET;
		var off:Dynamic = Std.isOfType(char, Character)
			? (cast char : Character).cameraOffset
			: (Reflect.getProperty(char, "cameraOffset") ?? Reflect.getProperty(char, "cameraPosition"));

		if (off != null) {
			_camOffsetScratch[0] = off[0] != null ? off[0] : 0.0;
			_camOffsetScratch[1] = off[1] != null ? off[1] : 0.0;
			return _camOffsetScratch;
		}
		return ZERO_OFFSET;
	}

	public static function getSectionAtStep(song:Dynamic, curStep:Float):Int
	{
		if (song == null) return 0;
		var notes:Array<Dynamic> = Reflect.field(song, "notes");
		if (notes == null || notes.length == 0) return 0;

		var accumulatedSteps:Float = 0.0;
		for (i in 0...notes.length) {
			var sec = notes[i];
			accumulatedSteps += (sec != null && sec.lengthInSteps > 0) ? sec.lengthInSteps : 16.0;
			if (accumulatedSteps > curStep) return i;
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
		if (trackChar == null) return _singOffsetScratch;

		var animName = '';
		if (Std.isOfType(trackChar, Character)) {
			animName = (cast trackChar : Character).curAnimName().toLowerCase();
		} else {
			try animName = trackChar.curAnimName().toLowerCase() catch (_:Dynamic) {
				try animName = trackChar.animation.curAnim.name.toLowerCase() catch (_:Dynamic) {
					try animName = trackChar.animation.name.toLowerCase() catch (_:Dynamic) {}
				}
			}
		}

		var isCNE = (trackVal >= 1.5);
		var offsetSing:Float = isCNE ? 30.0 : 50.0;
		var tilt:Float = isCNE ? 2.0 : 0.0;

		if (animName.indexOf('singleft') != -1) {
			_singOffsetScratch.x = -offsetSing;
			_singOffsetScratch.angle = -tilt;
		} else if (animName.indexOf('singright') != -1) {
			_singOffsetScratch.x = offsetSing;
			_singOffsetScratch.angle = tilt;
		} else if (animName.indexOf('singup') != -1) {
			_singOffsetScratch.y = -offsetSing;
		} else if (animName.indexOf('singdown') != -1) {
			_singOffsetScratch.y = offsetSing;
		}

		return _singOffsetScratch;
	}

	public static function getChartCameraTarget(boyfriend:Dynamic, dad:Dynamic, gf:Dynamic, stage:Dynamic, song:Dynamic,
		curStep:Float, followChart:Float = 0.0, centerCamera:Bool = true, turnDad:Float = 0.0, turnBf:Float = 0.0):FlxPoint
	{
		if (dad == null && boyfriend == null)
			return FlxPoint.get(FlxG.width * 0.5, FlxG.height * 0.5);

		var mainBf = getCamTarget(boyfriend);
		var mainDad = getCamTarget(dad);

		var bfMid = getCharacterMidpoint(mainBf);
		var dadMid = getCharacterMidpoint(mainDad);

		var bfOff = getCharacterCameraOffset(mainBf);
		var bfOffX = bfOff[0];
		var bfOffY = bfOff[1];
		var dadOff = getCharacterCameraOffset(mainDad);
		var dadOffX = dadOff[0];
		var dadOffY = dadOff[1];

		var p1StageX = 0.0, p1StageY = 0.0;
		var p2StageX = 0.0, p2StageY = 0.0;
		var gfStageX = 0.0, gfStageY = 0.0;

		if (stage != null) {
			var p1CamOff:Dynamic = Std.isOfType(stage, game.StageGroup) ? (cast stage : game.StageGroup).p1_Cam_Offset : Reflect.getProperty(stage, "p1_Cam_Offset");
			var p2CamOff:Dynamic = Std.isOfType(stage, game.StageGroup) ? (cast stage : game.StageGroup).p2_Cam_Offset : Reflect.getProperty(stage, "p2_Cam_Offset");
			var gfCamOff:Dynamic = Std.isOfType(stage, game.StageGroup) ? (cast stage : game.StageGroup).gf_Cam_Offset : Reflect.getProperty(stage, "gf_Cam_Offset");
			if (p1CamOff != null) { p1StageX = p1CamOff.x; p1StageY = p1CamOff.y; }
			if (p2CamOff != null) { p2StageX = p2CamOff.x; p2StageY = p2CamOff.y; }
			if (gfCamOff != null) { gfStageX = gfCamOff.x; gfStageY = gfCamOff.y; }
		}

		var bfTargetX = bfMid.x - 100 + p1StageX + bfOffX;
		var bfTargetY = bfMid.y - 100 + p1StageY + bfOffY;
		var dadTargetX = dadMid.x + 150 + p2StageX + dadOffX;
		var dadTargetY = dadMid.y - 100 + p2StageY + dadOffY;
		bfMid.put();
		dadMid.put();

		var targetX = centerCamera ? (bfTargetX + dadTargetX) * 0.5 : (boyfriend != null ? bfTargetX : dadTargetX);
		var targetY = centerCamera ? (bfTargetY + dadTargetY) * 0.5 : (boyfriend != null ? bfTargetY : dadTargetY);

		if (followChart >= 0.5 && song != null) {
			var notes:Array<Dynamic> = Reflect.field(song, "notes");
			if (notes != null && notes.length > 0) {
				var secData = notes[getSectionAtStep(song, curStep)];
				var mustHit:Bool = secData != null ? (Reflect.field(secData, "mustHitSection") != false) : true;
				var isGf:Bool = secData != null && Reflect.field(secData, "gfSection") == true;

				if (isGf && gf != null) {
					var mainGf = getCamTarget(gf);
					var gfMid = getCharacterMidpoint(mainGf);
					var gfOff = getCharacterCameraOffset(mainGf);
					targetX = gfMid.x + gfOff[0] + gfStageX;
					targetY = gfMid.y + gfOff[1] + gfStageY;
					gfMid.put();
				} else if (mustHit) {
					targetX = bfTargetX;
					targetY = bfTargetY;
				} else {
					targetX = dadTargetX;
					targetY = dadTargetY;
				}
			}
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

	public static function applyCameraTransform(
		cam:FlxCamera,
		get:(id:String, def:Float)->Float,
		targetX:Float, targetY:Float,
		state:CameraTransformState,
		elapsed:Float, defaultCamZoom:Float, cameraZoomSpeed:Float,
		updateCamPosition:Bool = true,
		snapImmediate:Bool = false,
		?dad:Character = null,
		?bf:Character = null,
		time:Float = 0.0
	):Void
	{
		var trackAll = get("trackSingDirections", 0.0);
		var dSing = getSingOffset(dad, get("trackSingDirections_dad", trackAll));
		var dSingX = dSing.x;
		var dSingY = dSing.y;
		var dSingAngle = dSing.angle;

		var bSing = getSingOffset(bf, get("trackSingDirections_bf", trackAll));
		var singLerpVal = FlxMath.bound(0.15 * elapsed * 60, 0, 1);
		state.currentSingOffsetX = FlxMath.lerp(state.currentSingOffsetX, dSingX + bSing.x, singLerpVal);
		state.currentSingOffsetY = FlxMath.lerp(state.currentSingOffsetY, dSingY + bSing.y, singLerpVal);
		state.currentSingAngle = FlxMath.lerp(state.currentSingAngle, dSingAngle + bSing.angle, singLerpVal);

		var ctx = state.ctx;
		ctx.offsetX = state.currentSingOffsetX;
		ctx.offsetY = state.currentSingOffsetY;
		ctx.zoom = 0.0;
		ctx.defaultCamZoom = defaultCamZoom;
		ctx.angle = state.currentSingAngle;
		ctx.alpha = 1.0;
		ctx.scaleX = 1.0;
		ctx.scaleY = 1.0;
		ctx.stopFollow = false;
		ctx.perlin = 0.0;
		ctx.perlinSpeed = 0.0;
		ctx.perlinX = 0.0;
		ctx.perlinY = 0.0;
		ctx.perlinAngle = 0.0;
		ctx.time = time;

		for (mod in ModifierRegistry.transformList) {
			var v = get(mod.tag, mod.baseValue);
			if (v != mod.baseValue) mod.applyTransform(v, ctx);
		}

		var targetW = Std.int(Math.max(1, Math.round(FlxG.width * Math.max(0.001, ctx.scaleX))));
		var targetH = Std.int(Math.max(1, Math.round(FlxG.height * Math.max(0.001, ctx.scaleY))));

		if (cam.width != targetW || cam.height != targetH) {
			var prevW = cam.width;
			var prevH = cam.height;
			cam.setSize(targetW, targetH);
			cam.scroll.x += (prevW - targetW) * 0.5;
			cam.scroll.y += (prevH - targetH) * 0.5;
		}

		if (updateCamPosition) {
			cam.x = (FlxG.width - targetW) * 0.5;
			cam.y = (FlxG.height - targetH) * 0.5;
		}

		var desiredScrollX = targetX - targetW * 0.5;
		var desiredScrollY = targetY - targetH * 0.5;
		var baseScrollX = cam.scroll.x - state.lastOffsetX;
		var baseScrollY = cam.scroll.y - state.lastOffsetY;
		var lerpVal:Float = FlxMath.bound(snapImmediate ? 1.0 : (ctx.stopFollow ? 0.0 : (state.lerpSpeed * elapsed * 60)), 0.0, 1.0);

		if (ctx.perlin > 0 || ctx.perlinX > 0 || ctx.perlinY > 0 || ctx.perlinAngle > 0) {
			var pSpeed:Float = ctx.perlinSpeed > 0 ? ctx.perlinSpeed : 1.5;
			state.perlinX += elapsed * Math.random() * pSpeed;
			state.perlinY += elapsed * Math.random() * pSpeed;
			state.perlinZ += elapsed * Math.random() * pSpeed;

			var rangeX:Float = (ctx.perlin * 0.08 * FlxG.width) + (ctx.perlinX > 0 ? (ctx.perlinX <= 1.0 ? ctx.perlinX * FlxG.width : ctx.perlinX) : 0.0);
			var rangeY:Float = (ctx.perlin * 0.08 * FlxG.height) + (ctx.perlinY > 0 ? (ctx.perlinY <= 1.0 ? ctx.perlinY * FlxG.height : ctx.perlinY) : 0.0);
			var rangeAngle:Float = (ctx.perlin * 10.0) + ctx.perlinAngle;

			ctx.offsetX += (-0.5 + state.perlinNoise.perlin(state.perlinX, 0, 0)) * rangeX;
			ctx.offsetY += (-0.5 + state.perlinNoise.perlin(0, state.perlinY, 0)) * rangeY;
			ctx.angle += (-0.5 + state.perlinNoise.perlin(0, 0, state.perlinZ)) * rangeAngle;
		}

		cam.scroll.x = FlxMath.lerp(baseScrollX, desiredScrollX, lerpVal) + ctx.offsetX;
		cam.scroll.y = FlxMath.lerp(baseScrollY, desiredScrollY, lerpVal) + ctx.offsetY;
		state.lastOffsetX = ctx.offsetX;
		state.lastOffsetY = ctx.offsetY;

		var zoomLerp:Float = FlxMath.bound(snapImmediate ? 1.0 : ((elapsed * 3) * cameraZoomSpeed), 0.0, 1.0);
		cam.zoom = FlxMath.lerp(cam.zoom - state.lastExtraZoom, defaultCamZoom, zoomLerp) + ctx.zoom;
		state.lastExtraZoom = ctx.zoom;

		cam.angle = FlxMath.lerp(cam.angle - state.lastExtraAngle, 0, zoomLerp) + ctx.angle;
		state.lastExtraAngle = ctx.angle;

		cam.alpha = FlxMath.bound(ctx.alpha, 0.0, 1.0);
	}
}

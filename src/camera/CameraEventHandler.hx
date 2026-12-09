package camera;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.math.FlxMath;
import atoms.EaseUtils;
import camera.ModchartData.ModifierEntry;
import camera.ModchartData.TimelineModifierPlacement;
import camera.ModchartData.CameraEventsSaveData;
import camera.CameraEventData;
import camera.CameraModifiers;
import states.PlayState;
using StringTools;

class CameraEventHandler
{
	public var modifiers:Array<ModifierEntry>;
	public var placements:Array<TimelineModifierPlacement>;
	public var songStart:camera.ModchartData.SongStartData;
	public var evaluator:camera.utilities.ModifierEvaluator;
	public var camGame:FlxCamera;
	public var camHUD:FlxCamera;

	public var dad:Dynamic;
	public var boyfriend:Dynamic;
	public var stage:Dynamic;

	public var lerpSpeed:Float = 0.04;
	public var followDisabled:Bool = false;
	public var transformState:camera.utilities.CameraUtilities.CameraTransformState = new camera.utilities.CameraUtilities.CameraTransformState();
	var _activeData:CameraEventData;
	var _dataGetter:(id:String, def:Float)->Float;

	public function new(data:CameraEventsSaveData, camGame:FlxCamera, camHUD:FlxCamera)
	{
		CameraModifiers.init();
		this.modifiers = data.modifiers != null ? data.modifiers : [];

		var rawPlacements = data.placements != null ? data.placements : [];
		var finalPlacements:Array<TimelineModifierPlacement> = [];

		for (pl in rawPlacements) {
			if (pl.repeat == null) {
				finalPlacements.push(pl);
			} else if (pl.repeat[0] == true) { // EVENT_REPEATBOOL
				var rCount:Int = Std.int(pl.repeat[1]);
				var rGap:Float = pl.repeat[2];
				finalPlacements.push(pl);
				for (j in 1...(rCount + 1)) {
					var duplicated:TimelineModifierPlacement = {
						modifierRef: pl.modifierRef,
						value: pl.value,
						type: pl.type,
						duration: pl.duration,
						ease: pl.ease,
						beat: pl.beat + (j * rGap),
						repeat: (pl.repeat != null) ? [pl.repeat[0], pl.repeat[1], pl.repeat[2]] : null
					};
					finalPlacements.push(duplicated);
				}
			} else {
				finalPlacements.push(pl);
			}
		}
		
		this.songStart = data.songStart;
		this.camGame = camGame;
		this.camHUD = camHUD;

		_dataGetter = function(id:String, def:Float):Float {
			return _activeData.get(id, def);
		};

		evaluator = new camera.utilities.ModifierEvaluator(modifiers, finalPlacements, songStart);
	}

	public function getCameraData(step:Float):CameraEventData
	{
		return evaluator.evaluateAllCameraData(step);
	}

	public function computeTarget(data:CameraEventData, curStep:Float = 0.0):Void
	{
		var targetX:Float = FlxG.width * 0.5;
		var targetY:Float = FlxG.height * 0.5;
		var targetSingOffsetX:Float = 0.0;
		var targetSingOffsetY:Float = 0.0;
		var targetSingAngle:Float = 0.0;

		if (dad != null && boyfriend != null) {
			try {
				var targetPoint = camera.utilities.CameraUtilities.getChartCameraTarget(
					boyfriend, dad, PlayState.gf, stage, PlayState.SONG, curStep,
					data.get("followChart", 0.0),
					data.get("cameracenter", 1.0) >= 0.5,
					data.get("turnDad", 0.0),
					data.get("turnBf", 0.0)
				);
				targetX = targetPoint.x;
				targetY = targetPoint.y;
				targetPoint.put();

				var dadSing = camera.utilities.CameraUtilities.getSingOffset(dad, data.get("trackSingDirections_dad", data.get("trackSingDirections", 0.0)));
				var dadSingX = dadSing.x;
				var dadSingY = dadSing.y;
				var dadSingAngle = dadSing.angle;
				var bfSing = camera.utilities.CameraUtilities.getSingOffset(boyfriend, data.get("trackSingDirections_bf", data.get("trackSingDirections", 0.0)));
				targetSingOffsetX = dadSingX + bfSing.x;
				targetSingOffsetY = dadSingY + bfSing.y;
				targetSingAngle = dadSingAngle + bfSing.angle;
			} catch(e:Dynamic) {}
		}

		var cameraFly = data.get("cameraFly", 0.0);
		if (cameraFly > 0) {
			var time = (FlxG.sound.music != null) ? FlxG.sound.music.time / 1000.0 : 0.0;
			targetX += Math.sin(time * 2) * 50 * cameraFly;
			targetY += Math.sin(time * 4) * 25 * cameraFly;
		}

		data.targetX = targetX;
		data.targetY = targetY;
		data.singOffsetX = targetSingOffsetX;
		data.singOffsetY = targetSingOffsetY;
		data.singAngle = targetSingAngle;
		data.singAngleOffset = targetSingAngle;
	}

	public function applyCameraData(data:CameraEventData, elapsed:Float, defaultCamZoom:Float, defaultHudCamZoom:Float, cameraZoomSpeed:Float):Void
	{
		var snapImmediate:Bool = !followDisabled;
		if (snapImmediate) {
			camGame.follow(null);
			followDisabled = true;
		}

		_activeData = data;
		camera.utilities.CameraUtilities.applyCameraTransform(
			camGame,
			_dataGetter,
			data.targetX, data.targetY,
			data.singOffsetX, data.singOffsetY, data.singAngle,
			transformState,
			elapsed, defaultCamZoom, cameraZoomSpeed,
			true, snapImmediate
		);

		var hudLerp:Float = (elapsed * 3) * cameraZoomSpeed;
		if (hudLerp > 1.0) hudLerp = 1.0;
		if (hudLerp < 0.0) hudLerp = 0.0;
		camHUD.zoom = FlxMath.lerp(camHUD.zoom, defaultHudCamZoom, hudLerp);
	}

	function getFieldSafe(obj:Dynamic, fields:Array<String>):Dynamic {
		for (f in fields) {
			var val = Reflect.field(obj, f);
			if (val == null) {
				var cls = Type.getClass(obj);
				if (cls != null) val = Reflect.field(cls, f);
			}
			if (val != null) return val;
		}
		return null;
	}

	static final DAD_FIELDS:Array<String> = ["dad", "dadCharacter", "player2"];
	static final BF_FIELDS:Array<String> = ["boyfriend", "bf", "player1"];
	static final STAGE_FIELDS:Array<String> = ["stage", "stageGroup"];

	public function update(elapsed:Float, curDecStep:Float, defaultCamZoom:Float, defaultHudCamZoom:Float, cameraZoomSpeed:Float):Void
	{
		if (Std.isOfType(FlxG.state, PlayState)) {
			var ps:PlayState = cast FlxG.state;
			dad = PlayState.dad;
			boyfriend = PlayState.boyfriend;
			stage = ps.stage;
		} else {
			var state:Dynamic = FlxG.state;
			if (state != null) {
				try {
					var newDad = getFieldSafe(state, DAD_FIELDS);
					if (newDad != null && newDad != dad) dad = newDad;
					
					var newBf = getFieldSafe(state, BF_FIELDS);
					if (newBf != null && newBf != boyfriend) boyfriend = newBf;
					
					var newStage = getFieldSafe(state, STAGE_FIELDS);
					if (newStage != null && newStage != stage) stage = newStage;
				} catch(e:Dynamic) {}
			}
		}

		var data = getCameraData(curDecStep);
		computeTarget(data, curDecStep);
		applyCameraData(data, elapsed, defaultCamZoom, defaultHudCamZoom, cameraZoomSpeed);
	}}

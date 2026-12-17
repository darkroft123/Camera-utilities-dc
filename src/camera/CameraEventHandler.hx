package camera;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.math.FlxMath;
import camera.ModchartData;
import camera.CameraEventData;
import camera.CameraModifiers;
import camera.utilities.CameraUtilities;
import camera.utilities.ModifierEvaluator;
import states.PlayState;

class CameraEventHandler
{
	static final DAD_FIELDS:Array<String> = ["dad", "dadCharacter", "player2"];
	static final BF_FIELDS:Array<String> = ["boyfriend", "bf", "player1"];
	static final STAGE_FIELDS:Array<String> = ["stage", "stageGroup"];

	public var modifiers:Array<ModifierEntry>;
	public var placements:Array<TimelineModifierPlacement>;
	public var songStart:SongStartData;
	public var evaluator:ModifierEvaluator;
	public var hudEvaluator:ModifierEvaluator;
	public var camGame:FlxCamera;
	public var camHUD:FlxCamera;

	public var dad:Dynamic;
	public var boyfriend:Dynamic;
	public var stage:Dynamic;

	public var lerpSpeed(default, set):Float = 0.04;
	public var followDisabled:Bool = false;
	public var transformState:CameraTransformState = new CameraTransformState();
	public var hudTransformState:CameraTransformState = new CameraTransformState();

	var _activeData:CameraEventData;
	var _activeHudData:CameraEventData;
	var _dataGetter:(id:String, def:Float)->Float;
	var _hudDataGetter:(id:String, def:Float)->Float;

	function set_lerpSpeed(v:Float):Float
	{
		lerpSpeed = v;
		transformState.lerpSpeed = v;
		hudTransformState.lerpSpeed = v;
		return v;
	}

	public function new(data:CameraEventsSaveData, camGame:FlxCamera, camHUD:FlxCamera)
	{
		CameraModifiers.init();
		this.modifiers = data.modifiers ?? [];

		var rawPlacements = data.placements ?? [];
		var finalPlacements:Array<TimelineModifierPlacement> = [];

		for (pl in rawPlacements) {
			finalPlacements.push(pl);
			if (pl.repeat != null && pl.repeat[0] == true) {
				var rCount:Int = Std.int(pl.repeat[1]);
				var rGap:Float = pl.repeat[2];
				for (j in 1...(rCount + 1)) {
					finalPlacements.push({
						modifierRef: pl.modifierRef,
						value: pl.value,
						type: pl.type,
						duration: pl.duration,
						ease: pl.ease,
						beat: pl.beat + (j * rGap),
						repeat: null,
						applyGame: pl.applyGame,
						applyHud: pl.applyHud
					});
				}
			}
		}

		this.placements = finalPlacements;
		this.songStart = data.songStart;
		this.camGame = camGame;
		this.camHUD = camHUD;

		_dataGetter = (id, def) -> _activeData.get(id, def);
		_hudDataGetter = (id, def) -> _activeHudData != null ? _activeHudData.get(id, def) : def;

		evaluator = new ModifierEvaluator(modifiers, finalPlacements, songStart, "game");
		hudEvaluator = new ModifierEvaluator(modifiers, finalPlacements, songStart, "hud");
	}

	public inline function getCameraData(step:Float):CameraEventData
	{
		return evaluator.evaluateAllCameraData(step);
	}

	public function computeTarget(data:CameraEventData, curStep:Float = 0.0):Void
	{
		var targetX = FlxG.width * 0.5;
		var targetY = FlxG.height * 0.5;

		if (dad != null && boyfriend != null) {
			var targetPoint = CameraUtilities.getChartCameraTarget(
				boyfriend, dad, PlayState.gf, stage, PlayState.SONG, curStep,
				data.get("followChart", 0.0),
				data.get("cameracenter", 1.0) >= 0.5,
				data.get("turnDad", 0.0),
				data.get("turnBf", 0.0)
			);
			targetX = targetPoint.x;
			targetY = targetPoint.y;
			targetPoint.put();
		}

		data.targetX = targetX;
		data.targetY = targetY;
	}

	public function applyCameraData(data:CameraEventData, elapsed:Float, defaultCamZoom:Float, defaultHudCamZoom:Float, cameraZoomSpeed:Float):Void
	{
		var snapImmediate = !followDisabled;
		if (snapImmediate) {
			camGame.follow(null);
			followDisabled = true;
		}

		var songTime = FlxG.sound.music != null ? FlxG.sound.music.time * 0.001 : 0.0;
		_activeData = data;
		CameraUtilities.applyCameraTransform(
			camGame, _dataGetter,
			data.targetX, data.targetY,
			transformState, elapsed, defaultCamZoom, cameraZoomSpeed,
			true, snapImmediate, dad, boyfriend, songTime
		);

		if (camHUD != null) {
			if (_activeHudData != null) {
				CameraUtilities.applyCameraTransform(
					camHUD, _hudDataGetter,
					FlxG.width * 0.5, FlxG.height * 0.5,
					hudTransformState, elapsed, defaultHudCamZoom, cameraZoomSpeed,
					true, false, dad, boyfriend, songTime
				);
				camHUD.x += hudTransformState.lastOffsetX;
				camHUD.y += hudTransformState.lastOffsetY;
			} else {
				camHUD.zoom = FlxMath.lerp(camHUD.zoom, defaultHudCamZoom, FlxMath.bound(elapsed * 3 * cameraZoomSpeed, 0.0, 1.0));
			}
		}
	}

	static function getFieldSafe(obj:Dynamic, fields:Array<String>):Dynamic
	{
		var cls = Type.getClass(obj);
		for (f in fields) {
			var val = Reflect.field(obj, f);
			if (val == null && cls != null) val = Reflect.field(cls, f);
			if (val != null) return val;
		}
		return null;
	}

	public function update(elapsed:Float, curDecStep:Float, defaultCamZoom:Float, defaultHudCamZoom:Float, cameraZoomSpeed:Float):Void
	{
		if (Std.isOfType(FlxG.state, PlayState)) {
			dad = PlayState.dad;
			boyfriend = PlayState.boyfriend;
			stage = (cast FlxG.state : PlayState).stage;
		} else if (FlxG.state != null) {
			var newDad = getFieldSafe(FlxG.state, DAD_FIELDS);
			if (newDad != null) dad = newDad;
			var newBf = getFieldSafe(FlxG.state, BF_FIELDS);
			if (newBf != null) boyfriend = newBf;
			var newStage = getFieldSafe(FlxG.state, STAGE_FIELDS);
			if (newStage != null) stage = newStage;
		}

		var data = getCameraData(curDecStep);
		_activeHudData = (hudEvaluator.activeEvalEntries.length > 0) ? hudEvaluator.evaluateAllCameraData(curDecStep) : null;
		computeTarget(data, curDecStep);
		applyCameraData(data, elapsed, defaultCamZoom, defaultHudCamZoom, cameraZoomSpeed);
	}
}

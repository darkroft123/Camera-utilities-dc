package camera.utilities;

import atoms.EaseUtils;
import camera.ModchartData.TimelineModifierPlacement;
import camera.ModchartData.ModifierEntry;
import camera.ModchartData.SongStartData;
import camera.ModifierRegistry;
import StringTools;

typedef EvaluatedPlacement = {
	var value:Float;
	var type:String;
	var startStep:Float;
	var durSteps:Float;
	var easeFunc:(t:Float)->Float;
}

typedef ModifierTrack = {
	var name:String;
	var modifier:String;
	var baseValue:Float;
	var isBump:Bool;
	var placements:Array<EvaluatedPlacement>;
	var songStart:Null<EvaluatedPlacement>;
}

typedef EvalGroupEntry = {
	var key:String;
	var lowerKey:String;
	var combineMode:Int;
	var list:Array<ModifierTrack>;
}

class ModifierEvaluator
{
	static inline final COMBINE_MAX:Int = 0;
	static inline final COMBINE_SUM:Int = 1;
	static inline final COMBINE_MUL:Int = 2;

	static final TWEEN_CHECK_MODS:Array<String> = [
		"cameraPosX", "cameraPosY", "cameracenter", "turnDad", "turnBf",
		"cameraZoom", "cameraAngle", "cameraAlpha", "cameraScale", "cameraScaleX", "cameraScaleY", "followChart"
	];

	public var tracks:Array<ModifierTrack> = [];
	public var activeTweenMods:Map<String, Bool> = new Map();
	var groupedTracks:Map<String, Array<ModifierTrack>> = new Map();
	public var activeEvalEntries:Array<EvalGroupEntry> = [];
	var cachedCameraData:camera.CameraEventData = new camera.CameraEventData();

	public function new(modifiers:Array<ModifierEntry>, placements:Array<TimelineModifierPlacement>, songStart:SongStartData, targetCamera:String = "game")
	{
		refresh(modifiers, placements, songStart, targetCamera);
	}

	static inline function getCombineMode(modifierId:String):Int
	{
		return switch (modifierId) {
			case "cameraZoom" | "cameraScale" | "cameraScaleX" | "cameraScaleY": COMBINE_MUL;
			case "cameraAngle" | "cameraPosX" | "cameraPosY" | "cameraFly" | "turnDad" | "turnBf": COMBINE_SUM;
			default:
				(isBumpModifier(modifierId) || StringTools.startsWith(modifierId, "cameraPerlin")) ? COMBINE_SUM : COMBINE_MAX;
		};
	}

	static inline function evalEase(pl:EvaluatedPlacement, step:Float):Float
	{
		var t = pl.durSteps > 0 ? (step - pl.startStep) / pl.durSteps : 1.0;
		if (t < 0.0) t = 0.0; else if (t > 1.0) t = 1.0;
		if (pl.easeFunc != null) t = pl.easeFunc(t);
		return Math.isNaN(t) ? 1.0 : t;
	}

	public function refresh(modifiers:Array<ModifierEntry>, placements:Array<TimelineModifierPlacement>, songStart:SongStartData, targetCamera:String = "game"):Void
	{
		var isHud = (targetCamera == "hud");
		tracks = [];
		activeTweenMods.clear();

		var nameMap = new Map<String, ModifierTrack>();
		var modMap = new Map<String, ModifierTrack>();

		inline function addTrack(name:String, modId:String, baseVal:Float):ModifierTrack {
			var t:ModifierTrack = {
				name: name,
				modifier: modId,
				baseValue: baseVal,
				isBump: isBumpModifier(modId),
				placements: [],
				songStart: null
			};
			tracks.push(t);
			if (!nameMap.exists(name)) nameMap.set(name, t);
			if (!modMap.exists(modId)) modMap.set(modId, t);
			return t;
		}

		inline function findOrCreateTrack(ref:String):ModifierTrack {
			var found = nameMap.get(ref);
			if (found == null) found = modMap.get(ref);
			return found != null ? found : addTrack(ref, ref, ModifierRegistry.getDefaultValue(ref));
		}

		if (modifiers != null && modifiers.length > 0) {
			for (m in modifiers)
				addTrack(m.name, m.modifier, isHud ? ModifierRegistry.getDefaultValue(m.modifier) : m.value);
		} else {
			for (key in ModifierRegistry.keysArray)
				addTrack(key, key, ModifierRegistry.getDefaultValue(key));
		}

		if (placements != null) {
			for (pl in placements) {
				if (isHud ? (pl.applyHud != true) : (pl.applyGame == false)) continue;
				var targetTrack = findOrCreateTrack(pl.modifierRef);
				targetTrack.placements.push({
					value: pl.value,
					type: pl.type,
					startStep: pl.beat * 4,
					durSteps: ((pl.duration != null && pl.duration > 0) ? pl.duration : 1) * 4,
					easeFunc: (pl.ease != null && pl.ease != "linear") ? EaseUtils.fromName(pl.ease) : null
				});
			}
		}

		// Process songStart BEFORE building groupedTracks & activeEvalEntries
		if (songStart != null && (isHud ? (songStart.applyHud == true) : (songStart.applyGame != false))) {
			var targetTrack = findOrCreateTrack(songStart.modifierRef);
			targetTrack.songStart = {
				value: songStart.value,
				type: songStart.type,
				startStep: -16.0,
				durSteps: ((songStart.duration != null && songStart.duration > 0) ? songStart.duration : 1) * 4,
				easeFunc: (songStart.ease != null && songStart.ease != "linear") ? EaseUtils.fromName(songStart.ease) : null
			};
		}

		for (t in tracks) {
			if (t.placements.length > 1)
				t.placements.sort((a, b) -> (a.startStep < b.startStep) ? -1 : ((a.startStep > b.startStep) ? 1 : 0));
		}

		groupedTracks.clear();
		activeEvalEntries = [];
		var groupedKeys:Array<String> = [];

		for (t in tracks) {
			if (t.modifier == null) continue;
			var lower = t.modifier.toLowerCase();
			var list = groupedTracks.get(lower);
			if (list == null) {
				list = [];
				groupedTracks.set(lower, list);
				groupedKeys.push(t.modifier);
			}
			list.push(t);
		}

		for (k in groupedKeys) {
			var lower = k.toLowerCase();
			var list = groupedTracks.get(lower);
			var defVal = ModifierRegistry.getDefaultValue(k);
			var hasActivity = false;
			for (t in list) {
				if (t.placements.length > 0 || t.songStart != null || t.baseValue != defVal) {
					hasActivity = true;
					break;
				}
			}
			if (hasActivity) {
				activeEvalEntries.push({
					key: k,
					lowerKey: lower,
					combineMode: getCombineMode(k),
					list: list
				});
			}
		}
	}

	public static inline function isBumpModifier(modifierId:String):Bool
	{
		if (modifierId == null) return false;
		var mod = ModifierRegistry.get(modifierId);
		if (mod != null && mod.autoReturn) return true;
		if (StringTools.startsWith(modifierId, "cameraBump")) return true;
		var lower = modifierId.toLowerCase();
		return (lower == "shakebumpmodifier" || lower == "shakebump" || lower == "shakebumpmod" || lower == "shakeout");
	}

	public function getTrackValue(track:ModifierTrack, step:Float):Float
	{
		if (track.isBump) {
			var currentBump = 0.0;
			var st = track.songStart;
			if (st != null && step >= st.startStep && step < st.startStep + st.durSteps)
				currentBump += st.value * (1.0 - evalEase(st, step));

			for (pl in track.placements) {
				if (step < pl.startStep) break;
				if (step < pl.startStep + pl.durSteps)
					currentBump += pl.value * (1.0 - evalEase(pl, step));
			}
			return currentBump;
		}

		var result = track.baseValue;
		var st = track.songStart;
		if (st != null) {
			if (st.type != "tween" || step >= st.startStep + st.durSteps) {
				result = st.value;
			} else if (step >= st.startStep) {
				activeTweenMods.set(track.modifier, true);
				return result + (st.value - result) * evalEase(st, step);
			}
		}

		for (pl in track.placements) {
			if (step < pl.startStep) break;
			if (pl.type == "set" || step >= pl.startStep + pl.durSteps) {
				result = pl.value;
			} else {
				activeTweenMods.set(track.modifier, true);
				return result + (pl.value - result) * evalEase(pl, step);
			}
		}

		return result;
	}

	public function getModifierValue(modifierId:String, step:Float):Float
	{
		if (modifierId == null) return 0.0;
		var list = groupedTracks.get(modifierId.toLowerCase());
		if (list == null || list.length == 0)
			return ModifierRegistry.getDefaultValue(modifierId);
		return evalTrackList(getCombineMode(modifierId), list, step);
	}

	inline function evalTrackList(combineMode:Int, list:Array<ModifierTrack>, step:Float):Float
	{
		if (list.length == 1)
			return getTrackValue(list[0], step);

		if (combineMode == COMBINE_MUL) {
			var prod = 1.0;
			for (t in list) prod *= getTrackValue(t, step);
			return prod;
		}
		if (combineMode == COMBINE_SUM) {
			var sum = 0.0;
			for (t in list) sum += getTrackValue(t, step);
			return sum;
		}
		var maxVal = getTrackValue(list[0], step);
		for (i in 1...list.length) {
			var v = getTrackValue(list[i], step);
			if (v > maxVal) maxVal = v;
		}
		return maxVal;
	}

	public function evaluateAllCameraData(step:Float):camera.CameraEventData
	{
		activeTweenMods.clear();
		var data = cachedCameraData;
		data.clear();

		for (entry in activeEvalEntries)
			data.setWithLower(entry.key, entry.lowerKey, evalTrackList(entry.combineMode, entry.list, step));

		data.hasTween = isTweenActiveFor(TWEEN_CHECK_MODS);
		return data;
	}

	public function isTweenActiveFor(modifierIds:Array<String>):Bool
	{
		for (id in modifierIds)
			if (activeTweenMods.get(id) == true) return true;
		return false;
	}
}

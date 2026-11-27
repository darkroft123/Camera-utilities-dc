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
	var placements:Array<EvaluatedPlacement>;
	var songStart:Null<EvaluatedPlacement>;
}

class ModifierEvaluator
{
	public var tracks:Array<ModifierTrack> = [];
	public var activeTweenMods:Map<String, Bool> = new Map();

	public function new(modifiers:Array<ModifierEntry>, placements:Array<TimelineModifierPlacement>, songStart:SongStartData)
	{
		refresh(modifiers, placements, songStart);
	}

	public function refresh(modifiers:Array<ModifierEntry>, placements:Array<TimelineModifierPlacement>, songStart:SongStartData)
	{
		tracks = [];
		activeTweenMods.clear();

		if (modifiers != null && modifiers.length > 0) {
			for (m in modifiers) {
				tracks.push({
					name: m.name,
					modifier: m.modifier,
					baseValue: m.value,
					placements: [],
					songStart: null
				});
			}
		}

		if (tracks.length == 0) {
			for (key in ModifierRegistry.definitions.keys()) {
				tracks.push({
					name: key,
					modifier: key,
					baseValue: ModifierRegistry.getDefaultValue(key),
					placements: [],
					songStart: null
				});
			}
		}

		function findTrack(ref:String):ModifierTrack {
			for (t in tracks) {
				if (t.name == ref) return t;
			}
			for (t in tracks) {
				if (t.modifier == ref) return t;
			}
			return null;
		}

		if (placements != null) {
			for (pl in placements) {
				var targetTrack = findTrack(pl.modifierRef);
				if (targetTrack == null) {
					targetTrack = {
						name: pl.modifierRef,
						modifier: pl.modifierRef,
						baseValue: ModifierRegistry.getDefaultValue(pl.modifierRef),
						placements: [],
						songStart: null
					};
					tracks.push(targetTrack);
				}

				var durSteps:Float = ((pl.duration != null && pl.duration > 0) ? pl.duration : 1) * 4;
				var eFunc = (pl.ease != null && pl.ease != "linear") ? EaseUtils.fromName(pl.ease) : null;

				targetTrack.placements.push({
					value: pl.value,
					type: pl.type,
					startStep: pl.beat * 4,
					durSteps: durSteps,
					easeFunc: eFunc
				});
			}
		}

		for (t in tracks) {
			t.placements.sort(function(a, b) return (a.startStep < b.startStep) ? -1 : ((a.startStep > b.startStep) ? 1 : 0));
		}

		if (songStart != null) {
			var targetTrack = findTrack(songStart.modifierRef);
			var durSteps:Float = ((songStart.duration != null && songStart.duration > 0) ? songStart.duration : 1) * 4;
			var eFunc = (songStart.ease != null && songStart.ease != "linear") ? EaseUtils.fromName(songStart.ease) : null;
			var evalSS:EvaluatedPlacement = {
				value: songStart.value,
				type: songStart.type,
				startStep: -16.0,
				durSteps: durSteps,
				easeFunc: eFunc
			};
			if (targetTrack != null) {
				targetTrack.songStart = evalSS;
			} else {
				var newTrack:ModifierTrack = {
					name: songStart.modifierRef,
					modifier: songStart.modifierRef,
					baseValue: ModifierRegistry.getDefaultValue(songStart.modifierRef),
					placements: [],
					songStart: evalSS
				};
				tracks.push(newTrack);
			}
		}
	}

	public static inline function isBumpModifier(modifierId:String):Bool
	{
		if (modifierId == null) return false;
		if (StringTools.startsWith(modifierId, "cameraBump")) return true;
		var lower = modifierId.toLowerCase();
		return (lower == "shakebumpmodifier" || lower == "shakebump" || lower == "shakebumpmod");
	}

	public function getTrackValue(track:ModifierTrack, step:Float):Float
	{
		var modifierId = track.modifier;
		
		if (isBumpModifier(modifierId)) {
			var currentBump = 0.0;
			
			if (track.songStart != null) {
				var st = track.songStart;
				if (step >= st.startStep && step < st.startStep + st.durSteps) {
					var t = st.durSteps > 0 ? (step - st.startStep) / st.durSteps : 1.0;
					if (t < 0.0) t = 0.0; else if (t > 1.0) t = 1.0;
					if (st.easeFunc != null) t = st.easeFunc(t);
					if (Math.isNaN(t)) t = 1.0;
					currentBump += st.value * (1.0 - t);
				}
			}

			for (pl in track.placements) {
				if (step >= pl.startStep && step < pl.startStep + pl.durSteps) {
					var t = pl.durSteps > 0 ? (step - pl.startStep) / pl.durSteps : 1.0;
					if (t < 0.0) t = 0.0; else if (t > 1.0) t = 1.0;
					if (pl.easeFunc != null) t = pl.easeFunc(t);
					if (Math.isNaN(t)) t = 1.0;
					currentBump += pl.value * (1.0 - t);
				}
			}
			return currentBump;
		}

		var result = track.baseValue;
		var lastVal = track.baseValue;

		if (track.songStart != null) {
			var st = track.songStart;
			if (step >= st.startStep + st.durSteps) {
				result = st.value;
				lastVal = result;
			} else if (step >= st.startStep && step < st.startStep + st.durSteps) {
				if (st.type == "tween") {
					activeTweenMods.set(modifierId, true);
					var t = st.durSteps > 0 ? (step - st.startStep) / st.durSteps : 1.0;
					if (t < 0.0) t = 0.0; else if (t > 1.0) t = 1.0;
					if (st.easeFunc != null) t = st.easeFunc(t);
					if (Math.isNaN(t)) t = 1.0;
					return lastVal + (st.value - lastVal) * t;
				} else {
					result = st.value;
					lastVal = result;
				}
			}
		}

		for (pl in track.placements) {
			if (step < pl.startStep) {
				if (pl.startStep <= 0 && pl.type == "set") {
					result = pl.value;
				}
				break;
			}

			if (pl.type == "set" || step >= pl.startStep + pl.durSteps) {
				result = pl.value;
				lastVal = result;
			} else {
				activeTweenMods.set(modifierId, true);
				var t = pl.durSteps > 0 ? (step - pl.startStep) / pl.durSteps : 1.0;
				if (t < 0.0) t = 0.0; else if (t > 1.0) t = 1.0;
				if (pl.easeFunc != null) t = pl.easeFunc(t);
				if (Math.isNaN(t)) t = 1.0;
				result = lastVal + (pl.value - lastVal) * t;
				break;
			}
		}

		return result;
	}

	public function getModifierValue(modifierId:String, step:Float):Float
	{
		var found = false;
		var isMultiplicative = (modifierId == "cameraZoom" || modifierId == "cameraScale" || modifierId == "cameraScaleX" || modifierId == "cameraScaleY");
		var isSum = (isBumpModifier(modifierId) || StringTools.startsWith(modifierId, "cameraPerlin") || modifierId == "cameraAngle" || modifierId == "cameraPosX" || modifierId == "cameraPosY" || modifierId == "cameraFly" || modifierId == "turnDad" || modifierId == "turnBf");

		var combinedMultiplier:Float = 1.0;
		var totalSum:Float = 0.0;
		var maxVal:Float = 0.0;
		var hasAssignedVal:Bool = false;

		for (t in tracks) {
			if (t.modifier == modifierId || (t.modifier != null && t.modifier.toLowerCase() == modifierId.toLowerCase())) {
				found = true;
				var val = getTrackValue(t, step);
				if (isMultiplicative) {
					combinedMultiplier *= val;
				} else if (isSum) {
					totalSum += val;
				} else {
					if (!hasAssignedVal || val > maxVal) {
						maxVal = val;
						hasAssignedVal = true;
					}
				}
			}
		}

		if (!found) {
			return ModifierRegistry.getDefaultValue(modifierId);
		}

		if (isMultiplicative) return combinedMultiplier;
		if (isSum) return totalSum;
		return maxVal;
	}

	var cachedCameraData:camera.CameraEventData = new camera.CameraEventData();

	public function evaluateAllCameraData(step:Float):camera.CameraEventData
	{
		activeTweenMods.clear();
		
		var data = cachedCameraData;
		data.clear();

		// Dynamically evaluate only active tracks - unplaced modifiers fallback to default in CameraEventData.get() O(1)
		for (t in tracks) {
			if (!data.values.exists(t.modifier)) {
				data.set(t.modifier, getModifierValue(t.modifier, step));
			}
		}
		
		data.hasTween = isTweenActiveFor(["cameraPosX", "cameraPosY", "cameracenter", "turnDad", "turnBf", "cameraZoom", "cameraAngle", "cameraScale", "cameraScaleX", "cameraScaleY", "followChart"]);
		return data;
	}

	public function isTweenActiveFor(modifierIds:Array<String>):Bool
	{
		for (id in modifierIds) {
			if (activeTweenMods.exists(id) && activeTweenMods.get(id) == true) return true;
		}
		return false;
	}
}

package atoms;

import flixel.util.FlxStringUtil;
import game.Conductor;
import states.PlayState;

class TimeUtils
{
	public static function timeToStr(ms:Float):String
	{
		if (ms < 0) ms = 0;

		var totalSeconds = ms / 1000;
		var minutes:Int = Std.int(totalSeconds / 60);
		var secs = totalSeconds % 60;
		var wholeSecs:Int = Std.int(secs);
		var msPart:Int = Std.int((secs - wholeSecs) * 1000);

		return minutes + ":" + StringTools.lpad(Std.string(wholeSecs), "0", 2) + "." + StringTools.lpad(Std.string(msPart), "0", 3);
	}

	public static function formatTime(seconds:Float):String
	{
		if (seconds < 0) seconds = 0;
		var minutes:Int = Std.int(seconds / 60);
		var secs = seconds % 60;
		var wholeSecs:Int = Std.int(secs);
		var msPart:Int = Std.int((secs - wholeSecs) * 1000);
		return minutes + ":" + StringTools.lpad(Std.string(wholeSecs), "0", 2) + "." + StringTools.lpad(Std.string(msPart), "0", 3);
	}

	public static function initBpmMap():Void
	{
		if (PlayState.SONG == null) return;

		// 1. Try engine's built-in mapBPMChanges
		if (Reflect.hasField(Conductor, "mapBPMChanges"))
		{
			try {
				Reflect.callMethod(Conductor, Reflect.field(Conductor, "mapBPMChanges"), [PlayState.SONG]);
			} catch(e:Dynamic) {}
		}

		// 2. If Conductor.bpmChangeMap is still empty or null, build it manually from PlayState.SONG.notes
		if (Conductor.bpmChangeMap == null || Conductor.bpmChangeMap.length == 0)
		{
			if (Conductor.bpmChangeMap == null) Conductor.bpmChangeMap = [];
			var curBPM:Float = PlayState.SONG.bpm;
			var totalSteps:Float = 0;
			var totalPos:Float = 0;

			if (PlayState.SONG.notes != null)
			{
				for (i in 0...PlayState.SONG.notes.length)
				{
					var sec = PlayState.SONG.notes[i];
					if (sec == null) continue;

					if (sec.changeBPM && sec.bpm > 0 && sec.bpm != curBPM)
					{
						curBPM = sec.bpm;
						var event:Dynamic = {
							stepTime: Std.int(totalSteps),
							songTime: totalPos,
							bpm: curBPM,
							stepCrochet: (60.0 / curBPM) * 1000.0 / 4.0
						};
						Conductor.bpmChangeMap.push(event);
					}

					var secSteps:Float = (sec.lengthInSteps > 0) ? sec.lengthInSteps : 16;
					totalSteps += secSteps;
					totalPos += ((60.0 / curBPM) * 1000.0 / 4.0) * secSteps;
				}
			}
		}
	}

	public static function getBeatFromTime(songTime:Float):Float
	{
		try {
			if (Conductor.bpmChangeMap != null) {
				return Conductor.getBeat(songTime);
			}
		} catch(e:Dynamic) {}

		var defaultBpm:Float = (PlayState.SONG != null && PlayState.SONG.bpm > 0) ? PlayState.SONG.bpm : 120.0;
		var lastStepTime:Float = 0;
		var lastSongTime:Float = 0.0;
		var lastBpm:Float = defaultBpm;

		if (Conductor.bpmChangeMap != null && Conductor.bpmChangeMap.length > 0)
		{
			for (i in 0...Conductor.bpmChangeMap.length)
			{
				var change = Conductor.bpmChangeMap[i];
				if (songTime >= change.songTime)
				{
					lastStepTime = change.stepTime;
					lastSongTime = change.songTime;
					lastBpm = change.bpm;
				}
			}
		}

		var bpm:Float = (lastBpm > 0) ? lastBpm : defaultBpm;
		var crochet:Float = (60.0 / bpm) * 1000.0;

		return (lastStepTime / 4.0) + (songTime - lastSongTime) / crochet;
	}

	public static function getTimeInSteps(step:Float):Float
	{
		if (Conductor.bpmChangeMap == null || Conductor.bpmChangeMap.length == 0)
		{
			var defaultBpm:Float = (PlayState.SONG != null && PlayState.SONG.bpm > 0) ? PlayState.SONG.bpm : 120.0;
			var curBpm:Float = (Conductor.bpm > 0) ? Conductor.bpm : defaultBpm;
			return step * ((60.0 / curBpm) * 1000.0 / 4.0);
		}

		var idx = 0;
		for (i in 0...Conductor.bpmChangeMap.length)
		{
			if (Conductor.bpmChangeMap[i].stepTime <= step) idx = i; else break;
		}

		var change = Conductor.bpmChangeMap[idx];
		var bpm:Float = (change.bpm > 0) ? change.bpm : 120.0;
		var stepCrochetVal:Float = (60.0 / bpm) * 1000.0 / 4.0;
		return change.songTime + (step - change.stepTime) * stepCrochetVal;
	}

	public static function getTimeFromBeat(beat:Float):Float
	{
		return getTimeInSteps(beat * 4.0);
	}

	public static function getStep(time:Float):Float
	{
		return getBeatFromTime(time) * 4.0;
	}

	public static function getStepDurationAt(time:Float):Float
	{
		var step:Float = getStep(time);
		if (Conductor.bpmChangeMap == null || Conductor.bpmChangeMap.length == 0)
		{
			var sc = Conductor.stepCrochet;
			return (sc > 0) ? sc : 125.0;
		}
		var d:Float = getTimeInSteps(step + 1) - getTimeInSteps(step);
		return (d > 0) ? d : (Conductor.stepCrochet > 0 ? Conductor.stepCrochet : 125.0);
	}

	public static function sustainSteps(strumTime:Float, sustainLength:Float):Array<Float>
	{
		var out:Array<Float> = [];
		if (sustainLength <= 0) return out;

		var end:Float = strumTime + sustainLength;
		var startStep:Float = getStep(strumTime);
		var k:Int = 0;
		while (k < 2048)
		{
			var t:Float = getTimeInSteps(startStep + k);
			if (t >= end) break;
			if (k > 0 && t <= out[out.length - 1]) break;
			out.push(t);
			k++;
		}
		return out;
	}

	public static function sustainPieceEnd(start:Float, realEnd:Float):Float
	{
		var step:Float = getStepDurationAt(start);
		return (realEnd - start < step) ? start + step : realEnd;
	}

	public static function getBpmAtTime(songTime:Float):Float
	{
		var defaultBpm:Float = (PlayState.SONG != null && PlayState.SONG.bpm > 0) ? PlayState.SONG.bpm : 120.0;
		var lastBpm:Float = defaultBpm;

		if (Conductor.bpmChangeMap != null && Conductor.bpmChangeMap.length > 0)
		{
			for (i in 0...Conductor.bpmChangeMap.length)
			{
				var change = Conductor.bpmChangeMap[i];
				if (songTime >= change.songTime && change.bpm > 0)
					lastBpm = change.bpm;
			}
		}

		return lastBpm;
	}

	public static function getCrochetAtTime(songTime:Float):Float
	{
		return (60.0 / getBpmAtTime(songTime)) * 1000.0;
	}
}

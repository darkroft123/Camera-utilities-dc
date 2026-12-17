package organisms;

import flixel.text.FlxText;
import flixel.FlxG;
import flixel.util.FlxColor;
import flixel.math.FlxMath;
import game.Conductor;
import states.PlayState;
import pages.ModchartEditor;
import atoms.TimeUtils;

class SongInfoDisplay
{
	private var _updateTimer:Float = 0;
	private var _lastSongPosText:String = "";
	private var _lastSongInfoText:String = "";
	private static inline var UPDATE_INTERVAL:Float = 0.1;

	public function new() {}

	public function create(owner:ModchartEditor):Void
	{
		// CNE position: right-aligned, at top, 400px wide
		var infoX = FlxG.width - 30 - 400;
		owner.songPosInfo = new FlxText(infoX, 35, 400,
			"00:00\nCurStep: 0\nCurDecStep: 0\nCurBeat: 0\nCurDecBeat: 0\nSnap: 16\nSection: 0\nBPM: 0\nSong Multiplier: 1x\nAutoSave: true", 38);
		owner.songPosInfo.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, "right");
		owner.songPosInfo.borderStyle = OUTLINE;
		owner.songPosInfo.borderColor = 0x88000000;
		owner.songPosInfo.scrollFactor.set(0, 0);
		owner.add(owner.songPosInfo);

		owner.songedits = new FlxText(infoX, owner.songPosInfo.y + 230, 400, "SongName: N/A\nDificulty: NONE", 38);
		owner.songedits.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, "right");
		owner.songedits.borderStyle = OUTLINE;
		owner.songedits.borderColor = 0x88000000;
		owner.songedits.scrollFactor.set(0, 0);
		owner.add(owner.songedits);
	}

	public function updateDisplay(owner:ModchartEditor):Void
	{
		_updateTimer += FlxG.elapsed;
		if (_updateTimer < UPDATE_INTERVAL) return;
		_updateTimer = 0;

		var songLength = FlxG.sound.music != null ? FlxG.sound.music.length : 0;
		var speed:Float = #if FLX_PITCH owner.playbackSpeed #else 1.0 #end;
		var newInfoText =
			TimeUtils.timeToStr(Conductor.songPosition) + '/' + TimeUtils.timeToStr(songLength)
			+ '\nCurStep: ' + owner.curStep
			+ '\nCurDecStep: ' + FlxMath.roundDecimal(owner.curDecStep, 2)
			+ '\nCurBeat: ' + owner.curBeat
			+ '\nCurDecBeat: ' + FlxMath.roundDecimal(owner.curDecBeat, 2)
			+ '\nSnap: ' + owner.beatSnap
			+ '\nSection: ' + owner.curSection
			+ '\nBPM: ' + Conductor.bpm
			+ '\nSong Multiplier: ' + FlxMath.roundDecimal(speed, 2) + 'x'
			+ '\nAutoSave: ' + owner.autoSaveEnabled;

		if (newInfoText != _lastSongPosText)
		{
			_lastSongPosText = newInfoText;
			owner.songPosInfo.text = newInfoText;
		}

		var newSongText = 'SongName: ' + PlayState.SONG.song + '\nDificulty: ' + PlayState.storyDifficultyStr;
		if (newSongText != _lastSongInfoText)
		{
			_lastSongInfoText = newSongText;
			owner.songedits.text = newSongText;
		}
	}
}

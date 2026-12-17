package organisms;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.math.FlxPoint;
import flixel.math.FlxMath;
import flixel.math.FlxRect;
import camera.utilities.CameraUtilities;
import flixel.group.FlxGroup;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.FlxSprite;
import flixel.util.FlxColor;
import flixel.util.FlxSort;
using StringTools;

import game.Boyfriend;
import game.Character;
import game.StageGroup;
import game.Conductor;
import game.StrumNote;
import organisms.PreviewHUD;
import utilities.NoteVariables;
import Paths;
import pages.ModchartEditor;
import states.PlayState;
import templates.EditorLayout;
import utilities.Options;
import utilities.CoolUtil;
import openfl.Assets;
import atoms.TimeUtils;

class PreviewCamera
{
	public var gameplayContainer:FlxGroup;
	public var stage:StageGroup;
	public var dad:Character;
	public var boyfriend:Boyfriend;
	public var gf:Character;
	public var hud:PreviewHUD;

	public var modifiers:Map<String, Float> = new Map<String, Float>();
	public var hudModifiers:Map<String, Float> = new Map<String, Float>();
	public var hudTransformState:CameraTransformState = new CameraTransformState();

	public function getModifier(id:String, def:Float = 0.0):Float
	{
		if (modifiers.exists(id)) return modifiers.get(id);
		var lower = id.toLowerCase();
		for (k => v in modifiers) {
			if (k.toLowerCase() == lower) return v;
		}
		return def;
	}

	public function getHudModifier(id:String, def:Float = 0.0):Float
	{
		if (hudModifiers.exists(id)) return hudModifiers.get(id);
		var lower = id.toLowerCase();
		for (k => v in hudModifiers) {
			if (k.toLowerCase() == lower) return v;
		}
		return def;
	}

	public inline function setModifier(id:String, val:Float):Void
	{
		modifiers.set(id, val);
	}

	public function applyCameraData(data:camera.CameraEventData, ?hudData:camera.CameraEventData):Void
	{
		resetModifiers();
		if (data != null) {
			for (k => v in data.values) {
				modifiers.set(k, v);
			}
			hasTween = data.hasTween;
		}
		if (hudData != null) {
			for (k => v in hudData.values) {
				hudModifiers.set(k, v);
			}
			if (hudData.hasTween) hasTween = true;
		}
	}

	public var transformState:CameraTransformState = new CameraTransformState();
	public var hasTween:Bool = false;
	public var lerpSpeed:Float = 0.04;

	public var strumLines:Array<Array<FlxSprite>> = [];

	public var notes:FlxTypedGroup<EditorNote>;
	public var unspawnNotes:Array<EditorNote>;
	public var unspawnIndex:Int = 0;
	public var curScale:Float = 0.5;
	public var lastSongPos:Float = 0.0;
	var lastBeat:Int = -1;
	public var firstFrame:Bool = true;
	public var lastWasDragging:Bool = false;
	public var loadedNotes:Array<EditorNote> = [];

	var previewCam:FlxCamera;
	var state:ModchartEditor;
	var prevFullscreen:Bool = false;
	public var targetCrosshair:FlxSprite;
	var ui_settings:Array<String>;
	var mania_size:Array<String>;
	var mania_offset:Array<String> = [];
	var mania_gap:Array<String> = [];
	var curUiSkin:String = "default";
	public var curEnemyKeyCount:Int = 4;
	public var curPlayerKeyCount:Int = 4;
	var originalScrollY:Float = 0.0;

	var currentSingOffsetX:Float = 0.0;
	var currentSingOffsetY:Float = 0.0;
	var currentSingAngle:Float = 0.0;

	// Chart-event reflection (visualization only). Tracks which character/stage
	// is currently applied so we only rebuild when an event actually changes it.
	public var curBfName:String = "";
	public var curDadName:String = "";
	public var curGfName:String = "";
	public var curStageName:String = "";
	var charCache:Map<String, game.Character> = [];
	var stageCache:Map<String, StageGroup> = [];

	public function new(parent:ModchartEditor)
	{
		this.state = parent;
		previewCam = new FlxCamera(0, 0, FlxG.width, FlxG.height, 1);
		previewCam.bgColor = 0;
	}

	public function playCharAnim(char:game.Character, anim:String)
	{
		if (char == null) return;
		if (char.animation != null && char.animation.curAnim != null && char.animation.curAnim.name.startsWith(anim)) {
			// do nothing, already playing
		} else {
			char.playAnim(anim, true);
		}
		char.holdTimer = 0;
	}

	public function danceChar(char:game.Character):Void
	{
		danceCharacter(char);
	}

	public function danceCharacter(char:game.Character, altAnim:String = ''):Void
	{
		if (char == null) return;

		if (!char.isCharacterGroup)
		{
			if (char.curAnimName().startsWith("sing"))
			{
				if (char.lastHit + (Conductor.stepCrochet * char.holdTime) < Conductor.songPosition)
					char.dance(altAnim);
			}
			else
			{
				char.dance(altAnim, true);
			}
		}
		else if (char.otherCharacters != null)
		{
			for (c in char.otherCharacters)
			{
				danceCharacter(c, altAnim);
			}
		}
	}

	public function create(?owner:ModchartEditor):Void
	{
		if (PlayState.SONG == null) return;

		FlxG.cameras.add(previewCam);

		gameplayContainer = new FlxGroup();
		gameplayContainer.cameras = [previewCam];

		stage = new StageGroup(PlayState.SONG.stage);
		stage.cameras = [previewCam];
		gameplayContainer.add(stage);

		function addCharacter(char:game.Character):Void
		{
			if (char == null) return;
			if (char.isCharacterGroup && char.otherCharacters != null)
			{
				for (c in char.otherCharacters) addCharacter(c);
			}
			if (char.frames != null)
			{
				char.cameras = [previewCam];
				gameplayContainer.add(char);
			}
		}

		gf = new Character(400, 130, PlayState.SONG.gf != null ? PlayState.SONG.gf : "gf");
		addCharacter(gf);
		gf.dance();

		dad = new Character(100, 100, PlayState.SONG.player2);
		addCharacter(dad);
		dad.dance();

		boyfriend = new Boyfriend(770, 450, PlayState.SONG.player1);
		addCharacter(boyfriend);
		boyfriend.dance();

		stage.setCharOffsets(boyfriend, gf, dad);

		// Remember the base names so chart-event reflection only swaps when needed
		curBfName = PlayState.SONG.player1;
		curDadName = PlayState.SONG.player2;
		curGfName = (PlayState.SONG.gf != null && PlayState.SONG.gf != "") ? PlayState.SONG.gf : "gf";
		curStageName = PlayState.SONG.stage;

		// Seed the caches with the base cast so we never reload the defaults
		charCache.set("bf:" + curBfName, boyfriend);
		charCache.set("dad:" + curDadName, dad);
		charCache.set("gf:" + curGfName, gf);
		stageCache.set(curStageName, stage);

		// Load UI skin configs
		curUiSkin = PlayState.SONG.ui_Skin != null ? PlayState.SONG.ui_Skin : "default";
		ui_settings = [];
		mania_size = [];
		mania_offset = [];
		mania_gap = [];
		if (Assets.exists(Paths.txt("ui skins/" + curUiSkin + "/config")))
			ui_settings = CoolUtil.coolTextFile(Paths.txt("ui skins/" + curUiSkin + "/config"));
		if (Assets.exists(Paths.txt("ui skins/" + curUiSkin + "/maniasize")))
			mania_size = CoolUtil.coolTextFile(Paths.txt("ui skins/" + curUiSkin + "/maniasize"));
		if (Assets.exists(Paths.txt("ui skins/" + curUiSkin + "/maniaoffset")))
			mania_offset = CoolUtil.coolTextFile(Paths.txt("ui skins/" + curUiSkin + "/maniaoffset"));
		if (Assets.exists(Paths.txt("ui skins/" + curUiSkin + "/maniagap")))
			mania_gap = CoolUtil.coolTextFile(Paths.txt("ui skins/" + curUiSkin + "/maniagap"));
		else
			mania_gap = CoolUtil.coolTextFile(Paths.txt("ui skins/default/maniagap"));

		// Strums on camHUD
		strumLines = [];
		curScale = state.isPreviewFullscreen ? 1.0 : 0.5;
		curPlayerKeyCount = (PlayState.SONG.playerKeyCount != null) ? PlayState.SONG.playerKeyCount : 4;
		curEnemyKeyCount = (PlayState.SONG.keyCount != null) ? PlayState.SONG.keyCount : 4;
		rebuildStrums(curEnemyKeyCount, curPlayerKeyCount);

		state.add(gameplayContainer);

		// Initialize camHUD transforms so notes/strums are visible from frame 1
		var initCurScale = state.isPreviewFullscreen ? 1.0 : 0.5;
		var initCamY = ((-720 / 4) + 32) * (-((initCurScale - 0.5) * 2) + 1);
		
		previewCam.flashSprite.scaleX = previewCam.flashSprite.scaleY = initCurScale;
		if (state.camHUD != null)
		{
			state.camHUD.flashSprite.scaleX = state.camHUD.flashSprite.scaleY = initCurScale;
			state.camHUD.y = initCamY;
		}
		
		if (state.camHUD != null)
		{
			state.camHUD.scroll.y = 0;
		}

		hud = new PreviewHUD(state.camHUD, PlayState.SONG, PlayState.storyDifficultyStr, dad, boyfriend);
		hud.visible = state.showHud;
		state.add(hud);

		// Notes
		notes = new FlxTypedGroup<EditorNote>();
		notes.cameras = [state.camHUD];
		state.add(notes);
		unspawnNotes = [];
		generateNotes();

		// Initial camera position (will be smoothed by updateCamera)
		var focusX = boyfriend.getMidpoint().x + boyfriend.cameraOffset[0];
		var focusY = boyfriend.getMidpoint().y + boyfriend.cameraOffset[1];
		previewCam.scroll.x = focusX - FlxG.width * 0.5;
		previewCam.scroll.y = focusY - 720 * 0.5;
		previewCam.zoom = stage.camZoom != 0 ? stage.camZoom : 1.0;

		// Reposition strums to align correctly from startup
		repositionStrums();
	}

	function generateNotes():Void
	{
		var song = PlayState.SONG;
		if (song == null || song.notes == null) return;

		var chartEventsForNotes = getChartEventsList();

		for (section in song.notes)
		{
			Conductor.recalculateStuff(1);

			for (songNotes in section.sectionNotes)
			{
				var daStrumTime:Float = songNotes[0] + Conductor.offset + song.chartOffset;
				var keyCount:Int = song.keyCount;
				var playerKeyCount:Int = song.playerKeyCount;
				if (chartEventsForNotes != null)
				{
					for (ev in chartEventsForNotes)
					{
						if (ev == null || ev.length < 2) continue;
						var evName = Std.string(ev[0]).toLowerCase();
						if (evName != "change keycount" && evName != "change mania" && evName != "change keys") continue;
						var et = Std.parseFloat(Std.string(ev[1]));
						if (!Math.isNaN(et) && et + Conductor.offset <= daStrumTime)
						{
							var parsed = CoolUtil.parseKeycountEvent(ev, playerKeyCount);
							keyCount = parsed.key;
							playerKeyCount = parsed.pKey;
						}
					}
				}
				var totalKeys:Int = keyCount + playerKeyCount;

				var rawNote:Int = Std.int(Math.abs(songNotes[1]));
				// noteData mod total keys (matching PlayState's first step)
				var noteDataMod:Int = rawNote % totalKeys;

				// resolveMustPress logic (PlayState line 1485-1497)
				var mustPress:Bool = section.mustHitSection;
				if (noteDataMod >= (mustPress ? playerKeyCount : keyCount))
					mustPress = !mustPress;

				// Adjust noteData to be within the correct side's range (PlayState lines 1561-1566)
				var editorNoteData:Int;
				if (section.mustHitSection)
					editorNoteData = noteDataMod >= playerKeyCount
						? (noteDataMod - playerKeyCount) % keyCount
						: noteDataMod;
				else
					editorNoteData = noteDataMod >= keyCount
						? (noteDataMod - keyCount) % playerKeyCount
						: noteDataMod;

				var arrowType:String = (songNotes.length > 4 && Std.isOfType(songNotes[4], String))
					? songNotes[4] : "default";
				if (songNotes.length > 3 && Std.string(songNotes[3]).toLowerCase() == "hurt note")
					arrowType = "hurt";

				var noteChar:Int = 0;
				var noteChars:Array<Int> = null;
				if (songNotes.length > 3 && songNotes[3] != null)
				{
					if (Std.isOfType(songNotes[3], Array))
					{
						noteChars = songNotes[3];
						noteChar = (noteChars.length > 0) ? noteChars[0] : 0;
					}
					else if (Std.isOfType(songNotes[3], Int)) noteChar = songNotes[3];
					else if (Std.isOfType(songNotes[3], Float)) noteChar = Std.int(songNotes[3]);
				}

				var localKeyCount = mustPress ? playerKeyCount : keyCount;

				var swagNote = new EditorNote(daStrumTime, editorNoteData, false, arrowType,
					mustPress, ui_settings, mania_size, localKeyCount, false, noteChar, noteChars);
				swagNote.sustainLength = songNotes[2];
				swagNote.scrollFactor.set();
				swagNote.cameras = [state.camHUD];
				unspawnNotes.push(swagNote);

				// Sustain notes
				var sustainGroup:Array<EditorNote> = [];
				var susRealEnd:Float = daStrumTime + swagNote.sustainLength;
				var susStarts:Array<Float> = TimeUtils.sustainSteps(daStrumTime, swagNote.sustainLength);
				if (susStarts.length == 0 && swagNote.sustainLength > 0)
					susStarts.push(daStrumTime);

				var isDown:Bool = Options.getData("downscroll") == true;
				var susSpace:Float = isDown ? 1 : FlxMath.roundDecimal(song.speed, 2);
				var oldNote:EditorNote = swagNote;

				for (i in 0...susStarts.length)
				{
					var isEnd:Bool = (i == susStarts.length - 1);
					var susSegStart:Float = susStarts[i];
					var susSegEnd:Float = (i < susStarts.length - 1) ? susStarts[i + 1] : TimeUtils.sustainPieceEnd(susSegStart, susRealEnd);

					var sustainNote = new EditorNote(
						susSegStart + (susSegEnd - susSegStart) / susSpace,
						editorNoteData, true, arrowType,
						mustPress, ui_settings, mania_size, localKeyCount, isEnd, noteChar, noteChars
					);

					sustainNote.sustainMs = susSegEnd - susSegStart;
					sustainNote.scrollFactor.set();
					sustainNote.speed = swagNote.speed;
					sustainNote.mustPress = mustPress;
					sustainNote.parentNote = swagNote;
					sustainNote.affectedbycolor = swagNote.affectedbycolor;
					sustainNote.colorSwap = swagNote.colorSwap;
					sustainNote.shader = swagNote.shader;
					sustainNote.customNoteColor = swagNote.customNoteColor;
					sustainNote.noteColor = swagNote.noteColor;
					sustainNote.correctionOffset = isDown ? 0 : swagNote.height / 2;
					sustainNote.cameras = [state.camHUD];

					if (oldNote.isSustainNote)
					{
						oldNote.applySustainHeight(oldNote.sustainMs, oldNote.speed);
					}

					unspawnNotes.push(sustainNote);
					sustainGroup.push(sustainNote);
					sustainNote.sustains = sustainGroup;
					oldNote = sustainNote;
				}

				swagNote.sustains = sustainGroup;
			}
		}

		targetCrosshair = new FlxSprite();
		targetCrosshair.makeGraphic(24, 24, FlxColor.TRANSPARENT, true);
		targetCrosshair.pixels.fillRect(new flash.geom.Rectangle(11, 0, 2, 24), FlxColor.RED);
		targetCrosshair.pixels.fillRect(new flash.geom.Rectangle(0, 11, 24, 2), FlxColor.RED);
		targetCrosshair.cameras = [previewCam];
		state.add(targetCrosshair);

		unspawnNotes.sort(function(a, b) {
			if (a.strumTime != b.strumTime)
				return a.strumTime < b.strumTime ? -1 : 1;
			return a.isSustainNote ? -1 : 1;
		});
		unspawnIndex = 0;
		loadedNotes = unspawnNotes.copy();
	}

	public function resetModifiers():Void
	{
		modifiers.clear();
		hudModifiers.clear();
	}

	public function resetNotes():Void
	{
		if (notes != null) {
			notes.clear();
		}
		unspawnNotes = [];
		unspawnIndex = 0;
		for (n in loadedNotes)
		{
			n.revive();
			n.wasGoodHit = false;
			n.canBeHit = false;
			n.active = true;
			n.visible = false;
			n.clipRect = null;
			n.y = -2000;
			var dur = n.isSustainNote ? (Math.isNaN(n.sustainMs) ? 0 : n.sustainMs) : n.sustainLength;
			if (n.strumTime + dur >= Conductor.songPosition - 100)
			{
				unspawnNotes.push(n);
			}
		}
		unspawnNotes.sort(function(a, b) {
			if (a.strumTime != b.strumTime)
				return a.strumTime < b.strumTime ? -1 : 1;
			return a.isSustainNote ? -1 : 1;
		});
		unspawnIndex = 0;
	}

	public function repositionStrums():Void
	{
		var strumScreenY:Float = Options.getData("downscroll") == true ? 720 - 100 : 100;
		for (line in strumLines)
			for (s in line)
			{
				s.y = strumScreenY - (s.height / 2);
				// Do not overwrite local key-count scale
			}
		if (hud != null) hud.repositionLayout();
	}

	function playAnimOnNote(parentChar:game.Character, note:EditorNote, singAnim:String, force:Bool = true):Void
	{
		parentChar.holdTimer = 0;
		parentChar.lastHit = Conductor.songPosition;

		var shouldForce = force;
		if (note.isSustainNote)
		{
			var currentAnim = parentChar.curAnimName();
			var pSuffix:String = Reflect.field(parentChar, "extraSuffix") ?? "";
			var targetAnim = singAnim + pSuffix;
			var loopAnim = singAnim + "-loop";
			if (currentAnim == singAnim || currentAnim == targetAnim || currentAnim == loopAnim)
			{
				shouldForce = false;
			}
		}

		if (!parentChar.isCharacterGroup)
		{
			parentChar.playAnim(singAnim, shouldForce);
			return;
		}

		var chars:Array<Int> = note.characters ?? [];
		var charID:Int = note.character;
		if (charID == 0)
			charID = parentChar.mainCharacterID;
		var targets:Array<Int> = (chars.length <= 1) ? [charID] : chars;

		if (chars.length > 1)
			parentChar.activeCharacterID = chars.contains(parentChar.mainCharacterID) ? parentChar.mainCharacterID : chars[0];

		for (i in targets)
		{
			if (parentChar.otherCharacters != null && i >= 0 && i < parentChar.otherCharacters.length)
			{
				var c = parentChar.otherCharacters[i];
				if (c != null)
				{
					if (chars.length <= 1) parentChar.activeCharacterID = i;
					var cAnim = c.curAnimName();
					var cSuffix:String = Reflect.field(c, "extraSuffix") ?? "";
					var cTarget = singAnim + cSuffix;
					var cLoop = singAnim + "-loop";
					var cForce = force;
					if (note.isSustainNote && (cAnim == singAnim || cAnim == cTarget || cAnim == cLoop))
					{
						cForce = false;
					}
					c.playAnim(singAnim, cForce);
					c.holdTimer = 0;
					c.lastHit = Conductor.songPosition;
				}
			}
		}
	}

	public function update(elapsed:Float):Void
	{
		// Reflect the chart's Change Character / Change Stage events at the
		// current playhead (the real PlayState is not running while editing).
		applyChartEvents();

		if (firstFrame)
		{
			firstFrame = false;
			repositionStrums();
		}

		if (stage != null) stage.update(elapsed);

		// Reset notes if song is seeked backward, but not while dragging the scrollbar (avoiding lag)
		var songPos:Float = Conductor.songPosition;
		var isDraggingScrollbar = (state.durationScrollbar != null && state.durationScrollbar.isDragging);
		if (songPos < lastSongPos && !isDraggingScrollbar)
		{
			resetNotes();
		}
		if (lastWasDragging && !isDraggingScrollbar)
		{
			resetNotes();
		}
		lastWasDragging = isDraggingScrollbar;
		lastSongPos = songPos;

		if (FlxG.sound.music != null && FlxG.sound.music.playing)
			beatHit();

		// CNE-style flashSprite scaling
		var targetScale = state.isPreviewFullscreen ? 1.0 : 0.5;
		curScale += (targetScale - curScale) * 0.15;
		if (Math.abs(targetScale - curScale) < 0.01) curScale = targetScale;
		
		previewCam.flashSprite.scaleX = previewCam.flashSprite.scaleY = curScale;
		if (state.camHUD != null)
		{
			state.camHUD.flashSprite.scaleX = state.camHUD.flashSprite.scaleY = curScale;
		}

		// CNE-style Y-offset
		var camY = ((-720 / 4) + 32) * (-((curScale - 0.5) * 2) + 1);

		var scaleMultX = getModifier("cameraScale", 1.0) * getModifier("cameraScaleX", 1.0);
		var scaleMultY = getModifier("cameraScale", 1.0) * getModifier("cameraScaleY", 1.0);
		if (scaleMultX <= 0.001) scaleMultX = 0.001;
		if (scaleMultY <= 0.001) scaleMultY = 0.001;
		var targetW = Std.int(Math.max(1, Math.round(FlxG.width * scaleMultX)));
		var targetH = Std.int(Math.max(1, Math.round(FlxG.height * scaleMultY)));

		if (previewCam.width != targetW || previewCam.height != targetH)
		{
			var prevW = previewCam.width;
			var prevH = previewCam.height;
			previewCam.setSize(targetW, targetH);
			previewCam.scroll.x += (prevW - targetW) * 0.5;
			previewCam.scroll.y += (prevH - targetH) * 0.5;
		}
		previewCam.x = ((FlxG.width - targetW) * 0.5) * curScale;
		previewCam.y = camY + ((FlxG.height - targetH) * 0.5) * curScale;

		if (state.camHUD != null)
		{
			CameraUtilities.applyCameraTransform(
				state.camHUD,
				getHudModifier,
				FlxG.width * 0.5,
				FlxG.height * 0.5,
				hudTransformState,
				elapsed, 1.0, lerpSpeed,
				false, true,
				dad, boyfriend, Conductor.songPosition / 1000.0
			);
			state.camHUD.x = (((FlxG.width - state.camHUD.width) * 0.5) + hudTransformState.lastOffsetX) * curScale;
			state.camHUD.y = camY + (((FlxG.height - state.camHUD.height) * 0.5) + hudTransformState.lastOffsetY) * curScale;
		}

		if (hud != null)
		{
			hud.visible = state.showHud;
			if (hud.visible)
				hud.updateHUD(elapsed, songPos);
		}

		// Camera follow
		updateCamera(elapsed);

		if (targetCrosshair != null)
		{
			targetCrosshair.x = previewCam.scroll.x + previewCam.width / 2 - targetCrosshair.width / 2;
			targetCrosshair.y = previewCam.scroll.y + previewCam.height / 2 - targetCrosshair.height / 2;
		}

		repositionStrums();

		// Notes
		updateNotes();
	}

	function getChartEventsList():Array<Dynamic>
	{
		var evs:Array<Dynamic> = null;
		try {
			evs = Reflect.field(PlayState, "cachedChartEvents");
			if ((evs == null || evs.length == 0)) {
				var inst = PlayState.instance;
				if (inst != null) evs = Reflect.field(inst, "baseEvents");
			}
			if ((evs == null || evs.length == 0) && PlayState.SONG != null)
				evs = Reflect.field(PlayState.SONG, "events");
		} catch (e:Dynamic) {}
		return evs;
	}

	function rebuildStrums(enemyKeyCount:Int, playerKeyCount:Int):Void
	{
		if (strumLines != null)
		{
			for (line in strumLines)
			{
				if (line == null) continue;
				for (s in line)
				{
					if (s != null)
					{
						state.remove(s, true);
						s.destroy();
					}
				}
			}
		}
		strumLines = [];

		inline function safeFloat(arr:Array<String>, idx:Int, fallback:Float = 0):Float
			return (arr != null && idx >= 0 && idx < arr.length) ? Std.parseFloat(arr[idx]) : fallback;

		var strumGameY:Float = Options.getData("downscroll") == true ? 720 - 100 : 100;
		var notesIdx:Int = (notes != null) ? state.members.indexOf(notes) : -1;

		inline function addStrum(babyArrow:FlxSprite):Void
		{
			if (notesIdx >= 0)
			{
				state.insert(notesIdx, babyArrow);
				notesIdx++;
			}
			else
				state.add(babyArrow);
		}

		// Enemy strums
		var enemyLine:Array<FlxSprite> = [];
		for (i in 0...enemyKeyCount)
		{
			var babyArrow:FlxSprite = new StrumNote(0, 0, i, curUiSkin, ui_settings, mania_size, enemyKeyCount, 0);
			babyArrow.scrollFactor.set();
			babyArrow.cameras = [state.camHUD];
			babyArrow.ID = i;
			babyArrow.x = (babyArrow.width + 2 + safeFloat(mania_gap, enemyKeyCount - 1)) * i
				+ safeFloat(mania_offset, enemyKeyCount - 1);
			babyArrow.x += 100 - ((enemyKeyCount - 4) * 16) + (enemyKeyCount >= 10 ? 30 : 0);
			babyArrow.y = strumGameY - (babyArrow.height / 2);
			addStrum(babyArrow);
			enemyLine.push(babyArrow);
		}
		strumLines.push(enemyLine);

		// Player strums
		var playerLine:Array<FlxSprite> = [];
		for (i in 0...playerKeyCount)
		{
			var babyArrow:FlxSprite = new StrumNote(0, 0, i, curUiSkin, ui_settings, mania_size, playerKeyCount, 1);
			babyArrow.scrollFactor.set();
			babyArrow.cameras = [state.camHUD];
			babyArrow.ID = i;
			babyArrow.x = (babyArrow.width + 2 + safeFloat(mania_gap, playerKeyCount - 1)) * i
				+ safeFloat(mania_offset, playerKeyCount - 1);
			babyArrow.x += 100 - ((playerKeyCount - 4) * 16) + (playerKeyCount >= 10 ? 30 : 0);
			babyArrow.x += FlxG.width / 2;
			babyArrow.y = strumGameY - (babyArrow.height / 2);
			addStrum(babyArrow);
			playerLine.push(babyArrow);
		}
		strumLines.push(playerLine);
	}

	/**
	 * Reads the song's chart events and applies the most recent
	 * "Change Character" / "Change Stage" / "Change Keycount" at the current song position to the
	 * preview. Purely visual: nothing is written back to the chart.
	 */
	var lastEventCheckPos:Float = Math.NaN;

	function applyChartEvents():Void
	{
		var t:Float = Conductor.songPosition;
		if (t == lastEventCheckPos) return;
		lastEventCheckPos = t;

		var evs:Array<Dynamic> = getChartEventsList();
		if (evs == null || evs.length == 0) return;

		var bfName:String = PlayState.SONG.player1;
		var dadName:String = PlayState.SONG.player2;
		var gfName:String = (PlayState.SONG.gf != null && PlayState.SONG.gf != "") ? PlayState.SONG.gf : "gf";
		var stName:String = PlayState.SONG.stage;
		var eKeyCount:Int = (PlayState.SONG.keyCount != null) ? PlayState.SONG.keyCount : 4;
		var pKeyCount:Int = (PlayState.SONG.playerKeyCount != null) ? PlayState.SONG.playerKeyCount : 4;

		for (ev in evs)
		{
			if (ev == null || ev.length < 2) continue;
			var et:Float = Std.parseFloat(Std.string(ev[1]));
			if (Math.isNaN(et) || et + Conductor.offset > t) continue;

			switch (Std.string(ev[0]).toLowerCase())
			{
				case "change character":
				{
					if (ev.length < 4) continue;
					var role:String = Std.string(ev[2]).toLowerCase();
					var cn:String = Std.string(ev[3]);
					if (cn == null || cn == "") continue;
					if (role == "gf" || role == "girlfriend" || role == "player3" || role == "2") gfName = cn;
					else if (role == "dad" || role == "opponent" || role == "player2" || role == "1") dadName = cn;
					else bfName = cn;
				}
				case "change stage":
				{
					if (ev.length < 3) continue;
					var sn:String = Std.string(ev[2]);
					if (sn != null && sn != "") stName = sn;
				}
				case "change keycount" | "change mania" | "change keys":
				{
					var parsed = CoolUtil.parseKeycountEvent(ev, pKeyCount);
					eKeyCount = parsed.key;
					pKeyCount = parsed.pKey;
				}
			}
		}

		var charSwap:Bool = false;
		if (gfName != curGfName) { swapRole("gf", gfName); curGfName = gfName; charSwap = true; }
		if (dadName != curDadName) { swapRole("dad", dadName); curDadName = dadName; charSwap = true; }
		if (bfName != curBfName) { swapRole("bf", bfName); curBfName = bfName; charSwap = true; }

		if (charSwap) restackCast();

		var stageSwap:Bool = false;
		if (stName != curStageName) { swapStage(stName); curStageName = stName; stageSwap = true; }

		if ((charSwap || stageSwap) && stage != null) stage.setCharOffsets(boyfriend, gf, dad);

		if (eKeyCount != curEnemyKeyCount || pKeyCount != curPlayerKeyCount)
		{
			curEnemyKeyCount = eKeyCount;
			curPlayerKeyCount = pKeyCount;
			rebuildStrums(eKeyCount, pKeyCount);
		}
	}

	/** Keeps gf/dad/bf stacked in a stable order after a live swap. */
	function restackCast():Void
	{
		removeCharFromContainer(gf);
		removeCharFromContainer(dad);
		removeCharFromContainer(boyfriend);
		addCharToContainer(gf);
		addCharToContainer(dad);
		addCharToContainer(boyfriend);
	}

	function makeCharacter(name:String, role:String):game.Character
	{
		if (role == "bf") return new Boyfriend(770, 450, name);
		return new Character(100, 100, name);
	}

	function getCachedChar(name:String, role:String):game.Character
	{
		var key = role + ":" + name;
		if (charCache.exists(key)) return charCache.get(key);
		var ch = makeCharacter(name, role);
		charCache.set(key, ch);
		return ch;
	}

	function addCharToContainer(char:game.Character):Void
	{
		if (char == null) return;
		if (char.isCharacterGroup && char.otherCharacters != null)
			for (c in char.otherCharacters) addCharToContainer(c);
		if (char.frames != null)
		{
			char.cameras = [previewCam];
			char.alpha = 1;
			gameplayContainer.add(char);
		}
	}

	function removeCharFromContainer(char:game.Character):Void
	{
		if (char == null) return;
		if (char.isCharacterGroup && char.otherCharacters != null)
			for (c in char.otherCharacters) removeCharFromContainer(c);
		if (gameplayContainer.members.indexOf(char) != -1)
			gameplayContainer.remove(char, true);
	}

	function swapRole(role:String, newName:String):Void
	{
		var old:game.Character = (role == "bf") ? boyfriend : ((role == "gf") ? gf : dad);
		var newChar:game.Character = getCachedChar(newName, role);
		if (newChar == old) return;

		if (old != null)
		{
			newChar.x = old.x - old.positioningOffset[0] + newChar.positioningOffset[0];
			newChar.y = old.y - old.positioningOffset[1] + newChar.positioningOffset[1];
			removeCharFromContainer(old);
		}

		addCharToContainer(newChar);
		newChar.dance();

		if (role == "bf") boyfriend = cast newChar;
		else if (role == "gf") gf = newChar;
		else dad = newChar;
	}

	function swapStage(newName:String):Void
	{
		if (stageCache.exists(newName))
		{
			var cached = stageCache.get(newName);
			if (cached == stage) return;
		}

		var newStage:StageGroup;
		if (stageCache.exists(newName))
		{
			newStage = stageCache.get(newName);
		}
		else
		{
			newStage = new StageGroup(newName);
			newStage.cameras = [previewCam];
			stageCache.set(newName, newStage);
		}

		if (stage != null)
			gameplayContainer.remove(stage, true);

		// Keep the stage behind the characters
		gameplayContainer.insert(0, newStage);
		stage = newStage;
	}

	function getCamTarget(char:Dynamic):Dynamic {
		var camChar:Dynamic = null;
		try { camChar = char.getCameraCharacter(); } catch(e:Dynamic) {}
		return (camChar != null) ? camChar : char;
	}

	var cameraInitialized:Bool = false;

	function updateCamera(elapsed:Float):Void
	{
		var curStepVal:Float = 0.0;
		if (state != null) {
			curStepVal = state.curStep;
		} else {
			curStepVal = atoms.TimeUtils.getBeatFromTime(Conductor.songPosition) * 4.0;
		}

		var targetPoint = CameraUtilities.getChartCameraTarget(
			boyfriend, dad, gf, stage, PlayState.SONG, curStepVal,
			getModifier("followChart", 0.0),
			getModifier("cameracenter", 1.0) >= 0.5,
			getModifier("turnDad", 0.0),
			getModifier("turnBf", 0.0)
		);
		var targetX = targetPoint.x;
		var targetY = targetPoint.y;
		targetPoint.put();

		var defaultZoom = stage != null ? stage.camZoom : 1.0;
		var snapImmediate = !cameraInitialized;
		cameraInitialized = true;
		CameraUtilities.applyCameraTransform(
			previewCam,
			function(id, def) return getModifier(id, def),
			targetX, targetY,
			transformState,
			elapsed, defaultZoom, lerpSpeed,
			false,
			snapImmediate,
			dad, boyfriend, Conductor.songPosition / 1000.0
		);
	}

	inline function copyColorSwap(target:Dynamic, source:EditorNote):Void
	{
		if (source != null && target != null && target.colorSwap != null)
		{
			var strum:StrumNote = Std.isOfType(target, StrumNote) ? cast target : null;
			var defAff:Dynamic = strum != null ? Reflect.field(strum, "defaultAffectedByColor") : null;
			var globalAffected:Bool = strum != null ? (defAff == true || strum.affectedbycolor) : (target.affectedbycolor == true);

			if (source.colorSwap != null)
			{
				target.colorSwap.saturation = source.colorSwap.saturation;
				target.colorSwap.brightness = source.colorSwap.brightness;
				target.colorSwap.rFlash = source.colorSwap.rFlash;
				target.colorSwap.gFlash = source.colorSwap.gFlash;
				target.colorSwap.bFlash = source.colorSwap.bFlash;
				target.colorSwap.aFlash = source.colorSwap.aFlash;
			}
			else
			{
				target.colorSwap.saturation = 0;
				target.colorSwap.brightness = 0;
			}

			if (globalAffected)
			{
				var col:Array<Float> = (source.customNoteColor != null) ? source.customNoteColor : (source.noteColor != null ? source.noteColor : (source.colorSwap != null ? [source.colorSwap.r, source.colorSwap.g, source.colorSwap.b] : null));
				if (col != null)
				{
					target.colorSwap.r = col[0];
					target.colorSwap.g = col[1];
					target.colorSwap.b = col[2];
				}
				if (strum != null) strum.affectedbycolor = true;
			}
			else
			{
				target.colorSwap.r = 255;
				target.colorSwap.g = 0;
				target.colorSwap.b = 0;
				if (strum != null) strum.affectedbycolor = false;
			}

			target.shader = target.colorSwap.isIdentity() ? null : target.colorSwap.shader;
		}
	}

	function updateNotes():Void
	{
		if (notes == null || unspawnNotes == null) return;

		var songPos:Float = Conductor.songPosition;

		// Spool notes from unspawnNotes to active group - Optimized O(1) index increment
		while (unspawnIndex < unspawnNotes.length && unspawnNotes[unspawnIndex].strumTime - songPos < 1500)
		{
			var note = unspawnNotes[unspawnIndex];
			unspawnIndex++;
			if (note.isSustainNote) notes.insert(0, note);
			else notes.add(note);
		}

		var enemyStrumLen = strumLines[0].length;
		var playerStrumLen = strumLines.length > 1 ? strumLines[1].length : 0;

		for (note in notes.members)
		{
			if (note == null || !note.alive) continue;

			var coolStrum:StrumNote;
			if (!note.mustPress)
				coolStrum = cast strumLines[0][Std.int(Math.abs(note.noteData)) % enemyStrumLen];
			else
				coolStrum = cast strumLines[1][Std.int(Math.abs(note.noteData)) % playerStrumLen];

			if (coolStrum == null) continue;

			note.visible = true;
			note.active = true;
			note.calculateY(coolStrum);

			// Align X to strum center (PlayState-style) - Optimized O(1)
			note.x = coolStrum.x + (coolStrum.width / 2) - (note.width / 2);

			note.calculateCanBeHit();

			// Auto-hit: mustPress determines parent character (PlayState logic)
			if (songPos >= note.strumTime && !note.wasGoodHit)
			{
				var parentChar = note.mustPress ? boyfriend : dad;
				var keyCount = note.localKeyCount > 0 ? note.localKeyCount : (note.mustPress ? curPlayerKeyCount : curEnemyKeyCount);
				var animIndex = Std.int(Math.abs(note.noteData)) % keyCount;
				var singAnim:String = NoteVariables.characterAnimations[keyCount - 1][animIndex];

				if (!note.mustPress)
					singAnim += getSectionAlt(songPos);

				playAnimOnNote(parentChar, note, singAnim);

				var strumLine = note.mustPress ? 1 : 0;
				var strumLen = note.mustPress ? playerStrumLen : enemyStrumLen;
				var spr = cast(strumLines[strumLine][Std.int(Math.abs(note.noteData)) % strumLen], StrumNote);
				if (spr != null)
				{
					spr.playAnim('confirm', true);
					spr.resetAnim = 0.2;
					copyColorSwap(spr, note);
				}

				note.wasGoodHit = true;

				if (!note.isSustainNote)
				{
					note.visible = false;
					note.kill();
					continue;
				}
			}

			if (note.isSustainNote)
			{
				if (songPos >= note.strumTime)
				{
					var strumLine = note.mustPress ? 1 : 0;
					var strumLen = note.mustPress ? playerStrumLen : enemyStrumLen;
					var spr = cast(strumLines[strumLine][Std.int(Math.abs(note.noteData)) % strumLen], StrumNote);
					if (spr != null)
					{
						spr.playAnim('confirm', true);
						spr.resetAnim = 0.15;
						copyColorSwap(spr, note);
					}
				}

				var downscroll = Options.getData("downscroll") == true;
				var targetStrumMid = coolStrum.y + (coolStrum.height / 2);
				var needsClip = downscroll ? (note.y + note.height > targetStrumMid) : (note.y < targetStrumMid);
				if (needsClip && note.frameHeight > 0 && note.frameWidth > 0)
				{
					if (note.sustainClipRect == null)
						note.sustainClipRect = new FlxRect(0, 0, note.frameWidth, note.frameHeight);
					else
						note.sustainClipRect.set(0, 0, note.frameWidth, note.frameHeight);

					if (downscroll)
					{
						note.sustainClipRect.height = (targetStrumMid - note.y) / note.scale.y;
						note.sustainClipRect.y = note.frameHeight - note.sustainClipRect.height;
					}
					else
					{
						note.sustainClipRect.y = (targetStrumMid - note.y) / note.scale.y;
						note.sustainClipRect.height -= note.sustainClipRect.y;
					}
					note.clipRect = note.sustainClipRect;

					if (note.clipRect.height <= 0)
					{
						note.visible = false;
						note.kill();
						continue;
					}
				}
				else
				{
					note.clipRect = null;
				}

				var noteDuration:Float = !Math.isNaN(note.sustainMs) && note.sustainMs > 0 ? note.sustainMs : Conductor.stepCrochet;
				if (songPos >= note.strumTime + noteDuration)
				{
					note.visible = false;
					note.kill();
					continue;
				}
			}
			else
			{
				note.clipRect = null;
				if (songPos >= note.strumTime + Conductor.safeZoneOffset)
				{
					note.visible = false;
					note.kill();
					continue;
				}
			}

			// Mirror strum visual state for all notes
			if (coolStrum != null)
			{
				note.visible = coolStrum.visible;
				if (coolStrum.alpha != 1)
					note.alpha = note.isSustainNote ? 0.6 * coolStrum.alpha : coolStrum.alpha;
				if (!note.isSustainNote)
					note.modAngle = coolStrum.angle;
				note.flipX = coolStrum.flipX;
				if (!note.isSustainNote)
					note.flipY = coolStrum.flipY;
				else
					note.flipY = Options.getData("downscroll") == true;
				note.color = coolStrum.color;
			}
		}
	}

	inline function getSectionAlt(time:Float):String
	{
		var secIndex = Std.int(atoms.TimeUtils.getBeatFromTime(time) / 4.0);
		var sec = PlayState.SONG?.notes[secIndex];
		return (sec != null && sec.altAnim) ? '-alt' : '';
	}

	public function beatHit():Void
	{
		var curBeatNow:Int = Math.floor(TimeUtils.getBeatFromTime(Conductor.songPosition));
		if (curBeatNow == lastBeat) return;
		lastBeat = curBeatNow;
		if (stage != null) stage.beatHit();
		if (hud != null && hud.visible) hud.bopIcons();
		danceCharacter(dad, getSectionAlt(Conductor.songPosition));
		danceCharacter(boyfriend);
		if (gf != null)
		{
			if (gf.otherCharacters == null) gf.dance();
			else for (c in gf.otherCharacters) if (c != null) c.dance();
		}
	}
	public function destroy():Void
	{
		if (gameplayContainer != null) gameplayContainer.destroy();
		if (hud != null) hud.destroy();
		if (notes != null) { notes.clear(); notes.destroy(); }
		if (unspawnNotes != null) { unspawnNotes = null; }
		if (loadedNotes != null) { for (n in loadedNotes) n.destroy(); loadedNotes = null; }
	}
}

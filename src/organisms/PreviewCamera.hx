package organisms;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.math.FlxPoint;
import flixel.math.FlxMath;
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
import utilities.NoteVariables;
import Paths;
import pages.ModchartEditor;
import states.PlayState;
import templates.EditorLayout;
import utilities.Options;
import utilities.CoolUtil;
import openfl.Assets;
import camera.utilities.DummyPlayState;
import modding.scripts.Script;
#if LUA_ALLOWED
import modding.scripts.languages.LuaScript;
#end
#if HSCRIPT_ALLOWED
import modding.scripts.languages.HScript;
#end
#if sys
import sys.FileSystem;
#end

class PreviewCamera
{
	public var scripts:Map<String, Script> = new Map();
	public var enableFullLua:Bool = false;

	public var gameplayContainer:FlxGroup;
	public var stage:StageGroup;
	public var curStageName:String = "";
	public var dad:Character;
	public var boyfriend:Boyfriend;
	public var gf:Character;

	public var modZoom:Float = 1.0;
	public var modAngle:Float = 0.0;
	public var modPosX:Float = 0.0;
	public var modPosY:Float = 0.0;


	public var trackDad:Bool = false;
	public var trackBf:Bool = false;
	public var turnDad:Float = 0.0;
	public var turnBf:Float = 0.0;
	public var cameraFly:Float = 0.0;
	public var modBump:Float = 0.0;
	public var modBumpX:Float = 0.0;
	public var modBumpY:Float = 0.0;
	public var modBumpAngle:Float = 0.0;
	var lastBumpValue:Float = 0.0;
	var lastBumpXValue:Float = 0.0;
	var lastBumpYValue:Float = 0.0;
	var lastBumpAngleValue:Float = 0.0;
	var lastOffsetX:Float = 0;
	var lastOffsetY:Float = 0;
	var lastExtraZoom:Float = 0;
	var lastExtraAngle:Float = 0;

	public var hasTween:Bool = false;
	public var lerpSpeed:Float = 0.04;

	public var strumLines:Array<Array<FlxSprite>> = [];

	public var notes:FlxTypedGroup<EditorNote>;
	public var unspawnNotes:Array<EditorNote>;
	public var centerCamera:Bool = true;
	public var curScale:Float = 0.5;
	public var lastSongPos:Float = 0.0;
	public var firstFrame:Bool = true;
	public var lastWasDragging:Bool = false;
	public var loadedNotes:Array<EditorNote> = [];

	var previewCam:FlxCamera;
	var state:ModchartEditor;
	var prevFullscreen:Bool = false;
	public var targetCrosshair:FlxSprite;
	var ui_settings:Array<String>;
	var mania_size:Array<String>;
	var originalScrollY:Float = 0.0;

	var currentSingOffsetX:Float = 0.0;
	var currentSingOffsetY:Float = 0.0;

	public var chartEvents:Array<Array<Dynamic>> = [];
	var lastEventIndex:Int = 0;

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

	public function danceChar(char:game.Character)
	{
		if (char == null) return;
		char.dance();
	}

	public function create(?owner:ModchartEditor):Void
	{
		if (PlayState.SONG == null) return;

		FlxG.cameras.add(previewCam);

		gameplayContainer = new FlxGroup();
		gameplayContainer.cameras = [previewCam];

		curStageName = PlayState.SONG.stage;
		stage = new StageGroup(curStageName);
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

		dad = new Character(100, 100, PlayState.SONG.player2);
		addCharacter(dad);

		boyfriend = new Boyfriend(770, 450, PlayState.SONG.player1);
		addCharacter(boyfriend);

		stage.setCharOffsets(boyfriend, gf, dad);

		// Load UI skin configs
		var uiSkin:String = PlayState.SONG.ui_Skin != null ? PlayState.SONG.ui_Skin : "default";
		ui_settings = [];
		mania_size = [];
		var mania_offset:Array<String> = [];
		var mania_gap:Array<String> = [];
		if (Assets.exists(Paths.txt("ui skins/" + uiSkin + "/config")))
			ui_settings = CoolUtil.coolTextFile(Paths.txt("ui skins/" + uiSkin + "/config"));
		if (Assets.exists(Paths.txt("ui skins/" + uiSkin + "/maniasize")))
			mania_size = CoolUtil.coolTextFile(Paths.txt("ui skins/" + uiSkin + "/maniasize"));
		if (Assets.exists(Paths.txt("ui skins/" + uiSkin + "/maniaoffset")))
			mania_offset = CoolUtil.coolTextFile(Paths.txt("ui skins/" + uiSkin + "/maniaoffset"));
		if (Assets.exists(Paths.txt("ui skins/" + uiSkin + "/maniagap")))
			mania_gap = CoolUtil.coolTextFile(Paths.txt("ui skins/" + uiSkin + "/maniagap"));
		else
			mania_gap = CoolUtil.coolTextFile(Paths.txt("ui skins/default/maniagap"));

		function safeFloat(arr:Array<String>, idx:Int, fallback:Float = 0):Float
			return (arr != null && idx >= 0 && idx < arr.length) ? Std.parseFloat(arr[idx]) : fallback;

		// Strums on camHUD
		strumLines = [];
		curScale = state.isPreviewFullscreen ? 1.0 : 0.5;
		var camY = ((-720 / 4) + 32) * (-((curScale - 0.5) * 2) + 1);
		var strumScreenY:Float = Options.getData("downscroll") == true ? 720 - 100 : 100;
		var strumGameY:Float = (strumScreenY - camY) / curScale;
		var playerKeyCount:Int = (PlayState.SONG.playerKeyCount != null) ? PlayState.SONG.playerKeyCount : 4;
		var enemyKeyCount:Int = (PlayState.SONG.keyCount != null) ? PlayState.SONG.keyCount : 4;

		// Enemy strums
		var enemyLine:Array<FlxSprite> = [];
		for (i in 0...enemyKeyCount)
		{
			var babyArrow:FlxSprite = new StrumNote(0, 0, i, uiSkin, ui_settings, mania_size, enemyKeyCount, 0);
			babyArrow.scrollFactor.set();
			babyArrow.cameras = [state.camHUD];
			babyArrow.ID = i;
			babyArrow.x = (babyArrow.width + 2 + safeFloat(mania_gap, enemyKeyCount - 1)) * i
				+ safeFloat(mania_offset, enemyKeyCount - 1);
			babyArrow.x += 100 - ((enemyKeyCount - 4) * 16) + (enemyKeyCount >= 10 ? 30 : 0);
			babyArrow.y = strumGameY - (babyArrow.height / 2);
			state.add(babyArrow);
			enemyLine.push(babyArrow);
		}
		strumLines.push(enemyLine);

		// Player strums
		var playerLine:Array<FlxSprite> = [];
		for (i in 0...playerKeyCount)
		{
			var babyArrow:FlxSprite = new StrumNote(0, 0, i, uiSkin, ui_settings, mania_size, playerKeyCount, 1);
			babyArrow.scrollFactor.set();
			babyArrow.cameras = [state.camHUD];
			babyArrow.ID = i;
			babyArrow.x = (babyArrow.width + 2 + safeFloat(mania_gap, playerKeyCount - 1)) * i
				+ safeFloat(mania_offset, playerKeyCount - 1);
			babyArrow.x += 100 - ((playerKeyCount - 4) * 16) + (playerKeyCount >= 10 ? 30 : 0);
			babyArrow.x += FlxG.width / 2;
			babyArrow.y = strumGameY - (babyArrow.height / 2);
			state.add(babyArrow);
			playerLine.push(babyArrow);
		}
		strumLines.push(playerLine);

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
		
		var initStrumScreenY:Float = Options.getData("downscroll") == true ? 720 - 100 : 100;
		var initStrumGameY:Float = (initStrumScreenY - initCamY) / initCurScale;
		if (state.camHUD != null)
		{
			state.camHUD.scroll.y = initStrumGameY - initStrumScreenY;
		}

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

		// Load Lua/HScript scripts
		reloadScripts();

		// Reposition strums to align correctly from startup
		repositionStrums();

		generateEvents();
	}

	function generateEvents():Void {
		chartEvents = [];
		lastEventIndex = 0;
		var currentSong = PlayState.SONG;
		var diff = PlayState.storyDifficultyStr;
		if (diff != null) diff = diff.toLowerCase();
		else diff = "normal";

		if (currentSong != null) {
			if (currentSong.events != null && currentSong.events.length > 0) {
				for (e in currentSong.events) chartEvents.push(e);
			}

			var songEventPath = Paths.songEvents(currentSong.song.toLowerCase(), diff);
			if (openfl.utils.Assets.exists(songEventPath)) {
				var rawText = openfl.utils.Assets.getText(songEventPath);
				var parsedJson:Dynamic = haxe.Json.parse(rawText);
				
				var parsedSong = game.SongLoader.parseLegacy(parsedJson, currentSong.song);
				if (parsedSong != null && parsedSong.events != null) {
					for (e in parsedSong.events) chartEvents.push(e);
				}
			}
		}
		
		chartEvents.sort(function(a, b) {
			var t1:Float = a[1];
			var t2:Float = b[1];
			if (t1 < t2) return -1;
			if (t1 > t2) return 1;
			return 0;
		});
	}

	function generateNotes():Void
	{
		var song = PlayState.SONG;
		if (song == null || song.notes == null) return;

		for (section in song.notes)
		{
			Conductor.recalculateStuff(1);

			for (songNotes in section.sectionNotes)
			{
				var daStrumTime:Float = songNotes[0] + Conductor.offset + song.chartOffset;
				var keyCount:Int = song.keyCount;
				var playerKeyCount:Int = song.playerKeyCount;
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
				var sustainSteps:Int = Math.floor(swagNote.sustainLength / Std.int(Conductor.stepCrochet));
				for (i in 0...sustainSteps)
				{
					var isEnd:Bool = (i == sustainSteps - 1);
					var sustainNote = new EditorNote(
						daStrumTime + Conductor.stepCrochet * i
						+ (Conductor.stepCrochet / FlxMath.roundDecimal(song.speed, 2)),
						editorNoteData, true, arrowType,
						mustPress, ui_settings, mania_size, localKeyCount, isEnd, noteChar, noteChars
					);
					sustainNote.scrollFactor.set();
					sustainNote.speed = swagNote.speed;
					sustainNote.cameras = [state.camHUD];
					unspawnNotes.push(sustainNote);
				}
			}
		}

		targetCrosshair = new FlxSprite();
		targetCrosshair.makeGraphic(24, 24, FlxColor.TRANSPARENT, true);
		targetCrosshair.pixels.fillRect(new flash.geom.Rectangle(11, 0, 2, 24), FlxColor.RED);
		targetCrosshair.pixels.fillRect(new flash.geom.Rectangle(0, 11, 24, 2), FlxColor.RED);
		targetCrosshair.cameras = [previewCam];
		state.add(targetCrosshair);

		unspawnNotes.sort(function(a, b) return FlxSort.byValues(FlxSort.ASCENDING, a.strumTime, b.strumTime));
		loadedNotes = unspawnNotes.copy();
	}

	public function resetModifiers():Void
	{
		modZoom = 1.0;
		modAngle = 0.0;
		modPosX = 0.0;
		modPosY = 0.0;
		modPosY = 0.0;
		trackDad = false;
		trackBf = false;
		turnDad = 0.0;
		turnBf = 0.0;
		cameraFly = 0.0;
	}

	public function resetNotes():Void
	{
		if (notes != null) {
			notes.clear();
		}
		unspawnNotes = [];
		for (n in loadedNotes)
		{
			n.revive();
			n.wasGoodHit = false;
			n.canBeHit = false;
			n.active = true;
			n.visible = false;
			n.y = -2000;
			if (n.strumTime + n.sustainLength >= Conductor.songPosition - 100)
			{
				unspawnNotes.push(n);
			}
		}
		unspawnNotes.sort(function(a, b) return flixel.util.FlxSort.byValues(flixel.util.FlxSort.ASCENDING, a.strumTime, b.strumTime));

		resetCharactersAndEvents();
	}

	public function triggerEvent(eventName:String, value1:String, value2:String):Void {
		var eventStr = eventName.toLowerCase().trim();
		switch(eventStr) {
			case "change character":
				var charType = value1.toLowerCase().trim();
				var charName = value2.trim();
				
				var isDad = false;
				var isBf = false;
				var isGf = false;
				
				switch (charType) {
					case "dad" | "opponent" | "player2" | "1":
						isDad = true;
					case "gf" | "girlfriend" | "player3" | "2":
						isGf = true;
					default:
						isBf = true;
				}
				
				if (isDad && dad.curCharacter != charName) {
					var oldDad = dad;
					dad = new Character(oldDad.x, oldDad.y, charName);
					dad.cameras = [previewCam];
					gameplayContainer.insert(gameplayContainer.members.indexOf(oldDad), dad);
					gameplayContainer.remove(oldDad, true);
					oldDad.destroy();
				} else if (isBf && boyfriend.curCharacter != charName) {
					var oldBf = boyfriend;
					boyfriend = new Boyfriend(oldBf.x, oldBf.y, charName);
					boyfriend.cameras = [previewCam];
					gameplayContainer.insert(gameplayContainer.members.indexOf(oldBf), boyfriend);
					gameplayContainer.remove(oldBf, true);
					oldBf.destroy();
				} else if (isGf && gf.curCharacter != charName) {
					var oldGf = gf;
					gf = new Character(oldGf.x, oldGf.y, charName);
					gf.cameras = [previewCam];
					gameplayContainer.insert(gameplayContainer.members.indexOf(oldGf), gf);
					gameplayContainer.remove(oldGf, true);
					oldGf.destroy();
				}
				stage.setCharOffsets(boyfriend, gf, dad);
			
			case "change stage":
				var stageName = value1.trim();
				if (stageName != curStageName) {
					curStageName = stageName;
					var oldStage = stage;
					stage = new StageGroup(stageName);
					stage.cameras = [previewCam];
					gameplayContainer.insert(gameplayContainer.members.indexOf(oldStage), stage);
					gameplayContainer.remove(oldStage, true);
					oldStage.destroy();
					stage.setCharOffsets(boyfriend, gf, dad);
				}
		}
	}

	public function resetCharactersAndEvents():Void {
		var baseGf = PlayState.SONG.gf != null ? PlayState.SONG.gf : "gf";
		var baseDad = PlayState.SONG.player2 != null ? PlayState.SONG.player2 : "dad";
		var baseBf = PlayState.SONG.player1 != null ? PlayState.SONG.player1 : "bf";
		var baseStage = PlayState.SONG.stage != null ? PlayState.SONG.stage : "stage";
		
		triggerEvent("change stage", baseStage, "");
		triggerEvent("change character", "gf", baseGf);
		triggerEvent("change character", "dad", baseDad);
		triggerEvent("change character", "bf", baseBf);
		
		lastEventIndex = 0;
		while(lastEventIndex < chartEvents.length && chartEvents[lastEventIndex][1] <= Conductor.songPosition) {
			var event = chartEvents[lastEventIndex];
			triggerEvent(Std.string(event[0]), Std.string(event[2]), Std.string(event[3]));
			lastEventIndex++;
		}
	}

	public function repositionStrums():Void
	{
		var camY = ((-720 / 4) + 32) * (-((curScale - 0.5) * 2) + 1);
		var strumScreenY:Float = Options.getData("downscroll") == true ? 720 - 100 : 100;
		var centerY = 720 / 2;
		var strumGameY:Float = centerY + (strumScreenY - camY - centerY) / curScale;
		for (line in strumLines)
			for (s in line)
			{
				s.y = strumGameY - (s.height / 2);
				// Do not overwrite local key-count scale
			}
	}

	function playAnimOnNote(parentChar:game.Character, note:EditorNote, singAnim:String, force:Bool = true):Void
	{
		if (!parentChar.isCharacterGroup)
		{
			parentChar.playAnim(singAnim, force);
			return;
		}

		var chars:Array<Int> = note.characters;
		var charID:Int = note.character;

		if (chars == null || chars.length <= 1)
		{
			if (parentChar.otherCharacters != null && charID < parentChar.otherCharacters.length)
			{
				var c = parentChar.otherCharacters[charID];
				if (c != null)
				{
					parentChar.activeCharacterID = charID;
					c.playAnim(singAnim, force);
				}
			}
		}
		else
		{
			for (i in chars)
			{
				if (parentChar.otherCharacters != null && i < parentChar.otherCharacters.length)
				{
					var c = parentChar.otherCharacters[i];
					if (c != null)
					{
						parentChar.activeCharacterID = i;
						c.playAnim(singAnim, force);
					}
				}
			}
		}
	}

	public function reloadScripts():Void
	{
		for (script in scripts)
		{
			if (script != null) script.destroy();
		}
		scripts.clear();

		var dummy = new DummyPlayState(this);
		states.PlayState.boyfriend = this.boyfriend;
		states.PlayState.dad = this.dad;
		states.PlayState.gf = this.gf;

		Reflect.setProperty(dummy, "camHUD", state.camHUD);
		Reflect.setProperty(dummy, "camGame", this.previewCam);
		Reflect.setProperty(dummy, "camOther", state.camOther);
		Reflect.setProperty(dummy, "strumLine", new flixel.FlxSprite(0, 50));
		
		Reflect.setProperty(dummy, "scripts", this.scripts);

		PlayState.instance = dummy;

		var curSong = PlayState.SONG != null ? PlayState.SONG.song : "";
		var foldersToCheck:Array<String> = [
			'assets/data/scripts/global/',
			'assets/data/scripts/local/',
			'assets/data/song data/${curSong.toLowerCase()}/'
		];
		#if MODDING_ALLOWED
		foldersToCheck.push('mods/${Options.getData("curMod")}/data/scripts/local/');
		foldersToCheck.push('mods/${Options.getData("curMod")}/data/song data/${curSong.toLowerCase()}/');
		var modHandler = Type.resolveClass("utilities.ModList");
		if (modHandler != null) {
			var activeMods = Reflect.callMethod(modHandler, Reflect.field(modHandler, "getActiveMods"), [null]);
			if (activeMods != null) {
				for (mod in (activeMods:Array<String>)) {
					if (sys.FileSystem.exists('mods/$mod/data/scripts/global/')) {
						foldersToCheck.push('mods/$mod/data/scripts/global/');
					}
				}
			}
		}
		#end

		for (folder in foldersToCheck)
		{
			if (sys.FileSystem.exists(folder))
			{
				for (file in sys.FileSystem.readDirectory(folder))
				{
					if (file.endsWith('.hx'))
					{
						#if HSCRIPT_ALLOWED
						scripts.set('$folder$file', new HScript('$folder$file'));
						#end
					}
					else if (file.endsWith('.lua'))
					{
						#if LUA_ALLOWED
						scripts.set('$folder$file', new LuaScript('$folder$file'));
						#end
					}
				}
			}
		}

		for (script in scripts)
		{
			#if LUA_ALLOWED
			if (Std.isOfType(script, LuaScript))
				script.setup();
			#end
		}

		callOnScripts('onCreate');
		callOnScripts('onCreatePost');
	}

	public function callOnScripts(funcName:String, ?args:Array<Dynamic>):Void
	{
		for (script in scripts)
		{
			script.call(funcName, args);
		}
	}

	public function update(elapsed:Float):Void
	{
		callOnScripts('onUpdate', [elapsed]);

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
		previewCam.y = camY;
		if (state.camHUD != null)
		{
			state.camHUD.y = camY;
			var strumScreenY:Float = Options.getData("downscroll") == true ? 720 - 100 : 100;
			var centerY = 720 / 2;
			var strumGameY:Float = centerY + (strumScreenY - camY - centerY) / curScale;
			state.camHUD.scroll.y = strumGameY - strumScreenY;
		}

		// Camera follow
		updateCamera(elapsed);

		if (targetCrosshair != null)
		{
			targetCrosshair.x = previewCam.scroll.x + previewCam.width / 2 - targetCrosshair.width / 2;
			targetCrosshair.y = previewCam.scroll.y + previewCam.height / 2 - targetCrosshair.height / 2;
		}

		repositionStrums();

		// Execute events
		while (lastEventIndex < chartEvents.length && chartEvents[lastEventIndex][1] <= songPos) {
			var event = chartEvents[lastEventIndex];
			triggerEvent(Std.string(event[0]), Std.string(event[2]), Std.string(event[3]));
			lastEventIndex++;
		}

		// Notes
		updateNotes();

		callOnScripts('onUpdatePost', [elapsed]);
	}

	public function stepHit():Void
	{
		callOnScripts('onStepHit');
	}

	function getCamTarget(char:Dynamic):Dynamic {
		var camChar:Dynamic = null;
		try { camChar = char.getCameraCharacter(); } catch(e:Dynamic) {}
		return (camChar != null) ? camChar : char;
	}

	function updateCamera(elapsed:Float):Void
	{
		var targetX:Float, targetY:Float;

		var dadTarget = getCamTarget(dad);
		var bfTarget = getCamTarget(boyfriend);

		var dadMid = dadTarget.getMidpoint();
		var bfMid = bfTarget.getMidpoint();

		var dadTargetX = dadMid.x + 150 + dadTarget.cameraOffset[0] + stage.p2_Cam_Offset.x;
		var dadTargetY = dadMid.y - 100 + dadTarget.cameraOffset[1] + stage.p2_Cam_Offset.y;

		var bfTargetX = bfMid.x - 100 + stage.p1_Cam_Offset.x + bfTarget.cameraOffset[0];
		var bfTargetY = bfMid.y - 100 + stage.p1_Cam_Offset.y + bfTarget.cameraOffset[1];

		var centerTargetX = (dadTargetX + bfTargetX) * 0.5;
		var centerTargetY = (dadTargetY + bfTargetY) * 0.5;

		if (turnDad > 0.5) {
			targetX = dadTargetX;
			targetY = dadTargetY;
		} else if (turnBf > 0.5) {
			targetX = bfTargetX;
			targetY = bfTargetY;
		} else if (centerCamera) {
			targetX = centerTargetX;
			targetY = centerTargetY;
		} else {
			targetX = bfTargetX;
			targetY = bfTargetY;
		}

		var targetSingOffsetX = 0.0;
		var targetSingOffsetY = 0.0;
		var singOffset = 50.0;
		function applyTracking(char:Dynamic):Void
		{
			var trackChar = getCamTarget(char);
			var animName = '';
			try { animName = trackChar.curAnimName().toLowerCase(); } catch(e:Dynamic) {
				try { animName = trackChar.animation.curAnim.name.toLowerCase(); } catch(e2:Dynamic) {}
			}
			if (animName.indexOf('singleft') != -1) targetSingOffsetX -= singOffset;
			else if (animName.indexOf('singright') != -1) targetSingOffsetX += singOffset;
			else if (animName.indexOf('singup') != -1) targetSingOffsetY -= singOffset;
			else if (animName.indexOf('singdown') != -1) targetSingOffsetY += singOffset;
		}
		if (trackDad) {
			applyTracking(dad);
		}
		if (trackBf) {
			applyTracking(boyfriend);
		}

		if (cameraFly > 0) {
			var time = Conductor.songPosition / 1000.0;
			targetX += Math.sin(time * 2) * 50 * cameraFly;
			targetY += Math.sin(time * 4) * 25 * cameraFly;
		}

		var singLerpVal = 0.15 * (FlxG.elapsed / (1 / 60));
		if (singLerpVal > 1) singLerpVal = 1;
		currentSingOffsetX = FlxMath.lerp(currentSingOffsetX, targetSingOffsetX, singLerpVal);
		currentSingOffsetY = FlxMath.lerp(currentSingOffsetY, targetSingOffsetY, singLerpVal);
		
		var desiredScrollX = (targetX - 1280 * 0.5) + currentSingOffsetX;
		var finalTargetY = (targetY - 720 * 0.5) + currentSingOffsetY;

		// Recover base scroll
		var baseScrollX = previewCam.scroll.x - lastOffsetX;
		var baseScrollY = previewCam.scroll.y - lastOffsetY;

		var lerpVal:Float = lerpSpeed * FlxG.elapsed * 60;
		if (lerpVal > 1) lerpVal = 1;
		
		var currentOffsetX = modPosX + modBumpX;
		var currentOffsetY = modPosY + modBumpY;

		previewCam.scroll.x = FlxMath.lerp(baseScrollX, desiredScrollX, lerpVal) + currentOffsetX;
		previewCam.scroll.y = FlxMath.lerp(baseScrollY, finalTargetY, lerpVal) + currentOffsetY;
		
		lastOffsetX = currentOffsetX;
		lastOffsetY = currentOffsetY;

		var defaultZoom = stage != null ? stage.camZoom : 1.0;
		var targetZoomBase = defaultZoom;
		var currentExtraZoom = (modZoom - 1.0) * defaultZoom + modBump;
		var baseZoom = previewCam.zoom - lastExtraZoom;
		
		previewCam.zoom = FlxMath.lerp(baseZoom, targetZoomBase, (FlxG.elapsed * 3) * lerpSpeed) + currentExtraZoom;
		lastExtraZoom = currentExtraZoom;

		var currentExtraAngle = modAngle + modBumpAngle;
		var baseAngle = previewCam.angle - lastExtraAngle;
		
		previewCam.angle = FlxMath.lerp(baseAngle, 0, (FlxG.elapsed * 3) * lerpSpeed) + currentExtraAngle;
		lastExtraAngle = currentExtraAngle;

		dadMid.put();
		bfMid.put();
		
		var chars = [dad, boyfriend, gf];
		for (char in chars) {
			if (char != null && char.animation.curAnim != null && char.animation.curAnim.name.startsWith('sing')) {
				char.holdTimer += FlxG.elapsed;
				if (char.holdTimer >= Conductor.stepCrochet * 0.004) {
					char.dance();
					char.holdTimer = 0;
				}
			}
		}
	}

	function updateNotes():Void
	{
		if (notes == null || unspawnNotes == null) return;

		var songPos:Float = Conductor.songPosition;

		// Spool notes from unspawnNotes to active group
		while (unspawnNotes.length > 0 && unspawnNotes[0].strumTime - songPos < 1500)
		{
			var note = unspawnNotes.shift();
			if (note.isSustainNote) notes.insert(0, note);
			else notes.add(note);
		}

		notes.forEachAlive(function(note:EditorNote)
		{
			var enemyStrumLen = strumLines[0].length;
			var playerStrumLen = strumLines.length > 1 ? strumLines[1].length : 0;

			var coolStrum:StrumNote;
			if (!note.mustPress)
				coolStrum = cast strumLines[0][Std.int(Math.abs(note.noteData)) % enemyStrumLen];
			else
				coolStrum = cast strumLines[1][Std.int(Math.abs(note.noteData)) % playerStrumLen];

			if (coolStrum == null) return;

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
				var keyCount = note.mustPress
					? ((PlayState.SONG.playerKeyCount != null) ? PlayState.SONG.playerKeyCount : 4)
					: ((PlayState.SONG.keyCount != null) ? PlayState.SONG.keyCount : 4);
				var animIndex = Std.int(Math.abs(note.noteData)) % keyCount;
				var singAnim:String = NoteVariables.characterAnimations[keyCount - 1][animIndex];

				playAnimOnNote(parentChar, note, singAnim);

				var strumLine = note.mustPress ? 1 : 0;
				var strumLen = note.mustPress ? playerStrumLen : enemyStrumLen;
				var spr = cast(strumLines[strumLine][Std.int(Math.abs(note.noteData)) % strumLen], StrumNote);
				if (spr != null)
				{
					spr.playAnim('confirm', true);
					spr.resetAnim = 0.2;
				}

				note.wasGoodHit = true;
			}

			if (note.isSustainNote && songPos >= note.strumTime)
			{
				var downscroll = Options.getData("downscroll") == true;
				var clipHeight = note.frameHeight * (1 - ((songPos - note.strumTime) / Conductor.stepCrochet));
				if (clipHeight > 0 && note.frameHeight > 0 && note.frameWidth > 0)
				{
					if (note.clipRect == null)
						note.clipRect = new flixel.math.FlxRect(0, 0, note.frameWidth, clipHeight);
					if (downscroll)
						note.clipRect.set(0, note.frameHeight - clipHeight, note.frameWidth, clipHeight);
					else
						note.clipRect.set(0, 0, note.frameWidth, clipHeight);
				}
				else
				{
					note.kill();
					return;
				}
			}
			else
			{
				var killTime = note.strumTime + (note.isSustainNote ? Conductor.stepCrochet : 0);
				if (songPos >= killTime)
				{
					note.kill();
					return;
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
		});
	}

	public function beatHit():Void
	{
		callOnScripts('onBeatHit');
		if (stage != null) stage.beatHit();
		danceChar(dad);
		danceChar(boyfriend);
		danceChar(gf);
	}
	public function destroy():Void
	{
		if (gameplayContainer != null) gameplayContainer.destroy();
		if (notes != null) { notes.clear(); notes.destroy(); }
		if (unspawnNotes != null) { unspawnNotes = null; }
		if (loadedNotes != null) { for (n in loadedNotes) n.destroy(); loadedNotes = null; }
	}
}

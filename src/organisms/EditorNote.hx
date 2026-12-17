package organisms;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.math.FlxMath;
import flixel.math.FlxRect;
import game.Conductor;
import game.StrumNote;
import utilities.NoteVariables;
import utilities.Options;
import utilities.CoolUtil;
import shaders.ColorSwap;
import shaders.NoteColors;
import Paths;
import states.PlayState;
import openfl.Assets;
import atoms.TimeUtils;
using StringTools;

class EditorNote extends FlxSprite
{
	public static final SCALE_MULT:Float = 1.474;

	public var strumTime:Float = 0;
	public var mustPress:Bool = false;
	public var noteData:Int = 0;
	public var canBeHit:Bool = false;
	public var wasGoodHit:Bool = false;
	public var isSustainNote:Bool = false;
	public var sustainLength:Float = 0;
	public var sustainMs:Float = Math.NaN;
	public var correctionOffset:Float = 0;
	public var sustainClipRect:FlxRect;
	public var parentNote:EditorNote;
	public var sustains:Array<EditorNote> = [];
	public var speed:Float = 1;
	public var modAngle:Float = 0;
	public var isHoldEnd:Bool = false;
	public var character:Int = 0;
	public var characters:Array<Int> = [];

	// ColorSwap and affectedbycolor support
	public var colorSwap:ColorSwap;
	public var affectedbycolor:Bool = false;
	public var customNoteColor:Array<Float> = null;
	public var noteColor:Array<Float> = null;
	public var arrow_Type:String = "default";

	public static var customNoteDominantColorCache:Map<String, Array<Float>> = new Map();
	public static var arrowConfigCache:Map<String, Array<String>> = new Map();
	public static var framesCache:Map<String, FlxAtlasFrames> = new Map();

	var ui_settings:Array<String>;
	var mania_size:Array<String>;
	public var localKeyCount:Int;

	public function new(strumTime:Float, noteData:Int, ?sustainNote:Bool = false, ?arrowType:String = "default",
			?mustPress:Bool = false, ?ui_settings:Array<String>, ?mania_size:Array<String>, ?keyCount:Int,
			?isHoldEnd:Bool = false, ?character:Int = 0, ?characters:Array<Int> = null)
	{
		super();

		this.strumTime = strumTime;
		this.noteData = noteData;
		this.isSustainNote = sustainNote;
		this.mustPress = mustPress;
		this.ui_settings = ui_settings;
		this.mania_size = mania_size;
		this.localKeyCount = keyCount;
		this.isHoldEnd = isHoldEnd;
		this.character = character;
		this.characters = (characters != null) ? characters : [];
		this.arrow_Type = (arrowType != null && arrowType != "") ? arrowType : "default";

		var song = PlayState.SONG;
		var uiSkin:String = song != null ? (song.ui_Skin != null ? song.ui_Skin : "default") : "default";
		speed = song != null ? song.speed : 1;

		x += 100;
		y = -2000;

		// Load spritesheet
		frames = loadFrames(this.arrow_Type, uiSkin);

		var animationName:String = NoteVariables.animationDirections[localKeyCount - 1][noteData];
		animation.addByPrefix("default", '${animationName}0', 24);
		animation.addByPrefix("hold", '${animationName} hold0', 24);
		animation.addByPrefix("holdend", '${animationName} hold end0', 24);

		var uiScale = Std.parseFloat(ui_settings[0]);
		var uiMult = Std.parseFloat(ui_settings[2]);
		var lmaoStuff:Float = uiScale * (uiMult - Std.parseFloat(mania_size[localKeyCount - 1]));

		scale.set(lmaoStuff, lmaoStuff);

		if (isSustainNote)
		{
			alpha = 0.6;
			if (Options.getData("downscroll") == true)
			{
				flipY = true;
			}
		}

		antialiasing = ui_settings[3] == "true" && Options.getData("antialiasing");

		x += swagWidth * noteData;
		
		if (isSustainNote)
		{
			if (isHoldEnd)
				animation.play("holdend");
			else
				animation.play("hold");
		}
		else
		{
			animation.play("default");
		}

		updateHitbox();
		centerOffsets();

		// Apply ColorSwap, offsets, and affectedbycolor matching PlayState logic
		var arrowConfig = loadArrowConfig(this.arrow_Type, uiSkin);
		var finalYOffset:Float = getConfigFloat(arrowConfig, 0, 0.0);
		offset.y += finalYOffset * lmaoStuff;

		if (!isSustainNote && arrowConfig != null && arrowConfig.length > 5 && arrowConfig[5] != null && arrowConfig[5].trim().toLowerCase() == "true")
			affectedbycolor = true;

		if (!isSustainNote && Options.getData("forceSkinShader_" + uiSkin) == true)
			affectedbycolor = true;

		var noteSaturation:Float = getConfigFloat(arrowConfig, 6, 0.0);
		var noteBrightness:Float = getConfigFloat(arrowConfig, 7, 0.0);

		applyNoteColor(animationName, noteSaturation, noteBrightness, uiSkin);
	}

	static inline function getConfigFloat(arr:Array<String>, idx:Int, def:Float = 0.0):Float
	{
		if (arr == null || arr.length <= idx || arr[idx] == null) return def;
		var v = Std.parseFloat(arr[idx].trim());
		return Math.isNaN(v) ? def : v;
	}

	public function applyNoteColor(animName:String, noteSaturation:Float = 0.0, noteBrightness:Float = 0.0, uiSkin:String = "default"):Void
	{
		var customCol:Array<Float> = null;
		if (arrow_Type != null && arrow_Type != "" && arrow_Type != "default") {
			customCol = getCustomNoteColor(animName, uiSkin);
		}
		this.customNoteColor = customCol;

		var nColor:Array<Float> = null;
		if (affectedbycolor && customCol != null) {
			nColor = customCol;
		}
		if (nColor == null) {
			nColor = cast NoteColors.getNoteColor(animName);
		}
		this.noteColor = (customCol != null) ? customCol : nColor;

		var noteColorKey:String = (affectedbycolor && this.noteColor != null ? Std.string(this.noteColor) : "default") + "_" + noteSaturation + "_" + noteBrightness;

		if (!ColorSwap.colorSwapCache.exists(noteColorKey))
			ColorSwap.colorSwapCache.set(noteColorKey, new ColorSwap());
		colorSwap = ColorSwap.colorSwapCache.get(noteColorKey);

		if (affectedbycolor && this.noteColor != null) {
			colorSwap.r = this.noteColor[0];
			colorSwap.g = this.noteColor[1];
			colorSwap.b = this.noteColor[2];
		} else {
			colorSwap.r = 255;
			colorSwap.g = 0;
			colorSwap.b = 0;
		}
		colorSwap.saturation = noteSaturation;
		colorSwap.brightness = noteBrightness;

		shader = (affectedbycolor || noteSaturation != 0 || noteBrightness != 0) && !colorSwap.isIdentity() ? colorSwap.shader : null;
	}

	public function getCustomNoteColor(?animName:String, uiSkin:String = "default"):Array<Float>
	{
		if (arrow_Type == null || arrow_Type == "" || arrow_Type == "default")
			return null;

		var directionName:String = animName != null ? animName : (animation != null && animation.curAnim != null ? animation.curAnim.name : "");
		var cacheKey:String = '${arrow_Type}_${uiSkin}_$directionName';

		if (customNoteDominantColorCache.exists(cacheKey))
			return customNoteDominantColorCache.get(cacheKey);

		try {
			useFramePixels = true;
			if (framePixels != null && frameWidth > 0 && frameHeight > 0) {
				var domInt:Int = CoolUtil.dominantColorFrame(this);
				if (domInt != 0 && (domInt & 0x00FFFFFF) != 0) {
					var flxCol = flixel.util.FlxColor.fromInt(domInt);
					var colArray:Array<Float> = [flxCol.red, flxCol.green, flxCol.blue];
					customNoteDominantColorCache.set(cacheKey, colArray);
					return colArray;
				}
			}
		} catch (e:Dynamic) {}

		if (frames != null && frames.frames != null && frames.frames.length > 0) {
			for (fr in frames.frames) {
				if (fr != null && fr.parent != null && fr.parent.bitmap != null && fr.frame != null && fr.frame.width > 2 && fr.frame.height > 2) {
					var rect = fr.frame;
					var domFunc:Dynamic = Reflect.field(CoolUtil, "extractDominantColorFromRect");
					var domInt:Int = 0;
					if (domFunc != null) {
						domInt = domFunc(
							fr.parent.bitmap,
							Std.int(rect.x), Std.int(rect.y), Std.int(rect.width), Std.int(rect.height)
						);
					}
					if (domInt != 0 && (domInt & 0x00FFFFFF) != 0) {
						var flxCol = flixel.util.FlxColor.fromInt(domInt);
						var colArray:Array<Float> = [flxCol.red, flxCol.green, flxCol.blue];
						customNoteDominantColorCache.set(cacheKey, colArray);
						return colArray;
					}
				}
			}
		}
		return null;
	}

	public static function loadArrowConfig(arrow_Type:String, skin:String):Array<String>
	{
		var cacheKey = '$arrow_Type|$skin';
		if (arrowConfigCache.exists(cacheKey)) return arrowConfigCache.get(cacheKey);

		var capType = arrow_Type != null && arrow_Type.length > 0 ? (arrow_Type.charAt(0).toUpperCase() + arrow_Type.substr(1)) : arrow_Type;
		var lowerType = arrow_Type != null ? arrow_Type.toLowerCase() : arrow_Type;
		var candidates:Array<String> = [
			'ui skins/$skin/$arrow_Type', 'ui skins/$skin/$lowerType', 'ui skins/$skin/$capType',
			'ui skins/default/$arrow_Type', 'ui skins/default/$lowerType', 'ui skins/default/$capType',
			'ui skins/$skin/default',
			'ui skins/default/default'
		];

		for (i in 0...candidates.length - 1) {
			if (Assets.exists(Paths.txt(candidates[i]))) {
				var res = CoolUtil.coolTextFile(Paths.txt(candidates[i]));
				arrowConfigCache.set(cacheKey, res);
				return res;
			}
		}

		var def = CoolUtil.coolTextFile(Paths.txt(candidates[candidates.length - 1]));
		arrowConfigCache.set(cacheKey, def);
		return def;
	}

	public static function usesPreciseSustains(skin:String):Bool
	{
		return (skin == null ? "" : skin.toLowerCase()) != "pixel";
	}

	public function segmentMs():Float
	{
		if (!Math.isNaN(sustainMs) && sustainMs > 0)
			return sustainMs;
		return TimeUtils.getStepDurationAt(strumTime);
	}

	public function applySustainHeight(segMs:Float, spd:Float):Void
	{
		var song = PlayState.SONG;
		var skin = (song != null && song.ui_Skin != null) ? song.ui_Skin : "default";
		if (usesPreciseSustains(skin))
		{
			scale.y = (0.45 * segMs * Math.abs(spd)) / frameHeight;
			updateHitbox();
			centerOffsets();
			if (antialiasing)
				scale.y += 1 / frameHeight;
		}
		else
		{
			scale.y = scale.x * segMs / 100 * SCALE_MULT * spd;
			updateHitbox();
			centerOffsets();
		}
	}

	public function calculateY(myStrum:StrumNote):Void
	{
		var strumY:Float = myStrum.y;
		var downscroll:Bool = Options.getData("downscroll") == true;
		var posMath:Float = 0.45 * (Conductor.songPosition - strumTime) * FlxMath.roundDecimal(speed, 2);

		if (!downscroll)
		{
			y = strumY - posMath;
			return;
		}

		y = strumY + correctionOffset + posMath;

		if (isSustainNote)
			y -= (frameHeight * scale.y) - swagWidth;
	}

	public function calculateCanBeHit():Void
	{
		if (!mustPress)
		{
			canBeHit = strumTime <= Conductor.songPosition;
			return;
		}

		canBeHit = strumTime > Conductor.songPosition - Conductor.safeZoneOffset
			&& strumTime < Conductor.songPosition + Conductor.safeZoneOffset;
	}

	static function loadFrames(arrowType:String, uiSkin:String):FlxAtlasFrames
	{
		var cacheKey = '${arrowType}_${uiSkin}';
		if (framesCache.exists(cacheKey))
		{
			var cached = framesCache.get(cacheKey);
			if (cached != null && cached.parent != null && !cached.parent.isDestroyed)
				return cached;
			framesCache.remove(cacheKey);
		}

		var basePath = 'ui skins/$uiSkin/arrows/';
		var defaultSkinPath = 'ui skins/default/arrows/';
		var capType = (arrowType != null && arrowType.length > 0) ? (arrowType.charAt(0).toUpperCase() + arrowType.substr(1)) : arrowType;
		var lowerType = (arrowType != null) ? arrowType.toLowerCase() : arrowType;

		var result:FlxAtlasFrames = null;
		if (Assets.exists(Paths.image('$basePath$arrowType', 'shared')))
			result = Paths.getSparrowAtlas('$basePath$arrowType', 'shared');
		else if (lowerType != arrowType && Assets.exists(Paths.image('$basePath$lowerType', 'shared')))
			result = Paths.getSparrowAtlas('$basePath$lowerType', 'shared');
		else if (capType != arrowType && Assets.exists(Paths.image('$basePath$capType', 'shared')))
			result = Paths.getSparrowAtlas('$basePath$capType', 'shared');
		else if (Assets.exists(Paths.image('$defaultSkinPath$arrowType', 'shared')))
			result = Paths.getSparrowAtlas('$defaultSkinPath$arrowType', 'shared');
		else if (lowerType != arrowType && Assets.exists(Paths.image('$defaultSkinPath$lowerType', 'shared')))
			result = Paths.getSparrowAtlas('$defaultSkinPath$lowerType', 'shared');
		else if (capType != arrowType && Assets.exists(Paths.image('$defaultSkinPath$capType', 'shared')))
			result = Paths.getSparrowAtlas('$defaultSkinPath$capType', 'shared');
		else if (Assets.exists(Paths.image('${basePath}default', 'shared')))
			result = Paths.getSparrowAtlas('${basePath}default', 'shared');
		else
			result = Paths.getSparrowAtlas('${defaultSkinPath}default', 'shared');

		framesCache.set(cacheKey, result);
		return result;
	}

	public static var swagWidth(get, never):Float;
	static function get_swagWidth():Float return 160 * 0.7;
}

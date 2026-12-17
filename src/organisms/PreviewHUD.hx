package organisms;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.ui.FlxBar;
import flixel.util.FlxColor;
import openfl.utils.Assets;
import game.Character;
import game.Conductor;
import ui.HealthIcon;
import game.SongLoader.SongData;
import utilities.Options;
import atoms.TimeUtils;

class PreviewHUD extends FlxGroup
{
	public var healthBarBG:FlxSprite;
	public var healthBar:FlxBar;
	public var iconP1:HealthIcon;
	public var iconP2:HealthIcon;
	public var scoreTxt:FlxText;
	public var timeBarBG:FlxSprite;
	public var timeBar:FlxBar;
	public var timeTxt:FlxText;
	public var ratingText:FlxText;

	var cam:FlxCamera;
	var songName:String = "";
	var diffStr:String = "";
	var timePercent:Float = 0.0;
	var lastTimeSec:Int = -1;

	public function new(cam:FlxCamera, song:SongData, diff:String, dad:Character, bf:Character)
	{
		super();
		this.cam = cam;
		this.cameras = [cam];
		this.songName = (song != null && song.song != null) ? song.song : "";
		this.diffStr = (diff != null && diff != "") ? diff.toUpperCase() : "NORMAL";

		var isDown:Bool = Options.getData("downscroll") == true;
		var hbY:Float = isDown ? 60 : FlxG.height * 0.9;
		var uiSkin:String = (song != null && song.ui_Skin != null && song.ui_Skin != "") ? song.ui_Skin : "default";
		var hbPath:String = Assets.exists(Paths.image('ui skins/${uiSkin}/other/healthBar'))
			? 'ui skins/${uiSkin}/other/healthBar'
			: 'ui skins/default/other/healthBar';

		healthBarBG = new FlxSprite(0, hbY).loadGraphic(Paths.gpuBitmap(hbPath));
		healthBarBG.screenCenter(X);
		healthBarBG.scrollFactor.set();
		healthBarBG.cameras = [cam];
		add(healthBarBG);

		healthBar = new FlxBar(healthBarBG.x + 4, healthBarBG.y + 4, RIGHT_TO_LEFT, Std.int(healthBarBG.width - 8), Std.int(healthBarBG.height - 8));
		healthBar.scrollFactor.set();
		healthBar.cameras = [cam];
		healthBar.value = 50;
		add(healthBar);

		iconP1 = new HealthIcon(resolveIcon(bf), true);
		iconP2 = new HealthIcon(resolveIcon(dad), false);
		for (ic in [iconP1, iconP2])
		{
			ic.scrollFactor.set();
			ic.cameras = [cam];
			add(ic);
		}
		refreshCharacters(dad, bf);

		scoreTxt = new FlxText(0, healthBarBG.y + 45, FlxG.width, "SCORE: 0 | MISSES: 0 | ACCURACY: 100% | RANK: MFC");
		scoreTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE_FAST, FlxColor.BLACK);
		scoreTxt.scrollFactor.set();
		scoreTxt.cameras = [cam];
		add(scoreTxt);

		var tbY:Float = isDown ? FlxG.height - 32 : 16;
		timeBarBG = new FlxSprite(0, tbY).makeGraphic(400, 18, FlxColor.BLACK);
		timeBarBG.screenCenter(X);
		timeBarBG.scrollFactor.set();
		timeBarBG.cameras = [cam];
		add(timeBarBG);

		timeBar = new FlxBar(timeBarBG.x + 2, timeBarBG.y + 2, LEFT_TO_RIGHT, 396, 14, this, "timePercent", 0, 1);
		timeBar.createFilledBar(0xFF222222, FlxColor.WHITE);
		timeBar.scrollFactor.set();
		timeBar.cameras = [cam];
		add(timeBar);

		timeTxt = new FlxText(timeBarBG.x, timeBarBG.y - 2, 400, "");
		timeTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE_FAST, FlxColor.BLACK);
		timeTxt.scrollFactor.set();
		timeTxt.cameras = [cam];
		add(timeTxt);

		if (Options.getData("sideRatings") != false)
		{
			ratingText = new FlxText(4, 0, 0, "Marvelous: 0\nSick: 0\nGood: 0\nBad: 0\nShit: 0\nMisses: 0");
			ratingText.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE_FAST, FlxColor.BLACK);
			ratingText.screenCenter(Y);
			var off = Options.getData("ratingTextOffset");
			if (off != null && off.length > 1)
			{
				ratingText.x += off[0];
				ratingText.y += off[1];
			}
			ratingText.scrollFactor.set();
			ratingText.cameras = [cam];
			add(ratingText);
		}
	}

	public function repositionLayout():Void
	{
		var isDown:Bool = Options.getData("downscroll") == true;
		var hbY:Float = isDown ? 60 : FlxG.height * 0.9;
		var tbY:Float = isDown ? FlxG.height - 32 : 16;

		healthBarBG.y = hbY;
		healthBar.y = hbY + 4;
		scoreTxt.y = hbY + 45;
		timeBarBG.y = tbY;
		timeBar.y = tbY + 2;
		timeTxt.y = tbY - 2;
	}

	function resolveIcon(char:Character):String
	{
		if (char == null) return "face";
		if (char.config != null && char.config.healthIcon != null)
		{
			if (Std.isOfType(char.config.healthIcon, Array))
			{
				var arr:Array<Dynamic> = cast char.config.healthIcon;
				if (arr.length > 0) return Std.string(arr[0]);
			}
			else
				return Std.string(char.config.healthIcon);
		}
		return (char.icon != null && char.icon != "") ? char.icon : "face";
	}

	public function refreshCharacters(dad:Character, bf:Character):Void
	{
		var dadCol:FlxColor = (dad != null) ? dad.barColor : FlxColor.RED;
		var bfCol:FlxColor = (bf != null) ? bf.barColor : FlxColor.LIME;
		healthBar.createFilledBar(dadCol, bfCol);
		healthBar.updateBar();

		if (iconP2 != null && dad != null) iconP2.setupIcon(resolveIcon(dad));
		if (iconP1 != null && bf != null) iconP1.setupIcon(resolveIcon(bf));
	}

	public function bopIcons():Void
	{
		if (iconP1 != null) iconP1.scale.add(0.2 * iconP1.startSize, 0.2 * iconP1.startSize);
		if (iconP2 != null) iconP2.scale.add(0.2 * iconP2.startSize, 0.2 * iconP2.startSize);
	}

	public function updateHUD(elapsed:Float, songPos:Float):Void
	{
		var lerpVal:Float = FlxMath.bound(elapsed * 9, 0, 1);
		for (ic in [iconP1, iconP2])
		{
			if (ic == null) continue;
			var target:Float = ic.startSize;
			if (Math.abs(ic.scale.x - target) > 0.002)
			{
				ic.scale.set(FlxMath.lerp(ic.scale.x, target, lerpVal), FlxMath.lerp(ic.scale.y, target, lerpVal));
				ic.updateHitbox();
			}
			else if (ic.scale.x != target)
			{
				ic.scale.set(target, target);
				ic.updateHitbox();
			}
			ic.y = healthBar.y - (ic.height * 0.5) + (healthBar.height * 0.5);
		}

		var centerX:Float = healthBar.x + healthBar.width * 0.5;
		if (iconP1 != null) iconP1.x = centerX - 26;
		if (iconP2 != null) iconP2.x = centerX - (iconP2.width - 26);

		var songLen:Float = (FlxG.sound.music != null && FlxG.sound.music.length > 0) ? FlxG.sound.music.length : 1;
		timePercent = FlxMath.bound(songPos / songLen, 0, 1);
		var curSec:Int = Std.int(Math.max(0, songPos / 1000));
		if (curSec != lastTimeSec)
		{
			lastTimeSec = curSec;
			timeTxt.text = songName + " (" + diffStr + ") - " + TimeUtils.timeToStr(songPos) + " / " + TimeUtils.timeToStr(songLen);
		}
	}
}

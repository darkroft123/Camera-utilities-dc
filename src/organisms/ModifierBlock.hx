package organisms;

import flixel.group.FlxSpriteGroup.FlxTypedSpriteGroup;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import camera.ModchartData;

class ModifierBlock extends FlxTypedSpriteGroup<FlxSprite>
{
	public var data:TimelineModifierPlacement;
	public var bg:FlxSprite;
	public var label:FlxText;

	public var isSelected:Bool = false;
	public var stateKey:String = "";

	// Cached render state to avoid re-generating graphics/text every frame
	public var lastSelected:Bool = false;
	public var lastType:String = null;
	public var lastEase:String = null;
	public var lastColor:Int = 0;
	public var lastLabelName:String = null;
	public var lastLabelValue:Float = Math.NaN;
	public var lastLabelW:Float = -1;

	var timeline:ModifierTimeline;

	public function new(timeline:ModifierTimeline, data:TimelineModifierPlacement)
	{
		super();
		this.timeline = timeline;
		this.data = data;

		bg = new FlxSprite();
		add(bg);

		label = new FlxText(0, 0, 100, "", 12);
		label.setFormat(Paths.font("vcr.ttf"), 12, FlxColor.WHITE);
		add(label);

		active = true;
		visible = true;
	}

	override public function update(elapsed:Float):Void
	{
		if (!active)
			return;
		super.update(elapsed);
	}
}

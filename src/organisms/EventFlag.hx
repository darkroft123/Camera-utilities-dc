package organisms;

import flixel.FlxSprite;
import flixel.util.FlxColor;

/**
 * Small, read-only flag that marks where a chart event happens on the timeline.
 *
 * This mirrors `game.EventSprite` from the charting state, but it is purely for
 * visualization inside the camera editor: it never edits or saves the event.
 */
class EventFlag extends FlxSprite
{
	public var eventName:String;
	public var strumTime:Float;
	public var value1:String;
	public var value2:String;

	public function new(event:Array<Dynamic>)
	{
		super();

		eventName = (event != null && event.length > 0 && event[0] != null) ? Std.string(event[0]) : "";
		strumTime = (event != null && event.length > 1 && event[1] != null) ? Std.parseFloat(Std.string(event[1])) : 0.0;
		if (Math.isNaN(strumTime)) strumTime = 0.0;
		value1 = (event != null && event.length > 2 && event[2] != null) ? Std.string(event[2]) : "";
		value2 = (event != null && event.length > 3 && event[3] != null) ? Std.string(event[3]) : "";

		var gfx = null;
		try {
			gfx = Paths.gpuBitmap("charter/eventSprite", "shared");
		} catch (e:Dynamic) {}

		if (gfx != null) {
			loadGraphic(gfx);
			setGraphicSize(24, 24);
		} else {
			makeGraphic(24, 24, FlxColor.fromRGB(255, 90, 90));
		}
		updateHitbox();

		scrollFactor.set(0, 0);
		antialiasing = false;
	}

	public function tooltipText():String
	{
		return 'Name: $eventName\nPosition: ${Std.int(strumTime)}\nValue 1: $value1\nValue 2: $value2';
	}
}

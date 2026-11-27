package camera.utilities;

import flixel.FlxBasic;
import states.PlayState;
import organisms.PreviewCamera;

class DummyPlayState extends PlayState
{
	public var previewCamObj:PreviewCamera;

	public function new(cam:PreviewCamera)
	{
		super();
		this.previewCamObj = cam;
	}

	override public function add(Object:FlxBasic):FlxBasic
	{
		if (previewCamObj.enableFullLua)
		{
			return previewCamObj.gameplayContainer.add(Object);
		}
		return Object; // Ignorar silenciosamente
	}

	override public function remove(Object:FlxBasic, Splice:Bool = false):FlxBasic
	{
		if (previewCamObj.enableFullLua)
		{
			return previewCamObj.gameplayContainer.remove(Object, Splice);
		}
		return Object;
	}
}

package camera;

import camera.Modifier;
import camera.ModifierRegistry;

class CameraModifiers
{
	public static function init():Void
	{
		// Default camera modifier instances (following loadDefaultModifiers() in ModTable.hx)
		ModifierRegistry.add(new CameraZoomModifier());
		ModifierRegistry.add(new CameraBumpModifier());
		ModifierRegistry.add(new CameraBumpXModifier());
		ModifierRegistry.add(new CameraBumpYModifier());
		ModifierRegistry.add(new CameraBumpAngleModifier());
		ModifierRegistry.add(new ShakeBumpModifier("shakebumpmodifier"));
		ModifierRegistry.add(new ShakeBumpModifier("shakeBump"));
		ModifierRegistry.add(new CameraCenterModifier());
		ModifierRegistry.add(new FollowChartModifier());
		ModifierRegistry.add(new TurnDadModifier());
		ModifierRegistry.add(new TurnBfModifier());
		ModifierRegistry.add(new TrackSingModifier("trackSingDirections"));
		ModifierRegistry.add(new TrackSingModifier("trackSingDirections_dad"));
		ModifierRegistry.add(new TrackSingModifier("trackSingDirections_bf"));
		ModifierRegistry.add(new CameraFlyModifier());
		ModifierRegistry.add(new CameraAngleModifier());
		ModifierRegistry.add(new CameraPosXModifier());
		ModifierRegistry.add(new CameraPosYModifier());
		ModifierRegistry.add(new CameraPerlinModifier());
		ModifierRegistry.add(new CameraPerlinSpeedModifier());
		ModifierRegistry.add(new CameraPerlinXModifier());
		ModifierRegistry.add(new CameraPerlinYModifier());
		ModifierRegistry.add(new CameraPerlinAngleModifier());
		ModifierRegistry.add(new StopFollowModifier());
		ModifierRegistry.add(new CameraScaleModifier());
		ModifierRegistry.add(new CameraScaleXModifier());
		ModifierRegistry.add(new CameraScaleYModifier());
	}
}

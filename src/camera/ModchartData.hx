package camera;

typedef ModifierEntry = {
	var name:String;
	var modifier:String;
	var value:Float;
	@:optional var duration:Null<Float>;
	@:optional var ease:String;
	@:optional var color:String;
	var type:String; // "set" | "tween"
}

typedef TimelineModifierPlacement = {
	var modifierRef:String;
	var value:Float;
	var type:String; // "set" | "tween"
	@:optional var duration:Null<Float>;
	@:optional var ease:String;
	var beat:Float;
	@:optional var repeat:Array<Dynamic>; // [bool_enabled, int_count, float_gap]
	@:optional var applyGame:Null<Bool>;
	@:optional var applyHud:Null<Bool>;
}

typedef SongStartData = {
	@:optional var eventName:String;
	var modifierRef:String;
	var value:Float;
	@:optional var duration:Null<Float>;
	@:optional var ease:String;
	var type:String; // "set" | "tween"
	@:optional var applyGame:Null<Bool>;
	@:optional var applyHud:Null<Bool>;
}

typedef CameraEventsSaveData = {
	var modifiers:Array<ModifierEntry>;
	var placements:Array<TimelineModifierPlacement>;
	@:optional var songStart:SongStartData;
}

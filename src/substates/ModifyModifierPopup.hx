package substates;

import flixel.FlxSubState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.FlxG;
import flixel.addons.ui.FlxUIInputText;
import flixel.addons.ui.FlxUIDropDownMenu;
import flixel.addons.ui.FlxUIButton;
using StringTools;
import pages.ModchartEditor;
import camera.ModchartData;
import camera.ModifierRegistry;
import atoms.Styles;
import ui.FlxScrollableDropDownMenu;

class ModifyModifierPopup extends FlxSubState
{
	public var parentState:ModchartEditor;

	static final POPUP_W:Int = 320;
	static final POPUP_H:Int = 200;

	var popupBg:FlxSprite;
	var titleText:FlxText;

	var nameInput:FlxUIInputText;
	var modifierDropdown:FlxScrollableDropDownMenu;
	var descText:FlxText;

	var createBtn:FlxUIButton;
	var closeBtn:FlxUIButton;

	var selectedModifier:String = "";

	public function new(parentState:ModchartEditor)
	{
		super();
		this.parentState = parentState;
	}

	override public function create():Void
	{
		super.create();

		var cam = parentState.uiCam;

		var overlay = new FlxSprite(0, 0);
		overlay.makeGraphic(FlxG.width, FlxG.height, FlxColor.fromRGB(0, 0, 0, 160));
		overlay.scrollFactor.set(0, 0);
		overlay.cameras = [cam];
		add(overlay);

		var px = Std.int((FlxG.width - POPUP_W) / 2);
		var py = Std.int((FlxG.height - POPUP_H) / 2);

		popupBg = new FlxSprite(px, py);
		popupBg.makeGraphic(POPUP_W, POPUP_H, FlxColor.fromRGB(24, 24, 36));
		popupBg.scrollFactor.set(0, 0);
		popupBg.cameras = [cam];
		add(popupBg);

		titleText = Styles.makeLabel("Create Modifier", px, py + 10, POPUP_W, 20);
		titleText.alignment = "center";
		titleText.cameras = [cam];
		add(titleText);

		var modOptions:Array<String> = [];
		for (key in ModifierRegistry.definitions.keys())
			modOptions.push(key);
		if (modOptions.length == 0) modOptions = ["cameraZoom"];
		selectedModifier = modOptions[0];

		var yOff = py + 50;
		var fieldW = POPUP_W - 40;
		var col1x = px + 20;
		var col2x = px + 130;

		var nameLabel = Styles.makeInfoLabel("Name:", col1x, yOff, 90);
		nameLabel.cameras = [cam];
		add(nameLabel);

		nameInput = new FlxUIInputText(col2x, yOff, fieldW - 110, "", 12, FlxColor.WHITE, FlxColor.fromRGB(30, 30, 40));
		nameInput.scrollFactor.set(0, 0);
		nameInput.cameras = [cam];
		add(nameInput);

		var modLabel = Styles.makeInfoLabel("Type:", col1x, yOff + 40, 90);
		modLabel.cameras = [cam];
		add(modLabel);

		descText = new FlxText(px + 20, yOff + 70, POPUP_W - 40, getModifierDescription(selectedModifier), 10);
		descText.alignment = "center";
		descText.color = FlxColor.WHITE;
		descText.scrollFactor.set(0, 0);
		descText.cameras = [cam];
		add(descText);

		createBtn = new FlxUIButton(px + 20, py + POPUP_H - 50, "Create", createModifier);
		createBtn.scrollFactor.set(0, 0);
		createBtn.cameras = [cam];
		add(createBtn);

		closeBtn = new FlxUIButton(px + POPUP_W - 100, py + POPUP_H - 50, "Close", function() { close(); });
		closeBtn.scrollFactor.set(0, 0);
		closeBtn.cameras = [cam];
		add(closeBtn);

		var modLabels = FlxScrollableDropDownMenu.makeStrIdLabelArray(modOptions);
		modifierDropdown = new FlxScrollableDropDownMenu(col2x, yOff + 38, modLabels, function(selectedId:String) {
			selectedModifier = selectedId;
			if (descText != null) descText.text = getModifierDescription(selectedId);
		});
		modifierDropdown.selectedLabel = selectedModifier;
		modifierDropdown.scrollFactor.set(0, 0);
		modifierDropdown.cameras = [cam];
		add(modifierDropdown); // Add dropdown last so it renders on top and receives mouse events
	}

	function createModifier():Void
	{
		var rawName = StringTools.trim(nameInput.text);
		if (rawName == "") rawName = selectedModifier;

		var finalName = rawName;
		var count = 1;
		var nameExists = function(n:String):Bool {
			for (m in parentState.loadedModifiers) {
				if (m.name == n) return true;
			}
			return false;
		};

		while (nameExists(finalName)) {
			count++;
			finalName = rawName + " (" + count + ")";
		}

		var entry:ModifierEntry = {
			name: finalName,
			modifier: selectedModifier,
			value: ModifierRegistry.getDefaultValue(selectedModifier),
			duration: null,
			ease: null,
			type: "set"
		};
		parentState.loadedModifiers.push(entry);

		parentState.buildTimelineRows();
		close();
	}

	function getModifierDescription(modId:String):String
	{
		return switch (modId)
		{
			case "cameraZoom": "Zooms the camera in or out (1.0 is normal).\nExample: 1.2 (extra zoom)";
			case "cameraBump": "Temporary zoom bump that returns to its original value.\nExample: 0.1 (light bump)";
			case "cameraBumpX": "Horizontal camera bump that bounces back.\nExample: 50 (moves right)";
			case "cameraBumpY": "Vertical camera bump that bounces back.\nExample: -50 (moves up)";
			case "cameraBumpAngle": "Rotation bump that returns to 0.\nExample: 15 (tilts right)";
			case "shakebumpmodifier", "shakeBump": "Curved camera bump movement based on the BarrelBlur shader (sin/cos).\nExample: 5 (strength value like in the shader)";
			case "cameracenter": "Centers the camera between both characters.\nExample: 1 (enabled), 0 (disabled)";
			case "followChart": "Follows the song chart focus (Boyfriend, Opponent, GF) by section.\nExample: 1 (enabled), 0 (disabled)";
			case "turnDad": "Forces the camera to focus on the opponent.\nExample: 1 (enabled), 0 (disabled)";
			case "turnBf": "Forces the camera to focus on the player.\nExample: 1 (enabled), 0 (disabled)";
			case "trackSingDirections": "Camera pans when characters sing.\nExample: 1 (normal 50px), 2 (Codename 30px + 2° tilt)";
			case "trackSingDirections_dad": "Camera pans when opponent sings.\nExample: 1 (normal 50px), 2 (Codename 30px + 2° tilt)";
			case "trackSingDirections_bf": "Camera pans when player sings.\nExample: 1 (normal 50px), 2 (Codename 30px + 2° tilt)";
			case "cameraFly": "Camera floats in an infinity loop shape.\nExample: 1 (normal intensity), 2 (fast)";
			case "cameraPerlin": "Global Perlin shake effect (moves X, Y and Angle like the mirror shader).\nExample: 1 (normal intensity), 2 (double intensity)";
			case "cameraPerlinSpeed": "Speed of the Perlin noise motion.\nExample: 1.5 (default), 3.0 (fast)";
			case "cameraPerlinX": "Horizontal Perlin noise intensity.\nExample: 0.08 (UV ratio) or 100 (pixels)";
			case "cameraPerlinY": "Vertical Perlin noise intensity.\nExample: 0.08 (UV ratio) or 60 (pixels)";
			case "cameraPerlinAngle": "Rotational Perlin noise intensity.\nExample: 10 (degrees)";
			case "cameraAngle": "Tilts the screen in degrees.\nExample: 15 (right), -15 (left)";
			case "cameraPosX": "Offsets the screen horizontally in pixels.\nExample: 100 (right)";
			case "cameraPosY": "Offsets the screen vertically in pixels.\nExample: -100 (up)";
			case "stopFollow" | "stopfollow": "Forces camera to freeze in its current position, ignoring character turns and moves.\nExample: 1 (enabled), 0 (disabled)";
			case "cameraScale": "Scales camera viewport size (width & height), without stretching contents inside.\nExample: 1 (full screen), 0.8 (smaller frame), 0.5 (mini window)";
			case "cameraScaleX": "Scales camera viewport width, without stretching contents inside.\nExample: 1 (normal 1280px), 0.8 (pillarbox/narrow viewport)";
			case "cameraScaleY": "Scales camera viewport height, without stretching contents inside.\nExample: 1 (normal 720px), 0.7 (cinematic letterbox bars)";

			default: "No description available.\nExample: N/A";
		};
	}

	override public function close():Void
	{
		if (parentState != null)
			parentState.buildTimelineRows();
		super.close();
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (FlxG.keys.justPressed.ESCAPE) close();
	}
}

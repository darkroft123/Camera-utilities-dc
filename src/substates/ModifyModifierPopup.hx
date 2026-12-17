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
	public var isEditMode:Bool = false;

	static final POPUP_W:Int = 360;
	static final POPUP_H:Int = 300;

	static final COLOR_PRESETS:Array<{label:String, hex:String}> = [
		{label: "Auto", hex: ""},
		{label: "Red", hex: "#FF3B30"},
		{label: "Orange", hex: "#FF9500"},
		{label: "Yellow", hex: "#FFCC00"},
		{label: "Green", hex: "#34C759"},
		{label: "Cyan", hex: "#32ADE6"},
		{label: "Blue", hex: "#007AFF"},
		{label: "Purple", hex: "#AF52DE"},
		{label: "Pink", hex: "#FF2D55"},
		{label: "White", hex: "#FFFFFF"}
	];

	var popupBg:FlxSprite;
	var titleText:FlxText;

	var targetModDropdown:FlxScrollableDropDownMenu;
	var nameInput:FlxUIInputText;
	var modifierDropdown:FlxScrollableDropDownMenu;
	var colorDropdown:FlxScrollableDropDownMenu;
	var colorInput:FlxUIInputText;
	var colorPreview:FlxSprite;
	var descText:FlxText;

	var createBtn:FlxUIButton;
	var closeBtn:FlxUIButton;

	var selectedModifier:String = "";
	var selectedColorHex:String = "";
	var editingEntry:ModifierEntry = null;

	public function new(parentState:ModchartEditor, isEditMode:Bool = false)
	{
		super();
		this.parentState = parentState;
		this.isEditMode = isEditMode;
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

		var editAvailable = isEditMode && parentState.loadedModifiers != null && parentState.loadedModifiers.length > 0;
		titleText = Styles.makeLabel(editAvailable ? "Edit Modifier" : "Create Modifier", px, py + 10, POPUP_W, 20);
		titleText.alignment = "center";
		titleText.cameras = [cam];
		add(titleText);

		var modOptions:Array<String> = ModifierRegistry.keysArray.copy();
		if (modOptions.length == 0) modOptions = ["cameraZoom"];
		selectedModifier = modOptions[0];

		var yOff = py + 45;
		var fieldW = POPUP_W - 40;
		var col1x = px + 20;
		var col2x = px + 130;

		if (editAvailable) {
			editingEntry = parentState.loadedModifiers[0];
			var targetLabel = Styles.makeInfoLabel("Modifier:", col1x, yOff, 90);
			targetLabel.cameras = [cam];
			add(targetLabel);
			yOff += 34;
		}

		var nameLabel = Styles.makeInfoLabel("Name:", col1x, yOff, 90);
		nameLabel.cameras = [cam];
		add(nameLabel);

		nameInput = new FlxUIInputText(col2x, yOff, fieldW - 110, "", 12, FlxColor.WHITE, FlxColor.fromRGB(30, 30, 40));
		nameInput.scrollFactor.set(0, 0);
		nameInput.cameras = [cam];
		add(nameInput);

		var modLabel = Styles.makeInfoLabel("Type:", col1x, yOff + 36, 90);
		modLabel.cameras = [cam];
		add(modLabel);

		var colorLabel = Styles.makeInfoLabel("Color:", col1x, yOff + 72, 90);
		colorLabel.cameras = [cam];
		add(colorLabel);

		colorPreview = new FlxSprite(col2x + 125, yOff + 72);
		colorPreview.makeGraphic(20, 20, FlxColor.WHITE);
		colorPreview.scrollFactor.set(0, 0);
		colorPreview.cameras = [cam];
		add(colorPreview);

		colorInput = new FlxUIInputText(col2x + 150, yOff + 72, 60, "", 12, FlxColor.WHITE, FlxColor.fromRGB(30, 30, 40));
		colorInput.scrollFactor.set(0, 0);
		colorInput.cameras = [cam];
		colorInput.callback = function(text:String, action:String) {
			selectedColorHex = StringTools.trim(text);
			updateColorPreview();
		};
		add(colorInput);

		descText = new FlxText(px + 20, yOff + 106, POPUP_W - 40, getModifierDescription(selectedModifier), 10);
		descText.alignment = "center";
		descText.color = FlxColor.WHITE;
		descText.scrollFactor.set(0, 0);
		descText.cameras = [cam];
		add(descText);

		createBtn = new FlxUIButton(px + 20, py + POPUP_H - 42, editAvailable ? "Save" : "Create", editAvailable ? saveEditedModifier : createModifier);
		createBtn.scrollFactor.set(0, 0);
		createBtn.cameras = [cam];
		add(createBtn);

		closeBtn = new FlxUIButton(px + POPUP_W - 100, py + POPUP_H - 42, "Close", function() { close(); });
		closeBtn.scrollFactor.set(0, 0);
		closeBtn.cameras = [cam];
		add(closeBtn);

		var colorPresetNames = [for (c in COLOR_PRESETS) c.label];
		colorDropdown = new FlxScrollableDropDownMenu(col2x, yOff + 70, FlxScrollableDropDownMenu.makeStrIdLabelArray(colorPresetNames), function(selectedLabel:String) {
			for (c in COLOR_PRESETS) {
				if (c.label == selectedLabel) {
					selectedColorHex = c.hex;
					if (colorInput != null) colorInput.text = c.hex;
					updateColorPreview();
					break;
				}
			}
		});
		colorDropdown.selectedLabel = "Auto";
		colorDropdown.scrollFactor.set(0, 0);
		colorDropdown.cameras = [cam];
		add(colorDropdown);

		var modLabels = FlxScrollableDropDownMenu.makeStrIdLabelArray(modOptions);
		modifierDropdown = new FlxScrollableDropDownMenu(col2x, yOff + 34, modLabels, function(selectedId:String) {
			selectedModifier = selectedId;
			if (descText != null) descText.text = getModifierDescription(selectedId);
			updateColorPreview();
		});
		modifierDropdown.selectedLabel = selectedModifier;
		modifierDropdown.scrollFactor.set(0, 0);
		modifierDropdown.cameras = [cam];
		add(modifierDropdown);

		if (editAvailable) {
			var existingNames = [for (m in parentState.loadedModifiers) m.name];
			targetModDropdown = new FlxScrollableDropDownMenu(col2x, py + 43, FlxScrollableDropDownMenu.makeStrIdLabelArray(existingNames), function(selectedName:String) {
				for (m in parentState.loadedModifiers) {
					if (m.name == selectedName) {
						loadEntryIntoFields(m);
						break;
					}
				}
			});
			targetModDropdown.selectedLabel = editingEntry.name;
			targetModDropdown.scrollFactor.set(0, 0);
			targetModDropdown.cameras = [cam];
			add(targetModDropdown);
			loadEntryIntoFields(editingEntry);
		} else {
			updateColorPreview();
		}
	}

	function loadEntryIntoFields(entry:ModifierEntry):Void
	{
		editingEntry = entry;
		if (entry == null) return;
		if (nameInput != null) nameInput.text = entry.name != null ? entry.name : "";
		selectedModifier = entry.modifier != null ? entry.modifier : selectedModifier;
		if (modifierDropdown != null) modifierDropdown.selectedLabel = selectedModifier;
		if (descText != null) descText.text = getModifierDescription(selectedModifier);
		selectedColorHex = entry.color != null ? entry.color : "";
		if (colorInput != null) colorInput.text = selectedColorHex;
		if (colorDropdown != null) {
			var matched = "Auto";
			for (c in COLOR_PRESETS) {
				if (c.hex != "" && c.hex.toLowerCase() == selectedColorHex.toLowerCase()) {
					matched = c.label;
					break;
				}
			}
			colorDropdown.selectedLabel = matched;
		}
		updateColorPreview();
	}

	function updateColorPreview():Void
	{
		if (colorPreview == null) return;
		if (selectedColorHex != null && selectedColorHex != "") {
			var parsed = FlxColor.fromString(selectedColorHex);
			if (parsed != null) {
				colorPreview.color = parsed;
				return;
			}
		}
		var previewKey = (editingEntry != null && editingEntry.name != null) ? editingEntry.name : selectedModifier;
		colorPreview.color = ModchartEditor.getColorForModifier(previewKey);
	}

	function saveEditedModifier():Void
	{
		if (editingEntry == null) {
			close();
			return;
		}
		var oldName = editingEntry.name;
		var newName = StringTools.trim(nameInput.text);
		if (newName == "") newName = selectedModifier;

		if (newName != oldName) {
			for (p in parentState.timelinePlacements) {
				if (p != null && p.modifierRef == oldName) p.modifierRef = newName;
			}
			if (parentState.songStartData != null && parentState.songStartData.modifierRef == oldName) {
				parentState.songStartData.modifierRef = newName;
			}
		}

		editingEntry.name = newName;
		editingEntry.modifier = selectedModifier;
		var cleanColor = StringTools.trim(colorInput != null ? colorInput.text : selectedColorHex);
		editingEntry.color = (cleanColor != "" && FlxColor.fromString(cleanColor) != null) ? cleanColor : null;

		parentState.hasUnsavedChanges = true;
		parentState.refreshUnrolledPlacements();
		parentState.buildTimelineRows();
		if (parentState.modifierTimeline != null) parentState.modifierTimeline.loadPlacements();
		parentState.evaluateAllCameraData(parentState.curDecStep);
		close();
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

		var cleanColor = StringTools.trim(colorInput != null ? colorInput.text : selectedColorHex);
		var entry:ModifierEntry = {
			name: finalName,
			modifier: selectedModifier,
			value: ModifierRegistry.getDefaultValue(selectedModifier),
			duration: null,
			ease: null,
			color: (cleanColor != "" && FlxColor.fromString(cleanColor) != null) ? cleanColor : null,
			type: "set"
		};
		parentState.loadedModifiers.push(entry);

		parentState.hasUnsavedChanges = true;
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
			case "shakeIn": "Gradual random camera shake (use tween from 0 to 2 with duration & ease).\nExample: 2 (strong continuous shake)";
			case "shakeOut": "Instant camera shake impact that auto-returns to 0.\nExample: 2 (strong instant shake)";
			case "cameraAlpha": "Sets camera alpha/opacity (1.0 is visible, 0.0 is invisible).\nExample: 0 (fade out), 1 (visible)";
			case "cameracenter": "Centers the camera between both characters.\nExample: 1 (enabled), 0 (disabled)";
			case "followChart": "Follows the song chart focus (Boyfriend, Opponent, GF) by section.\nExample: 1 (enabled), 0 (disabled)";
			case "turnDad": "Forces the camera to focus on the opponent.\nExample: 1 (enabled), 0 (disabled)";
			case "turnBf": "Forces the camera to focus on the player.\nExample: 1 (enabled), 0 (disabled)";
			case "trackSingDirections": "Camera pans when characters sing.\nExample: 1 (normal 50px), 2 (Codename 30px + 2° tilt)";
			case "trackSingDirections_dad": "Camera pans when opponent sings.\nExample: 1 (normal 50px), 2 (Codename 30px + 2° tilt)";
			case "trackSingDirections_bf": "Camera pans when player sings.\nExample: 1 (normal 50px), 2 (Codename 30px + 2° tilt)";
			case "cameraFly": "Camera floats in an infinity loop shape.\nExample: 1 (normal intensity), 2 (double)";
			case "cameraOrbit": "Camera orbits in a smooth circle.\nExample: 1 (normal radius), 2 (wide)";
			case "cameraSpiral": "Camera spirals inward and outward continuously.\nExample: 1 (normal), 2 (wide spiral)";
			case "cameraZigzag": "Camera moves in a sharp zigzag pattern.\nExample: 1 (normal), 2 (wide zigzag)";
			case "cameraFloat": "Gentle vertical levitation float.\nExample: 1 (normal), 2 (strong float)";
			case "cameraPendulum": "Swings left and right like a pendulum arc.\nExample: 1 (normal), 2 (wide swing)";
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

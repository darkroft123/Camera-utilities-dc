package organisms;

import flixel.group.FlxGroup;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.FlxG;
import flixel.FlxCamera;
import flixel.math.FlxMath;
import pages.ModchartEditor;
import camera.ModchartData;
import templates.EditorLayout;
import game.Conductor;
import atoms.TimeUtils;

class ModifierTimeline extends FlxGroup
{
	public var scrollX:Float = 0.0;
	public var zoomX:Float = 10.0;

	public var gridSprite:FlxSprite;
	public var cursorLine:FlxSprite;

	public var modifierBlocks:FlxTypedGroup<ModifierBlock>;
	public var beatLabels:FlxTypedGroup<FlxText>;
	public var gridLines:FlxTypedGroup<FlxSprite>;

	// Read-only flags marking where chart events (Change Character/Stage, etc.)
	// happen. They are not editable here; hovering one shows its contents.
	public var eventFlags:FlxTypedGroup<EventFlag>;
	public var eventTooltip:FlxText;
	var lastEventsRef:Array<Dynamic> = null;

	public var state:ModchartEditor;
	var lastSongLen:Float = 0;
	var lastDrawScrollX:Float = 999999;
	var lastDrawZoomX:Float = -1;
	var cachedGridRect:openfl.geom.Rectangle = new openfl.geom.Rectangle();
	var gridWasCleared:Bool = false;

	public function new(state:ModchartEditor)
	{
		super();
		this.state = state;

		cameras = [state.camTimeline];

		var gridW = EditorLayout.GRID_COL_W;
		var gridH = Std.int(EditorLayout.timelineCamH);

		// Grid background
		gridSprite = new FlxSprite(0, 0);
		gridSprite.makeGraphic(gridW, gridH, FlxColor.TRANSPARENT, true);
		gridSprite.scrollFactor.set(1, 1);
		gridSprite.cameras = [state.camTimeline];
		add(gridSprite);

		gridLines = new FlxTypedGroup<FlxSprite>();
		add(gridLines);

		beatLabels = new FlxTypedGroup<FlxText>();
		add(beatLabels);

		drawGrid();

		// Cursor line
		cursorLine = new FlxSprite(0, 0);
		cursorLine.makeGraphic(2, gridH, 0xFFFF5050);
		cursorLine.scrollFactor.set(0, 1);
		cursorLine.cameras = [state.camTimeline];
		add(cursorLine);

		modifierBlocks = new FlxTypedGroup<ModifierBlock>();
		add(modifierBlocks);

		// Event flags live in the top strip of the timeline window, above the
		// modifier rows, so they never collide with the placement blocks.
		eventFlags = new FlxTypedGroup<EventFlag>();
		eventFlags.cameras = [state.camEditorTop];
		state.add(eventFlags);

		eventTooltip = new FlxText(0, 0, 260, "", 12);
		eventTooltip.setFormat(Paths.font("vcr.ttf"), 12, FlxColor.WHITE);
		eventTooltip.borderStyle = OUTLINE;
		eventTooltip.borderColor = FlxColor.BLACK;
		eventTooltip.borderSize = 1;
		eventTooltip.scrollFactor.set(0, 0);
		eventTooltip.cameras = [state.camEditorTop];
		eventTooltip.visible = false;
		state.add(eventTooltip);
	}

	/**
	 * Rebuilds the event flags from the song's chart events.
	 * Cheap to call repeatedly: it bails out when the source is unchanged.
	 */
	public function refreshEventFlags():Void
	{
		if (eventFlags == null) return;

		var src:Array<Dynamic> = null;
		try {
			// Preferred: snapshot taken by PlayState right before the state switch
			// (covers both inline and legacy events.json).
			var cached:Array<Dynamic> = Reflect.field(states.PlayState, "cachedChartEvents");
			if (cached != null && cached.length > 0) src = cached;

			if (src == null) {
				var inst = states.PlayState.instance;
				if (inst != null) {
					var be:Array<Dynamic> = Reflect.field(inst, "baseEvents");
					if (be != null && be.length > 0) src = be;
				}
			}
			if (src == null) {
				var song = states.PlayState.SONG;
				if (song != null) {
					var se:Array<Dynamic> = Reflect.field(song, "events");
					if (se != null && se.length > 0) src = se;
				}
			}
		} catch (e:Dynamic) {}

		if (src == lastEventsRef && eventFlags.length == (src == null ? 0 : src.length)) return;
		lastEventsRef = src;

		eventFlags.clear();
		if (src == null) return;

		for (ev in src) {
			if (ev == null) continue;
			var flag = new EventFlag(ev);
			flag.cameras = [state.camEditorTop];
			eventFlags.add(flag);
		}
	}

	public function drawGrid():Void
	{
		var gridW = EditorLayout.GRID_COL_W;
		var gridH = Std.int(gridSprite.height);

		// Clear grid (transparent so row backgrounds show through)
		// Grid background handled efficiently conditionally below
		
		var startBeat:Int = Std.int(Math.floor(scrollX / zoomX));
		var endBeat:Int = Std.int(Math.ceil((scrollX + gridW) / zoomX)) + 1;

		var beatLineColor = 0x33FFFFFF;
		var sectionLineColor = 0x66FFFFFF;

		if (beatLabels != null) beatLabels.forEachAlive(function(txt:FlxText) { txt.visible = false; });
		if (gridLines != null) gridLines.forEachAlive(function(spr:FlxSprite) { spr.visible = false; });

		var songStartZoneX = -4 * zoomX - scrollX;
		var songStartZoneEndX = 0 * zoomX - scrollX;
		var hasSongStart = (songStartZoneEndX > 0 && songStartZoneX < gridW);
		if (hasSongStart)
		{
			cachedGridRect.setTo(0, 0, gridW, gridH);
			gridSprite.pixels.fillRect(cachedGridRect, 0x00000000);
			var clipX = Std.int(Math.max(0, songStartZoneX));
			var clipW = Std.int(Math.min(gridW, songStartZoneEndX) - clipX);
			if (clipW > 0)
			{
				cachedGridRect.setTo(clipX, 0, clipW, gridH);
				gridSprite.pixels.fillRect(cachedGridRect, 0x33FFCC00);
			}
			gridSprite.dirty = true;
			gridWasCleared = false;
		}
		else if (!gridWasCleared)
		{
			cachedGridRect.setTo(0, 0, gridW, gridH);
			gridSprite.pixels.fillRect(cachedGridRect, 0x00000000);
			gridSprite.dirty = true;
			gridWasCleared = true;
		}

		var labelIndex = 0;
		var lineIndex = 0;

		for (i in startBeat...endBeat)
		{
			var xPos = Std.int(i * zoomX - scrollX);
			if (xPos < 0 || xPos >= gridW) continue;

			var isSection = (i % 4 == 0);
			var color = (i < 0) ? 0x66FFCC00 : (isSection ? sectionLineColor : beatLineColor);
			var lineW = isSection ? 2 : 1;

			var lineSpr:FlxSprite = null;
			if (lineIndex >= gridLines.length)
			{
				lineSpr = new FlxSprite(xPos, 0);
				lineSpr.makeGraphic(1, gridH, 0xFFFFFFFF);
				lineSpr.scrollFactor.set(0, 1);
				lineSpr.cameras = [state.camTimeline];
				gridLines.add(lineSpr);
			}
			else
			{
				lineSpr = gridLines.members[lineIndex];
			}
			lineSpr.x = xPos;
			lineSpr.scale.x = lineW;
			lineSpr.updateHitbox();
			lineSpr.color = color;
			lineSpr.visible = true;
			lineIndex++;

			if (isSection && beatLabels != null)
			{
				var txt:FlxText = null;
				if (labelIndex >= beatLabels.length)
				{
					txt = new FlxText(xPos + 2, gridH - 16, 40, Std.string(i), 12);
					txt.setFormat(Paths.font("vcr.ttf"), 12, (i < 0) ? 0xFFFFCC00 : 0xFFFFFFFF, "left");
					txt.scrollFactor.set(0, 0);
					txt.cameras = [state.camTimeline];
					beatLabels.add(txt);
				}
				else
				{
					txt = beatLabels.members[labelIndex];
				}
				txt.text = Std.string(i);
				txt.x = xPos + 2;
				txt.y = gridH - 16;
				txt.color = (i < 0) ? 0xFFFFCC00 : 0xFFFFFFFF;
				txt.visible = true;
				labelIndex++;
			}
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		// Attempt to get noteOffset from backend or preferences
		var noteOffset:Float = 0;
		try {
			var pref = Reflect.getProperty(Type.resolveClass("backend.ClientPrefs"), "data");
			if (pref != null && Reflect.hasField(pref, "noteOffset")) noteOffset = Reflect.field(pref, "noteOffset");
		} catch(e:Dynamic) {}

		var curTime = Conductor.songPosition - noteOffset;
		var curBeat = TimeUtils.getBeatFromTime(curTime);
		var cursorTimelineX = curBeat * zoomX;
		var gridW = EditorLayout.GRID_COL_W;

		scrollX = cursorTimelineX - gridW / 2;
		if (scrollX < -4 * zoomX) scrollX = -4 * zoomX;

		// Position cursor line
		cursorLine.x = cursorTimelineX - scrollX - cursorLine.width / 2;

		// Draw dynamic grid lines only when the view actually moved
		if (Math.abs(scrollX - lastDrawScrollX) >= 0.5 || zoomX != lastDrawZoomX)
		{
			lastDrawScrollX = scrollX;
			lastDrawZoomX = zoomX;
			drawGrid();
		}

		updateEventFlags();

		// Build the modifier-row lookup once per frame instead of doing an
		// O(modifiers) search for every single block (which was O(blocks*modifiers)).
		var rowLookup = new Map<String, Int>();
		for (i in 0...state.loadedModifiers.length)
		{
			var nm = state.loadedModifiers[i].name;
			if (!rowLookup.exists(nm)) rowLookup.set(nm, i);
		}
		for (i in 0...state.loadedModifiers.length)
		{
			var md = state.loadedModifiers[i].modifier;
			if (!rowLookup.exists(md)) rowLookup.set(md, i);
		}

		// Update positions and visual graphics of modifier blocks
		modifierBlocks.forEachAlive(function(block:ModifierBlock)
		{
			var rowIndex = rowLookup.get(block.data.modifierRef);

			if (rowIndex == null)
			{
				block.visible = false;
				block.active = false;
				return;
			}

			var blockX = block.data.beat * zoomX - scrollX;
			var blockY = rowIndex * EditorLayout.ROW_SIZE_Y;

			var durationBeats = (block.data.duration != null && block.data.duration > 0) ? block.data.duration : 1;
			var blockW = durationBeats * zoomX;
			if (block.data.type == "set") blockW = Math.max(4, zoomX * 0.25);
			var blockH = EditorLayout.ROW_SIZE_Y - 2;

			block.x = blockX;
			block.y = blockY;

			var left = blockX + block.width;
			var right = blockX;
			var inViewX = (blockX + blockW > -200 && blockX < gridW + 200);
			var inViewY = (blockY + blockH > -50 && blockY < gridSprite.height + 50);
			block.visible = inViewX && inViewY;
			block.active = block.visible;

			var blockW_int = Std.int(Math.max(4, blockW));
			var blockH_int = Std.int(Math.max(4, blockH));

			var baseColor = ModchartEditor.getColorForModifier(block.data.modifierRef);

			// Recreate graphic only if dimensions or selection/color state changed
			// (compare cached fields instead of building a String every frame)
			if (block.bg.width != blockW_int || block.bg.height != blockH_int
				|| block.lastSelected != block.isSelected
				|| block.lastType != block.data.type
				|| block.lastEase != block.data.ease
				|| block.lastColor != baseColor)
			{
				block.lastSelected = block.isSelected;
				block.lastType = block.data.type;
				block.lastEase = block.data.ease;
				block.lastColor = baseColor;
				block.bg.makeGraphic(blockW_int, blockH_int, FlxColor.TRANSPARENT, true);
				var pixels = block.bg.pixels;
				pixels.lock();
				
				// 1. Draw semi-transparent background
				var bgColor = 0xAA12121A; // translucent dark blue-gray
				var tempRect = new openfl.geom.Rectangle(0, 0, blockW_int, blockH_int);
				pixels.fillRect(tempRect, bgColor);

				// 2. Draw border
				var borderColor = block.isSelected ? 0xFFFFFF00 : baseColor;
				
				// Top & Bottom borders
				tempRect.setTo(0, 0, blockW_int, 1);
				pixels.fillRect(tempRect, borderColor);
				tempRect.setTo(0, blockH_int - 1, blockW_int, 1);
				pixels.fillRect(tempRect, borderColor);
				// Left & Right borders
				tempRect.setTo(0, 0, 1, blockH_int);
				pixels.fillRect(tempRect, borderColor);
				tempRect.setTo(blockW_int - 1, 0, 1, blockH_int);
				pixels.fillRect(tempRect, borderColor);

				// 3. Draw inner graphics based on type
				if (block.data.type == "tween")
				{
					// Draw ease curve
					var easeFunc = atoms.EaseUtils.fromName(block.data.ease);
					var prevY:Int = -1;
					var stepX:Int = blockW_int > 500 ? Std.int(Math.max(1, Math.floor(blockW_int / 300))) : 1;
					var prevX:Int = 0;
					var x:Int = 0;
					while (x < blockW_int)
					{
						var t = (blockW_int <= 1) ? 0.0 : x / (blockW_int - 1);
						if (t < 0.0) t = 0.0; else if (t > 1.0) t = 1.0;
						var val = easeFunc(t);
						if (Math.isNaN(val)) val = t;
						
						// Clamp and map to block height
						var yVal = Std.int(FlxMath.bound((1.0 - val) * (blockH_int - 4) + 2, 1, blockH_int - 2));

						if (prevY == -1) prevY = yVal;

						// Fill vertically to connect points smoothly
						var yStart = Math.min(prevY, yVal);
						var yEnd = Math.max(prevY, yVal);
						for (fillX in prevX...x + 1)
						{
							for (y in Std.int(yStart)...Std.int(yEnd + 1))
							{
								pixels.setPixel32(fillX, y, borderColor);
							}
						}
						prevY = yVal;
						prevX = x;
						if (x < blockW_int - 1 && x + stepX >= blockW_int)
							x = blockW_int - 1;
						else
							x += stepX;
					}
				}
				else
				{
					// Draw "Set" marker: a small vertical diamond/line in the center
					var centerX = Std.int(blockW_int / 2);
					var centerY = Std.int(blockH_int / 2);
					
					// Draw a 4x4 diamond shape
					for (dx in -2...3)
					{
						for (dy in -2...3)
						{
							if (Math.abs(dx) + Math.abs(dy) <= 2)
							{
								var px = centerX + dx;
								var py = centerY + dy;
								if (px >= 0 && px < blockW_int && py >= 0 && py < blockH_int)
								{
									pixels.setPixel32(px, py, borderColor);
								}
							}
						}
					}
				}
				pixels.unlock();
				block.bg.dirty = true;
			}

			var modName = state.loadedModifiers[rowIndex].name;
			// Only touch the label when something actually changed.
			// Reassigning fieldWidth every frame forced FlxText to regenerate
			// its texture for every block, which is what tanked the FPS.
			if (block.lastLabelName != modName || block.lastLabelValue != block.data.value)
			{
				block.label.text = modName + " (" + block.data.value + ")";
				block.lastLabelName = modName;
				block.lastLabelValue = block.data.value;
			}
			if (block.lastLabelW != blockW)
			{
				block.label.fieldWidth = Math.max(100, Math.min(blockW, 400));
				block.lastLabelW = blockW;
			}
			block.label.x = block.x + 4;
			block.label.y = block.y + 2;
			block.label.borderStyle = OUTLINE;
			block.label.borderColor = 0xFF000000;
			block.label.borderSize = 1;
		});
	}

	/**
	 * Positions every event flag along the timeline (horizontal = beat) in the
	 * top strip of the timeline window and shows a tooltip for the one under
	 * the cursor. Visualization only: events are never modified here.
	 */
	function updateEventFlags():Void
	{
		if (eventFlags == null) return;

		var scrollY:Float = (state.camEditor != null) ? state.camEditor.scroll.y : 0.0;
		var showTimelineBar:Bool = (scrollY > -355);

		// Hide the flags whenever a substate/menu is open or the timeline slid off-screen (fullscreen).
		var blocked:Bool = (state.subState != null) || !showTimelineBar;
		if (eventTooltip != null) eventTooltip.visible = false;
		if (blocked)
		{
			eventFlags.forEachAlive(function(flag:EventFlag) { flag.visible = false; });
			return;
		}

		var mouseX = FlxG.mouse.x;
		var mouseY = FlxG.mouse.y;
		var stripTop = EditorLayout.timelineWindowY - scrollY;
		var stripBottom = stripTop + EditorLayout.TOPBAR_HEIGHT;

		var hovered:EventFlag = null;

		eventFlags.forEachAlive(function(flag:EventFlag)
		{
			var beat:Float = 0.0;
			try {
				if (Reflect.hasField(Conductor, "getBeat"))
					beat = Reflect.callMethod(Conductor, Reflect.field(Conductor, "getBeat"), [flag.strumTime]);
				else
					beat = TimeUtils.getBeatFromTime(flag.strumTime);
			} catch (e:Dynamic) {
				beat = TimeUtils.getBeatFromTime(flag.strumTime);
			}

			var fx = EditorLayout.GRID_COL_X + (beat * zoomX - scrollX);
			flag.x = fx;
			flag.y = stripTop + 3;
			flag.visible = (fx + flag.width > EditorLayout.GRID_COL_X && fx < FlxG.width && flag.y < FlxG.height);

			if (flag.visible && mouseX >= flag.x && mouseX <= flag.x + flag.width
				&& mouseY >= stripTop && mouseY <= stripBottom)
			{
				hovered = flag;
			}
		});

		if (eventTooltip == null) return;

		if (hovered != null)
		{
			eventTooltip.text = hovered.tooltipText();
			eventTooltip.visible = true;
			var vw:Float = FlxG.width;
			var vh:Float = FlxG.height;
			var tx:Float = mouseX + 14;
			var ty:Float = mouseY + 4;
			if (tx + eventTooltip.width > vw) tx = mouseX - eventTooltip.width - 6;
			if (ty + eventTooltip.height > vh) ty = vh - eventTooltip.height - 2;
			eventTooltip.x = tx;
			eventTooltip.y = ty;
		}
		else
		{
			eventTooltip.visible = false;
		}
	}

	public function loadPlacements():Void
	{
		// Reuse existing blocks instead of destroying/creating a FlxSprite +
		// FlxText for every event every time the placements change.
		var i = 0;
		for (pl in state.unrolledPlacements)
		{
			var block:ModifierBlock;
			if (i < modifierBlocks.length)
			{
				block = modifierBlocks.members[i];
			}
			else
			{
				block = new ModifierBlock(this, pl);
				block.cameras = [state.camTimeline];
				modifierBlocks.add(block);
			}
			block.data = pl;
			block.exists = true;
			block.alive = true;
			// Reset cached state so the graphic/text are rebuilt for the new data
			block.lastType = null;
			block.lastEase = null;
			block.lastLabelName = null;
			block.lastLabelValue = Math.NaN;
			block.lastLabelW = -1;
			var isGhost = true;
			for (orig in state.timelinePlacements)
			{
				if (orig.beat == pl.beat && orig.modifierRef == pl.modifierRef && orig.type == pl.type && orig.value == pl.value)
				{
					isGhost = false;
					break;
				}
			}
			block.bg.alpha = isGhost ? 0.5 : 1;
			block.label.alpha = isGhost ? 0.5 : 1;
			block.visible = true;
			block.active = true;
			i++;
		}
		// Hide leftover pooled blocks that are no longer used
		while (i < modifierBlocks.length)
		{
			var b = modifierBlocks.members[i++];
			b.exists = false;
			b.visible = false;
			b.active = false;
		}
	}
}

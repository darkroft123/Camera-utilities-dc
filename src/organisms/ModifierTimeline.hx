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

class ModifierTimeline extends FlxGroup
{
	public var scrollX:Float = 0.0;
	public var zoomX:Float = 10.0;

	public var gridSprite:FlxSprite;
	public var cursorLine:FlxSprite;

	public var modifierBlocks:FlxTypedGroup<ModifierBlock>;
	public var beatLabels:FlxTypedGroup<FlxText>;
	public var gridLines:FlxTypedGroup<FlxSprite>;
	public var eventFlags:FlxTypedGroup<FlxSprite>;

	public var state:ModchartEditor;
	var lastSongLen:Float = 0;

	// Cached values to avoid recalculating every frame
	private var lastScrollX:Float = -1;
	private var lastZoomX:Float = -1;
	private var lastGridW:Int = -1;

	// Cached row index map: modifierRef -> rowIndex (rebuilt only when loadedModifiers changes)
	private var rowIndexCache:Map<String, Int>;
	private var lastModifiersRef:Array<Dynamic>;
	private var lastModifiersLength:Int = -1;

	// Cached rectangles for block drawing to avoid allocation each frame
	private var _cachedBgRect:openfl.geom.Rectangle;
	private var _cachedTopRect:openfl.geom.Rectangle;
	private var _cachedBotRect:openfl.geom.Rectangle;
	private var _cachedLeftRect:openfl.geom.Rectangle;
	private var _cachedRightRect:openfl.geom.Rectangle;

	public function new(state:ModchartEditor)
	{
		super();
		this.state = state;

		// Initialize cached rectangles
		_cachedBgRect = new openfl.geom.Rectangle(0, 0, 0, 0);
		_cachedTopRect = new openfl.geom.Rectangle(0, 0, 0, 1);
		_cachedBotRect = new openfl.geom.Rectangle(0, 0, 0, 1);
		_cachedLeftRect = new openfl.geom.Rectangle(0, 0, 1, 0);
		_cachedRightRect = new openfl.geom.Rectangle(0, 0, 1, 0);

		rowIndexCache = new Map<String, Int>();
		lastModifiersRef = null;
		lastModifiersLength = -1;

		cameras = [state.camTimeline];

		var gridW = EditorLayout.GRID_COL_W;
		var gridH = Std.int(EditorLayout.timelineCamH);

		// Grid background
		gridSprite = new FlxSprite(0, 0);
		gridSprite.makeGraphic(gridW, gridH, 0xFF2A2A3E, true);
		gridSprite.scrollFactor.set(1, 1);
		gridSprite.cameras = [state.camTimeline];
		add(gridSprite);

		gridLines = new FlxTypedGroup<FlxSprite>();
		add(gridLines);

		beatLabels = new FlxTypedGroup<FlxText>();
		add(beatLabels);

		eventFlags = new FlxTypedGroup<FlxSprite>();
		add(eventFlags);

		drawGrid();

		// Cursor line
		cursorLine = new FlxSprite(0, 0);
		cursorLine.makeGraphic(2, gridH, 0xFFFF5050);
		cursorLine.scrollFactor.set(0, 1);
		cursorLine.cameras = [state.camTimeline];
		add(cursorLine);

		modifierBlocks = new FlxTypedGroup<ModifierBlock>();
		add(modifierBlocks);
	}

	public function invalidateGrid():Void
	{
		lastScrollX = -1;
		lastZoomX = -1;
	}

	private function rebuildRowIndexCache():Void
	{
		rowIndexCache.clear();
		for (i in 0...state.loadedModifiers.length)
		{
			rowIndexCache.set(state.loadedModifiers[i].name, i);
		}
	}

	public function drawGrid():Void
	{
		var gridW = EditorLayout.GRID_COL_W;
		var gridH = Std.int(gridSprite.height);
		
		var startBeat:Int = Std.int(Math.max(0, Math.floor(scrollX / zoomX)));
		var endBeat:Int = Std.int(Math.ceil((scrollX + gridW) / zoomX)) + 1;

		var beatLineColor = 0x33FFFFFF;
		var sectionLineColor = 0x66FFFFFF;

		if (beatLabels != null) beatLabels.forEachAlive(function(txt:FlxText) { txt.visible = false; });
		if (gridLines != null) gridLines.forEachAlive(function(spr:FlxSprite) { spr.visible = false; });

		var labelIndex = 0;
		var lineIndex = 0;

		for (i in startBeat...endBeat)
		{
			var xPos = Std.int(i * zoomX - scrollX);
			if (xPos < 0 || xPos >= gridW) continue;

			var isSection = (i % 4 == 0);
			var color = isSection ? sectionLineColor : beatLineColor;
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
					txt.setFormat(Paths.font("vcr.ttf"), 12, 0xFFFFFFFF, "left");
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
				txt.visible = true;
				labelIndex++;
			}
		}

		if (eventFlags != null) eventFlags.forEachAlive(function(spr:FlxSprite) { spr.visible = false; });
		var flagIndex = 0;
		if (state.editorPreview != null && state.editorPreview.chartEvents != null) {
			var bpm = (game.Conductor.bpm > 0) ? game.Conductor.bpm : 120;
			var crochet = (60 / bpm) * 1000;
			for (event in state.editorPreview.chartEvents) {
				var evBeat = event[1] / crochet;
				if (evBeat >= startBeat && evBeat <= endBeat) {
					var xPos = Std.int(evBeat * zoomX - scrollX);
					if (xPos >= 0 && xPos < gridW) {
						var spr:FlxSprite = null;
						if (flagIndex >= eventFlags.length) {
							spr = new FlxSprite(xPos, 0);
							spr.makeGraphic(12, 14, FlxColor.TRANSPARENT, true);
							var pixels = spr.pixels;
							pixels.fillRect(new openfl.geom.Rectangle(0, 0, 2, 14), FlxColor.WHITE); // flagpole
							pixels.fillRect(new openfl.geom.Rectangle(2, 0, 10, 8), 0xFFFF0044); // red flag
							spr.scrollFactor.set(0, 1);
							spr.cameras = [state.camTimeline];
							eventFlags.add(spr);
						} else {
							spr = eventFlags.members[flagIndex];
						}
						spr.x = xPos;
						spr.y = 4;
						spr.visible = true;
						flagIndex++;
					}
				}
			}
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		var bpm = (Conductor.bpm > 0) ? Conductor.bpm : 120;
		var crochet = (60 / bpm) * 1000;

		var curTime = Conductor.songPosition;
		var curBeat = curTime / crochet;
		var cursorTimelineX = curBeat * zoomX;
		var gridW = EditorLayout.GRID_COL_W;

		scrollX = cursorTimelineX - gridW / 2;
		if (scrollX < 0) scrollX = 0;

		// Position cursor line
		cursorLine.x = cursorTimelineX - scrollX - cursorLine.width / 2;

		// Only redraw grid when scroll/zoom actually changed
		if (scrollX != lastScrollX || zoomX != lastZoomX || gridW != lastGridW)
		{
			lastScrollX = scrollX;
			lastZoomX = zoomX;
			lastGridW = gridW;
			drawGrid();
		}

		// Rebuild row index cache if modifiers list changed
		if (lastModifiersRef != state.loadedModifiers || state.loadedModifiers.length != lastModifiersLength)
		{
			lastModifiersRef = state.loadedModifiers;
			lastModifiersLength = state.loadedModifiers.length;
			rebuildRowIndexCache();
		}

		// Update positions and visual graphics of modifier blocks
		modifierBlocks.forEachAlive(function(block:ModifierBlock)
		{
			// Use cached row index instead of linear search
			var rowIndex:Int = rowIndexCache.exists(block.data.modifierRef) ? rowIndexCache.get(block.data.modifierRef) : -1;

			if (rowIndex == -1)
			{
				block.visible = false;
				return;
			}

			block.visible = true;

			var blockX = block.data.beat * zoomX - scrollX;
			var blockY = rowIndex * EditorLayout.ROW_SIZE_Y;
			var durationBeats = (block.data.duration != null && block.data.duration > 0) ? block.data.duration : 1;
			var blockW = durationBeats * zoomX;
			if (block.data.type == "set") blockW = Math.max(4, zoomX * 0.25);
			var blockH = EditorLayout.ROW_SIZE_Y - 2;

			block.x = blockX;
			block.y = blockY;

			var blockW_int = Std.int(Math.max(4, blockW));
			var blockH_int = Std.int(Math.max(4, blockH));

			// Recreate graphic only if dimensions or selection/color state changed
			var stateKey:String = blockW_int + "x" + blockH_int + "_" + (block.isSelected ? "s" : "n") + "_" + block.data.type + "_" + block.data.ease;
			if (block.bg.width != blockW_int || block.bg.height != blockH_int || block.stateKey != stateKey)
			{
				block.stateKey = stateKey;
				block.bg.makeGraphic(blockW_int, blockH_int, FlxColor.TRANSPARENT, true);
				var pixels = block.bg.pixels;
				
				// 1. Draw semi-transparent background
				var bgColor = 0xAA12121A; // translucent dark blue-gray
				_cachedBgRect.setTo(0, 0, blockW_int, blockH_int);
				pixels.fillRect(_cachedBgRect, bgColor);

				// 2. Draw border
				var baseColor = ModchartEditor.getColorForModifier(block.data.modifierRef);
				var borderColor = block.isSelected ? 0xFFFFFF00 : baseColor;
				
				// Top & Bottom borders
				_cachedTopRect.setTo(0, 0, blockW_int, 1);
				_cachedBotRect.setTo(0, blockH_int - 1, blockW_int, 1);
				pixels.fillRect(_cachedTopRect, borderColor);
				pixels.fillRect(_cachedBotRect, borderColor);
				// Left & Right borders
				_cachedLeftRect.setTo(0, 0, 1, blockH_int);
				_cachedRightRect.setTo(blockW_int - 1, 0, 1, blockH_int);
				pixels.fillRect(_cachedLeftRect, borderColor);
				pixels.fillRect(_cachedRightRect, borderColor);

				// 3. Draw inner graphics based on type
				if (block.data.type == "tween")
				{
					// Draw ease curve
					var easeFunc = atoms.EaseUtils.fromName(block.data.ease);
					var prevY:Int = -1;
					for (x in 0...blockW_int)
					{
						var t = x / (blockW_int - 1);
						if (blockW_int <= 1) t = 0;
						var val = easeFunc(t);
						
						// Clamp and map to block height
						var yVal = Std.int(FlxMath.bound((1.0 - val) * (blockH_int - 4) + 2, 1, blockH_int - 2));

						if (prevY == -1) prevY = yVal;

						// Fill vertically to connect points smoothly
						var yStart = Math.min(prevY, yVal);
						var yEnd = Math.max(prevY, yVal);
						for (y in Std.int(yStart)...Std.int(yEnd + 1))
						{
							pixels.setPixel32(x, y, borderColor);
						}
						prevY = yVal;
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
				block.bg.dirty = true;
			}

			var modName = state.loadedModifiers[rowIndex].name;
			var newText = modName + " (" + block.data.value + ")";
			if (block.label.text != newText) {
				block.label.text = newText;
				block.label.borderStyle = OUTLINE;
				block.label.borderColor = 0xFF000000;
				block.label.borderSize = 1;
			}
			if (block.label.fieldWidth != blockW) {
				block.label.fieldWidth = blockW;
			}
			block.label.x = block.x + 4;
			block.label.y = block.y + 2;
		});
	}

	public function loadPlacements():Void
	{
		modifierBlocks.forEach(function(block:ModifierBlock) { 
			if (block != null) block.destroy(); 
		});
		modifierBlocks.clear();
		for (pl in state.unrolledPlacements)
		{
			var block = new ModifierBlock(this, pl);
			if (state.timelinePlacements.indexOf(pl) == -1) {
				block.bg.alpha = 0.5;
				block.label.alpha = 0.5;
			}
			block.cameras = [state.camTimeline];
			modifierBlocks.add(block);
		}
		invalidateGrid();
	}
}

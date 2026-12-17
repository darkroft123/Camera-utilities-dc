package substates;

import flixel.FlxSubState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.FlxG;
import flixel.math.FlxMath;
import pages.ModchartEditor;

class HelpSubState extends FlxSubState
{
	var parentState:ModchartEditor;
	var cam:flixel.FlxCamera;

	var currentPanel:Int = 0;
	var totalPanels:Int = 8;

	var titleText:FlxText;
	var bodyText:FlxText;
	var pageText:FlxText;
	var prevBtn:FlxSprite;
	var nextBtn:FlxSprite;
	var closeBtn:FlxSprite;
	var prevLabel:FlxText;
	var nextLabel:FlxText;
	var closeLabel:FlxText;
	var graphicLayer:FlxSprite;

	static final PANEL_W:Int = 1100;
	static final PANEL_H:Int = 700;
	static final BG_COLOR:FlxColor = 0xFF1A1A2E;
	static final ACCENT:FlxColor = 0xFF50A0F0;

	var px:Float;
	var py:Float;

	public function new(parentState:ModchartEditor)
	{
		super();
		this.parentState = parentState;
	}

	override public function create():Void
	{
		super.create();
		cam = parentState.uiCam;
		px = (FlxG.width - PANEL_W) >> 1;
		py = (FlxG.height - PANEL_H) >> 1;

		var overlay = new FlxSprite(0, 0);
		overlay.makeGraphic(FlxG.width, FlxG.height, FlxColor.fromRGB(0, 0, 0, 180));
		overlay.scrollFactor.set(0, 0);
		overlay.cameras = [cam];
		add(overlay);

		var panelBg = new FlxSprite(px, py);
		panelBg.makeGraphic(PANEL_W, PANEL_H, BG_COLOR, true);
		panelBg.scrollFactor.set(0, 0);
		panelBg.cameras = [cam];
		add(panelBg);

		var accentBar = new FlxSprite(px, py);
		accentBar.makeGraphic(PANEL_W, 3, ACCENT, true);
		accentBar.scrollFactor.set(0, 0);
		accentBar.cameras = [cam];
		add(accentBar);

		titleText = new FlxText(px + 24, py + 16, PANEL_W - 48, "", 20);
		titleText.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, "left");
		titleText.scrollFactor.set(0, 0);
		titleText.cameras = [cam];
		add(titleText);

		bodyText = new FlxText(px + 24, py + 48, PANEL_W - 48, "", 14);
		bodyText.setFormat(Paths.font("vcr.ttf"), 14, FlxColor.WHITE, "left");
		bodyText.scrollFactor.set(0, 0);
		bodyText.cameras = [cam];
		add(bodyText);

		graphicLayer = new FlxSprite(0, 0);
		graphicLayer.makeGraphic(Std.int(FlxG.width), Std.int(FlxG.height), FlxColor.TRANSPARENT, true);
		graphicLayer.scrollFactor.set(0, 0);
		graphicLayer.cameras = [cam];
		add(graphicLayer);

		pageText = new FlxText(px + 24, py + PANEL_H - 44, PANEL_W - 48, "", 12);
		pageText.setFormat(Paths.font("vcr.ttf"), 12, FlxColor.WHITE, "right");
		pageText.scrollFactor.set(0, 0);
		pageText.cameras = [cam];
		add(pageText);

		var btnY = py + PANEL_H - 38;

		prevBtn = makeBtn(px + 24, btnY, 90, 28, 0xFF333344);
		prevLabel = makeBtnLabel(prevBtn, "< Prev");
		prevBtn.scrollFactor.set(0, 0); prevBtn.cameras = [cam];
		prevLabel.scrollFactor.set(0, 0); prevLabel.cameras = [cam];
		add(prevBtn); add(prevLabel);

		closeBtn = makeBtn(px + (PANEL_W >> 1) - 45, btnY, 90, 28, 0xFF503030);
		closeLabel = makeBtnLabel(closeBtn, "Close");
		closeBtn.scrollFactor.set(0, 0); closeBtn.cameras = [cam];
		closeLabel.scrollFactor.set(0, 0); closeLabel.cameras = [cam];
		add(closeBtn); add(closeLabel);

		nextBtn = makeBtn(px + PANEL_W - 114, btnY, 90, 28, 0xFF333344);
		nextLabel = makeBtnLabel(nextBtn, "Next >");
		nextBtn.scrollFactor.set(0, 0); nextBtn.cameras = [cam];
		nextLabel.scrollFactor.set(0, 0); nextLabel.cameras = [cam];
		add(nextBtn); add(nextLabel);

		showPanel(0);
	}

	function makeBtn(x:Float, y:Float, w:Int, h:Int, color:FlxColor):FlxSprite
	{
		var s = new FlxSprite(x, y);
		s.makeGraphic(w, h, color, true);
		return s;
	}

	function makeBtnLabel(bg:FlxSprite, txt:String):FlxText
	{
		var t = new FlxText(bg.x, bg.y + 5, bg.width, txt, 13);
		t.setFormat(Paths.font("vcr.ttf"), 13, FlxColor.WHITE, "center");
		return t;
	}

	function showPanel(index:Int):Void
	{
		currentPanel = index;
		drawGraphic(index);
		var p = getPanelText(index);
		titleText.text = p.title;
		bodyText.text = p.body;
		pageText.text = "Page " + (currentPanel + 1) + " / " + totalPanels;

		prevBtn.visible = currentPanel > 0;
		prevLabel.visible = currentPanel > 0;
		nextBtn.visible = currentPanel < totalPanels - 1;
		nextLabel.visible = currentPanel < totalPanels - 1;
	}

	function drawRect(x:Int, y:Int, w:Int, h:Int, color:FlxColor):Void
	{
		var px_ = px + x;
		var py_ = py + y;
		graphicLayer.pixels.fillRect(new openfl.geom.Rectangle(px_, py_, w, h), color);
		graphicLayer.dirty = true;
	}

	function drawLine(x1:Int, y1:Int, x2:Int, y2:Int, color:FlxColor, thickness:Int = 1):Void
	{
		if (x1 == x2)
		{
			var minY = Std.int(Math.min(y1, y2));
			var maxY = Std.int(Math.max(y1, y2));
			drawRect(x1, minY, thickness, maxY - minY + 1, color);
		}
		else if (y1 == y2)
		{
			var minX = Std.int(Math.min(x1, x2));
			var maxX = Std.int(Math.max(x1, x2));
			drawRect(minX, y1, maxX - minX + 1, thickness, color);
		}
	}

	function drawText(x:Int, y:Int, txt:String, size:Int = 11, color:FlxColor = 0xFFFFFFFF):Void
	{
		var t = new FlxText(px + x, py + y, 0, txt, size);
		t.setFormat(Paths.font("vcr.ttf"), size, color, "left");
		t.scrollFactor.set(0, 0);
		t.cameras = [cam];
		add(t);
	}

	function clearGraphics():Void
	{
		graphicLayer.pixels.fillRect(new openfl.geom.Rectangle(0, 0, Std.int(FlxG.width), Std.int(FlxG.height)), 0x00000000);
		graphicLayer.dirty = true;

		var toRemove:Array<flixel.FlxBasic> = [];
		for (basic in members)
		{
			if (Std.isOfType(basic, FlxText))
			{
				var t:FlxText = cast basic;
				if (t != titleText && t != bodyText && t != pageText && t != prevLabel && t != nextLabel && t != closeLabel)
					toRemove.push(basic);
			}
		}
		for (r in toRemove) remove(r);
	}

	function drawGraphic(index:Int):Void
	{
		clearGraphics();
		switch (index)
		{
			case 0: drawOverview();
			case 1: drawModifierCreate();
			case 2: drawPlaceEvents();
			case 3: drawConfigure();
			case 4: drawEaseGraphs();
			case 5: drawRepeat();
			case 6: drawNavigation();
			case 7: drawShortcuts();
		}
	}

	// === PAGE 0: Overview ===
	function drawOverview():Void
	{
		var gx = 40;
		var gy = 250;

		drawText(gx, gy - 18, "Timeline Layout:", 13, ACCENT);

		var gridW = 720;
		var gridH = 120;
		drawRect(gx, gy, gridW, gridH, 0xFF2A2A3E);

		for (i in 0...16)
		{
			var lx = gx + Std.int(i * 45);
			var c = (i == 4) ? 0xFF666666 : 0xFF444444;
			drawLine(lx, gy, lx, gy + gridH, c);
		}

		for (i in 0...4)
		{
			var ly = gy + Std.int((i + 1) * 25);
			drawLine(gx, ly, gx + gridW, ly, 0xFF333333);
		}

		var yellowW = Std.int(4 * 45);
		drawRect(gx, gy, yellowW, gridH, 0x44FFCC00);
		drawText(gx + 4, gy + 2, "-4", 11, 0xFFFFCC00);
		drawText(gx + yellowW - 4, gy + 2, "0", 11, 0xFFFFFFFF);

		for (i in 0...6)
		{
			var bx = gx + Std.int((4 + i * 2) * 45);
			var by = gy + 30 + i * 20;
			drawRect(bx, by, 76, 16, 0xAA12121A);
			drawRect(bx, by, 76, 1, 0xFF50A0F0);
			drawRect(bx, by + 15, 76, 1, 0xFF50A0F0);
			drawRect(bx, by, 1, 16, 0xFF50A0F0);
			drawRect(bx + 75, by, 1, 16, 0xFF50A0F0);
		}

		drawText(gx, gy + gridH + 6, "^ Modifier rows (Y axis)", 11, FlxColor.WHITE);
		drawText(gx + gridW - 160, gy + gridH + 6, "Beats (X axis) >", 11, FlxColor.WHITE);

		var infoY = gy + gridH + 30;
		drawRect(gx, infoY, 14, 14, 0x44FFCC00);
		drawText(gx + 22, infoY, "Yellow zone = pre-song area (beats -4 to 0)", 11, FlxColor.WHITE);

		drawRect(gx + 380, infoY, 14, 14, 0xAA12121A);
		drawLine(gx + 380, infoY, gx + 394, infoY, 0xFF50A0F0);
		drawLine(gx + 380, infoY + 14, gx + 394, infoY + 14, 0xFF50A0F0);
		drawText(gx + 402, infoY, "Event block (tween type)", 11, FlxColor.WHITE);
	}

	// === PAGE 1: Create Modifier ===
	function drawModifierCreate():Void
	{
		var gx = 40;
		var gy = 200;

		drawText(gx, gy - 18, "Modifier Types:", 13, ACCENT);

		var types = [
			{name: "cameraX", desc: "Move camera left/right", color: 0xFF44CC44},
			{name: "cameraY", desc: "Move camera up/down", color: 0xFF44CC44},
			{name: "cameraZoom", desc: "Zoom in/out camera", color: 0xFFCC4444},
			{name: "cameraAngle", desc: "Rotate the camera", color: 0xFF4488CC},
			{name: "shakeX / shakeY", desc: "Shake camera effect", color: 0xFFCC8844}
		];

		for (i in 0...types.length)
		{
			var ty = gy + i * 28;
			drawRect(gx, ty, 6, 20, types[i].color);
			drawText(gx + 16, ty + 2, types[i].name, 13, FlxColor.WHITE);
			drawText(gx + 200, ty + 2, "- " + types[i].desc, 13, FlxColor.WHITE);
		}

		var exY = gy + types.length * 28 + 30;
		drawText(gx, exY, "Example: Create a modifier", 13, ACCENT);

		var dialogX = gx;
		var dialogY = exY + 24;
		var dialogW = 440;
		var dialogH = 100;
		drawRect(dialogX, dialogY, dialogW, dialogH, 0xFF222233);
		drawRect(dialogX, dialogY, dialogW, 3, ACCENT);

		drawText(dialogX + 16, dialogY + 14, "Create Modifier", 13, FlxColor.WHITE);

		drawText(dialogX + 16, dialogY + 40, "Name:", 12, FlxColor.WHITE);
		drawRect(dialogX + 70, dialogY + 38, 180, 20, 0xFF1A1A2E);
		drawText(dialogX + 78, dialogY + 40, "Intro Zoom", 12, FlxColor.WHITE);

		drawText(dialogX + 16, dialogY + 68, "Type:", 12, FlxColor.WHITE);
		drawRect(dialogX + 70, dialogY + 66, 140, 20, 0xFF1A1A2E);
		drawText(dialogX + 78, dialogY + 68, "cameraZoom", 12, 0xFFCC4444);

		var resultX = gx + dialogW + 40;
		drawText(resultX, exY, "Result:", 13, ACCENT);
		drawRect(resultX, exY + 24, 200, 24, 0xFF2A2A3E);
		drawRect(resultX, exY + 24, 4, 24, 0xFFCC4444);
		drawText(resultX + 14, exY + 30, "Intro Zoom", 12, FlxColor.WHITE);
		drawText(resultX + 14, exY + 44, "cameraZoom", 11, 0xFFCC4444);
	}

	// === PAGE 2: Place Events ===
	function drawPlaceEvents():Void
	{
		var gx = 40;
		var gy = 250;

		drawText(gx, gy - 18, "How to Place Events (Double-Click):", 13, ACCENT);

		var gridW = 720;
		var gridH = 90;
		drawRect(gx, gy, gridW, gridH, 0xFF2A2A3E);

		for (i in 0...16)
		{
			var lx = gx + Std.int(i * 45);
			drawLine(lx, gy, lx, gy + gridH, 0xFF444444);
		}
		drawLine(gx, gy + 45, gx + gridW, gy + 45, 0xFF333333);

		var cursorX = gx + Std.int(4.5 * 45);
		drawLine(cursorX, gy, cursorX, gy + gridH, 0xFFFF5050);
		drawText(cursorX - 12, gy + gridH + 4, "v cursor", 10, 0xFFFF5050);

		var blockX = gx + Std.int(4 * 45);
		drawRect(blockX + 4, gy + 10, 80, 30, 0xAA12121A);
		drawRect(blockX + 4, gy + 10, 80, 1, 0xFF50A0F0);
		drawRect(blockX + 4, gy + 39, 80, 1, 0xFF50A0F0);
		drawRect(blockX + 4, gy + 10, 1, 30, 0xFF50A0F0);
		drawRect(blockX + 83, gy + 10, 1, 30, 0xFF50A0F0);
		drawText(blockX + 10, gy + 18, "New event", 11, 0xFF50A0F0);

		var arrowY = gy + gridH + 22;
		drawText(gx + 50, arrowY, "Click 1", 12, FlxColor.WHITE);
		drawLine(gx + 105, arrowY + 6, gx + 140, arrowY + 6, 0xFF888888);
		drawText(gx + 150, arrowY, "Click 2", 12, 0xFF50A0F0);
		drawText(gx + 210, arrowY, "= Event Created!", 12, 0xFF50A0F0);

		var selY = arrowY + 30;
		drawText(gx, selY, "Click existing block to SELECT (yellow border):", 12, FlxColor.WHITE);

		var sbx = gx + 20;
		var sby = selY + 22;
		drawRect(sbx, sby, 120, 28, 0xAA12121A);
		drawRect(sbx, sby, 120, 1, 0xFFFFFF00);
		drawRect(sbx, sby + 27, 120, 1, 0xFFFFFF00);
		drawRect(sbx, sby, 1, 28, 0xFFFFFF00);
		drawRect(sbx + 119, sby, 1, 28, 0xFFFFFF00);
		drawText(sbx + 8, sby + 7, "Selected", 11, 0xFFFFFF00);

		var sfx = sbx + 160;
		drawRect(sfx, sby, 120, 28, 0xAA12121A);
		drawRect(sfx, sby, 120, 1, 0xFF50A0F0);
		drawRect(sfx, sby + 27, 120, 1, 0xFF50A0F0);
		drawRect(sfx, sby, 1, 28, 0xFF50A0F0);
		drawRect(sfx + 119, sby, 1, 28, 0xFF50A0F0);
		drawText(sfx + 8, sby + 7, "Normal", 11, 0xFF50A0F0);

		drawText(sfx + 140, sby + 7, "<-- Drag to move", 11, FlxColor.WHITE);
	}

	// === PAGE 3: Configure Events ===
	function drawConfigure():Void
	{
		var gx = 40;
		var gy = 250;

		drawText(gx, gy - 18, "Edit Panel (right side when block selected):", 13, ACCENT);

		var panelX = gx;
		var panelY = gy;
		var pw = 300;
		var ph = 150;
		drawRect(panelX, panelY, pw, ph, 0xFF222233);
		drawRect(panelX, panelY, pw, 3, ACCENT);

		var fields = [
			{label: "Value:", example: "1.5", desc: "= 150% zoom"},
			{label: "Duration:", example: "2", desc: "beats"},
			{label: "Type:", example: "tween", desc: "= smooth transition"},
			{label: "Ease:", example: "easeOut", desc: "= decelerate"},
		];

		for (i in 0...fields.length)
		{
			var fy = panelY + 14 + i * 32;
			drawText(panelX + 12, fy, fields[i].label, 12, FlxColor.WHITE);
			drawRect(panelX + 100, fy, 100, 22, 0xFF1A1A2E);
			drawText(panelX + 108, fy + 3, fields[i].example, 12, FlxColor.WHITE);
			drawText(panelX + 210, fy, fields[i].desc, 11, FlxColor.WHITE);
		}

		var rx = gx + 340;
		var ry = gy;

		drawText(rx, ry, "Tween vs Set:", 13, ACCENT);

		var graphW = 150;
		var graphH = 70;

		// Tween graph
		var twX = rx;
		var twY = ry + 22;
		drawRect(twX, twY, graphW, graphH, 0xFF1A1A2E);
		drawText(twX + 4, twY + 2, "Tween (smooth)", 11, 0xFF44CC44);

		for (x in 0...(graphW - 12))
		{
			var t2 = x / (graphW - 13.0);
			var v = t2;
			var plotY = twY + graphH - 10 - Std.int(v * (graphH - 20));
			drawRect(twX + 6 + x, plotY, 1, 1, 0xFF44CC44);
		}
		drawLine(twX + 6, twY + graphH - 10, twX + graphW - 6, twY + graphH - 10, 0xFF444444);
		drawLine(twX + 6, twY + 10, twX + 6, twY + graphH - 10, 0xFF444444);

		// Set graph
		var stX = rx + graphW + 30;
		drawRect(stX, twY, graphW, graphH, 0xFF1A1A2E);
		drawText(stX + 4, twY + 2, "Set (instant)", 11, 0xFFCC4444);

		drawLine(stX + 6, twY + graphH - 10, stX + graphW - 6, twY + graphH - 10, 0xFF444444);
		drawLine(stX + 6, twY + 10, stX + 6, twY + graphH - 10, 0xFF444444);
		drawLine(stX + 6, twY + 12, stX + 6, twY + graphH - 10, 0xFFCC4444);
		drawLine(stX + 6, twY + 12, stX + graphW - 10, twY + 12, 0xFFCC4444);
		drawLine(stX + graphW - 10, twY + 12, stX + graphW - 10, twY + graphH - 10, 0xFFCC4444);

		// Duration comparison
		var durY = ry + 22 + graphH + 20;
		drawText(rx, durY, "Duration Comparison:", 12, ACCENT);

		var blocks = [
			{w: 140, color: 0xFF50A0F0, label: "Duration = 3 beats"},
			{w: 100, color: 0xFF44CC44, label: "Duration = 2 beats"},
			{w: 60, color: 0xFFCC4444, label: "Duration = 1 beat"}
		];
		var bxOff = 0;
		for (i in 0...blocks.length)
		{
			var dbx = rx + bxOff;
			var dby = durY + 22;
			drawRect(dbx, dby, blocks[i].w, 20, blocks[i].color);
			drawText(dbx + 4, dby + 4, blocks[i].label, 10, 0xFF111111);
			bxOff += blocks[i].w + 12;
		}
	}

	// === PAGE 4: Ease Curves ===
	function drawEaseGraphs():Void
	{
		var gx = 40;
		var gy = 148;

		drawText(gx, gy - 18, "Ease Curves (how the value changes over time):", 13, ACCENT);

		var eases = [
			{name: "linear", color: 0xFFFFFFFF},
			{name: "easeIn", color: 0xFF44CC44},
			{name: "easeOut", color: 0xFF50A0F0},
			{name: "easeInOut", color: 0xFFCC44CC},
			{name: "cubeIn", color: 0xFFCC8844},
			{name: "cubeOut", color: 0xFF44CCCC}
		];

		var graphW = 110;
		var graphH = 70;
		var cols = 3;
		var spacingX = 24;
		var spacingY = 24;

		for (i in 0...eases.length)
		{
			var col = i % cols;
			var row = Std.int(i / cols);
			var gx2 = gx + col * (graphW + spacingX);
			var gy2 = gy + row * (graphH + 34);

			drawRect(gx2, gy2, graphW, graphH, 0xFF1A1A2E);
			drawLine(gx2, gy2 + graphH - 5, gx2 + graphW, gy2 + graphH - 5, 0xFF333333);
			drawLine(gx2, gy2 + 5, gx2, gy2 + graphH - 5, 0xFF333333);

			for (x in 0...(graphW - 10))
			{
				var t2 = x / (graphW - 11.0);
				var v = computeEase(eases[i].name, t2);
				var plotY = gy2 + graphH - 5 - Std.int(FlxMath.bound(v * (graphH - 14), 0, graphH - 14));
				drawRect(gx2 + 5 + x, plotY, 1, 1, eases[i].color);
			}

			drawText(gx2 + 4, gy2 + graphH + 4, eases[i].name, 11, eases[i].color);
		}

		var exY = gy + (graphH + 34) * 2 + 20;
		drawText(gx, exY, "Example: easeOut zoom from 1.0 to 2.0 over 4 beats", 12, FlxColor.WHITE);

		var chartX = gx;
		var chartY = exY + 22;
		var chartW = 500;
		var chartH = 100;
		drawRect(chartX, chartY, chartW, chartH, 0xFF1A1A2E);
		drawLine(chartX, chartY + chartH - 5, chartX + chartW, chartY + chartH - 5, 0xFF333333);
		drawLine(chartX, chartY + 5, chartX, chartY + chartH - 5, 0xFF333333);

		for (beat in 0...5)
		{
			var bx = chartX + Std.int(beat * (chartW / 4.0));
			drawLine(bx, chartY + chartH - 5, bx, chartY + chartH - 1, 0xFF555555);
			drawText(bx - 4, chartY + chartH + 2, Std.string(beat), 10, FlxColor.WHITE);
		}

		for (x in 0...chartW)
		{
			var t2 = x / (chartW - 1.0);
			var v = computeEase("easeOut", t2);
			var val = 1.0 + v;
			var normVal = (val - 1.0) / 1.0;
			var plotY = chartY + chartH - 5 - Std.int(FlxMath.bound(normVal * (chartH - 14), 0, chartH - 14));
			drawRect(chartX + x, plotY, 1, 1, 0xFF50A0F0);
		}

		drawText(chartX + chartW + 10, chartY + 6, "2.0", 11, FlxColor.WHITE);
		drawText(chartX + chartW + 10, chartY + chartH - 16, "1.0", 11, FlxColor.WHITE);
		drawText(chartX + chartW + 8, chartY + (chartH >> 1) - 6, "val", 11, FlxColor.WHITE);
	}

	function computeEase(name:String, t:Float):Float
	{
		switch (name)
		{
			case "linear": return t;
			case "easeIn": return t * t;
			case "easeOut": return 1 - (1 - t) * (1 - t);
			case "easeInOut":
				if (t < 0.5) return 2 * t * t;
				return 1 - (-2 * t + 2) * (-2 * t + 2) / 2;
			case "cubeIn": return t * t * t;
			case "cubeOut": return 1 - Math.pow(1 - t, 3);
		}
		return t;
	}

	// === PAGE 5: Repeat ===
	function drawRepeat():Void
	{
		var gx = 40;
		var gy = 250;

		drawText(gx, gy - 18, "Repeat: One event, multiple triggers", 13, ACCENT);

		var gridW = 720;
		var gridH = 55;
		drawRect(gx, gy, gridW, gridH, 0xFF2A2A3E);

		for (i in 0...16)
		{
			var lx = gx + Std.int(i * 45);
			drawLine(lx, gy, lx, gy + gridH, 0xFF444444);
		}

		var gap = 90;
		var origX = gx + 45;
		var bw = 70;
		var bh = 34;
		var by = gy + 10;

		drawRect(origX, by, bw, bh, 0xAA12121A);
		drawRect(origX, by, bw, 1, 0xFF50A0F0);
		drawRect(origX, by + bh - 1, bw, 1, 0xFF50A0F0);
		drawRect(origX, by, 1, bh, 0xFF50A0F0);
		drawRect(origX + bw - 1, by, 1, bh, 0xFF50A0F0);
		drawText(origX + 6, by + 10, "Original", 11, 0xFF50A0F0);

		for (rep in 1...4)
		{
			var rx = origX + rep * gap;
			drawRect(rx, by, bw, bh, 0x4412121A);
			drawRect(rx, by, bw, 1, 0x6650A0F0);
			drawRect(rx, by + bh - 1, bw, 1, 0x6650A0F0);
			drawRect(rx, by, 1, bh, 0x6650A0F0);
			drawRect(rx + bw - 1, by, 1, bh, 0x6650A0F0);
			drawText(rx + 8, by + 10, "Ghost " + rep, 11, 0x8850A0F0);

			drawLine(origX + bw, Std.int(by + bh / 2), rx, Std.int(by + bh / 2), 0xFF50A0F0);
			var midX = Std.int((origX + bw + rx) / 2);
			drawText(midX - 10, by - 14, "gap", 10, FlxColor.WHITE);
		}

		var ey = gy + gridH + 24;
		drawText(gx, ey, "Settings:", 13, ACCENT);

		var fields = [
			"Count: 3  (creates 3 ghost copies)",
			"Gap:   2  (2 beats between each)",
			"Result: event fires at beat B, B+2, B+4, B+6"
		];
		for (i in 0...fields.length)
		{
			drawRect(gx, ey + 22 + i * 22, 5, 14, 0xFF50A0F0);
			drawText(gx + 14, ey + 22 + i * 22, fields[i], 12, FlxColor.WHITE);
		}

		var timelineY = ey + 22 + fields.length * 22 + 20;
		drawText(gx, timelineY, "Timeline result:", 11, FlxColor.WHITE);
		var tlY = timelineY + 18;
		drawRect(gx, tlY, gridW, 10, 0xFF333333);

		var beats = [0, 2, 4, 6];
		for (b in beats)
		{
			var bx = gx + Std.int(b * 45);
			drawRect(bx, tlY, 5, 10, 0xFF50A0F0);
		}
		for (b in 0...14)
		{
			var bx = gx + Std.int(b * 45);
			drawText(bx - 2, tlY + 14, Std.string(b), 10, FlxColor.WHITE);
		}
	}

	// === PAGE 6: Navigation ===
	function drawNavigation():Void
	{
		var gx = 40;
		var gy = 200;

		drawText(gx, gy - 18, "Navigation & Controls:", 13, ACCENT);

		var controls = [
			{key: "Mouse Wheel", action: "Zoom in/out (hold Ctrl) or scroll vertically", color: 0xFF44CC44},
			{key: "Click Ruler", action: "Seek to that beat position", color: 0xFF50A0F0},
			{key: "Drag Block", action: "Move event to new beat or modifier row", color: 0xFFCC4444},
			{key: "Left / Right", action: "Nudge selected event by 1 snap unit", color: 0xFFCC8844}
		];

		for (i in 0...controls.length)
		{
			var cy = gy + i * 32;
			drawRect(gx, cy, 150, 24, 0xFF222233);
			drawRect(gx, cy, 4, 24, controls[i].color);
			drawText(gx + 12, cy + 5, controls[i].key, 12, controls[i].color);
			drawText(gx + 166, cy + 5, controls[i].action, 12, FlxColor.WHITE);
		}

		var playY = gy + controls.length * 32 + 24;
		drawText(gx, playY, "Playback:", 13, ACCENT);

		var pby = playY + 22;
		drawRect(gx, pby, 36, 28, 0xFF44CC44);
		drawText(gx + 12, pby + 6, ">", 16, 0xFF111111);
		drawText(gx + 48, pby + 6, "= Play / Pause", 12, FlxColor.WHITE);

		var saveY = pby + 48;
		drawText(gx, saveY, "Scroll Limits:", 13, ACCENT);

		var slx = gx;
		var sly = saveY + 22;
		var slw = 400;
		var slh = 60;
		drawRect(slx, sly, slw, slh, 0xFF2A2A3E);
		drawRect(slx, sly, Std.int(slw * 0.2), slh, 0x44FFCC00);
		drawLine(slx + Std.int(slw * 0.2), sly, slx + Std.int(slw * 0.2), sly + slh, 0xFFFFCC00);
		drawText(slx + 8, sly + 4, "Yellow zone", 11, 0xFFFFCC00);
		drawText(slx + 8, sly + 22, "(-4 to 0)", 11, 0xFFFFCC00);
		drawText(slx + Std.int(slw * 0.2) + 12, sly + 4, "Normal area", 11, FlxColor.WHITE);
		drawText(slx + Std.int(slw * 0.2) + 12, sly + 22, "(beat 0 and beyond)", 11, FlxColor.WHITE);

		drawText(slx, sly + slh + 6, "^ Timeline auto-scrolls to follow cursor", 10, FlxColor.WHITE);
	}

	// === PAGE 7: Shortcuts ===
	function drawShortcuts():Void
	{
		var gx = 40;
		var gy = 170;

		drawText(gx, gy - 18, "Keyboard Shortcuts:", 13, ACCENT);

		var shortcuts = [
			{key: "Ctrl + C", action: "Copy selected event"},
			{key: "Ctrl + V", action: "Paste event at cursor"},
			{key: "Delete", action: "Delete selected event"},
			{key: "Left / Right", action: "Nudge event beat"},
			{key: "Space", action: "Play / Pause song"},
			{key: "ESC", action: "Close substate / deselect"}
		];

		for (i in 0...shortcuts.length)
		{
			var sy = gy + i * 28;
			drawRect(gx, sy, 160, 22, 0xFF222233);
			drawText(gx + 10, sy + 4, shortcuts[i].key, 12, FlxColor.WHITE);
			drawText(gx + 176, sy + 4, shortcuts[i].action, 12, FlxColor.WHITE);
		}

		var flowY = gy + shortcuts.length * 28 + 30;
		drawText(gx, flowY, "Workflow Summary:", 13, ACCENT);

		var steps = [
			{txt: "1. Create Modifier", color: 0xFF44CC44},
			{txt: "2. Double-Click Grid", color: 0xFF50A0F0},
			{txt: "3. Edit Properties", color: 0xFFCC4444},
			{txt: "4. Preview & Save", color: 0xFFCC8844}
		];
		var sx = gx;
		for (i in 0...steps.length)
		{
			var sw = 150;
			var sh = 36;
			var sy2 = flowY + 22;
			drawRect(sx, sy2, sw, sh, 0xFF222233);
			drawRect(sx, sy2, sw, 3, steps[i].color);
			drawText(sx + 10, sy2 + 12, steps[i].txt, 11, steps[i].color);

			if (i < steps.length - 1)
			{
				var arrowX = sx + sw + 6;
				drawText(arrowX, sy2 + 10, "->", 14, FlxColor.WHITE);
			}
			sx += sw + 36;
		}

		var tipsY = flowY + 78;
		drawText(gx, tipsY, "Tips:", 13, ACCENT);
		var tips = [
			"Yellow zone is pre-song (beats -4 to 0)",
			"Use ease curves for natural-looking camera motion",
			"Auto-save every 3 minutes if enabled",
			"Drag blocks to quickly reposition events"
		];
		for (i in 0...tips.length)
		{
			drawRect(gx, tipsY + 22 + i * 22, 5, 14, 0xFF50A0F0);
			drawText(gx + 14, tipsY + 22 + i * 22, tips[i], 12, FlxColor.WHITE);
		}
	}

	function getPanelText(index:Int):{title:String, body:String}
	{
		switch (index)
		{
			case 0: return {
				title: "Camera Modchart Editor",
				body: "This editor lets you create camera movements\nand effects for FNF songs.\n\nYou define WHEN and HOW the camera moves\nby placing events on a timeline.\n\nThe diagram shows the editor layout:\nmodifier rows on the left, beat grid on the right,\nyellow zone = pre-song area (beats -4 to 0)."
			};
			case 1: return {
				title: "Step 1: Create a Modifier",
				body: "A modifier defines WHAT camera effect you want.\n\n1. Menu Modchart > Create Modifier\n2. Choose a name (e.g. 'Camera Zoom')\n3. Pick a type from the dropdown\n\nTypes are shown in the diagram with their\ncolors and descriptions."
			};
			case 2: return {
				title: "Step 2: Place Events",
				body: "Events tell the camera WHEN to do something.\n\n1. Click a modifier in the left column\n2. DOUBLE-CLICK on the grid to create\n   (1st click selects, 2nd click places)\n3. Click existing blocks to SELECT them\n   (yellow border = selected)\n4. Drag blocks to move them"
			};
			case 3: return {
				title: "Step 3: Configure Events",
				body: "Select a block to see the Edit Panel.\n\nValue = target number (e.g. 1.5 = 150% zoom)\nDuration = how many beats it lasts\nType = tween (smooth) or set (instant)\nEase = acceleration curve\n\nThe diagram shows Tween vs Set and\nhow Duration affects block length."
			};
			case 4: return {
				title: "Step 4: Ease Curves",
				body: "Easing controls HOW the value changes.\n\nlinear = constant speed\neaseIn = starts slow, speeds up\neaseOut = starts fast, slows down\neaseInOut = smooth both ends\ncubeIn/cubeOut = stronger curves\n\nThe chart shows an easeOut zoom from\n1.0 to 2.0 over 4 beats."
			};
			case 5: return {
				title: "Step 5: Repeat Events",
				body: "Repeat makes an event fire multiple times.\n\nCount = number of ghost copies\nGap = beats between each firing\n\nGhost blocks (semi-transparent) show\nwhere repeats will trigger.\n\nThe timeline at the bottom shows\nthe actual beat positions."
			};
			case 6: return {
				title: "Step 6: Navigation",
				body: "Controls for moving around the editor.\n\nScroll wheel = zoom (hold Ctrl) or scroll Y\nClick ruler = seek to beat\nDrag block = move event\n\nThe diagram shows scroll limits and\nthe yellow/normal zone boundary."
			};
			case 7: return {
				title: "Shortcuts & Workflow",
				body: "Keyboard shortcuts for faster editing.\n\nThe workflow diagram shows the typical\n4-step process from creation to save.\n\nTips at the bottom for getting the\nmost out of the editor."
			};
		}
		return {title: "", body: ""};
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (FlxG.keys.justPressed.ESCAPE)
		{
			close();
			return;
		}

		if (FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.UP)
		{
			if (currentPanel > 0) showPanel(currentPanel - 1);
		}
		else if (FlxG.keys.justPressed.RIGHT || FlxG.keys.justPressed.DOWN)
		{
			if (currentPanel < totalPanels - 1) showPanel(currentPanel + 1);
		}

		if (FlxG.mouse.justPressed)
		{
			var mx = FlxG.mouse.x;
			var my = FlxG.mouse.y;

			if (prevBtn.visible && hitTest(prevBtn, mx, my))
			{
				if (currentPanel > 0) showPanel(currentPanel - 1);
			}
			else if (nextBtn.visible && hitTest(nextBtn, mx, my))
			{
				if (currentPanel < totalPanels - 1) showPanel(currentPanel + 1);
			}
			else if (hitTest(closeBtn, mx, my))
			{
				close();
			}
		}
	}

	function hitTest(spr:FlxSprite, mx:Float, my:Float):Bool
	{
		return mx >= spr.x && mx <= spr.x + spr.width && my >= spr.y && my <= spr.y + spr.height;
	}
}

package options;

import body.Main;
import debug.FPSCounter;
import debug.fps.FpsPages;
import debug.fps.FpsSections;
import flixel.addons.display.shapes.FlxShapeBox;
import flixel.util.FlxSpriteUtil;

/**
	FPS overlay editor: drag the counter where you want it, and set up what the F3
	pages contain. Same idea as the combo offset menu, but this one also owns the
	page list.
**/
class FpsPositionState extends MusicBeatState
{
	static inline var MAX_PAGES:Int = 12;

	var camGame:FlxCamera;
	var camHUD:FlxCamera;

	var bg:FlxSprite;
	var guide:FlxSprite;
	var outline:FlxShapeBox;

	var titleText:FlxText;
	var pagesHead:FlxText;
	var contentHead:FlxText;
	var hintText:FlxText;
	var coordText:FlxText;

	var listBg:FlxSprite;
	var listBg2:FlxSprite;
	var rows:Array<FlxText> = [];

	var fps:FPSCounter;
	var wasVisible:Bool = true;
	var loaded:Bool = false;

	// 0 = page list on the left, 1 = content of the selected page
	var zone:Int = 0;
	var pageSel:Int = 0;
	var rowSel:Int = 0;

	var dragging:Bool = false;
	var dragBase:FlxPoint = new FlxPoint(); // position minus pointer, fixed while dragging
	var shownKey:String = '';

	// editor layout, game units
	static inline var LIST_X:Float = 10;
	static inline var PANEL_W:Float = 330;
	static inline var PAGES_Y:Float = 132;
	static inline var CONTENT_Y:Float = 382;
	static inline var ROW_H:Float = 21;

	override public function create()
	{
		#if DISCORD_ALLOWED
		DiscordClient.changePresence("FPS Counter Position", null);
		#end

		camGame = initPsychCamera();
		camHUD = new FlxCamera();
		camHUD.bgColor.alpha = 0;
		FlxG.cameras.add(camHUD, false);

		persistentUpdate = true;
		FlxG.mouse.visible = true;

		fps = Main.fpsVar;
		if (fps != null)
		{
			// the point of this screen is to see the thing you're moving
			wasVisible = fps.visible;
			fps.visible = true;
			fps.panel.visible = true;
			fps.reloadPages();
			fps.inputLocked = true;
			pageSel = fps.page;
		}

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF0D0D11);
		bg.cameras = [camHUD];
		add(bg);

		guide = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.TRANSPARENT);
		guide.cameras = [camHUD];
		add(guide);
		drawGuide();

		listBg = new FlxSprite(LIST_X - 4, PAGES_Y - 22).makeGraphic(Std.int(PANEL_W + 8), Std.int(CONTENT_Y - PAGES_Y + 4), 0xFF000000);
		listBg.alpha = 0.45;
		listBg.cameras = [camHUD];
		add(listBg);

		var h2:Int = Std.int(FpsSections.ALL.length * ROW_H + 70);
		listBg2 = new FlxSprite(LIST_X - 4, CONTENT_Y - 22).makeGraphic(Std.int(PANEL_W + 8), h2, 0xFF000000);
		listBg2.alpha = 0.45;
		listBg2.cameras = [camHUD];
		add(listBg2);

		// frame around whatever the counter is currently occupying
		outline = new FlxShapeBox(0, 0, 10, 10, {thickness: 1, color: 0x88FFFFFF}, FlxColor.TRANSPARENT);
		outline.cameras = [camHUD];
		add(outline);

		var blackBox:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, 44, FlxColor.BLACK);
		blackBox.alpha = 0.75;
		blackBox.cameras = [camHUD];
		add(blackBox);

		titleText = new FlxText(0, 6, FlxG.width, Language.getPhrase('fps_position', 'FPS Counter'), 32);
		titleText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER);
		titleText.cameras = [camHUD];
		add(titleText);

		pagesHead = smallText(LIST_X, PAGES_Y - 21, Language.getPhrase('fps_pages_head', 'PAGES  (TAB to switch)'));
		contentHead = smallText(LIST_X, CONTENT_Y - 21, Language.getPhrase('fps_content_head', 'CONTENT'));

		hintText = new FlxText(LIST_X, FlxG.height - 44, FlxG.width - LIST_X * 2,
			Language.getPhrase('fps_position_help',
				'drag the counter, WASD nudges (hold Shift for 10 px), R resets this page\n'
				+ 'F3 switches page, arrows navigate the lists, ACCEPT toggles, DELETE removes a page'),
			16);
		hintText.setFormat(Paths.font("vcr.ttf"), 16, 0xFFBBBBBB, LEFT);
		hintText.cameras = [camHUD];
		add(hintText);

		coordText = new FlxText(LIST_X, FlxG.height - 70, 0, '', 18);
		coordText.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		coordText.borderSize = 2;
		coordText.cameras = [camHUD];
		add(coordText);

		rebuild();
		super.create();
	}

	function smallText(x:Float, y:Float, s:String):FlxText
	{
		var t = new FlxText(x, y, 0, s, 16);
		t.setFormat(Paths.font("vcr.ttf"), 16, 0xFF9A9A9A, LEFT);
		t.cameras = [camHUD];
		add(t);
		return t;
	}

	// faint lines so centering by eye is possible
	function drawGuide():Void
	{
		var cx:Float = FlxG.width * 0.5;
		var cy:Float = FlxG.height * 0.5;

		guide.makeGraphic(FlxG.width, FlxG.height, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawLine(guide, cx, 0, cx, FlxG.height, {thickness: 1, color: 0x14FFFFFF});
		FlxSpriteUtil.drawLine(guide, 0, cy, FlxG.width, cy, {thickness: 1, color: 0x14FFFFFF});
		FlxSpriteUtil.drawRect(guide, 0, 0, FlxG.width - 1, FlxG.height - 1, FlxColor.TRANSPARENT, {thickness: 1, color: 0x26FFFFFF});
	}

	// ---------------------------------------------------------------- loop

	override public function update(elapsed:Float)
	{
		super.update(elapsed);

		if (fps == null)
		{
			if (controls.BACK) leave();
			return;
		}

		handleMouse();
		handleKeys();

		outline.x = fps.posX;
		outline.y = fps.posY;
		var w:Float = unitW();
		var h:Float = unitH();
		if (!loaded || outline.shapeWidth != w || outline.shapeHeight != h)
		{
			outline.shapeWidth = w;
			outline.shapeHeight = h;
			loaded = true;
		}

		var key:String = 'page ${fps.page + 1}   [${Std.int(fps.posX)}, ${Std.int(fps.posY)}]';
		if (key != shownKey)
		{
			shownKey = key;
			coordText.text = key;
		}
	}

	function handleMouse():Void
	{
		var m:FlxPoint = FlxG.mouse.getScreenPosition(camHUD);

		if (FlxG.mouse.justPressed && m.x >= LIST_X - 4 && m.x <= LIST_X + PANEL_W)
		{
			// the lists first, they sit behind the counter
			if (m.y >= PAGES_Y && m.y < PAGES_Y + (pageCount() + 1) * ROW_H)
			{
				var r:Int = Std.int((m.y - PAGES_Y) / ROW_H);
				zone = 0;
				if (r < pageCount()) selectPage(r, true);
				else addPage();
				rebuild();
				return;
			}

			if (m.y >= CONTENT_Y && m.y < CONTENT_Y + (FpsSections.ALL.length + 1) * ROW_H)
			{
				var r2:Int = Std.int((m.y - CONTENT_Y) / ROW_H);
				zone = 1;
				rowSel = r2;
				activateRow();
				rebuild();
				return;
			}
		}

		if (FlxG.mouse.justPressed
			&& m.x >= fps.posX && m.x <= fps.posX + unitW()
			&& m.y >= fps.posY && m.y <= fps.posY + unitH())
		{
			dragging = true;
			dragBase.set(fps.pageX(fps.page) - m.x, fps.pageY(fps.page) - m.y);
		}

		if (dragging)
		{
			setPos(dragBase.x + m.x, dragBase.y + m.y);
			if (!FlxG.mouse.pressed) dragging = false;
		}
	}

	function handleKeys():Void
	{
		var up:Bool = FlxG.keys.justPressed.UP;
		var down:Bool = FlxG.keys.justPressed.DOWN;
		var left:Bool = FlxG.keys.justPressed.LEFT;
		var right:Bool = FlxG.keys.justPressed.RIGHT;

		if (FlxG.keys.justPressed.TAB) zone = 1 - zone;

		// F3 walks the pages too, so each one can be placed where it belongs
		var toggle:Array<flixel.input.keyboard.FlxKey> = (ClientPrefs.keyBinds != null) ? ClientPrefs.keyBinds.get('fps_debug') : null;
		if (toggle == null) toggle = [F3];
		if (FlxG.keys.anyJustPressed(toggle))
		{
			selectPage((fps.page + 1) % pageCount(), true);
			rebuild();
		}

		if (zone == 0)
		{
			if (up || down)
			{
				pageSel += up ? -1 : 1;
				if (pageSel < 0) pageSel = pageCount();
				if (pageSel > pageCount()) pageSel = 0;
				if (pageSel < pageCount()) selectPage(pageSel, true);
				rebuild();
			}

			if (controls.ACCEPT)
			{
				if (pageSel >= pageCount()) addPage();
				else
				{
					zone = 1;
					rowSel = 0;
				}
				rebuild();
			}

			if (FlxG.keys.justPressed.DELETE) removePage();
		}
		else
		{
			var rowsN:Int = FpsSections.ALL.length + 1;
			if (up || down)
			{
				rowSel += up ? -1 : 1;
				if (rowSel < 0) rowSel = rowsN - 1;
				if (rowSel >= rowsN) rowSel = 0;
				rebuild();
			}

			if (controls.ACCEPT || left || right)
			{
				activateRow();
				rebuild();
			}
		}

		// WASD nudges, arrows belong to the lists
		var step:Int = FlxG.keys.pressed.SHIFT ? 10 : 1;
		var dx:Int = 0;
		var dy:Int = 0;
		if (FlxG.keys.justPressed.A) dx -= step;
		if (FlxG.keys.justPressed.D) dx += step;
		if (FlxG.keys.justPressed.W) dy -= step;
		if (FlxG.keys.justPressed.S) dy += step;
		if (dx != 0 || dy != 0) setPos(fps.pageX(fps.page) + dx, fps.pageY(fps.page) + dy);

		if (controls.RESET) setPos(10, 6);

		if (controls.BACK) leave();
	}

	// ---------------------------------------------------------------- pages

	inline function pageCount():Int
		return (fps != null) ? fps.pageCount : 0;

	function selectPage(i:Int, preview:Bool):Void
	{
		if (i < 0 || i >= pageCount()) return;
		pageSel = i;
		if (preview)
		{
			fps.page = i;
			fps.updateText();
		}
	}

	function addPage():Void
	{
		if (pageCount() >= MAX_PAGES) return;
		var cfg:String = (pageSel < pageCount()) ? fps.pageConfig(pageSel) : 'list:mem';
		var idx:Int = fps.addPage(cfg);
		selectPage(idx, true);
		rebuild();
	}

	function removePage():Void
	{
		if (pageCount() <= 1) return;
		fps.removePage(pageSel);
		if (pageSel >= pageCount()) pageSel = pageCount() - 1;
		selectPage(pageSel, true);
		rebuild();
	}

	// the row under the cursor in the content list
	function activateRow():Void
	{
		var cfg:String = fps.pageConfig(fps.page);
		var sections:Array<String> = sectionsOf(cfg);

		if (rowSel == 0)
		{
			// flip the layout, keep the sections
			var layout:String = (layoutOf(cfg) == 'compact') ? 'list' : 'compact';
			fps.setPageConfig(fps.page, FpsPages.build(layout, sections));
			return;
		}

		var name:String = FpsSections.ALL[rowSel - 1];
		if (sections.indexOf(name) >= 0) sections.remove(name);
		else sections.push(name);
		fps.setPageConfig(fps.page, FpsPages.build(layoutOf(cfg), sections));
	}

	static function sectionsOf(cfg:String):Array<String>
	{
		var cut:Int = cfg.indexOf(':');
		if (cut < 0 || cut + 1 >= cfg.length) return [];
		return cfg.substr(cut + 1).split(',');
	}

	static function layoutOf(cfg:String):String
	{
		var cut:Int = cfg.indexOf(':');
		return (cut < 0) ? cfg : cfg.substr(0, cut);
	}

	// ---------------------------------------------------------------- rows

	function rebuild():Void
	{
		for (r in rows)
			r.destroy();
		rows = [];

		var total:Int = pageCount();
		for (i in 0...total + 1)
		{
			var label:String;
			if (i < total) label = '${i + 1}.  ${layoutOf(fps.pageConfig(i))}   ${sectionsOf(fps.pageConfig(i)).join(' ')}';
			else label = '+ add page';

			var col:Int = (i == pageSel) ? ((zone == 0) ? 0xFFFFD24A : 0xFFFFFFFF) : 0xFF8C8C8C;
			rows.push(row(LIST_X, PAGES_Y + i * ROW_H, label, col));
		}

		var cfg:String = fps.pageConfig(fps.page);
		var sections:Array<String> = sectionsOf(cfg);

		var layoutCol:Int = (zone == 1 && rowSel == 0) ? 0xFFFFD24A : 0xFFB0B0B0;
		rows.push(row(LIST_X, CONTENT_Y, 'layout   < ${layoutOf(cfg)} >', layoutCol));

		for (i in 0...FpsSections.ALL.length)
		{
			var name:String = FpsSections.ALL[i];
			var on:Bool = sections.indexOf(name) >= 0;
			var col:Int = (zone == 1 && rowSel == i + 1) ? 0xFFFFD24A : (on ? 0xFFE0E0E0 : 0xFF6E6E6E);
			rows.push(row(LIST_X, CONTENT_Y + (i + 1) * ROW_H, (on ? '[x] ' : '[  ] ') + name, col));
		}

		contentHead.text = Language.getPhrase('fps_content_head', 'CONTENT') + '   page ' + (fps.page + 1);
	}

	function row(x:Float, y:Float, s:String, color:Int):FlxText
	{
		var t = new FlxText(x, y, PANEL_W, s, 16);
		t.wordWrap = false; // a wrapped row would sit on top of the next one
		t.setFormat(Paths.font("vcr.ttf"), 16, color, LEFT);
		t.cameras = [camHUD];
		add(t);
		return t;
	}

	// ---------------------------------------------------------------- position

	// the panel keeps its pixel size, so its footprint in game units is divided by scale
	inline function unitW():Float
		return contentW() / FPSCounter.scaleFactor();

	inline function unitH():Float
		return contentH() / FPSCounter.scaleFactor();

	inline function contentW():Float
		return (fps.contentW > 0) ? fps.contentW : 70;

	inline function contentH():Float
		return (fps.contentH > 0) ? fps.contentH : 40;

	function setPos(x:Float, y:Float):Void
	{
		var nx:Int = Std.int(Math.max(0, Math.min(x, FlxG.width - unitW())));
		var ny:Int = Std.int(Math.max(0, Math.min(y, FlxG.height - unitH())));
		fps.setPagePos(fps.page, nx, ny);
	}

	function leave():Void
	{
		FlxG.mouse.visible = false;
		if (fps != null)
		{
			fps.inputLocked = false;
			fps.page = 0;
			fps.visible = wasVisible;
			if (wasVisible) fps.panel.visible = true;
			fps.updateText();
		}
		ClientPrefs.saveSettings();
		MusicBeatState.switchState(new options.OptionsState());
	}

	override function destroy()
	{
		FlxG.mouse.visible = false;
		super.destroy();
	}
}

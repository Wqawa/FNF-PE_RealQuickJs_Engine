package debug;

import backend.ClientPrefs;
import debug.fps.FpsContext;
import debug.fps.FpsPages;
import debug.fps.FpsPanel;
import debug.fps.FpsSections;
import debug.fps.FpsStats;
import flixel.FlxG;
import flixel.input.keyboard.FlxKey;
import openfl.display.DisplayObjectContainer;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;

/**
	FPS / debug overlay.

	Kept deliberately thin: this class owns the timing, the page list and the animation,
	while debug.fps.FpsPanel does the drawing and debug.fps.FpsSections decides what each
	section prints. Pages look like "compact:fps,mem" and live in ClientPrefs.fpsPages,
	every page keeps its own position.
**/
class FPSCounter extends TextField
{
	/**
		The current frame rate, expressed using frames-per-second
	**/
	public var currentFPS(default, null):Int = 0;

	// logic ticks per second; render frames never show this
	public var calcFPS(default, null):Int = 0;

	/**
		The current memory usage (WARNING: this is NOT your total program memory usage, rather it shows the garbage collector memory)
	**/
	public var memoryMegas(get, never):Float;

	// reserved heap, useful next to memoryMegas
	public var totalMegas(get, never):Float;

	// kept for old scripts; the page order now comes from prefs
	public static inline var PAGE_OFF:Int = 0;

	public var page:Int = 0;

	// the position editor switches pages by itself, don't let F3 do it twice
	public var inputLocked:Bool = false;

	// the drawing half, added to the stage by Main next to this field
	public var panel(default, null):FpsPanel;

	// pass-throughs for the position editor
	public var contentW(get, never):Float;
	public var contentH(get, never):Float;
	public var posX(get, never):Float;
	public var posY(get, never):Float;

	inline function get_contentW():Float return (panel != null) ? panel.contentW : 0;
	inline function get_contentH():Float return (panel != null) ? panel.contentH : 0;
	inline function get_posX():Float return (panel != null) ? panel.posX : 0;
	inline function get_posY():Float return (panel != null) ? panel.posY : 0;

	static inline var FADE_OUT:Float = 80;
	static inline var FADE_IN:Float = 130;

	var ctx:FpsContext = new FpsContext();
	var stats:FpsStats = new FpsStats();

	var pages:Array<String> = [];

	var anim:Float = 1; // 0 hidden, 1 shown
	var animDir:Int = 0; // -1 fading out, 1 fading in
	var animPending:Int = -1; // page waiting behind the fade

	@:noCompletion private var times:Array<Float> = [];

	public function new(x:Float = 10, y:Float = 10, color:Int = 0x000000)
	{
		super();

		this.x = x;
		this.y = y;

		selectable = false;
		mouseEnabled = false;
		defaultTextFormat = new TextFormat('_sans', 12, color);
		autoSize = TextFieldAutoSize.LEFT;
		multiline = true;
		text = '';

		panel = new FpsPanel();
		loadPages();

		// logic and draw rates are separate settings, show both
		FlxG.signals.preUpdate.add(onUpdateStart);
		FlxG.signals.postUpdate.add(onUpdateTick);
		FlxG.signals.preDraw.add(onDrawStart);
		FlxG.signals.postDraw.add(onDrawEnd);
		FlxG.signals.focusLost.add(onFocusLost);
		FlxG.signals.focusGained.add(onFocusGained);
	}

	// ---------------------------------------------------------------- pages

	public var pageCount(get, never):Int;

	inline function get_pageCount():Int
		return pages.length;

	public function reloadPages():Void
	{
		loadPages();
		if (page >= pages.length) page = 0;
		syncPosLength();
		updateText();
	}

	function loadPages():Void
	{
		var raw:Array<String> = ClientPrefs.data.fpsPages;
		pages = [];
		if (raw != null)
		{
			for (p in raw)
				if (p != null && p.length > 0) pages.push(p);
		}
		if (pages.length == 0)
			for (p in FpsPages.DEFAULTS) pages.push(p);
	}

	public inline function pageConfig(i:Int):String
		return (i >= 0 && i < pages.length) ? pages[i] : '';

	public function setPageConfig(i:Int, cfg:String):Void
	{
		if (i < 0 || i >= pages.length) return;
		pages[i] = cfg;
		savePages();
		if (i == page) updateText();
	}

	public function addPage(cfg:String):Int
	{
		pages.push(cfg);
		syncPosLength();
		savePages();
		return pages.length - 1;
	}

	public function removePage(i:Int):Void
	{
		if (pages.length <= 1 || i < 0 || i >= pages.length) return;
		pages.splice(i, 1);

		// drop the position that belonged to it
		var off:Array<Int> = ClientPrefs.data.fpsPos;
		if (off != null && off.length > i * 2 + 1) off.splice(i * 2, 2);
		syncPosLength();

		if (page >= pages.length) page = pages.length - 1;
		savePages();
		updateText();
	}

	function savePages():Void
		ClientPrefs.data.fpsPages = pages.copy();

	// ---------------------------------------------------------------- position

	// offsets live in one flat array, two ints per page, in game units
	function syncPosLength():Void
	{
		var off:Array<Int> = ClientPrefs.data.fpsPos;
		if (off == null) ClientPrefs.data.fpsPos = off = [];

		// page 0 sets the default for the pages that were never placed
		var defX:Int = (off.length > 0) ? off[0] : 10;
		var defY:Int = (off.length > 1) ? off[1] : 6;

		var need:Int = pages.length * 2;
		while (off.length < need)
		{
			off.push(defX);
			off.push(defY);
		}
		while (off.length > need && off.length > 2) off.pop();
	}

	public function pageX(i:Int):Int
	{
		var off:Array<Int> = ClientPrefs.data.fpsPos;
		var p:Int = i * 2;
		if (off != null && off.length > p) return off[p];
		return (off != null && off.length > 0) ? off[0] : 10;
	}

	public function pageY(i:Int):Int
	{
		var off:Array<Int> = ClientPrefs.data.fpsPos;
		var p:Int = i * 2 + 1;
		if (off != null && off.length > p) return off[p];
		return (off != null && off.length > 1) ? off[1] : 6;
	}

	public function setPagePos(i:Int, x:Int, y:Int):Void
	{
		syncPosLength();
		var off:Array<Int> = ClientPrefs.data.fpsPos;
		var p:Int = i * 2;
		if (off.length <= p + 1) return;
		off[p] = x;
		off[p + 1] = y;
		if (i == page) updateText();
	}

	// window pixels per game unit, used by the position editor
	public static function scaleFactor():Float
		return FpsPanel.scaleFactor();

	// ---------------------------------------------------------------- timing

	// autoPause stops update on focus loss, no point repainting
	var focused:Bool = true;

	function onFocusLost():Void focused = false;
	function onFocusGained():Void focused = true;

	var calcCount:Int = 0;
	var calcWindowStart:Float = 0;
	static var defaultToggle:Array<FlxKey> = [F3];

	// Microseconds. Recorded every frame, shown on the perf section.
	var updateUs:Float = 0;
	var drawUs:Float = 0;
	var updateStart:Float = 0;
	var drawStart:Float = 0;

	function onUpdateStart():Void
		updateStart = Perf.micros();

	function onDrawStart():Void
		drawStart = Perf.micros();

	function onDrawEnd():Void
		drawUs = Perf.micros() - drawStart;

	public function nextPage():Void
		switchPage((page + 1) % pages.length);

	function switchPage(next:Int):Void
	{
		if (ClientPrefs.data.fpsAnim)
		{
			// let the old page fade out, the new one builds when it's gone
			animPending = next;
			animDir = -1;
			return;
		}

		applyPage(next);
		anim = 1;
		animDir = 0;
		updateText();
	}

	function applyPage(i:Int):Void
	{
		page = i;
		if (panel != null) panel.resetScroll();
		stats.resetWindow();
		animPending = -1;
	}

	function stepAnim(dt:Float):Void
	{
		if (animDir == 0) return;

		if (animDir < 0)
		{
			anim -= dt / FADE_OUT;
			if (anim <= 0)
			{
				anim = 0;
				if (animPending >= 0)
				{
					applyPage(animPending);
					animPending = -1;
					updateText();
				}
				animDir = 1;
			}
		}
		else
		{
			anim += dt / FADE_IN;
			if (anim >= 1)
			{
				anim = 1;
				animDir = 0;
			}
		}

		if (panel != null) panel.place(pageX(page), pageY(page), anim);
	}

	function onUpdateTick():Void
	{
		updateUs = Perf.micros() - updateStart;

		// here, not __enterFrame: justPressed lasts one logic tick, draw can be slower
		var toggle:Array<FlxKey> = (ClientPrefs.keyBinds != null) ? ClientPrefs.keyBinds.get('fps_debug') : null;
		if (toggle == null) toggle = defaultToggle;
		if (!inputLocked && FlxG.keys.anyJustPressed(toggle))
			nextPage();

		// wheel scrolls an open list page
		if (!FpsPages.isCompact(pageConfig(page)))
		{
			var wheel:Int = FlxG.mouse.wheel;
			if (wheel != 0 && panel != null) panel.scrollBy(wheel);
		}

		var now:Float = haxe.Timer.stamp() * 1000;
		if (calcWindowStart == 0) calcWindowStart = now;

		calcCount++;
		if (now - calcWindowStart >= 1000)
		{
			calcFPS = calcCount;
			calcCount = 0;
			calcWindowStart = now;
		}
	}

	var deltaTimeout:Float = 0.0;

	// Event Handlers
	private override function __enterFrame(deltaTime:Float):Void
	{
		final now:Float = haxe.Timer.stamp() * 1000;
		times.push(now);
		while (times[0] < now - 1000) times.shift();

		stepAnim(deltaTime);

		// prevents the overlay from updating every frame, why would you need to anyways @crowplexus
		if (deltaTimeout < 50) {
			deltaTimeout += deltaTime;
			return;
		}

		// this counts rendered frames, so cap it at the draw rate, not the update rate
		currentFPS = times.length < FlxG.drawFramerate ? times.length : FlxG.drawFramerate;
		updateText();
		deltaTimeout = 0.0;
	}

	public dynamic function updateText():Void { // so people can override it in hscript
		if (panel == null) return;

		panel.visible = visible;
		if (!focused) return;

		attachPanel();

		var cfg:String = pageConfig(page);

		ctx.fps = currentFPS;
		ctx.drawFps = ClientPrefs.data.drawFramerate;
		ctx.updateFps = ClientPrefs.data.updateFramerate;
		ctx.calcFps = calcFPS;
		ctx.updateUs = updateUs;
		ctx.drawUs = drawUs;
		ctx.mem = memoryMegas;
		ctx.memTotal = totalMegas;

		if (FpsSections.anyNeedStats(cfg)) stats.refresh();
		else Perf.on = false;

		// the text field is only an anchor now, everything goes through the panel
		text = '';

		var sections:Array<String> = FpsPages.sectionsOf(cfg);

		if (FpsPages.isCompact(cfg))
		{
			var lines:Array<String> = [];
			for (name in sections)
			{
				if (name == 'fps' || name.length == 0) continue;
				var b:String = FpsSections.build(name, ctx, stats);
				if (b != null) lines.push(b);
			}

			var bad:Bool = currentFPS < ctx.drawFps * 0.5;
			panel.showCompact(Std.string(currentFPS), bad ? 0xFFFF3B3B : 0xFFFFFFFF, lines);
		}
		else
		{
			var blocks:Array<String> = [];
			for (name in sections)
			{
				var b:String = FpsSections.build(name, ctx, stats);
				if (b != null) blocks.push(b);
			}
			panel.showList(blocks);
		}

		panel.place(pageX(page), pageY(page), anim);
	}

	// reattach on every refresh: state switches can rebuild the stage
	function attachPanel():Void
	{
		var want:DisplayObjectContainer = this.parent;
		if (want == null || panel.parent == want) return;

		try
		{
			if (panel.parent != null) panel.parent.removeChild(panel);
			want.addChild(panel);
		}
		catch (e:Dynamic)
		{
			trace('fps panel reparent failed: ' + e);
		}
	}

	inline function get_memoryMegas():Float
		return cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE);

	inline function get_totalMegas():Float
		return cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_RESERVED);
}

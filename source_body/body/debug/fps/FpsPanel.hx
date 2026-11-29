package debug.fps;

import flixel.FlxG;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;

/**
	The drawing half of the overlay: one compact card, or a stack of plates.

	This is a plain openfl sprite living on the window, so it never scales with the game
	canvas - a debug readout has to stay the same pixel size on any window. Positions are
	in game units and get multiplied by the current stage scale, so they still follow the
	canvas when the window changes size.
**/
class FpsPanel extends Sprite
{
	static inline var PAD:Float = 5; // inside a plate
	static inline var GAP:Float = 4; // between plates
	static inline var MARGIN:Float = 6; // screen edge, list layout only
	static inline var BLOCKS:Int = 6;
	static inline var SUBS:Int = 4;
	static inline var FONT_SIZE:Int = 12;
	static inline var NUM_SIZE:Int = 26;
	static inline var UNIT_SIZE:Int = 11;
	static inline var BG_COLOR:Int = 0x000000;
	static inline var BG_ALPHA:Float = 0.45;
	static inline var RADIUS:Float = 3;
	static inline var SCROLL_STEP:Float = 48;
	static inline var SLIDE:Float = 10; // game units the panel travels while fading
	static final FONT:String = '_sans';

	// what is drawn right now, in window pixels
	public var contentW(default, null):Float = 0;
	public var contentH(default, null):Float = 0;

	// where it ended up, in game units, after clamping
	public var posX(default, null):Float = 0;
	public var posY(default, null):Float = 0;

	// list layout scroll state
	public var pageH(default, null):Float = 0;
	public var scrollY:Float = 0;

	var card:Shape;
	var fpsNum:TextField;
	var fpsUnit:TextField;
	var subs:Array<TextField> = [];
	var boxes:Array<Shape> = [];
	var labels:Array<TextField> = [];

	// last drawn values, so nothing gets rebuilt when it did not change
	var lastNum:String = '';
	var lastSub:Array<String> = [];
	var lastCardW:Float = -1;
	var lastCardH:Float = -1;
	var lastBoxW:Array<Float> = [];
	var lastBoxH:Array<Float> = [];
	var lastBoxY:Array<Float> = [];

	public function new()
	{
		super();
		mouseEnabled = false;
		visible = false;

		card = new Shape();
		card.visible = false;
		addChild(card);

		fpsNum = makeLabel(NUM_SIZE, 0xFFFFFFFF, true);
		fpsUnit = makeLabel(UNIT_SIZE, 0xFFB4B4B4, false);

		for (i in 0...SUBS)
			subs.push(makeLabel(UNIT_SIZE, 0xFF9A9A9A, false));

		// every plate first, then every label, so a plate never covers the text above it
		for (i in 0...BLOCKS)
		{
			var box = new Shape();
			box.visible = false;
			addChild(box);
			boxes.push(box);

			// -1: nothing drawn yet, so the first refresh always paints
			lastBoxW.push(-1);
			lastBoxH.push(-1);
			lastBoxY.push(-99999);
		}

		for (i in 0...BLOCKS)
		{
			var label = makeLabel(FONT_SIZE, 0xFFFFFFFF, false);
			label.multiline = true;
			label.wordWrap = false;
			labels.push(label);
		}
	}

	function makeLabel(size:Int, color:Int, bold:Bool):TextField
	{
		var label = new TextField();
		label.selectable = false;
		label.mouseEnabled = false;
		label.multiline = false;
		label.wordWrap = false;
		label.defaultTextFormat = new TextFormat(FONT, size, color, bold);
		label.autoSize = TextFieldAutoSize.LEFT;
		label.visible = false;
		addChild(label);
		return label;
	}

	// ---------------------------------------------------------------- layouts

	// big number, small unit, one dim line per extra section
	public function showCompact(num:String, numColor:Int, lines:Array<String>):Void
	{
		for (i in 0...BLOCKS)
		{
			labels[i].visible = false;
			boxes[i].visible = false;
		}

		if (num != lastNum)
		{
			lastNum = num;
			fpsNum.text = num;
		}
		if (fpsNum.textColor != numColor) fpsNum.textColor = numColor;
		fpsNum.x = PAD;
		fpsNum.y = PAD - 1;

		fpsUnit.text = 'fps';
		fpsUnit.x = PAD + fpsNum.width + 3;
		fpsUnit.y = PAD + fpsNum.height - fpsUnit.height - 5;

		var widest:Float = fpsNum.width + fpsUnit.width + 7;
		var y:Float = PAD + fpsNum.height - 3;

		for (i in 0...SUBS)
		{
			var l = subs[i];
			if (i >= lines.length)
			{
				l.visible = false;
				continue;
			}
			if (lastSub.length <= i) lastSub.push('');
			if (lastSub[i] != lines[i])
			{
				lastSub[i] = lines[i];
				l.text = lines[i];
			}
			l.x = PAD;
			l.y = y;
			l.visible = true;
			if (l.width > widest) widest = l.width;
			y += l.height - 1;
		}

		var h:Float = y + PAD - 3;
		var w:Float = widest + PAD * 2;

		// only repaint the plate when it actually changed size
		if (w != lastCardW || h != lastCardH)
		{
			lastCardW = w;
			lastCardH = h;

			card.graphics.clear();
			card.graphics.beginFill(BG_COLOR, BG_ALPHA);
			card.graphics.drawRoundRect(0, 0, w, h, RADIUS, RADIUS);
			card.graphics.endFill();
		}
		card.visible = true;

		fpsNum.visible = true;
		fpsUnit.visible = true;

		contentW = w;
		contentH = h;
		pageH = h;
	}

	// left aligned, top to bottom, scrolled by scrollY. skip fully off-screen plates
	public function showList(blocks:Array<String>):Void
	{
		card.visible = false;
		fpsNum.visible = false;
		fpsUnit.visible = false;
		for (l in subs) l.visible = false;

		var screenH:Float = FlxG.height;
		var count:Int = Std.int(Math.min(blocks.length, BLOCKS));

		for (i in 0...BLOCKS)
		{
			var label = labels[i];
			if (i >= count || blocks[i] == null || blocks[i].length == 0)
			{
				label.visible = false;
				boxes[i].visible = false;
				continue;
			}
			if (label.text != blocks[i]) label.text = blocks[i];
		}

		// keep the scroll inside the page
		var viewH:Float = screenH - MARGIN * 2;
		var maxScroll:Float = pageH - viewH;
		if (maxScroll < 0) maxScroll = 0;
		if (scrollY > maxScroll) scrollY = maxScroll;
		if (scrollY < 0) scrollY = 0;

		var w:Float = 0;
		var y:Float = MARGIN - scrollY;

		for (i in 0...count)
		{
			var label = labels[i];
			var box = boxes[i];

			// textHeight relayouts on demand in openfl, so this is the real size
			var h:Float = label.textHeight;

			// fully off screen, no point drawing it
			if (y + h + PAD * 2 < 0 || y > screenH)
			{
				label.visible = false;
				box.visible = false;
				y += h + PAD * 2 + GAP;
				continue;
			}

			label.visible = true;
			box.visible = true;
			label.x = MARGIN + PAD;
			label.y = y + PAD - 1;

			if (label.textWidth > w) w = label.textWidth;

			var bw:Float = label.textWidth + PAD * 2;
			var bh:Float = h + PAD * 2;

			// same plate in the same spot as last refresh, skip the redraw
			if (lastBoxW[i] != bw || lastBoxH[i] != bh || lastBoxY[i] != y)
			{
				lastBoxW[i] = bw;
				lastBoxH[i] = bh;
				lastBoxY[i] = y;

				box.graphics.clear();
				box.graphics.beginFill(BG_COLOR, BG_ALPHA);
				box.graphics.drawRoundRect(MARGIN, y, bw, bh, RADIUS, RADIUS);
				box.graphics.endFill();
			}

			y += h + PAD * 2 + GAP;
		}

		pageH = y + scrollY + MARGIN;
		contentH = Math.min(pageH, viewH);
		contentW = w + (MARGIN + PAD) * 2;
	}

	public function scrollBy(delta:Float):Void
	{
		scrollY -= delta * SCROLL_STEP;
	}

	public function resetScroll():Void
		scrollY = 0;

	// ---------------------------------------------------------------- placement

	// x, y in game units, a is the fade ramp (0..1)
	public function place(x:Float, y:Float, a:Float):Void
	{
		var s:Float = scaleFactor();

		// content is measured in window pixels, the bounds are in game units
		var wu:Float = contentW / s;
		var hu:Float = contentH / s;

		var nx:Float = x - (1 - a) * SLIDE;
		var ny:Float = y;

		// never let it hang off the canvas, a window resize can do that too
		if (nx + wu > FlxG.width) nx = FlxG.width - wu;
		if (ny + hu > FlxG.height) ny = FlxG.height - hu;
		if (nx < 0) nx = 0;
		if (ny < 0) ny = 0;

		posX = nx;
		posY = ny;

		// never scale: debug text stays readable no matter how small the window is
		if (scaleX != 1) scaleX = 1;
		if (scaleY != 1) scaleY = 1;
		if (this.x != nx * s) this.x = nx * s;
		if (this.y != ny * s) this.y = ny * s;
		if (alpha != a) alpha = a;
	}

	// window pixels per game unit
	public static function scaleFactor():Float
	{
		var s:Float = FlxG.scaleMode.scale.x;
		if (s <= 0 || s != s) s = 1; // s != s catches NaN
		return s;
	}
}

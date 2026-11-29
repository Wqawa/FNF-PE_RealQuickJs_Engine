package substates;

import backend.LoadSkip;
import psychlua.ScriptBudget;
import flixel.math.FlxMath;
import flixel.text.FlxText;

// shown before a song loads. ticked rows are skipped; nothing ticked loads everything
class LoadPickerSubState extends MusicBeatSubstate
{
	public static inline var TIMEOUT:Float = 10;

	static inline var ROW_H:Float = 26;
	static inline var TOP:Float = 118;
	static inline var LEFT_X:Float = 40;
	static inline var RIGHT_X:Float = 700;
	static inline var TIME_X:Float = 520; // per script budget, left column
	static inline var CALLS_X:Float = 618;
	static inline var FONT_SIZE:Int = 18;
	static inline var MAX_PREVIEW:Int = 10;

	var onStart:Void->Void;

	var scripts:Array<{path:String, label:String, group:String}> = [];
	var cats:Array<String> = [];

	// rebuilt on expand, so it can't be a fixed list
	var rightRows:Array<{cat:String, label:String, isCat:Bool, skipIndex:Int}> = [];

	var scriptTexts:Array<FlxText> = [];
	var scriptCaps:Array<FlxText> = [];
	var scriptCalls:Array<FlxText> = [];
	var rightTexts:Array<FlxText> = [];

	var scriptSkip:Array<Bool> = [];
	var catSkip:Array<Bool> = [];
	var expandedCat:String = null;

	var col:Int = 0; // 0 = scripts, 1 = images
	var sel:Int = 0;
	var scroll:Int = 0;
	var viewRows:Int = 16;

	var timeLeft:Float = TIMEOUT;
	var timerText:FlxText;
	var hintText:FlxText;
	var started:Bool = false;
	var font:String = null;

	var songName:String = '';
	var diffName:String = '';

	public function new(onStart:Void->Void)
	{
		super();
		this.onStart = onStart;
		font = Paths.font('vcr.ttf');

		var song:Dynamic = PlayState.SONG;
		if (song != null) songName = Std.string(song.song);
		diffName = Difficulty.getString();

		var bg = new FlxSprite().makeGraphic(1, 1, 0xFF000000);
		bg.scale.set(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.alpha = 0.88;
		bg.scrollFactor.set();
		add(bg);

		var title = makeText(LEFT_X, 34, 24, 'Load options  ·  $songName  ·  $diffName');
		title.color = 0xFFFFFF66;

		scripts = LoadSkip.listScripts(songName);

		for (c in LoadSkip.CATS) cats.push(c);

		makeText(LEFT_X, TOP - 34, 20, 'Scripts   (' + scripts.length + ')');
		var tHead = makeText(TIME_X, TOP - 34, 20, 'Time/frame');
		tHead.color = 0xFF8888FF;
		var cHead = makeText(CALLS_X, TOP - 34, 20, 'Calls/frame');
		cHead.color = 0xFF8888FF;
		makeText(RIGHT_X, TOP - 34, 20, 'Images');

		viewRows = Std.int((FlxG.height - TOP - 130) / ROW_H);
		if (viewRows < 4) viewRows = 4;

		for (i in 0...viewRows)
		{
			scriptTexts.push(makeText(LEFT_X, TOP + i * ROW_H, FONT_SIZE, ''));
			scriptCaps.push(makeText(TIME_X, TOP + i * ROW_H, 16, ''));
			scriptCalls.push(makeText(CALLS_X, TOP + i * ROW_H, 16, ''));
		}

		// cats + up to MAX_PREVIEW preview lines
		for (i in 0...(cats.length + MAX_PREVIEW + 1))
			rightTexts.push(makeText(RIGHT_X, TOP + i * ROW_H, FONT_SIZE, ''));

		for (i in 0...scripts.length) scriptSkip.push(false);
		for (i in 0...cats.length) catSkip.push(false);

		if (scripts.length < 1)
		{
			var empty = makeText(LEFT_X, TOP, FONT_SIZE, 'no scripts found');
			empty.color = 0x888888;
		}

		hintText = makeText(LEFT_X, FlxG.height - 76, FONT_SIZE,
			'UP/DOWN select    LEFT/RIGHT column    SPACE tick = skip    TAB expand    ENTER start    ESC back');
		var hint3 = makeText(LEFT_X, FlxG.height - 100, 16,
			'SHIFT + LEFT/RIGHT = time cap (100us steps)    CTRL + LEFT/RIGHT = call cap (1 step)');
		hint3.color = 0xFF8888FF;
		hintText.color = 0xAAAAAA;

		var hint2 = makeText(LEFT_X, FlxG.height - 50, FONT_SIZE,
			'nothing ticked loads everything. ticked rows turn red and are not loaded.');
		hint2.color = 0x777777;

		timerText = makeText(LEFT_X, FlxG.height - 126, 20, '');
		timerText.color = 0xFFFFFF66;

		rebuildRight();
		refresh();
	}

	function makeText(x:Float, y:Float, size:Int, str:String):FlxText
	{
		var t = new FlxText(x, y, 0, str, size);
		t.setFormat(font, size, 0xFFFFFFFF, LEFT, FlxTextBorderStyle.OUTLINE, 0xFF000000);
		t.scrollFactor.set();
		t.active = false;
		add(t);
		return t;
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (started) return;

		// ESC / pad B: back out to the song list without loading anything
		if (controls.BACK)
		{
			cancel();
			return;
		}

		// inputs reset the countdown; it runs otherwise
		timeLeft -= elapsed;
		if (timeLeft <= 0)
		{
			finish();
			return;
		}

		timerText.text = 'starting in ' + FlxMath.roundDecimal(timeLeft, 1) + 's without input';
		hintText.text = 'UP/DOWN select    LEFT/RIGHT column    SPACE tick = skip    TAB expand    ENTER start    ESC back\n'
			+ 'SHIFT + arrows = time cap (100us)    CTRL + arrows = call cap (1)';

		// with SHIFT or CTRL held the arrows belong to the budget of the highlighted script,
		// never to the column switch / list navigation
		var shiftHeld:Bool = FlxG.keys.pressed.SHIFT;
		var ctrlHeld:Bool = FlxG.keys.pressed.CONTROL;
		var budgetMode:Bool = (col == 0) && (shiftHeld || ctrlHeld) && scripts.length > 0;

		var listLen:Int = (col == 0) ? scripts.length : rightRows.length;
		if (listLen > 0)
		{
			if (budgetMode)
			{
				// SHIFT trims the time cap, CTRL the call cap; any arrow counts as -/+
				var more:Bool = controls.UI_UP_P || controls.UI_RIGHT_P;
				var less:Bool = controls.UI_DOWN_P || controls.UI_LEFT_P;

				if (ctrlHeld)
				{
					if (more) adjustBudget(0, true, 1);
					if (less) adjustBudget(0, true, -1);
				}
				else
				{
					if (more) adjustBudget(1);
					if (less) adjustBudget(-1);
				}

				timeLeft = TIMEOUT;
			}
			else
			{
				if (controls.UI_UP_P)
				{
					sel = (sel - 1 + listLen) % listLen;
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
					timeLeft = TIMEOUT;
				}
				if (controls.UI_DOWN_P)
				{
					sel = (sel + 1) % listLen;
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
					timeLeft = TIMEOUT;
				}
				if (controls.UI_LEFT_P && scripts.length > 0)
				{
					col = 0;
					sel = 0;
					scroll = 0; // the script row 0 must be on screen after coming back
					timeLeft = TIMEOUT;
				}
				if (controls.UI_RIGHT_P)
				{
					col = 1;
					sel = 0;
					scroll = 0;
					timeLeft = TIMEOUT;
				}
			}

			// SPACE only: ACCEPT also covers ENTER, which would tick a row on the way out
			if (FlxG.keys.justPressed.SPACE && !budgetMode)
			{
				toggle(sel);
				timeLeft = TIMEOUT;
			}
			if (FlxG.keys.justPressed.TAB && col == 1)
			{
				var row = rightRows[Std.int(Math.min(sel, rightRows.length - 1))];
				if (row != null && row.isCat)
				{
					expandedCat = (expandedCat == row.cat) ? null : row.cat;
					rebuildRight();
					sel = 0;
					timeLeft = TIMEOUT;
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
				}
			}
		}

		if (FlxG.keys.justPressed.ENTER)
		{
			finish();
			return;
		}

		// mouse: click a row to tick it
		if (FlxG.mouse.justPressed)
		{
			var my:Float = FlxG.mouse.y;
			var idx:Int = Std.int((my - TOP) / ROW_H);
			if (idx >= 0)
			{
				if (FlxG.mouse.x < RIGHT_X - 20 && idx + scroll < scripts.length)
				{
					col = 0;
					sel = idx + scroll;
					toggle(sel);
					timeLeft = TIMEOUT;
				}
				else if (FlxG.mouse.x >= RIGHT_X - 20 && idx < rightRows.length)
				{
					col = 1;
					sel = idx;
					var row = rightRows[idx];
					if (row.isCat) toggle(idx);
					else
					{
						expandedCat = row.cat;
						rebuildRight();
					}
					timeLeft = TIMEOUT;
				}
			}
		}

		refresh();
	}

	// time cap and call cap for the highlighted script, saved straight away
	// us mode: dir = -1/+1 time. calls mode: callsStep != 0
	function adjustBudget(dir:Int, callsMode:Bool = false, callsStep:Int = 0):Void
	{
		if (sel < 0 || sel >= scripts.length) return;

		var name:String = scripts[sel].label;
		var lim = ScriptBudget.getLimit(name);
		var us:Float = (lim != null) ? lim.us : 1000;
		var calls:Int = (lim != null) ? lim.calls : 6;

		if (callsMode)
		{
			calls += callsStep;
			if (calls < 1) calls = 1;
			if (calls > 200) calls = 200;
		}
		else
		{
			us += dir * 100;
			if (us < 0) us = 0;
			if (us > 20000) us = 20000;
			// 0 means "no time limit", not "off"; calls still bound it
			if (us == 0 && calls <= 0) calls = 6;
		}

		ScriptBudget.setLimit(name, us, calls);
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.25);
	}

	function rebuildRight():Void
	{
		rightRows = [];

		for (i in 0...cats.length)
		{
			var c:String = cats[i];
			rightRows.push({cat: c, label: LoadSkip.CAT_LABELS.get(c), isCat: true, skipIndex: i});

			if (expandedCat != c) continue;

			var imgs:Array<String> = LoadSkip.listImages(c);
			var shown:Int = Std.int(Math.min(imgs.length, MAX_PREVIEW));
			for (k in 0...shown)
				rightRows.push({cat: c, label: imgs[k], isCat: false, skipIndex: i});

			if (imgs.length > shown)
				rightRows.push({cat: c, label: '+${imgs.length - shown} more', isCat: false, skipIndex: i});
			else if (imgs.length < 1)
				rightRows.push({cat: c, label: '(nothing found)', isCat: false, skipIndex: i});
		}

		if (sel >= rightRows.length) sel = Std.int(Math.max(0, rightRows.length - 1));
	}

	function toggle(idx:Int):Void
	{
		if (col == 0)
		{
			if (idx < 0 || idx >= scriptSkip.length) return;
			scriptSkip[idx] = !scriptSkip[idx];
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
			return;
		}

		if (idx < 0 || idx >= rightRows.length) return;
		var row = rightRows[idx];
		var catIdx:Int = row.skipIndex;
		if (catIdx < 0 || catIdx >= catSkip.length) return;
		catSkip[catIdx] = !catSkip[catIdx];
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
	}

	function refresh():Void
	{
		// keep the selected script inside the visible window
		if (col == 0 && scripts.length > viewRows)
		{
			if (sel < scroll) scroll = sel;
			if (sel >= scroll + viewRows) scroll = sel - viewRows + 1;
			if (scroll > scripts.length - viewRows) scroll = scripts.length - viewRows;
			if (scroll < 0) scroll = 0;
		}

		for (i in 0...scriptTexts.length)
		{
			var t = scriptTexts[i];
			var idx:Int = i + scroll;
			if (idx >= scripts.length)
			{
				t.visible = false;
				if (scriptCaps[i] != null) scriptCaps[i].visible = false;
				if (scriptCalls[i] != null) scriptCalls[i].visible = false;
				continue;
			}

			var e = scripts[idx];
			t.visible = true;
			t.text = (scriptSkip[idx] ? '[X] ' : '[ ] ') + e.label + '   ' + e.group;
			if (col == 0 && idx == sel) t.color = 0xFFFFAA00;
			else t.color = scriptSkip[idx] ? 0xFFFF5555 : 0xFFFFFFFF;

			var lim = ScriptBudget.getLimit(e.label);
			var editing:Bool = (col == 0 && idx == sel);

			var cap = scriptCaps[i];
			cap.visible = true;
			cap.text = (lim == null) ? '-' : '${Std.int(lim.us)}us';
			cap.color = editing ? 0xFFFFCC66 : ((lim == null) ? 0xFF5E5E5E : 0xFF8888FF);


			var callsT = scriptCalls[i];
			callsT.visible = true;
			callsT.text = (lim == null) ? '-' : '${lim.calls}';
			callsT.color = editing ? 0xFFFFCC66 : ((lim == null) ? 0xFF5E5E5E : 0xFF8888FF);
		}

		for (i in 0...rightTexts.length)
		{
			var t = rightTexts[i];
			if (i >= rightRows.length)
			{
				t.visible = false;
				continue;
			}

			var row = rightRows[i];
			t.visible = true;

			if (row.isCat)
			{
				var mark:String = (expandedCat == row.cat) ? '- ' : '+ ';
				t.text = (catSkip[row.skipIndex] ? '[X] ' : '[ ] ') + mark + row.label;
				if (col == 1 && i == sel) t.color = 0xFFFFAA00;
				else t.color = catSkip[row.skipIndex] ? 0xFFFF5555 : 0xFFFFFFFF;
			}
			else
			{
				t.text = '      ' + row.label;
				t.color = (col == 1 && i == sel) ? 0xFFFFAA00 : 0x888888;
			}
		}
	}

	// backs out to the song list. the parent's closeSubState restores persistentUpdate
	function cancel():Void
	{
		if (started) return;
		started = true;

		// nothing was decided for this song, so ask again next time
		LoadSkip.forgetSong();

		FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
		close();
	}

	function finish():Void
	{
		if (started) return;
		started = true;

		LoadSkip.reset();
		LoadSkip.active = true;
		LoadSkip.askedKey = LoadSkip.songKey(songName, diffName);

		for (i in 0...cats.length)
			if (catSkip[i]) LoadSkip.skipped.set(cats[i], true);

		// Paths.findScriptFile can add a prefix, so register the bare name too
		for (i in 0...scripts.length)
		{
			if (!scriptSkip[i]) continue;
			LoadSkip.skippedScripts.set(scripts[i].path, true);
			LoadSkip.skippedScripts.set(scripts[i].label, true);
		}

		FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);

		close();

		// the parent resumes next frame; switching state inside close() itself upsets it
		new FlxTimer().start(0.001, function(tmr:FlxTimer)
		{
			if (onStart != null) onStart();
		});
	}
}

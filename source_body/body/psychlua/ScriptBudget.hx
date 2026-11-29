package psychlua;

import backend.ClientPrefs;
import debug.Perf;
import flixel.FlxG;

typedef ScriptLimit = {
	var us:Float; // per frame, 0 = unlimited
	var calls:Int; // per frame, 0 = unlimited
}

/**
	Per script budget.

	One mod's callback can eat the whole frame, and every other script pays for it. This
	caps how much time a single script may spend per frame and how many callbacks it gets;
	once it runs out, its remaining calls that frame are skipped and counted.

	Limits live in ClientPrefs.data.luaLimits as "name|us|calls", name is the file name
	lowercased. Set them from the freeplay screen (L).
**/
class ScriptBudget
{
	public static var enabled:Bool = true;

	// any limit configured at all, keeps the hot path free when nobody uses this
	public static var active:Bool = false;

	public static var limits:Map<String, ScriptLimit> = [];

	static var spent:Map<String, Float> = [];
	static var used:Map<String, Int> = [];
	static var skipped:Map<String, Int> = [];

	static var started:Bool = false;
	static var loaded:Bool = false;

	// frame window bookkeeping. postUpdate clears the window once per frame; the stamp is
	// only a watchdog, so a missed signal can never starve a script for good
	static var lastReset:Float = 0;

	public static function init():Void
	{
		if (started) return;
		started = true;
		FlxG.signals.postUpdate.add(tick);
	}

	// one budget window per frame
	static function tick():Void
	{
		// prefs may not be loaded when init runs, so read them on the first frame
		if (!loaded)
		{
			loaded = true;
			reload();
		}

		resetWindow();
	}

	static function resetWindow():Void
	{
		if (!active) return;
		lastReset = haxe.Timer.stamp();
		spent.clear();
		used.clear();
		skipped.clear();
	}

	// watchdog: if the frame signal ever stops coming, don't leave a script starved
	static function syncWindow():Void
	{
		if (haxe.Timer.stamp() - lastReset > 0.25) resetWindow();
	}

	public static function key(script:String):String
	{
		var s:String = script.split('\\').join('/');
		var cut:Int = s.lastIndexOf('/');
		if (cut >= 0) s = s.substr(cut + 1);
		return s.toLowerCase();
	}

	public static function getLimit(script:String):Null<ScriptLimit>
		return limits.get(key(script));

	public static function setLimit(script:String, us:Float, calls:Int):Void
	{
		var k:String = key(script);
		if (us <= 0 && calls <= 0) limits.remove(k);
		else limits.set(k, {us: us, calls: calls});

		active = false;
		for (name in limits.keys())
		{
			active = true;
			break;
		}
		save();
	}

	// true = this call may run
	public static function allow(script:String):Bool
	{
		if (!enabled || !active) return true;
		syncWindow();

		var k:String = key(script);
		var lim:ScriptLimit = limits.get(k);
		if (lim == null) return true;

		var c:Int = used.exists(k) ? used.get(k) : 0;
		if (lim.calls > 0 && c >= lim.calls)
		{
			skip(k);
			return false;
		}

		if (lim.us > 0 && (spent.exists(k) ? spent.get(k) : 0) >= lim.us)
		{
			skip(k);
			return false;
		}

		used.set(k, c + 1);
		return true;
	}

	static inline function skip(k:String):Void
		skipped.set(k, (skipped.exists(k) ? skipped.get(k) : 0) + 1);

	public static function begin(script:String):Float
		return active ? Perf.micros() : -1;

	public static function end(script:String, t0:Float):Void
	{
		if (t0 < 0) return;
		syncWindow();
		var k:String = key(script);
		spent.set(k, (spent.exists(k) ? spent.get(k) : 0) + (Perf.micros() - t0));
	}

	// live numbers for the editor
	public static function spentUs(script:String):Float
	{
		var k:String = key(script);
		return spent.exists(k) ? spent.get(k) : 0;
	}

	public static function callCount(script:String):Int
	{
		var k:String = key(script);
		return used.exists(k) ? used.get(k) : 0;
	}

	public static function skippedCount(script:String):Int
	{
		var k:String = key(script);
		return skipped.exists(k) ? skipped.get(k) : 0;
	}

	public static function reload():Void
	{
		limits = [];
		active = false;

		var raw:Array<String> = ClientPrefs.data.luaLimits;
		if (raw == null) return;

		for (line in raw)
		{
			if (line == null) continue;
			var parts:Array<String> = line.split('|');
			if (parts.length < 3) continue;

			var us:Float = Std.parseFloat(parts[1]);
			var calls:Int = Std.parseInt(parts[2]);
			if (us != us) us = 0; // NaN
			if (us <= 0 && calls <= 0) continue;

			limits.set(parts[0].toLowerCase(), {us: us, calls: calls});
			active = true;
		}
	}

	public static function save():Void
	{
		var out:Array<String> = [];
		for (name => lim in limits)
			out.push('$name|${Std.int(lim.us)}|${lim.calls}');
		out.sort(function(a, b) return (a < b) ? -1 : ((a > b) ? 1 : 0));
		ClientPrefs.data.luaLimits = out;

		// the picker is the only place this is edited, and there is no options menu on the
		// way out of a song, so write it through right away
		ClientPrefs.saveSettings();
	}
}

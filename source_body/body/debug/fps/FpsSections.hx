package debug.fps;

import flixel.FlxG;
import flixel.util.FlxStringUtil;

/**
	Section registry.

	A section is one block of text on a page: 'fps', 'mem', 'game'... Adding a new one
	means one register() call; pages pick it up by name, no other file changes.
**/
class FpsSections
{
	public static var ALL:Array<String> = [];

	// sections whose text needs FpsStats to walk the game
	static var NEEDS_STATS:Array<String> = ['game', 'audio', 'scripts', 'textures', 'chars', 'shaders'];

	static var builders:Map<String, FpsContext->FpsStats->String> = {
		var m = new Map<String, FpsContext->FpsStats->String>();

		register(m, 'fps', function(c, s)
			return 'FPS ${c.fps} / ${c.drawFps}   Calc ${c.calcFps} / ${c.updateFps}');

		register(m, 'perf', function(c, s)
			return 'update ${FpsStats.fmtMs(c.updateUs)}   draw ${FpsStats.fmtMs(c.drawUs)}');

		register(m, 'mem', function(c, s)
			return 'heap ${FlxStringUtil.formatBytes(c.mem)} / ${FlxStringUtil.formatBytes(c.memTotal)}');

		register(m, 'engine', function(c, s)
			return whereAmI());

		register(m, 'game', function(c, s)
			return (s.gameText.length > 0) ? s.gameText : 'game   no PlayState');

		register(m, 'audio', function(c, s)
			return (s.audioText.length > 0) ? s.audioText : 'audio   none tracked');

		register(m, 'scripts', function(c, s)
			return (s.scriptText.length > 0) ? s.scriptText : 'scripts   none loaded');

		register(m, 'textures', function(c, s)
			return (s.texText.length > 0) ? s.texText : 'textures   none tracked');

		register(m, 'chars', function(c, s)
			return (s.charText.length > 0) ? s.charText : 'chars   no PlayState');

		register(m, 'shaders', function(c, s)
			return (s.shaderText.length > 0) ? s.shaderText : 'shaders   off');

		m;
	};

	static function register(m:Map<String, FpsContext->FpsStats->String>, name:String, fn:FpsContext->FpsStats->String):Void
	{
		m.set(name, fn);
		if (ALL.indexOf(name) < 0) ALL.push(name);
	}

	// lets mods add a block; the page editor picks it up from SECTIONS
	public static function add(name:String, fn:FpsContext->FpsStats->String, needsStats:Bool = false):Void
	{
		register(builders, name, fn);
		if (needsStats && NEEDS_STATS.indexOf(name) < 0) NEEDS_STATS.push(name);
	}

	public static function exists(name:String):Bool
		return builders.exists(name);

	public static function needsStats(name:String):Bool
		return NEEDS_STATS.indexOf(name) >= 0;

	// does this page config need the stats walk at all
	public static function anyNeedStats(cfg:String):Bool
	{
		for (name in FpsPages.sectionsOf(cfg))
			if (needsStats(name)) return true;
		return false;
	}

	public static function build(name:String, ctx:FpsContext, stats:FpsStats):String
	{
		var fn = builders.get(name);
		if (fn == null) return null;

		var out:String = fn(ctx, stats);
		return (out != null && out.length > 0) ? out : null;
	}

	// where you are + song name, via Reflect so this stays tree-free
	public static function whereAmI():String
	{
		var state:Dynamic = FlxG.state;
		if (state == null) return 'body/(no state)';

		var cls:Null<String> = Type.getClassName(Type.getClass(state));
		if (cls != null) cls = cls.split('.').pop();

		var out:String = 'body/' + cls;

		var song:Dynamic = Reflect.getProperty(state, 'SONG');
		if (song != null)
		{
			var name:Dynamic = Reflect.getProperty(song, 'song');
			if (name != null)
			{
				var s:String = Std.string(name);
				if (s.length > 0) out += ' · ' + s;
			}
		}
		return out;
	}
}

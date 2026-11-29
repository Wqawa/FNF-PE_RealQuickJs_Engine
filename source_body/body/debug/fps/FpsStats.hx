package debug.fps;

import backend.CoolUtil;
import backend.Paths;
import debug.Perf;
import flixel.FlxG;
import flixel.util.FlxStringUtil;
import objects.Note;
import openfl.filters.ShaderFilter;
import psychlua.IScriptHost;

/**
	Everything the debug pages read off the running game: textures, audio, scripts,
	characters, song state and shaders. Collected on its own slow beat (250 ms) so the
	overlay never walks these lists every frame.
**/
class FpsStats
{
	// 44.1 kHz stereo 16 bit, what lime decodes to on desktop. Only used for the estimate,
	// the real buffers are not exposed anywhere.
	static inline var BYTES_PER_SEC:Float = 44100 * 2 * 2;
	static inline var INTERVAL:Float = 250000; // 250 ms, in microseconds

	public var texCount(default, null):Int = 0;
	public var texRam(default, null):Float = 0;
	public var texVram(default, null):Float = 0;

	public var audioCount(default, null):Int = 0;
	public var audioEst(default, null):Float = 0;

	public var luaCount(default, null):Int = 0;
	public var hxCount(default, null):Int = 0;
	public var jsCount(default, null):Int = 0;
	public var scriptUs(default, null):Float = 0;
	public var jsHeap(default, null):Float = 0;

	public var shaderPasses(default, null):Int = 0;
	public var shaderCams(default, null):Int = 0;
	public var shaderNamed(default, null):Int = 0;
	public var shaderNoteRgb(default, null):Int = 0;

	public var gameText(default, null):String = '';
	public var scriptText(default, null):String = '';
	public var charText(default, null):String = '';
	public var texText(default, null):String = '';
	public var audioText(default, null):String = '';
	public var shaderText(default, null):String = '';

	var next:Float = 0;

	public function new() {}

	// a page switch should not show the previous page's numbers
	public function resetWindow():Void
		next = 0;

	// called every refresh, throttled inside
	public function refresh():Void
	{
		Perf.on = true;

		var now:Float = Perf.micros();
		if (now < next) return;
		next = now + INTERVAL;

		// a state switch can free things mid-walk; the debug panel must never break a song
		try
		{
			jsHeap = jsruntime.QuickJSHandler.heapBytes();
			collectTextures();
			collectAudio();
			collectChars();
			collectScripts();
			collectGame();
			collectShaders();
		}
		catch (e:Dynamic) {}

		// window based: the next read starts counting from zero
		Perf.resetScripts();
	}

	function collectTextures():Void
	{
		texCount = 0;
		texRam = 0;
		texVram = 0;
		texText = '';

		var rows:Array<{name:String, w:Int, h:Int, bytes:Float, gpu:Bool}> = [];

		for (key => g in Paths.currentTrackedAssets)
		{
			if (g == null || g.bitmap == null) continue;
			texCount++;

			var bd = g.bitmap;
			var bytes:Float = bd.width * bd.height * 4;
			// cacheOnGPU drops the CPU pixels (image is null), the texture stays on the GPU.
			// count them apart so the saving is actually visible
			var gpu:Bool = (bd.image == null);
			if (gpu) texVram += bytes;
			else texRam += bytes;

			rows.push({name: shortName(key), w: bd.width, h: bd.height, bytes: bytes, gpu: gpu});
		}

		// biggest first: the one 4K sheet a mod forgot to shrink is what you're looking for
		rows.sort(function(a, b) return (a.bytes < b.bytes) ? 1 : ((a.bytes > b.bytes) ? -1 : 0));

		if (texCount > 0)
		{
			var buf = new StringBuf();
			buf.add('textures $texCount   RAM ${FlxStringUtil.formatBytes(texRam)}   VRAM ${FlxStringUtil.formatBytes(texVram)}');
			for (r in rows)
				buf.add('\n${r.name}  ${r.w}x${r.h}  ${FlxStringUtil.formatBytes(r.bytes)}${r.gpu ? ' gpu' : ''}');
			texText = buf.toString();
		}
	}

	// every sound the engine is holding on to, with what it would cost decoded
	function collectAudio():Void
	{
		audioCount = 0;
		audioEst = 0;
		audioText = '';

		var rows:Array<{name:String, secs:Float, bytes:Float}> = [];

		for (key => snd in Paths.currentTrackedSounds)
		{
			if (snd == null) continue;

			var secs:Float = snd.length / 1000;
			if (secs < 0) secs = 0;
			var bytes:Float = secs * BYTES_PER_SEC;

			audioCount++;
			audioEst += bytes;
			rows.push({name: shortName(key), secs: secs, bytes: bytes});
		}

		rows.sort(function(a, b) return (a.bytes < b.bytes) ? 1 : ((a.bytes > b.bytes) ? -1 : 0));

		var buf = new StringBuf();
		buf.add('audio $audioCount   ~${FlxStringUtil.formatBytes(audioEst)} decoded');
		for (r in rows)
			buf.add('\n${r.name}  ${clock(r.secs)}  ~${FlxStringUtil.formatBytes(r.bytes)}');

		audioText = buf.toString();
	}

	// bf / dad / gf only; modchart characters live in their own groups
	function collectChars():Void
	{
		charText = '';
		var ps = PlayState.instance;
		if (ps == null) return;

		var lines:Array<String> = [];
		var seen:Array<Dynamic> = [];

		for (c in [ps.boyfriend, ps.dad, ps.gf])
		{
			if (c == null) continue;

			var bytes:Float = 0;
			if (c.graphic != null && c.graphic.bitmap != null && seen.indexOf(c.graphic) < 0)
			{
				seen.push(c.graphic);
				bytes = c.graphic.bitmap.width * c.graphic.bitmap.height * 4;
			}

			var frames:Int = (c.animation != null) ? c.animation.numFrames : 0;
			lines.push('${c.curCharacter}  ${frames}f  ${FlxStringUtil.formatBytes(bytes)}');
		}

		if (lines.length == 0) return;

		var buf = new StringBuf();
		buf.add('chars');
		for (line in lines) buf.add('\n' + line);
		charText = buf.toString();
	}

	function collectScripts():Void
	{
		scriptText = '';
		luaCount = 0;
		hxCount = 0;
		jsCount = 0;
		scriptUs = 0;

		var ps = PlayState.instance;
		if (ps == null) return;

		var hosts:Array<IScriptHost> = ps.allScripts();
		var rows:Array<{name:String, bytes:Float, us:Float, calls:Int, tag:String}> = [];

		for (host in hosts)
		{
			if (host == null || host.isClosed()) continue;

			var id:String = host.scriptId();
			if (id == null) id = '?';
			var lower:String = id.toLowerCase();

			var bytes:Float = host.scriptBytes();
			if (lower.endsWith('.js')) jsCount++;
			else if (lower.endsWith('.hx')) hxCount++;
			else luaCount++;

			var us:Float = Perf.scriptUs(host);
			scriptUs += us;
			rows.push({name: shortName(id), bytes: bytes, us: us, calls: Perf.scriptCalls(host), tag: capTag(host)});
		}

		rows.sort(function(a, b) return (a.us == b.us) ? Std.int(b.bytes - a.bytes) : (a.us < b.us ? 1 : -1));

		var buf = new StringBuf();
		buf.add('scripts   lua $luaCount · hx $hxCount · js $jsCount   ${fmtMs(scriptUs)}');
		if (jsHeap > 0) buf.add('\njs heap ${FlxStringUtil.formatBytes(jsHeap)}');

		// no cap: a slow script in the second half would stay unnoticed
		for (i in 0...rows.length)
		{
			var r = rows[i];
			// hx / js can't report per-script heap, show '-' instead of 0 B
			var size:String = (r.bytes > 0) ? FlxStringUtil.formatBytes(r.bytes) : '-';
			buf.add('\n${r.name}  ${size}  ${fmtMs(r.us)}  x${r.calls}${r.tag}');
		}

		scriptText = buf.toString();
	}

	// song state straight off PlayState: tells engine work from mod work
	function collectGame():Void
	{
		gameText = '';
		var ps = PlayState.instance;
		if (ps == null) return;

		var buf = new StringBuf();
		var song:Dynamic = PlayState.SONG;
		var songName:String = (song != null) ? Std.string(song.song) : '?';
		buf.add('song   $songName   stage ${PlayState.curStage}');

		var beats:Float = Conductor.songPosition / Conductor.crochet;
		var steps:Float = Conductor.songPosition / Conductor.stepCrochet;
		buf.add('\nbpm    ${CoolUtil.floorDecimal(Conductor.bpm, 2)}'
			+ '   beat ${CoolUtil.floorDecimal(beats, 2)}'
			+ '   step ${Std.int(steps)}');

		var len:Float = 0;
		var lenRaw:Dynamic = Reflect.getProperty(ps, 'songLength');
		if (lenRaw != null) len = cast lenRaw;

		buf.add('\npos    ${CoolUtil.floorDecimal(Conductor.songPosition / 1000, 2)}s'
			+ (len > 0 ? ' / ${CoolUtil.floorDecimal(len / 1000, 2)}s' : '')
			+ '   speed ${CoolUtil.floorDecimal(ps.songSpeed, 2)}');

		var live:Int = (ps.notes != null) ? ps.notes.length : 0;
		var waiting:Int = (ps.unspawnNotes != null) ? ps.unspawnNotes.length : 0;
		var queued:Int = (ps.killNotes != null) ? ps.killNotes.length : 0;
		buf.add('\nnotes  $live live   $waiting waiting   $queued queued');

		buf.add('\ncombo  ${ps.combo}   score ${ps.songScore}'
			+ '   acc ${CoolUtil.floorDecimal(ps.ratingPercent * 100, 2)}%'
			+ (ps.cpuControlled ? '   BOT' : ''));

		var m = FlxG.sound.music;
		if (m != null)
			buf.add('\naudio  ${CoolUtil.floorDecimal(m.volume, 2)}'
				+ '   pitch ${CoolUtil.floorDecimal(m.pitch, 2)}'
				+ '   ${m.playing ? 'playing' : 'stopped'}');

		gameText = buf.toString();
	}

	// what is going through the GPU right now, and where the switch for it lives
	function collectShaders():Void
	{
		shaderPasses = 0;
		shaderCams = 0;
		shaderNoteRgb = 0;
		shaderNamed = (psychlua.ShaderFunctions.storedFilters != null) ? Lambda.count(psychlua.ShaderFunctions.storedFilters) : 0;

		var cams:Array<String> = [];

		if (FlxG.cameras != null && FlxG.cameras.list != null)
		{
			var i:Int = 0;
			for (cam in FlxG.cameras.list)
			{
				i++;
				if (cam == null || cam.filters == null) continue;
				var n:Int = countFilters(cam.filters);
				if (n > 0)
				{
					shaderCams++;
					shaderPasses += n;
					if (cams.length < 3) cams.push('cam$i x$n');
				}
			}
		}

		// the 'global' shader target is FlxG.game, not a camera
		var gameFilters = (FlxG.game != null) ? FlxG.game.filters : null;
		if (gameFilters != null)
		{
			var n:Int = countFilters(gameFilters);
			if (n > 0)
			{
				shaderPasses += n;
				cams.push('global x$n');
			}
		}

		for (shader in Note.globalRgbShaders)
			if (shader != null) shaderNoteRgb++;

		if (!backend.ClientPrefs.data.shaders)
		{
			shaderText = 'shaders  off   (Graphics > Shaders)\nno passes running while it is off';
			shaderPasses = 0;
			return;
		}

		var buf = new StringBuf();
		buf.add('shaders  on   ${loadWord()}');
		buf.add('\npasses $shaderPasses   cams $shaderCams   named $shaderNamed   notes rgb $shaderNoteRgb');
		if (cams.length > 0) buf.add('\n' + cams.join('  '));
		buf.add('\noff: Graphics > Shaders');
		shaderText = buf.toString();
	}

	// what the budget is doing to this script, if anything
	static function capTag(host:IScriptHost):String
	{
		var lim = psychlua.ScriptBudget.getLimit(host.scriptId());
		if (lim == null) return '';

		var out:String = '  cap ${Std.int(lim.us)}us/${lim.calls}'
			+ ' now ${Std.int(psychlua.ScriptBudget.spentUs(host.scriptId()))}us/${psychlua.ScriptBudget.callCount(host.scriptId())}';
		var drop:Int = psychlua.ScriptBudget.skippedCount(host.scriptId());
		if (drop > 0) out += ' drop $drop';
		return out;
	}

	static function countFilters(list:Array<openfl.filters.BitmapFilter>):Int
	{
		var n:Int = 0;
		for (f in list)
			if (Std.isOfType(f, ShaderFilter)) n++;
		return n;
	}

	// rough read on the cost, a full screen filter pass is not free
	function loadWord():String
	{
		if (shaderPasses <= 0) return 'idle';
		if (shaderPasses <= 2) return 'light';
		if (shaderPasses <= 5) return 'medium';
		return 'heavy';
	}

	public static function shortName(path:String):String
	{
		var s:String = path.split('\\').join('/');
		var cut:Int = s.lastIndexOf('/');
		if (cut >= 0) s = s.substr(cut + 1);
		if (s.length > 22) s = s.substr(0, 20) + '..';
		return s;
	}

	public static function fmtMs(us:Float):String
	{
		// a Lua callback is a few us, "0ms" would look like a dead probe
		if (us <= 0) return '0us';
		if (us < 1000) return '${Math.round(us)}us';

		var ms:Float = us / 1000;
		if (ms < 10) return '${Math.round(ms * 100) / 100}ms';
		return '${Math.round(ms * 10) / 10}ms';
	}

	static function clock(secs:Float):String
	{
		var total:Int = Std.int(secs);
		var m:Int = Std.int(total / 60);
		var s:Int = total % 60;
		return '${m}:${(s < 10) ? '0' : ''}$s';
	}
}

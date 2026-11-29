package backend;

import flixel.FlxG;
import flixel.input.keyboard.FlxKey;
import states.TitleState;

/**
	Volume keys with a fine step.

	flixel's own handler is hardcoded to 0.1 per press, which is 10 steps for the whole
	range. Here the +/- keys move 0.01 (100 steps) and repeat while held.
	ClientPrefs.toggleVolumeKeys() still owns "are these keys live right now", the keys
	themselves are parked on FlxG.sound so mods can keep reading them.
**/
class VolumeControl
{
	public static var step:Float = 0.01;
	public static var enabled:Bool = false;

	static var holdTime:Float = 0;
	static var repeatAcc:Float = 0;
	static var started:Bool = false;

	static inline var HOLD_DELAY:Float = 0.35;
	static inline var REPEAT_EVERY:Float = 0.04;

	public static function init():Void
	{
		if (started) return;
		started = true;
		FlxG.signals.postUpdate.add(update);
	}

	static function update():Void
	{
		if (!enabled) return;

		var up:Bool = FlxG.keys.anyPressed(TitleState.volumeUpKeys);
		var down:Bool = FlxG.keys.anyPressed(TitleState.volumeDownKeys);
		if (!up && !down)
		{
			holdTime = 0;
			repeatAcc = 0;
			return;
		}

		var dir:Int = up ? 1 : -1;
		var first:Bool = FlxG.keys.anyJustPressed(up ? TitleState.volumeUpKeys : TitleState.volumeDownKeys);
		if (first)
		{
			holdTime = 0;
			repeatAcc = 0;
			apply(dir);
			return;
		}

		// holding it ramps, otherwise 100 steps would take forever
		holdTime += FlxG.elapsed;
		if (holdTime < HOLD_DELAY) return;

		repeatAcc += FlxG.elapsed;
		while (repeatAcc >= REPEAT_EVERY)
		{
			repeatAcc -= REPEAT_EVERY;
			apply(dir);
		}
	}

	static function apply(dir:Int):Void
	{
		var before:Float = FlxG.sound.volume;
		var v:Float = before + dir * step;
		if (v < 0) v = 0;
		if (v > 1) v = 1;

		// keep it on the 0.01 grid, floats drift after a few hundred presses
		v = Math.round(v * 100) / 100;
		if (v == before) return;

		FlxG.sound.muted = false;
		FlxG.sound.volume = v;
		FlxG.sound.showSoundTray(dir > 0);
	}
}

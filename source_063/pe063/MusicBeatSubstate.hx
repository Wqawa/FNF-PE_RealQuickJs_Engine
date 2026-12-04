package pe063;

import pe063.Conductor.BPMChangeEvent;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.FlxBasic;
import flixel.FlxSprite;
#if MOBILE_CONTROLS
import flixel.util.FlxDestroyUtil;
import pe063.mobile.input.MobileInputID;
import pe063.mobile.input.MobileInputManager;
import pe063.mobile.objects.TouchPad;
#end

class MusicBeatSubstate extends FlxSubState
{
	public function new()
	{
		super();
	}

	private var lastBeat:Float = 0;
	private var lastStep:Float = 0;

	private var curStep:Int = 0;
	private var curBeat:Int = 0;

	private var curDecStep:Float = 0;
	private var curDecBeat:Float = 0;
	private var controls(get, never):Controls;

	inline function get_controls():Controls
		return PlayerSettings.player1.controls;

	#if MOBILE_CONTROLS
	public var touchPad:TouchPad;
	public var addMenuPad:Bool = true;

	// the parent menu's pad. a subState only draws its own members, so the parent's sits
	// underneath unseen; hide it on entry, put it back on exit
	var parentPad:MobileInputManager;

	public function addTouchPad(DPad:String, Action:String):TouchPad
	{
		removeTouchPad();
		touchPad = new TouchPad(DPad, Action);
		touchPad.cameras = [FlxG.camera];
		touchPad.register();
		add(touchPad);
		return touchPad;
	}

	public function removeTouchPad():Void
	{
		if(touchPad == null) return;
		touchPad.unregister();
		remove(touchPad, true);
		touchPad = FlxDestroyUtil.destroy(touchPad);
		touchPad = null;
	}

	override function create():Void
	{
		super.create();
		// the parent's pad does not come along with the subState, so mount our own and hide theirs
		parentPad = MobileInputManager.current;
		if(parentPad != null && parentPad != touchPad)
			parentPad.visible = false;

		if(addMenuPad && touchPad == null && ClientPrefs.controlsAlpha > 0.05)
			addTouchPad('LEFT_FULL', 'A_B');
	}

	override function destroy():Void
	{
		removeTouchPad();
		if(parentPad != null)
		{
			parentPad.visible = true;
			parentPad = null;
		}
		super.destroy();
	}
	#end

	override function update(elapsed:Float)
	{
		//everyStep();
		var oldStep:Int = curStep;

		updateCurStep();
		updateBeat();

		if (oldStep != curStep && curStep > 0)
			stepHit();


		super.update(elapsed);
	}

	private function updateBeat():Void
	{
		curBeat = Math.floor(curStep / 4);
		curDecBeat = curDecStep/4;
	}

	private function updateCurStep():Void
	{
		var lastChange = Conductor.getBPMFromSeconds(Conductor.songPosition);

		var shit = ((Conductor.songPosition - ClientPrefs.noteOffset) - lastChange.songTime) / lastChange.stepCrochet;
		curDecStep = lastChange.stepTime + shit;
		curStep = lastChange.stepTime + Math.floor(shit);
	}

	public function stepHit():Void
	{
		if (curStep % 4 == 0)
			beatHit();
	}

	public function beatHit():Void
	{
		//do literally nothing dumbass
	}
}

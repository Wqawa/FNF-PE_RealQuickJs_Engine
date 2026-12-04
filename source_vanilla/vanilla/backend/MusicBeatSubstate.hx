package vanilla.backend;

import flixel.FlxSubState;
#if MOBILE_CONTROLS
import flixel.util.FlxDestroyUtil;
import vanilla.mobile.input.MobileInputID;
import vanilla.mobile.input.MobileInputManager;
import vanilla.mobile.objects.TouchPad;
#end

class MusicBeatSubstate extends FlxSubState
{
	public function new()
	{
		super();
	}

	private var curSection:Int = 0;
	private var stepsToDo:Int = 0;

	private var lastBeat:Float = 0;
	private var lastStep:Float = 0;

	private var curStep:Int = 0;
	private var curBeat:Int = 0;

	private var curDecStep:Float = 0;
	private var curDecBeat:Float = 0;
	private var controls(get, never):Controls;

	inline function get_controls():Controls
		return Controls.instance;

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

		if(addMenuPad && touchPad == null && ClientPrefs.data.controlsAlpha > 0.05)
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
		if(!persistentUpdate) MusicBeatState.timePassedOnState += elapsed;
		var oldStep:Int = curStep;

		updateCurStep();
		updateBeat();

		if (oldStep != curStep)
		{
			if(curStep > 0)
				stepHit();

			if(PlayState.SONG != null)
			{
				if (oldStep < curStep)
					updateSection();
				else
					rollbackSection();
			}
		}

		super.update(elapsed);
	}

	private function updateSection():Void
	{
		if(stepsToDo < 1) stepsToDo = Math.round(getBeatsOnSection() * 4);
		while(curStep >= stepsToDo)
		{
			curSection++;
			var beats:Float = getBeatsOnSection();
			stepsToDo += Math.round(beats * 4);
			sectionHit();
		}
	}

	private function rollbackSection():Void
	{
		if(curStep < 0) return;

		var lastSection:Int = curSection;
		curSection = 0;
		stepsToDo = 0;
		for (i in 0...PlayState.SONG.notes.length)
		{
			if (PlayState.SONG.notes[i] != null)
			{
				stepsToDo += Math.round(getBeatsOnSection() * 4);
				if(stepsToDo > curStep) break;
				
				curSection++;
			}
		}

		if(curSection > lastSection) sectionHit();
	}

	private function updateBeat():Void
	{
		curBeat = Math.floor(curStep / 4);
		curDecBeat = curDecStep/4;
	}

	private function updateCurStep():Void
	{
		var lastChange = Conductor.getBPMFromSeconds(Conductor.songPosition);

		var shit = ((Conductor.songPosition - ClientPrefs.data.noteOffset) - lastChange.songTime) / lastChange.stepCrochet;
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
	
	public function sectionHit():Void
	{
		//yep, you guessed it, nothing again, dumbass
	}
	
	function getBeatsOnSection()
	{
		var val:Null<Float> = 4;
		if(PlayState.SONG != null && PlayState.SONG.notes[curSection] != null) val = PlayState.SONG.notes[curSection].sectionBeats;
		return val == null ? 4 : val;
	}
}

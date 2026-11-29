package debug.fps;

/**
	Numbers a section may print. Filled by debug.FPSCounter once per refresh so the
	sections stay free of engine globals.
**/
class FpsContext
{
	public var fps:Int = 0;
	public var drawFps:Int = 60;
	public var calcFps:Int = 0;
	public var updateFps:Int = 60;

	// microseconds
	public var updateUs:Float = 0;
	public var drawUs:Float = 0;

	public var mem:Float = 0;
	public var memTotal:Float = 0;

	public function new() {}
}

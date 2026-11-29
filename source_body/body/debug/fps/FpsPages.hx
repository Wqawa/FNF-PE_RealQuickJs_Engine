package debug.fps;

/**
	Page config: a page is "layout:sections".
	layout is compact (big number) or list (stacked plates), sections come from FpsSections.
**/
class FpsPages
{
	public static var LAYOUT_COMPACT:String = 'compact';
	public static var LAYOUT_LIST:String = 'list';

	public static var DEFAULTS:Array<String> = [
		'compact:fps,mem',
		'list:engine,perf,mem',
		'list:game,shaders',
		'list:scripts',
		'list:textures'
	];

	public static function layoutOf(cfg:String):String
	{
		var cut:Int = cfg.indexOf(':');
		return (cut < 0) ? cfg : cfg.substr(0, cut);
	}

	public static function sectionsOf(cfg:String):Array<String>
	{
		var cut:Int = cfg.indexOf(':');
		if (cut < 0 || cut + 1 >= cfg.length) return [];
		return cfg.substr(cut + 1).split(',');
	}

	public static function build(layout:String, sections:Array<String>):String
		return layout + ':' + sections.join(',');

	public static function isCompact(cfg:String):Bool
		return layoutOf(cfg) == LAYOUT_COMPACT;
}

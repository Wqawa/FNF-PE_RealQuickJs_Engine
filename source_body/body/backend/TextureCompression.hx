package backend;

import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import lime.graphics.Image;
import lime.utils.UInt8Array;
import openfl.display.BitmapData;

// textures get downsampled as they land: decode gives full size, this resamples one size down
// before flixel sees it. flixel still lays out at the original size; textureScale puts the quad
// back at draw time, see backend.macros.TextureCompressionMacro.
// ratio 1 does nothing; below 1, only images whose longest side reaches threshold are touched.
class TextureCompression
{
	public static var threshold(default, null):Int = 0;
	public static var ratio(default, null):Float = 1;

	// where a graphic came from, so a new ratio can decode it off disk again. weak refs, they drop out with the graphic
	static final sources = new haxe.ds.WeakMap<FlxGraphic, String>();
	static final queue:Array<FlxGraphic> = [];
	static var hooked:Bool = false;

	public static function init():Void
	{
		if (!hooked)
		{
			hooked = true;
			FlxG.signals.postUpdate.add(update);
		}
		apply();
	}

	// call after the setting changes: take the new values, then queue every loaded graphic for a re-decode
	public static function apply():Void
	{
		if (!readPrefs()) return;

		queue.resize(0);
		for (graphic in sources.keys())
		{
			if (graphic != null && graphic.bitmap != null)
				queue.push(graphic);
		}
	}

	// ClientPrefs.loadPrefs() runs in TitleState, later than Main.init(), so re-read on every use
	// instead of trusting whatever init() saw
	static function readPrefs():Bool
	{
		var prefs = ClientPrefs.data;
		var newThreshold = Std.int(Math.max(0, prefs.minImageCompressionSize));
		var newRatio = Math.isFinite(prefs.imageCompressionRatio) ? Math.max(0.1, Math.min(1, prefs.imageCompressionRatio)) : 1;

		if (newThreshold == threshold && newRatio == ratio) return false;

		threshold = newThreshold;
		ratio = newRatio;
		return true;
	}

	public static function scaleFor(width:Int, height:Int):Float
	{
		var longest = Math.max(width, height);
		if (longest <= 0) return 1;

		var scale = longest < threshold ? 1.0 : ratio;

		#if FLX_OPENGL_AVAILABLE
		var maximum = FlxG.bitmap.maxTextureSize;
		if (maximum > 0 && scale * longest > maximum) scale = maximum / longest;
		#end

		return scale;
	}

	// returns the shrunk bitmap, or the same one when nothing changed.
	// owned = freshly decoded and nobody else holds it, so the original is dropped after shrinking
	public static function shrink(bitmap:BitmapData, ?path:String, owned:Bool = false):BitmapData
	{
		if (bitmap == null) return null;

		readPrefs();

		var scale = scaleFor(bitmap.width, bitmap.height);
		if (scale >= 0.999) return bitmap;

		var image = bitmap.image;
		if (image == null || image.buffer == null || image.data == null) return bitmap;
		// atlas pages carry sub-regions, their bounds are unknown here; leave them alone
		if (image.buffer.bitsPerPixel != 32 || image.offsetX != 0 || image.offsetY != 0) return bitmap;

		var width = side(bitmap.width, scale);
		var height = side(bitmap.height, scale);
		if (width >= bitmap.width && height >= bitmap.height) return bitmap;

		var resized = resizePixels(image, width, height);
		if (resized == null) return bitmap;

		var result = BitmapData.fromImage(resized, bitmap.transparent);
		if (result == null) return bitmap;

		result.imageSourceWidth = bitmap.width;
		result.imageSourceHeight = bitmap.height;

		if (owned) bitmap.dispose();

		return result;
	}

	// register once the FlxGraphic exists, a later ratio change re-decodes by path
	public static function track(graphic:FlxGraphic, ?path:String):Void
	{
		if (graphic == null || path == null || path.length == 0) return;
		sources.set(graphic, path);
	}

	static function update():Void
	{
		if (queue.length == 0) return;

		#if sys
		var graphic = queue.shift();
		if (graphic == null || graphic.bitmap == null || graphic.bitmap.image == null) return;

		var path = sources.get(graphic);
		if (path == null || !sys.FileSystem.exists(path)) return;

		var full = BitmapData.fromFile(path);
		if (full == null) return;

		var small = shrink(full, path);
		if (small == full && graphic.bitmap.width == full.width && graphic.bitmap.height == full.height)
		{
			// going back to ratio 1 has to restore the full image, so this cannot just return
			full.dispose();
			return;
		}

		var previous = graphic.bitmap;
		graphic.bitmap = small;
		if (previous != null && previous != small) previous.dispose();
		if (small != full) full.dispose();
		#end
	}

	static inline function side(size:Int, scale:Float):Int
		return Std.int(Math.max(1, Math.floor(size * scale + 1e-9)));

	// bilinear resample. straight alpha images are filtered in premultiplied space, alpha is written back untouched
	static function resizePixels(image:Image, width:Int, height:Int):Image
	{
		var source = image.data;
		if (source == null) return null;

		var pixels = new UInt8Array(width * height * 4);
		var alphaChannel = image.format == ARGB32 ? 0 : 3;
		var straightAlpha = image.transparent && !image.premultiplied;
		var stepX = image.width / width;
		var stepY = image.height / height;

		var columns = [for (x in 0...width) (x + 0.5) * stepX - 0.5];
		var sourceWidth = image.width;
		var sourceHeight = image.height;

		for (y in 0...height)
		{
			var sampleY = (y + 0.5) * stepY - 0.5;
			var top = Std.int(sampleY);
			if (top < 0) top = 0;
			var topRow = top * sourceWidth * 4;
			var bottomRow = (top + 1 < sourceHeight ? top + 1 : top) * sourceWidth * 4;
			var vertical = sampleY - Std.int(sampleY);
			if (vertical < 0) vertical = 0;

			for (x in 0...width)
			{
				var sampleX = columns[x];
				var left = Std.int(sampleX);
				if (left < 0) left = 0;
				var right = left + 1 < sourceWidth ? left + 1 : left;
				var horizontal = sampleX - Std.int(sampleX);
				if (horizontal < 0) horizontal = 0;

				var destination = (y * width + x) * 4;
				var topLeft = topRow + left * 4;
				var topRight = topRow + right * 4;
				var bottomLeft = bottomRow + left * 4;
				var bottomRight = bottomRow + right * 4;

				var weightTopLeft = (1 - horizontal) * (1 - vertical);
				var weightTopRight = horizontal * (1 - vertical);
				var weightBottomLeft = (1 - horizontal) * vertical;
				var weightBottomRight = horizontal * vertical;

				if (straightAlpha)
				{
					var alphaTopLeft = source[topLeft + alphaChannel];
					var alphaTopRight = source[topRight + alphaChannel];
					var alphaBottomLeft = source[bottomLeft + alphaChannel];
					var alphaBottomRight = source[bottomRight + alphaChannel];

					pixels[destination + alphaChannel] = Math.round(alphaTopLeft * weightTopLeft + alphaTopRight * weightTopRight
						+ alphaBottomLeft * weightBottomLeft + alphaBottomRight * weightBottomRight);

					weightTopLeft *= alphaTopLeft / 255.0;
					weightTopRight *= alphaTopRight / 255.0;
					weightBottomLeft *= alphaBottomLeft / 255.0;
					weightBottomRight *= alphaBottomRight / 255.0;
				}

				for (channel in 0...4)
				{
					if (straightAlpha && channel == alphaChannel) continue;
					pixels[destination + channel] = Math.round(source[topLeft + channel] * weightTopLeft + source[topRight + channel] * weightTopRight
						+ source[bottomLeft + channel] * weightBottomLeft + source[bottomRight + channel] * weightBottomRight);
				}
			}
		}

		var buffer = new lime.graphics.ImageBuffer(pixels, width, height, 32, image.format);
		buffer.premultiplied = true;
		buffer.transparent = image.transparent;
		return new Image(buffer);
	}
}

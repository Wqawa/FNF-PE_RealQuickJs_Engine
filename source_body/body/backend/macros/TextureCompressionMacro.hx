package backend.macros;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.ExprTools;

// 给 flixel / openfl 打的几个补丁，全部走 --macro addMetadata，不改库里的文件。
// 目的只有一个：贴图被缩过之后，绘制时按原尺寸把 quad 缩回去。
//
//   openfl.display.BitmapData        —— 记原尺寸（imageSourceWidth/Height）
//   flixel.graphics.FlxGraphic       —— 逻辑宽高取原尺寸，对外暴露 textureScale
//   flixel.graphics.frames.FlxFrame  —— 采样区按 textureScale 收，CPU 拷贝放大回去
//   flixel.graphics.tile.FlxDrawQuadsItem —— 提交 quad 时 rect 缩小、矩阵放大
//
// 这几个都是按 flixel 5.6.1 / openfl 9.3.3 的方法体写的，库一升级就可能对不上，
// 对不上的时候宁可编译报错也别静默跳过。
class TextureCompressionMacro
{
	public static function buildBitmapData():Array<Field>
	{
		var fields = Context.getBuildFields();
		addInt(fields, 'imageSourceWidth');
		addInt(fields, 'imageSourceHeight');
		patchClone(fields);
		return fields;
	}

	public static function buildGraphic():Array<Field>
	{
		var fields = Context.getBuildFields();

		addFloatProp(fields, 'textureScaleX', macro (bitmap != null && width > 0) ? bitmap.width / width : 1.0);
		addFloatProp(fields, 'textureScaleY', macro (bitmap != null && height > 0) ? bitmap.height / height : 1.0);

		fields.push({
			name: 'isTextureScaled',
			access: [APublic],
			kind: FProp('get', 'never', macro:Bool),
			pos: Context.currentPos()
		});
		fields.push({
			name: 'get_isTextureScaled',
			access: [],
			kind: FFun({
				args: [],
				ret: macro:Bool,
				expr: macro return bitmap != null && width > 0 && height > 0 && (bitmap.width != width || bitmap.height != height)
			}),
			pos: Context.currentPos()
		});

		var setBitmap = findFn(fields, 'set_bitmap');
		setBitmap.expr = macro {
			if (value != null)
			{
				bitmap = value;
				width = value.imageSourceWidth > 0 ? value.imageSourceWidth : value.width;
				height = value.imageSourceHeight > 0 ? value.imageSourceHeight : value.height;
			}
			return value;
		};

		// 单帧图（大多数贴图）的帧区域是这里建的。原版按 bitmap 尺寸取，
		// 缩过之后就只有纹理那么大，帧坐标和纹理坐标一起缩小，画出来只剩左上 1/4。
		var imageFrame = findFn(fields, 'get_imageFrame');
		imageFrame.expr = macro {
			if (imageFrame == null)
				imageFrame = FlxImageFrame.fromRectangle(this, FlxRect.get(0, 0, width, height));

			return imageFrame;
		};

		return fields;
	}

	public static function buildFrame():Array<Field>
	{
		var fields = Context.getBuildFields();

		// blitMatrix 是源码像素到输出像素的映射，缩过的图整体放大 1/textureScale
		var fill = findFn(fields, 'fillBlitMatrix');
		fill.expr = macro {
			var scaleX = 1 / parent.textureScaleX;
			var scaleY = 1 / parent.textureScaleY;
			mat.a = blitMatrix[0] * scaleX;
			mat.b = blitMatrix[1] * scaleX;
			mat.c = blitMatrix[2] * scaleY;
			mat.d = blitMatrix[3] * scaleY;
			mat.tx = blitMatrix[4] * scaleX;
			mat.ty = blitMatrix[5] * scaleY;
			return mat;
		};

		// ANGLE_0 那条捷径是 copyPixels(frame)，区域直接就是纹理像素，缩过的图会切歪
		var paint = findFn(fields, 'paint');
		paint.expr = macro {
			bmd = checkInputBitmap(bmd, point, FlxFrameAngle.ANGLE_0, mergeAlpha, disposeIfNotEqual);

			if (type == FlxFrameType.EMPTY)
				return bmd;

			if (angle == FlxFrameAngle.ANGLE_0 && !parent.isTextureScaled)
			{
				offset.copyToFlash(_point);
				if (point != null)
					_point.offset(point.x, point.y);

				bmd.copyPixels(parent.bitmap, frame.copyToFlash(_rect), _point, null, null, mergeAlpha);
			}
			else
			{
				fillBlitMatrix(_matrix);
				if (point != null)
					_matrix.translate(point.x, point.y);

				bmd.draw(parent.bitmap, _matrix, null, null, getDrawFrameRect(_matrix, _rect));
			}

			return bmd;
		};

		return fields;
	}

	public static function buildQuads():Array<Field>
	{
		var fields = Context.getBuildFields();
		var addQuad = findFn(fields, 'addQuad');

		var body:Array<Expr> = switch (addQuad.expr.expr)
		{
			case EBlock(exprs): exprs;
			default: Context.error('addQuad: unexpected body', Context.currentPos());
		}

		var pos = Context.currentPos();
		var patched:Array<Expr> = [{
			expr: EVars([
				{name: 'textureScaleX', type: null, expr: macro frame.parent.textureScaleX},
				{name: 'textureScaleY', type: null, expr: macro frame.parent.textureScaleY},
				{name: 'inverseScaleX', type: null, expr: macro 1 / textureScaleX},
				{name: 'inverseScaleY', type: null, expr: macro 1 / textureScaleY},
			]),
			pos: pos
		}];

		for (expr in body)
			patched.push(patchQuadPushes(expr));

		addQuad.expr = {expr: EBlock(patched), pos: pos};
		return fields;
	}

	static function patchQuadPushes(expr:Expr):Expr
	{
		return switch (expr.expr)
		{
			// rects.push(rect.x / .y / .width / .height) —— 采样区换成纹理像素
			case ECall({expr: EField({expr: EConst(CIdent('rects'))}, 'push')}, [arg = {expr: EField({expr: EConst(CIdent('rect'))}, field)}])
				if (field == 'x' || field == 'y' || field == 'width' || field == 'height'):
				var scale = (field == 'x' || field == 'width') ? macro textureScaleX : macro textureScaleY;
				macro rects.push($e{arg} * $e{scale});

			// transforms.push(matrix.a / .b / .c / .d) —— 顶点再放大回原尺寸
			case ECall({expr: EField({expr: EConst(CIdent('transforms'))}, 'push')}, [arg = {expr: EField({expr: EConst(CIdent('matrix'))}, field)}])
				if (field == 'a' || field == 'b' || field == 'c' || field == 'd'):
				var scale = (field == 'a' || field == 'b') ? macro inverseScaleX : macro inverseScaleY;
				macro transforms.push($e{arg} * $e{scale});

			default: ExprTools.map(expr, patchQuadPushes);
		}
	}

	static function addInt(fields:Array<Field>, name:String):Void
	{
		fields.push({
			name: name,
			access: [APublic],
			kind: FVar(macro:Int, macro 0),
			pos: Context.currentPos(),
			meta: [{name: ':noCompletion', pos: Context.currentPos()}]
		});
	}

	static function addFloatProp(fields:Array<Field>, name:String, getter:Expr):Void
	{
		fields.push({
			name: name,
			access: [APublic],
			kind: FProp('get', 'never', macro:Float),
			pos: Context.currentPos()
		});
		fields.push({
			name: 'get_' + name,
			access: [],
			kind: FFun({args: [], ret: macro:Float, expr: macro return $e{getter}}),
			pos: Context.currentPos()
		});
	}

	// clone 出来的 bitmap 得带着原尺寸，否则会被当成没缩过
	static function patchClone(fields:Array<Field>):Void
	{
		var clone = null;
		for (field in fields)
		{
			if (field.name == 'clone')
			{
				switch (field.kind)
				{
					case FFun(fn): clone = fn;
					default:
				}
			}
		}
		if (clone == null) return;

		clone.expr = ExprTools.map(clone.expr, function(expr) {
			return switch (expr.expr)
			{
				case EReturn({expr: EConst(CIdent(name))}):
					macro {
						$i{name}.imageSourceWidth = imageSourceWidth;
						$i{name}.imageSourceHeight = imageSourceHeight;
						return $i{name};
					};
				default: expr;
			}
		});
	}

	static function findFn(fields:Array<Field>, name:String):Function
	{
		for (field in fields)
		{
			if (field.name != name) continue;
			switch (field.kind)
			{
				case FFun(fn): return fn;
				default:
			}
		}
		return Context.error('TextureCompression: $name not found, flixel version changed?', Context.currentPos());
	}
}
#end

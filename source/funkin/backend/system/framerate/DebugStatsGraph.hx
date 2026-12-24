package funkin.backend.system.framerate;

import openfl.display.Sprite;
import openfl.text.TextField;

/**
 * Line graph used by `DebugDisplay`, ported from V-Slice's `FunkinStatsGraph`.
 */
class DebugStatsGraph extends Sprite {
	static inline var HISTORY_MAX:Int = 100;

	public var label:TextField;

	var history:Array<Float> = [];
	var axisWidth:Int;
	var axisHeight:Int;

	public function new(width:Int, height:Int, label:TextField, labelHeight:Int) {
		super();
		axisWidth = width;
		axisHeight = height;

		addChild(this.label = label);
		label.y = -labelHeight;
	}

	public function push(value:Float, max:Float) {
		history.push(value);
		if (history.length > HISTORY_MAX) history.shift();

		graphics.clear();

		// axes
		graphics.lineStyle(1, 0xFFFFFF, 0.5);
		graphics.moveTo(4, 0);
		graphics.lineTo(4, axisHeight);
		graphics.lineTo(4 + axisWidth, axisHeight);

		graphics.lineStyle(1, 0xFFFFFF, 1);
		final scale:Float = axisHeight / Math.max(max, 1);
		final step:Float = (axisWidth - 2) / (HISTORY_MAX - 1);
		for (i => point in history) {
			final py:Float = axisHeight - point * scale;
			if (i == 0) graphics.moveTo(4, py);
			graphics.lineTo(5 + i * step, py);
		}
	}

	public function average():Float {
		if (history.length == 0) return 0;
		var sum:Float = 0;
		for (value in history) sum += value;
		return sum / history.length;
	}

	public function lowest():Float {
		if (history.length == 0) return 0;
		var result:Float = history[0];
		for (value in history) if (value < result) result = value;
		return result;
	}
}

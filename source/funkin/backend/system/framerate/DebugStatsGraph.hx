package funkin.backend.system.framerate;

import openfl.display.JointStyle;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.text.TextField;

/**
 * Line graph used by `DebugDisplay`, 1:1 port of V-Slice's `FunkinStatsGraph`.
 */
class DebugStatsGraph extends Sprite {
	static inline var HISTORY_MAX:Int = 100;

	public var label:TextField;

	var history:Array<Float> = [];
	var axis:Shape;
	var axisWidth:Int;
	var axisHeight:Int;
	var minValue:Float = 0;
	var maxValue:Float = 0;

	public function new(width:Int, height:Int, label:TextField) {
		super();
		axisWidth = width;
		axisHeight = height;

		addChild(this.label = label);
		label.y = -22;

		addChild(axis = new Shape());
		axis.x = 4;
		axis.graphics.lineStyle(1, 0xFFFFFF, 0.5, false, null, null, JointStyle.MITER, 255);
		axis.graphics.moveTo(0, 0);
		axis.graphics.lineTo(0, axisHeight);
		axis.graphics.lineTo(axisWidth, axisHeight);
	}

	public function push(value:Float, peak:Float) {
		history.push(value);
		if (history.length > HISTORY_MAX) history.shift();

		maxValue = Math.max(peak, value);
		minValue = Math.min(minValue, value);

		graphics.clear();
		graphics.lineStyle(1, 0xFFFFFF, 1, false, null, null, JointStyle.MITER, 255);

		final range:Float = Math.max(maxValue - minValue, maxValue * 0.1);
		final scale:Float = range > 0 ? axisHeight / range : 0;
		final step:Float = (axisWidth - 2) / (HISTORY_MAX - 1);
		for (i => point in history) {
			final py:Float = axisHeight - (point - minValue) * scale - 1;
			if (i == 0) graphics.moveTo(axis.x, py);
			graphics.lineTo(axis.x + 1 + i * step, py);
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

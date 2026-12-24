package funkin.backend.system.framerate;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;

/**
 * V-Slice styled debug display, ported from `funkin.ui.debug.FunkinDebugDisplay`
 * (https://github.com/FunkinCrew/Funkin).
 *
 * Controlled by `Options.debugDisplay` (0: off, 1: simple, 2: advanced).
 * While it is enabled, the Codename FPS counter is hidden.
 */
class DebugDisplay extends Sprite {
	static inline var UPDATE_DELAY:Int = 100;
	static inline var BORDER:Int = 3;
	static inline var PADDING:Int = 8;
	static inline var WIDTH:Int = 234;
	static inline var GRAPH_HEIGHT:Int = 25;

	var mode:Int = 0;
	var lastUpdate:Float = 0;
	var times:Array<Float> = [];
	var fpsPeak:Float = 0;
	var gcMemPeak:Float = 0;
	var taskMemPeak:Float = 0;

	var background:Shape;
	var info:TextField;
	var fpsGraph:DebugStatsGraph;
	var gcMemGraph:DebugStatsGraph;
	var taskMemGraph:DebugStatsGraph;

	public function new() {
		super();
		x = y = 10;
		visible = false;
		mouseEnabled = mouseChildren = false;
	}

	public override function __enterFrame(t:Float) {
		final wanted:Int = funkin.backend.system.MainState.initiated ? Options.debugDisplay : 0;
		if (wanted != mode) build(wanted);
		if (mode == 0) return;

		super.__enterFrame(t);
		reposition();
		background.alpha = Options.debugDisplayBGOpacity / 100;

		final now:Float = openfl.Lib.getTimer();
		times.push(now);
		while (times[0] < now - 1000) times.shift();

		if (now - lastUpdate < UPDATE_DELAY) return;
		lastUpdate = now;
		refresh();
	}

	function build(newMode:Int) {
		mode = newMode;
		visible = mode != 0;
		removeChildren();
		background = null;
		info = null;
		fpsGraph = gcMemGraph = taskMemGraph = null;
		times = [];
		lastUpdate = 0;
		if (mode == 0) return;

		addChild(background = new Shape());

		var height:Float;
		if (mode == 2) {
			// each graph has a label above it, the FPS one has three lines
			fpsGraph = addGraph(PADDING + 49, 49);
			gcMemGraph = addGraph(fpsGraph.y + GRAPH_HEIGHT + 30, 19);
			height = gcMemGraph.y + GRAPH_HEIGHT + PADDING;
			if (supportsTaskMem()) {
				taskMemGraph = addGraph(gcMemGraph.y + GRAPH_HEIGHT + 30, 19);
				height = taskMemGraph.y + GRAPH_HEIGHT + PADDING;
			}
		} else {
			info = createText();
			info.x = info.y = PADDING;
			addChild(info);
			height = supportsTaskMem() ? 62 : 46;
		}

		background.graphics.beginFill(0x3D3F41);
		background.graphics.drawRect(0, 0, WIDTH + BORDER * 2, height + BORDER * 2);
		background.graphics.endFill();
		background.graphics.beginFill(0x2C2F30);
		background.graphics.drawRect(BORDER, BORDER, WIDTH, height);
		background.graphics.endFill();
	}

	function addGraph(y:Float, labelHeight:Int):DebugStatsGraph {
		var graph = new DebugStatsGraph(WIDTH + BORDER * 2 - PADDING * 3, GRAPH_HEIGHT, createText(), labelHeight);
		graph.x = PADDING;
		graph.y = y;
		addChild(graph);
		return graph;
	}

	static function createText():TextField {
		var text = new TextField();
		text.width = WIDTH;
		text.height = 60;
		text.multiline = true;
		text.selectable = false;
		text.mouseEnabled = false;
		text.defaultTextFormat = new TextFormat(Framerate.fontName, 12, -1);
		return text;
	}

	function refresh() {
		final fps:Int = times.length;
		final gcMem:Float = MemoryUtil.currentMemUsage();
		final taskMem:Float = supportsTaskMem() ? getTaskMem() : 0;

		fpsPeak = Math.max(fpsPeak, fps);
		gcMemPeak = Math.max(gcMemPeak, gcMem);
		taskMemPeak = Math.max(taskMemPeak, taskMem);

		final gcText:String = 'GC MEM: ${CoolUtil.getSizeString(gcMem)} / ${CoolUtil.getSizeString(gcMemPeak)}';
		final taskText:String = 'TASK MEM: ${CoolUtil.getSizeString(taskMem)} / ${CoolUtil.getSizeString(taskMemPeak)}';

		if (mode == 1) {
			info.text = 'FPS: $fps\n$gcText' + (supportsTaskMem() ? '\n$taskText' : '');
			return;
		}

		fpsGraph.push(fps, fpsPeak);
		fpsGraph.label.text = 'FPS: $fps\nAVG FPS: ${Math.floor(fpsGraph.average())}\n1% LOW FPS: ${Math.floor(fpsGraph.lowest())}';

		gcMemGraph.push(gcMem, gcMemPeak);
		gcMemGraph.label.text = gcText;

		if (taskMemGraph != null) {
			taskMemGraph.push(taskMem, taskMemPeak);
			taskMemGraph.label.text = taskText;
		}
	}

	function reposition() {
		#if mobile
		final scale:Float = Main.framerateBaseScale;
		final gameX:Float = FlxG.game != null ? FlxG.game.x : 0;
		final gameY:Float = FlxG.game != null ? FlxG.game.y : 0;
		scaleX = scaleY = scale;
		x = Math.round(Math.max(gameX, Main.safeInsetLeft) + 8 * scale);
		y = Math.round(Math.max(gameY, Main.safeInsetTop) + 4 * scale);
		#end
	}

	static inline function supportsTaskMem():Bool {
		return #if (android || linux || windows || mac) true #else false #end;
	}

	static function getTaskMem():Float {
		#if (android || linux)
		// /proc files report a size of 0, so they have to be read line by line
		try {
			final input = sys.io.File.read('/proc/self/status', false);
			final regex = ~/^VmRSS:\s+(\d+)\s+kB/;
			var result:Float = 0;
			while (!input.eof()) {
				if (regex.match(input.readLine())) {
					result = Std.parseFloat(regex.matched(1)) * 1024;
					break;
				}
			}
			input.close();
			return result;
		} catch (_:Dynamic) {
			return 0;
		}
		#else
		return MemoryUtil.currentProcessMemUsage();
		#end
	}
}

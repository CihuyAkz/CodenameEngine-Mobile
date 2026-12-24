package funkin.backend.system.framerate;

import flixel.util.FlxStringUtil;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;

/**
 * 1:1 port of V-Slice's `funkin.ui.debug.FunkinDebugDisplay`
 * (https://github.com/FunkinCrew/Funkin).
 *
 * Controlled by `Options.debugDisplay` (0: off, 1: simple, 2: advanced),
 * `Options.debugDisplayBGOpacity` and `Options.debugDisplayScale`.
 * While it is enabled, the Codename FPS counter is hidden.
 */
class DebugDisplay extends Sprite {
	static inline var UPDATE_DELAY:Int = 100;
	static inline var BORDER:Int = 3;
	static inline var PADDING:Int = 8;
	static inline var WIDTH:Int = 234;
	static inline var HEIGHT:Int = 201;
	static inline var GRAPH_HEIGHT:Int = 25;

	var mode:Int = 0;
	var lastUpdate:Float = 0;
	var times:Array<Float> = [];
	var fps:Int = 0;
	var fpsPeak:Int = 0;
	var gcMem:Float = 0;
	var gcMemPeak:Float = 0;
	var taskMem:Float = 0;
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

		fps = times.length;
		if (fps > fpsPeak) fpsPeak = fps;
		gcMem = MemoryUtil.currentMemUsage();
		gcMemPeak = Math.max(gcMemPeak, gcMem);
		if (supportsTaskMem()) {
			taskMem = getTaskMem();
			taskMemPeak = Math.max(taskMemPeak, taskMem);
		}
		refresh();
	}

	function build(newMode:Int) {
		mode = newMode;
		visible = mode != 0;
		removeChildren();
		background = null;
		info = null;
		fpsGraph = gcMemGraph = taskMemGraph = null;
		if (mode == 0) return;

		final advanced:Bool = mode == 2;
		final taskSupported:Bool = supportsTaskMem();
		final height:Float = HEIGHT * (taskSupported ? (advanced ? 1 : 0.3) : (advanced ? 0.7 : 0.2));

		addChild(background = new Shape());
		background.graphics.beginFill(0x3D3F41);
		background.graphics.drawRect(0, 0, WIDTH + BORDER * 2, height + BORDER * 2);
		background.graphics.endFill();
		background.graphics.beginFill(0x2C2F30);
		background.graphics.drawRect(BORDER, BORDER, WIDTH, height);
		background.graphics.endFill();
		background.alpha = Options.debugDisplayBGOpacity / 100;

		if (advanced) {
			fpsGraph = addGraph(PADDING + 49);
			fpsGraph.label.y = -49;
			gcMemGraph = addGraph(Math.floor(PADDING + fpsGraph.y + GRAPH_HEIGHT) + 22);
			if (taskSupported) taskMemGraph = addGraph(Math.floor(PADDING + gcMemGraph.y + GRAPH_HEIGHT) + 22);
		} else {
			info = createText();
			info.x = info.y = PADDING;
			addChild(info);
		}
		refresh();
	}

	function addGraph(y:Float):DebugStatsGraph {
		var graph = new DebugStatsGraph(WIDTH + BORDER * 2 - PADDING * 3, GRAPH_HEIGHT, createText());
		graph.x = PADDING;
		graph.y = y;
		addChild(graph);
		return graph;
	}

	// same TextField setup as V-Slice ("Monsterrat" is spelled this way there too)
	static function createText():TextField {
		var text = new TextField();
		text.width = 500;
		text.selectable = false;
		text.mouseEnabled = false;
		text.defaultTextFormat = new TextFormat('Monsterrat', 12, 0xFFFFFF, openfl.text.TextFormatAlign.JUSTIFY);
		text.antiAliasType = openfl.text.AntiAliasType.NORMAL;
		text.sharpness = 100;
		text.multiline = true;
		return text;
	}

	static inline function bytes(value:Float):String {
		return FlxStringUtil.formatBytes(value).toLowerCase();
	}

	function refresh() {
		final gcText:String = 'GC MEM: ${bytes(gcMem)} / ${bytes(gcMemPeak)}';
		final taskText:String = 'TASK MEM: ${bytes(taskMem)} / ${bytes(taskMemPeak)}';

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

	// V-Slice's `Main.repositionCounters`, with the user scale on top
	function reposition() {
		final userScale:Float = Options.debugDisplayScale / 100;
		final gameX:Float = FlxG.game != null ? FlxG.game.x : 0;
		final gameY:Float = FlxG.game != null ? FlxG.game.y : 0;
		#if mobile
		final base:Float = Math.max(Math.min(FlxG.stage.stageWidth / FlxG.width, FlxG.stage.stageHeight / FlxG.height), 1);
		scaleX = scaleY = base * userScale;
		x = gameX + Math.max(Main.safeInsetLeft, 10);
		y = Math.max(gameY, Main.safeInsetTop) + 3 * base;
		#else
		scaleX = scaleY = userScale;
		x = gameX + 10;
		y = gameY + 10;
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

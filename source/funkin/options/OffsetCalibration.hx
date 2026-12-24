package funkin.options;

import flixel.text.FlxText.FlxTextAlign;
import funkin.backend.system.Conductor;
import funkin.backend.FunkinText;

/**
 * Audio offset calibration: tap along with a metronome, the median delay
 * between the click and the tap becomes `Options.songOffset`.
 */
class OffsetCalibration extends MusicBeatSubstate {
	static inline var INTERVAL:Float = 750;
	static inline var WARMUP:Int = 2;
	static inline var TAPS:Int = 16;

	var onDone:Void->Void;
	var overlay:FlxCamera;
	var info:FunkinText;
	var cancelText:FunkinText;
	var tick:flixel.sound.FlxSound;

	var differences:Array<Float> = [];
	var skipped:Int = 0;
	var nextClick:Float;
	var lastClick:Float = -1;
	var result:Null<Int> = null;
	var resumeMusic:Bool = false;
	var parentUpdated:Bool = false;

	public function new(?onDone:Void->Void) {
		super();
		this.onDone = onDone;
	}

	override function create() {
		super.create();

		parentUpdated = FlxG.state.persistentUpdate;
		FlxG.state.persistentUpdate = false;
		if (FlxG.sound.music != null && FlxG.sound.music.playing) {
			resumeMusic = true;
			FlxG.sound.music.pause();
		}

		FlxG.cameras.add(overlay = new FlxCamera(), false);
		overlay.bgColor = 0xE6000000;
		cameras = [overlay];

		add(info = new FunkinText(0, FlxG.height * 0.3, FlxG.width, "", 32));
		info.alignment = FlxTextAlign.CENTER;
		add(cancelText = new FunkinText(40, 40, 0, "< CANCEL", 32));

		tick = FlxG.sound.load(Paths.sound(Flags.DEFAULT_CHARTER_METRONOME_SOUND));
		nextClick = openfl.Lib.getTimer() + 1500;
		refresh();
	}

	override function update(elapsed:Float) {
		super.update(elapsed);

		final now:Float = openfl.Lib.getTimer();
		if (result == null && now >= nextClick) {
			tick.play(true);
			lastClick = now;
			nextClick += INTERVAL;
			if (nextClick < now) nextClick = now + INTERVAL;
		}

		var tapped = FlxG.mouse.justPressed;
		var onCancel = tapped && FlxG.mouse.getScreenPosition(overlay).x < 260 && FlxG.mouse.getScreenPosition(overlay).y < 110;
		#if FLX_TOUCH
		for (touch in FlxG.touches.justStarted()) {
			tapped = true;
			final point = touch.getScreenPosition(overlay);
			if (point.x < 260 && point.y < 110) onCancel = true;
			point.put();
		}
		#end

		if (controls.BACK || onCancel) {
			close();
			return;
		}

		if (!tapped && !controls.ACCEPT && !controls.NOTE_LEFT_P && !controls.NOTE_DOWN_P && !controls.NOTE_UP_P && !controls.NOTE_RIGHT_P)
			return;

		if (result != null) {
			Options.songOffset = result;
			Conductor.songOffset = result;
			Options.save();
			CoolUtil.playMenuSFX(CONFIRM);
			close();
		} else
			addTap(now);
	}

	function addTap(now:Float) {
		if (lastClick < 0) return;

		// compare with the closest click, the previous one or the upcoming one
		var difference = now - lastClick;
		if (difference > INTERVAL / 2) difference = now - nextClick;

		if (skipped < WARMUP)
			skipped++;
		else
			differences.push(difference);

		if (differences.length >= TAPS) {
			differences.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));
			final middle = Std.int(differences.length / 2);
			final median = (differences[middle - 1] + differences[middle]) / 2;
			result = Std.int(FlxMath.bound(Math.round(median), -999, 999));
		}
		refresh();
	}

	function refresh() {
		info.text = result == null
			? 'OFFSET CALIBRATION\n\nTap the screen to the beat of the click.\n\n${differences.length} / $TAPS'
			: 'YOUR OFFSET: $result ms\n\nTap to save.';
	}

	override function destroy() {
		if (FlxG.state != null) FlxG.state.persistentUpdate = parentUpdated;
		if (resumeMusic && FlxG.sound.music != null) FlxG.sound.music.resume();
		if (tick != null) tick.stop();
		if (overlay != null && FlxG.cameras.list.contains(overlay)) FlxG.cameras.remove(overlay, true);
		if (onDone != null) onDone();
		super.destroy();
	}
}

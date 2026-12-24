package funkin.mobile;

import flixel.FlxBasic;
import flixel.FlxG;
import flixel.input.keyboard.FlxKey;
import funkin.backend.scripting.ModSubState;

/**
 * Button-less touch controls for scripted menus (`ModState` and `ModSubState`).
 *
 * Gestures are turned into real key presses, so scripts using `FlxG.keys` or
 * `controls` work without any change:
 * - swipe up / down: DOWN / UP (dragging scrolls, like the engine menus)
 * - swipe left / right: LEFT / RIGHT
 * - tap: ENTER
 * - swipe from the left edge, or Android back: ESCAPE
 * - long press: mod switcher
 */
class ModGestures extends FlxBasic
{
	static inline var MAX_QUEUED:Int = 3;

	/**
	 * Active instance, null outside scripted menus.
	 */
	public static var instance:ModGestures;

	var onLongPress:Void->Void;
	var queue:Array<FlxKey> = [];
	var held:FlxKey = NONE;

	public function new(onLongPress:Void->Void)
	{
		super();
		instance = this;
		this.onLongPress = onLongPress;
		visible = false;

		// gestures are read after the game updated, keys are pressed before the next update
		FlxG.signals.postUpdate.add(readGestures);
		FlxG.signals.preUpdate.add(sendKeys);

		#if android
		FlxG.android.preventDefaultKeys = [flixel.input.android.FlxAndroidKey.BACK];
		#end
	}

	// built-in substates (mod switcher, transitions...) handle touch on their own
	function isBlocked():Bool
	{
		var sub = FlxG.state.subState;
		return sub != null && !(sub is ModSubState);
	}

	function readGestures()
	{
		if (isBlocked())
		{
			queue.resize(0);
			return;
		}

		#if android
		if (FlxG.android.justReleased.BACK)
			push(ESCAPE);
		#end

		if (TouchUtil.swipeBack)
			push(ESCAPE);
		else if (TouchUtil.swipeLeft)
			push(LEFT);
		else if (TouchUtil.swipeRight)
			push(RIGHT);

		var steps = TouchUtil.verticalScroll;
		for (_ in 0...(steps < 0 ? -steps : steps))
			push(steps > 0 ? DOWN : UP);

		if (TouchUtil.tapped)
			push(ENTER);

		if (TouchUtil.longPressed && FlxG.state.subState == null)
			onLongPress();
	}

	function push(key:FlxKey)
	{
		if (queue.length < MAX_QUEUED)
			queue.push(key);
	}

	// each key is held for one frame, so `justPressed` fires once per gesture
	function sendKeys()
	{
		if (held != NONE)
		{
			setKey(held, false);
			held = NONE;
		}
		else if (queue.length > 0)
		{
			held = queue.shift();
			setKey(held, true);
		}
	}

	function setKey(key:FlxKey, down:Bool)
	{
		#if FLX_KEYBOARD
		@:privateAccess FlxG.keys.updateKeyStates(key, down);
		#end
	}

	override function destroy()
	{
		FlxG.signals.postUpdate.remove(readGestures);
		FlxG.signals.preUpdate.remove(sendKeys);
		if (held != NONE)
			setKey(held, false);
		held = NONE;
		queue.resize(0);
		onLongPress = null;
		if (instance == this)
		{
			instance = null;
			#if android
			FlxG.android.preventDefaultKeys = [];
			#end
		}
		super.destroy();
	}
}

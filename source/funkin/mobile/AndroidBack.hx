package funkin.mobile;

#if android
import flixel.FlxG;
import flixel.input.android.FlxAndroidKey;
import flixel.input.keyboard.FlxKey;

/**
 * Keeps the Android back button (or gesture) from closing the app,
 * and turns it into an ESCAPE key press: back in menus, pause in game.
 */
class AndroidBack
{
	static var queued:Bool = false;
	static var held:Bool = false;

	public static function init()
	{
		FlxG.android.preventDefaultKeys = [FlxAndroidKey.BACK];
		FlxG.signals.postUpdate.add(read);
		FlxG.signals.preUpdate.add(send);
	}

	static function read()
	{
		if (FlxG.android.justReleased.BACK)
			queued = true;
	}

	// held for one frame, so `justPressed` fires once
	static function send()
	{
		if (held)
		{
			setEscape(false);
			held = false;
		}
		else if (queued)
		{
			queued = false;
			held = true;
			setEscape(true);
		}
	}

	static function setEscape(down:Bool)
	{
		@:privateAccess FlxG.keys.updateKeyStates(FlxKey.ESCAPE, down);
	}
}
#end

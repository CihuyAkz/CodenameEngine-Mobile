package funkin.mobile;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.math.FlxPoint;
import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.events.KeyboardEvent;
import openfl.geom.Matrix;

class Hitbox extends FlxBasic
{
	public static var instance:Hitbox;

	public static var ARROWS_SCALE_FACTOR:Float = 1.95;
	public static var ARROWS_SPACING_FACTOR:Float = 2.8;
	public static var ARROWS_X_OFFSET:Float = 48;
	public static var ARROWS_SHIFT:Float = 35;
	public static var ARROWS_CENTER_OFFSET:Float = 42;
	public static var ARROWS_Y_OFFSET:Float = 24;
	public static var ARROWS_BOTTOM_RATIO:Float = 0.95;
	public static var ARROWS_HIT_WIDTH:Float = 2.7;
	public static var ARROWS_HIT_HEIGHT:Float = 8;
	public static var ARROWS_HIT_TOP:Float = 220;
	public static var STICKY_SLACK:Float = 30;
	public static var OPPONENT_MINI_SCALE:Float = 0.4;
	public static var OPPONENT_X_OFFSET:Float = 30;

	// Same values as V-Slice's FunkinHitbox "Four Lanes"
	public static var LANE_COLORS:Array<Int> = [0xC34B9A, 0x00FFFF, 0x12FB06, 0xF9393F];
	public static var LANE_ALPHA:Float = 0.3;
	public static var LANE_HIDDEN_ALPHA:Float = 0.00001;
	public static var LANE_BAR_RATIO:Float = 0.035;

	public var keyCount(default, null):Int = 4;
	public var lanesMode:Bool = false;

	// Bottom Dodge/Attack bar, same layout as P-Slice's "SINGLE" hitbox
	public static var EXTRA_COLOR:Int = 0x0066FF;
	public static var EXTRA_HEIGHT_RATIO:Float = 0.25;
	public static var virtualKeyDown(default, null):Bool = false;

	// Arrows mode: Space area in the middle of the screen (ratios of the screen size)
	public static var SPACE_X:Float = 0.25;
	public static var SPACE_Y:Float = 0.2;
	public static var SPACE_WIDTH:Float = 0.5;
	public static var SPACE_HEIGHT:Float = 0.5;
	public static var SPACE_ALPHA:Float = 0.05;
	// Space area glows at this fraction of Options.hitboxPressedAlpha, since it covers the middle of the screen
	public static var SPACE_PRESSED_RATIO:Float = 0.5;

	public var extraKey:Int = -1;

	// Touches that started inside the Space area never press an arrow
	var spaceTouches:Map<Int, Bool> = new Map();
	var spaceArea:FlxSprite;

	var heldKey:Int = -1;
	var extraGlow:FlxSprite;
	var extraBar:FlxSprite;

	var laneGlows:Array<FlxSprite> = [];
	var laneBars:Array<FlxSprite> = [];

	public var arrowTargets:Void->Array<FlxSprite> = null;
	public var arrowCamera:FlxCamera = null;

	var pressedLanes:Array<Bool> = [];
	var justPressedLanes:Array<Bool> = [];
	var justReleasedLanes:Array<Bool> = [];
	var lastPressedLanes:Array<Bool> = [];

	var touchLanes:Map<Int, Int> = new Map();
	var blockedTouches:Map<Int, Bool> = new Map();

	var lastFrame:Int = -1;
	var updateFrame:Int = 0;

	public function new(keyCount:Int = 4)
	{
		super();
		instance = this;
		setKeyCount(keyCount);
		FlxG.signals.preUpdate.add(onPreUpdate);
		FlxG.signals.postUpdate.add(updateExtraKey);
	}

	public static function isArrowsMode():Bool
		return #if mobile !ExternalInput.connected && !isLanesMode() #else false #end;

	public static function isLanesMode():Bool
		return #if mobile funkin.options.Options.mobileScheme == "Lanes" #else false #end;

	public static function getExtraKey():Int
	{
		return switch (funkin.options.Options.mobileExtraKey)
		{
			case "Space": 32;
			case "Shift": 16;
			case "Z": 90;
			case "X": 88;
			default: -1;
		}
	}

	function hasExtraZone():Bool
		return lanesMode && extraKey >= 0;

	function hasSpaceArea():Bool
		return !lanesMode && extraKey >= 0 && !ExternalInput.connected;

	function inSpaceArea(x:Float, y:Float):Bool
		return x >= FlxG.width * SPACE_X && x < FlxG.width * (SPACE_X + SPACE_WIDTH)
			&& y >= FlxG.height * SPACE_Y && y < FlxG.height * (SPACE_Y + SPACE_HEIGHT);

	function isSongPlaying():Bool
	{
		var game = funkin.game.PlayState.instance;
		return game != null && game.subState == null && game.startedCountdown && !game.paused && !game.inCutscene && !game.endingSong;
	}

	function getLaneHeight():Int
		return hasExtraZone() ? FlxG.height - Math.floor(FlxG.height * EXTRA_HEIGHT_RATIO) : FlxG.height;

	// Runs after each frame, so FlxG.keys reports justPressed for exactly the next update
	function updateExtraKey()
	{
		var down = false;
		if ((hasExtraZone() || hasSpaceArea()) && !ExternalInput.connected && isSongPlaying())
		{
			var top = getLaneHeight();
			#if FLX_TOUCH
			for (touch in FlxG.touches.list)
			{
				var active = touch.pressed || touch.justPressed || (touch.justReleased && !virtualKeyDown);
				var inside = lanesMode ? touch.gameY >= top : spaceTouches.exists(touch.touchPointID);
				if (active && inside && !blockedTouches.exists(touch.touchPointID))
					down = true;
			}
			#elseif FLX_MOUSE
			down = FlxG.mouse.pressed && (lanesMode ? FlxG.mouse.gameY >= top : spaceTouches.exists(-1));
			#end
		}
		setVirtualKey(down);
	}

	function setVirtualKey(down:Bool)
	{
		if (down == virtualKeyDown)
			return;
		virtualKeyDown = down;
		if (down)
			heldKey = lanesMode ? extraKey : 32; // Arrows only ever sends Space
		var type = down ? KeyboardEvent.KEY_DOWN : KeyboardEvent.KEY_UP;
		FlxG.stage.dispatchEvent(new KeyboardEvent(type, true, false, 0, heldKey));
	}

	public static function getArrowsAmplification():Float
	{
		var initialRatio = FlxG.initialWidth / FlxG.initialHeight;
		if (initialRatio <= 0 || FlxG.height <= 0)
			return 1;
		return (FlxG.width / FlxG.height) / initialRatio;
	}

	public static function getArrowsScale():Float
		return FlxG.initialWidth > 0 ? ARROWS_SCALE_FACTOR * FlxG.initialHeight / FlxG.initialWidth : 1;

	public static function getArrowsSpacing():Float
		return FlxG.initialWidth > 0 ? ARROWS_SPACING_FACTOR * FlxG.initialHeight / FlxG.initialWidth : 1;

	public static function getOpponentScale():Float
		return OPPONENT_MINI_SCALE * getArrowsAmplification();

	public function setKeyCount(count:Int)
	{
		if (count < 1)
			count = 1;
		keyCount = count;
		touchLanes.clear();
		pressedLanes = [for (_ in 0...keyCount) false];
		justPressedLanes = [for (_ in 0...keyCount) false];
		justReleasedLanes = [for (_ in 0...keyCount) false];
		lastPressedLanes = [for (_ in 0...keyCount) false];
	}

	public function ensureKeyCount(count:Int)
	{
		if (count != keyCount && count > 0)
			setKeyCount(count);
	}

	function onPreUpdate()
		updateFrame++;

	function refresh()
	{
		if (lastFrame == updateFrame)
			return;
		lastFrame = updateFrame;

		for (i in 0...keyCount)
		{
			lastPressedLanes[i] = pressedLanes[i];
			pressedLanes[i] = false;
			justPressedLanes[i] = false;
			justReleasedLanes[i] = false;
		}

		var currentLanes:Map<Int, Int> = new Map();
		if (ExternalInput.touchDisabled)
		{
			touchLanes = currentLanes;
			blockedTouches.clear();
			for (i in 0...keyCount)
				if (lastPressedLanes[i])
					justReleasedLanes[i] = true;
			return;
		}
		var world = FlxPoint.get();
		var camera = getArrowCamera();

		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
		{
			if (touch.pressed || touch.justPressed)
			{
				touch.getWorldPosition(camera, world);
				processPointer(touch.touchPointID, touch.gameX, touch.gameY, world.x, world.y, touch.justPressed, currentLanes);
			}
			else if (touch.justReleased && !touchLanes.exists(touch.touchPointID))
			{
				touch.getWorldPosition(camera, world);
				processPointer(touch.touchPointID, touch.gameX, touch.gameY, world.x, world.y, true, new Map());
			}
		}
		#elseif FLX_MOUSE
		if (FlxG.mouse.pressed || FlxG.mouse.justPressed)
		{
			FlxG.mouse.getWorldPosition(camera, world);
			processPointer(-1, FlxG.mouse.gameX, FlxG.mouse.gameY, world.x, world.y, FlxG.mouse.justPressed, currentLanes);
		}
		#end

		world.put();
		touchLanes = currentLanes;
		for (id in [for (key in blockedTouches.keys()) key])
			if (!currentLanes.exists(id))
				blockedTouches.remove(id);

		for (i in 0...keyCount)
		{
			if (justPressedLanes[i])
				pressedLanes[i] = true;
			if (lastPressedLanes[i] && !pressedLanes[i])
				justReleasedLanes[i] = true;
		}
	}

	function processPointer(id:Int, x:Float, y:Float, worldX:Float, worldY:Float, justPressed:Bool, currentLanes:Map<Int, Int>)
	{
		if (justPressed)
			blockedTouches.remove(id);
		if (blockedTouches.exists(id))
		{
			currentLanes.set(id, -1);
			return;
		}
		for (button in MobileButton.instances)
			if (button.containsScreenPoint(x, y))
			{
				if (justPressed)
				{
					blockedTouches.set(id, true);
					currentLanes.set(id, -1);
				}
				return;
			}

		if (justPressed)
		{
			spaceTouches.remove(id);
			if (hasSpaceArea() && inSpaceArea(x, y))
				spaceTouches.set(id, true);
		}
		if (spaceTouches.exists(id))
		{
			currentLanes.set(id, -1);
			return;
		}

		var previous = touchLanes.exists(id) ? touchLanes.get(id) : -1;
		var lane = -1;
		if (lanesMode)
		{
			var laneWidth = Math.floor(FlxG.width / keyCount);
			if (x >= 0 && x < FlxG.width && y >= 0 && y < getLaneHeight())
				lane = Std.int(Math.min(Math.floor(x / laneWidth), keyCount - 1));
		}
		else if (previous >= 0 && !justPressed && getLaneAt(worldX, worldY, STICKY_SLACK) == previous)
			lane = previous;
		else
			lane = getLaneAt(worldX, worldY);
		if (lane < 0 || lane >= keyCount)
			return;

		pressedLanes[lane] = true;
		if (justPressed || (previous != lane && !lastPressedLanes[lane]))
			justPressedLanes[lane] = true;
		currentLanes.set(id, lane);
	}

	function getArrowCamera():FlxCamera
		return arrowCamera != null ? arrowCamera : FlxG.camera;

	function getLaneAt(worldX:Float, worldY:Float, slack:Float = 0):Int
	{
		if (arrowTargets == null)
			return -1;
		var targets = arrowTargets();
		if (targets == null)
			return -1;

		var camera = getArrowCamera();
		var point = FlxPoint.get();
		var best = -1;
		var bestDistance = Math.POSITIVE_INFINITY;
		for (i => target in targets)
		{
			if (target == null || !target.exists || !target.visible || i >= keyCount)
				continue;
			target.getScreenPosition(point, camera);
			var centerX = point.x + target.width / 2;
			var halfWidth = target.width * ARROWS_HIT_WIDTH / 2 + slack;
			var top = point.y - ARROWS_HIT_TOP - slack;
			var bottom = point.y - ARROWS_HIT_TOP + target.height * ARROWS_HIT_HEIGHT + slack;
			if (worldX < centerX - halfWidth || worldX > centerX + halfWidth || worldY < top || worldY > bottom)
				continue;
			var distance = Math.abs(worldX - centerX);
			if (distance < bestDistance)
			{
				bestDistance = distance;
				best = i;
			}
		}
		point.put();
		return best;
	}

	public function pressed(lane:Int):Bool
	{
		refresh();
		return lane >= 0 && lane < keyCount && pressedLanes[lane];
	}

	public function justPressed(lane:Int):Bool
	{
		refresh();
		return lane >= 0 && lane < keyCount && justPressedLanes[lane];
	}

	public function justReleased(lane:Int):Bool
	{
		refresh();
		return lane >= 0 && lane < keyCount && justReleasedLanes[lane];
	}

	public static inline function checkPressed(lane:Int, count:Int):Bool
		return instance != null && instance.exists && instance.keyCount == count && instance.pressed(lane);

	public static inline function checkJustPressed(lane:Int, count:Int):Bool
		return instance != null && instance.exists && instance.keyCount == count && instance.justPressed(lane);

	public static inline function checkJustReleased(lane:Int, count:Int):Bool
		return instance != null && instance.exists && instance.keyCount == count && instance.justReleased(lane);

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		refresh();
	}

	override function draw()
	{
		super.draw();
		if (hasSpaceArea() && isSongPlaying())
			drawSpaceArea();
		if (!lanesMode || ExternalInput.connected)
			return;

		// Like V-Slice: only visible while the song is actually playing
		var game = funkin.game.PlayState.instance;
		if (game == null || game.startingSong || game.paused || game.inCutscene || game.endingSong)
			return;

		if (laneGlows.length != keyCount)
			buildLanes();

		for (i in 0...keyCount)
		{
			var down = pressedLanes[i];
			// Resting: only the top/bottom bars. Pressed: only the lane glow.
			laneGlows[i].alpha = down ? funkin.options.Options.hitboxPressedAlpha : LANE_HIDDEN_ALPHA;
			laneBars[i].alpha = down ? LANE_HIDDEN_ALPHA : LANE_ALPHA;
			for (sprite in [laneGlows[i], laneBars[i]])
			{
				sprite.cameras = cameras;
				sprite.draw();
			}
		}

		if (extraGlow != null)
		{
			extraGlow.alpha = virtualKeyDown ? funkin.options.Options.hitboxPressedAlpha : LANE_HIDDEN_ALPHA;
			extraBar.alpha = virtualKeyDown ? LANE_HIDDEN_ALPHA : LANE_ALPHA;
			for (sprite in [extraGlow, extraBar])
			{
				sprite.cameras = cameras;
				sprite.draw();
			}
		}
	}

	function drawSpaceArea()
	{
		if (spaceArea == null)
		{
			var width = Math.floor(FlxG.width * SPACE_WIDTH);
			var height = Math.floor(FlxG.height * SPACE_HEIGHT);
			var shape = new Shape();
			shape.graphics.beginFill(0xFFFFFF);
			shape.graphics.drawRoundRect(0, 0, width, height, 80, 80);
			shape.graphics.endFill();
			spaceArea = makeLaneSprite(FlxG.width * SPACE_X, toGraphic(shape, width, height));
			spaceArea.y = FlxG.height * SPACE_Y;
		}
		spaceArea.alpha = virtualKeyDown ? funkin.options.Options.hitboxPressedAlpha * SPACE_PRESSED_RATIO : SPACE_ALPHA;
		spaceArea.cameras = cameras;
		spaceArea.draw();
	}

	function buildLanes()
	{
		destroyLanes();
		var width = Math.floor(FlxG.width / keyCount);
		var height = getLaneHeight();
		for (i in 0...keyCount)
		{
			var color = LANE_COLORS[i % LANE_COLORS.length];
			laneGlows.push(makeLaneSprite(i * width, createGlowGraphic(width, height, color)));
			laneBars.push(makeLaneSprite(i * width, createBarsGraphic(width, height, color)));
		}
		if (hasExtraZone())
		{
			var extraHeight = FlxG.height - height;
			extraGlow = makeLaneSprite(0, createGlowGraphic(FlxG.width, extraHeight, EXTRA_COLOR));
			extraBar = makeLaneSprite(0, createBarsGraphic(FlxG.width, extraHeight, EXTRA_COLOR));
			extraGlow.y = extraBar.y = height;
		}
	}

	function makeLaneSprite(x:Float, graphic:FlxGraphic):FlxSprite
	{
		var sprite = new FlxSprite(x, 0, graphic);
		sprite.scrollFactor.set();
		return sprite;
	}

	function createGlowGraphic(width:Int, height:Int, color:Int):FlxGraphic
	{
		var shape = new Shape();
		var matrix = new Matrix();
		matrix.createGradientBox(width, height, 0, 0, 0);
		shape.graphics.beginGradientFill(RADIAL, [color, color], [0, 1], [60, 255], matrix, PAD, RGB, 0);
		shape.graphics.drawRect(0, 0, width, height);
		shape.graphics.endFill();
		return toGraphic(shape, width, height);
	}

	function createBarsGraphic(width:Int, height:Int, color:Int):FlxGraphic
	{
		var barHeight = Math.floor(height * LANE_BAR_RATIO);
		var shape = new Shape();

		var top = new Matrix();
		top.createGradientBox(width, barHeight, Math.PI / 2, 0, 0);
		shape.graphics.beginGradientFill(LINEAR, [color, color], [1, 0], [0, 255], top);
		shape.graphics.drawRect(0, 0, width, barHeight);
		shape.graphics.endFill();

		var bottom = new Matrix();
		bottom.createGradientBox(width, barHeight, Math.PI / 2, 0, height - barHeight);
		shape.graphics.beginGradientFill(LINEAR, [color, color], [0, 1], [0, 255], bottom);
		shape.graphics.drawRect(0, height - barHeight, width, barHeight);
		shape.graphics.endFill();
		return toGraphic(shape, width, height);
	}

	function toGraphic(shape:Shape, width:Int, height:Int):FlxGraphic
	{
		var data = new BitmapData(width, height, true, 0);
		data.draw(shape, true);
		return FlxGraphic.fromBitmapData(data, false, null, false);
	}

	function destroyLanes()
	{
		for (sprite in laneGlows.concat(laneBars))
			sprite.destroy();
		laneGlows = [];
		laneBars = [];
		if (extraGlow != null)
		{
			extraGlow.destroy();
			extraBar.destroy();
			extraGlow = extraBar = null;
		}
	}

	override function destroy()
	{
		setVirtualKey(false);
		FlxG.signals.postUpdate.remove(updateExtraKey);
		destroyLanes();
		if (spaceArea != null)
		{
			spaceArea.destroy();
			spaceArea = null;
		}
		arrowTargets = null;
		arrowCamera = null;
		FlxG.signals.preUpdate.remove(onPreUpdate);
		if (instance == this)
			instance = null;
		super.destroy();
	}
}

package funkin.menus.freeplay;

import flixel.math.FlxPoint;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import flixel.util.FlxTimer;
import funkin.backend.chart.ChartData.ChartMetaData;
import funkin.backend.system.Conductor;
import funkin.backend.system.Flags;
import funkin.backend.utils.ScreenUtil;
import funkin.game.HealthIcon;
import funkin.mobile.TouchUtil;
import funkin.savedata.FunkinSave;
import funkin.savedata.FunkinSave.HighscoreChange;
import openfl.display.BlendMode;
import openfl.geom.Rectangle;

/**
 * Port of the base game (V-Slice) Boyfriend Freeplay layout, using the original assets
 * fetched by `building/fetch_vslice_assets.sh`. Coordinates follow funkin/ui/freeplay.
 * Song logic stays in `FreeplayState`; this only draws and hit-tests.
 */
class VSliceFreeplayView extends FlxTypedGroup<FlxBasic>
{
	static inline var INTRO_TIME:Float = 0.6;

	public static function available():Bool
		return Assets.exists(Paths.image('freeplay/freeplayCapsule/capsule/freeplayCapsule'))
			&& Assets.exists(Paths.image('freeplay/pinkBack'));

	var state:FreeplayState;
	var capsules:Array<VSliceCapsule> = [];
	var capsuleGroup:FlxTypedGroup<VSliceCapsule>;
	var cutout:Float;

	var pinkBack:FlxSprite;
	var orange:FlxSprite;
	var orangeSmall:FlxSprite;
	var scrollers:Array<VSliceScrollText> = [];
	var glow:FlxSprite;
	var glowDark:FlxSprite;
	var cardGlow:FlxSprite;
	var confirmGlow:FlxSprite;
	var confirmGlow2:FlxSprite;
	var confirmText:FlxSprite;
	var backImage:FlxSprite;
	var dj:FunkinSprite;
	var diffSprites:Map<String, FlxSprite> = [];
	var diffFallback:FlxText;
	var diffGroup:FlxTypedGroup<FlxSprite>;
	var arrowLeft:FlxSprite;
	var arrowRight:FlxSprite;
	var album:FunkinSprite;
	var albumTitle:FlxSprite;
	var stars:FunkinSprite;
	var digits:Array<FlxSprite> = [];
	var digitValues:Array<Int> = [];
	var percent:FlxText;
	var ostName:FlxText;

	var introDone:Bool = false;
	var confirmed:Bool = false;
	var lastBeat:Int = -1;
	var lastSong:String = null;
	var albumId:String = 'volume1';
	var starCount:Int = -1;

	var modeLeft:FlxSprite;
	var modeRight:FlxSprite;
	var modeTitle:FlxSprite;
	var modeDots:Array<FlxSprite> = [];
	var shownMode:Int = -1;
	static final MODE_IMAGES = ['solo', 'opponent', 'coop', 'coop-swap'];

	/** Base game difficulty ratings (easy, normal, hard) and albums. */
	static final BASE_SONGS:Map<String, {r:Array<Int>, album:String}> = [
		'2hot' => {r: [3, 4, 5], album: 'volume3'},
		'blammed' => {r: [1, 2, 3], album: 'volume1'},
		'blazin' => {r: [3, 4, 5], album: 'volume3'},
		'bopeebo' => {r: [1, 1, 2], album: 'volume1'},
		'cocoa' => {r: [1, 2, 2], album: 'volume1'},
		'dadbattle' => {r: [1, 2, 3], album: 'volume1'},
		'darnell' => {r: [2, 3, 4], album: 'volume3'},
		'eggnog' => {r: [1, 2, 3], album: 'volume1'},
		'fresh' => {r: [1, 1, 2], album: 'volume1'},
		'guns' => {r: [3, 4, 5], album: 'volume2'},
		'high' => {r: [1, 2, 3], album: 'volume1'},
		'lit-up' => {r: [2, 3, 4], album: 'volume3'},
		'milf' => {r: [2, 3, 4], album: 'volume1'},
		'monster' => {r: [1, 2, 2], album: 'volume2'},
		'philly-nice' => {r: [1, 2, 3], album: 'volume1'},
		'pico' => {r: [1, 2, 2], album: 'volume1'},
		'roses' => {r: [2, 3, 4], album: 'volume2'},
		'satin-panties' => {r: [1, 2, 2], album: 'volume1'},
		'senpai' => {r: [1, 2, 3], album: 'volume2'},
		'south' => {r: [1, 2, 2], album: 'volume1'},
		'spaghetti' => {r: [2, 3, 5], album: 'spaghetti'},
		'spookeez' => {r: [1, 1, 2], album: 'volume1'},
		'stress' => {r: [3, 4, 5], album: 'volume2'},
		'thorns' => {r: [2, 3, 4], album: 'volume2'},
		'tutorial' => {r: [0, 0, 1], album: 'volume1'},
		'ugh' => {r: [2, 3, 4], album: 'volume2'},
		'winter-horrorland' => {r: [1, 2, 2], album: 'volume2'}
	];

	static final FILTERS = ['#', 'fav', 'ALL', 'AB', 'CD', 'EH', 'IL', 'MN', 'OR', 'S', 'T', 'UZ'];

	/** Visible entries: -1 is the Random capsule, everything else indexes `state.songs`. */
	var order:Array<Int> = [];
	var pos:Int = 0;
	var lastSelected:Int = -1;
	var randomCapsule:VSliceCapsule;
	var filter:Int = 2;
	var letters:Array<FunkinSprite> = [];
	var letterArrows:Array<FlxSprite> = [];
	var dots:Array<FlxSprite> = [];
	var dotPulse:FlxSprite;
	var age:Float = 0;
	var exiting:Bool = false;
	var exitSpeed:Float = 0;

	public var onRandom(get, never):Bool;
	function get_onRandom():Bool
		return order[pos] == -1;

	static final NUMBERS = ['ZERO', 'ONE', 'TWO', 'THREE', 'FOUR', 'FIVE', 'SIX', 'SEVEN', 'EIGHT', 'NINE'];

	public function new(state:FreeplayState)
	{
		super();
		this.state = state;
		cutout = Math.max(0, FlxG.width - 1280) / 1.5;
		var djX = cutout * 0.44;
		var notch = ScreenUtil.safeLeft;

		add(solid(0, 0, FlxG.width, FlxG.height, FlxColor.BLACK));

		// backing card
		// Used as an alpha mask below, so its pixels must stay readable.
		pinkBack = new FlxSprite().loadGraphic(readableBitmap('freeplay/pinkBack'));
		pinkBack.setGraphicSize(Std.int(pinkBack.width + cutout), Std.int(pinkBack.height));
		pinkBack.updateHitbox();
		pinkBack.color = 0xFFFFD4E9;
		add(pinkBack);
		orange = solid(84, 440, pinkBack.width, 75, 0xFFFEDA00);
		FlxSpriteUtil.alphaMaskFlxSprite(orange, pinkBack, orange);
		add(orange);
		orangeSmall = solid(0, 440, 100, 75, 0xFFFFD400);
		add(orangeSmall);

		confirmGlow2 = image('freeplay/confirmGlow2', djX - 30, 240);
		confirmGlow = image('freeplay/confirmGlow', djX - 30, 240);
		confirmText = image('freeplay/glowingText', djX - 8, 115);
		confirmGlow.blend = confirmText.blend = BlendMode.ADD;
		for (item in [confirmGlow2, confirmGlow, confirmText]) {
			item.visible = false;
			add(item);
		}

		scroll(220, "BOYFRIEND", FlxG.width / 2, false, 60, 0xFFFF9963, -3.8);
		scroll(335, "BOYFRIEND", FlxG.width / 2, false, 60, 0xFFFF9963, -3.8);
		scroll(160, "HOT BLOODED IN MORE WAYS THAN ONE", FlxG.width, true, 43, 0xFFFFF383, 6.8);
		scroll(397, "HOT BLOODED IN MORE WAYS THAN ONE", FlxG.width, true, 43, 0xFFFFF383, 6.8);
		scroll(285, "PROTECT YO NUTS", FlxG.width / 2, true, 43, FlxColor.WHITE, 3.5);
		scroll(450, "BOYFRIEND", FlxG.width / 2, false, 60, 0xFFFEA400, -3.8);

		glowDark = image('freeplay/beatglow', djX - 300, 330);
		glowDark.blend = BlendMode.MULTIPLY;
		glow = image('freeplay/beatglow', djX - 300, 330);
		glow.blend = BlendMode.ADD;
		glow.alpha = glowDark.alpha = 0;
		add(glowDark);
		add(glow);

		cardGlow = image('freeplay/cardGlow', -30, -30);
		cardGlow.blend = BlendMode.ADD;
		cardGlow.visible = false;
		add(cardGlow);

		// Boyfriend DJ
		dj = atlas('freeplay/freeplay-boyfriend', djX, 0, true);
		for (anim in [['intro', 'Intro'], ['idle', 'Idle'], ['confirm', 'Confirm']])
			dj.anim.addByFrameLabel(anim[0], anim[1], 24, anim[0] == 'idle');
		dj.anim.play('intro', true);
		add(dj);

		add(diffGroup = new FlxTypedGroup<FlxSprite>());
		diffFallback = text(djX + 90, 90, 230, "", 40);
		diffFallback.alignment = CENTER;
		add(diffFallback);

		// week 1 background with the angled left edge
		backImage = image('freeplay/freeplayBGweek1-bf', pinkBack.width * 0.74, 0);
		cutAngle(backImage, 90);
		backImage.setGraphicSize(0, FlxG.height + 1);
		backImage.updateHitbox();
		backImage.x = FlxG.width;
		add(backImage);

		add(capsuleGroup = new FlxTypedGroup<VSliceCapsule>());

		album = atlas('freeplay/albumRoll/freeplayAlbum', FlxG.width - 360 - notch, 220);
		album.anim.addByFrameLabel('intro', 'intro', 24, false);
		album.anim.addByFrameLabel('idle', 'idle', 24, true);
		album.visible = false;
		add(album);
		setAlbumArt(albumId);
		stars = atlas('freeplay/freeplayStars', FlxG.width - 330 - notch, 209);
		stars.anim.addBySymbol('stars', 'diff stars', 24, false);
		stars.anim.play('stars', true, false, 1500);
		stars.visible = false;
		add(stars);
		albumTitle = sparrow('freeplay/albumRoll/volume1-text', FlxG.width - 355 - notch, 500);
		albumTitle.animation.addByPrefix('switch', 'switch0', 24, false);
		albumTitle.visible = false;
		add(albumTitle);

		var highscore = sparrow('freeplay/highscore', FlxG.width - notch - 420, 70);
		highscore.animation.addByPrefix('highscore', 'highscore small instance 1', 24, false);
		highscore.animation.play('highscore');
		add(highscore);

		for (i in 0...7) {
			var digit = sparrow('digital_numbers', FlxG.width - notch - 353 + 45 * i, 60);
			for (n in NUMBERS) digit.animation.addByPrefix(n, '$n DIGITAL', 24, false);
			digit.animation.play('ZERO');
			digit.setGraphicSize(Std.int(digit.width * 0.4));
			digit.updateHitbox();
			digits.push(digit);
			digitValues.push(0);
			add(digit);
		}

		add(image('freeplay/clearBox', FlxG.width - notch - 115, 65));
		percent = text(FlxG.width - notch - 108, 87, 70, "0%", 24);
		percent.alignment = RIGHT;
		add(percent);

		arrowLeft = selector(djX + 20, false);
		arrowRight = selector(djX + 325, true);

		// Solo / opponent selector, laid out like the "Enemy Mode" V-Slice mod
		modeLeft = modeArrow(djX + 20, false);
		modeRight = modeArrow(djX + 340, true);
		add(modeTitle = new FlxSprite());
		for (i in 0...MODE_IMAGES.length) {
			var dot = image('freeplay/seperator');
			modeDots.push(dot);
			add(dot);
		}

		add(solid(0, -100, FlxG.width, 164, FlxColor.BLACK));
		add(text(Math.max(notch, 8), 8, 0, "FREEPLAY", 48));
		ostName = text(8 - notch, 8, FlxG.width - 16, "OFFICIAL OST", 48);
		ostName.alignment = RIGHT;
		add(ostName);

		for (i in 0...state.songs.length) capsules.push(null);

		var lettersX = cutout * 0.75 + 400;
		for (i in 0...5) {
			if (i < 4) add(image('freeplay/seperator', lettersX + i * 80 + 60, 95));
			var letter = atlas('freeplay/sortedLetters', lettersX + 50 + i * 80, 125, true);
			letter.postStageMatrixApply = Flags.USE_LEGACY_FLXANIMATE_STAGE_MATRIX;
			for (name in FILTERS) letter.anim.addBySymbol(name, '$name move', 24, false);
			if (i != 2) letter.scale.set(0.8, 0.8);
			letters.push(letter);
			add(letter);
		}
		for (i in 0...2) {
			var arrow = image('freeplay/miniArrow', lettersX + (i == 0 ? -20 : 380), 90);
			arrow.flipX = i == 0;
			letterArrows.push(arrow);
			add(arrow);
		}
		updateLetters();

		dotPulse = sparrow('freeplay/dotPulse');
		dotPulse.animation.addByPrefix('pulse', 'pulse', 12, true);
		dotPulse.animation.play('pulse');
		dotPulse.visible = false;
		add(dotPulse);

		buildOrder();
		pos = Std.int(Math.max(0, order.indexOf(state.curSelected)));
		lastSelected = state.curSelected;

		pinkBack.x = -pinkBack.width;
		FlxTween.tween(pinkBack, {x: 0}, INTRO_TIME, {ease: FlxEase.quartOut});
		FlxTween.tween(backImage, {x: (pinkBack.width) * 0.74}, 0.7, {ease: FlxEase.quintOut});
		setCardVisible(false);
		new FlxTimer().start(INTRO_TIME, (_) -> finishIntro());
	}

	function matches(index:Int):Bool
	{
		var song = state.songs[index];
		var name = FILTERS[filter];
		if (name == 'ALL') return true;
		if (name == 'fav') return Options.freeplayFavorites.contains(song.name);
		var first = song.displayName.charAt(0).toUpperCase();
		if (name == '#') return first >= '0' && first <= '9';
		return first >= name.charAt(0) && first <= name.charAt(name.length - 1);
	}

	function buildOrder()
	{
		order = [-1];
		for (i in 0...state.songs.length)
			if (matches(i)) order.push(i);
	}

	function updateLetters()
	{
		for (i => letter in letters) {
			letter.anim.play(FILTERS[FlxMath.wrap(filter + i - 2, 0, FILTERS.length - 1)], true);
			if (i != 2) letter.anim.pause();
			letter.color = i == 2 ? FlxColor.WHITE : (i == 1 || i == 3 ? 0xFFBBBBBB : 0xFF777777);
		}
	}

	public function changeFilter(change:Int)
	{
		filter = FlxMath.wrap(filter + change, 0, FILTERS.length - 1);
		updateLetters();
		CoolUtil.playMenuSFX(SCROLL, 0.4);
		buildOrder();
		var kept = order.indexOf(state.curSelected);
		pos = kept >= 0 ? kept : (order.length > 1 ? 1 : 0);
		apply();
	}

	/** -1 / 1 when the letter bar is tapped or swiped, else 0. */
	public function filterInput():Int
	{
		var x = cutout * 0.75 + 380;
		if (!TouchUtil.tapped || TouchUtil.y < 70 || TouchUtil.y > 160 || TouchUtil.x < x || TouchUtil.x > x + 440) return 0;
		return TouchUtil.x < x + 180 ? -1 : (TouchUtil.x > x + 260 ? 1 : 0);
	}

	/** Moves through the visible capsules and keeps the state's selection in sync. */
	public function step(change:Int)
	{
		if (change == 0) return;
		pos = FlxMath.wrap(pos + change, 0, order.length - 1);
		if (onRandom || order[pos] == state.curSelected) CoolUtil.playMenuSFX(SCROLL, 0.7);
		apply();
	}

	public function tapEntry(entry:Int)
		step(order.indexOf(entry) - pos);

	function apply()
	{
		if (!onRandom) state.changeSelection(order[pos] - state.curSelected);
		lastSelected = state.curSelected;
	}

	/** Turns the Random capsule into a real song before confirming. */
	public function resolveRandom():Bool
	{
		if (!onRandom) return true;
		if (order.length < 2) return false;
		pos = FlxG.random.int(1, order.length - 1);
		apply();
		return true;
	}

	public function toggleFavorite()
	{
		if (onRandom || state.curSong == null) return;
		var name = state.songs[state.curSelected].name;
		if (!Options.freeplayFavorites.remove(name)) Options.freeplayFavorites.push(name);
		Options.save();
		CoolUtil.playMenuSFX(SCROLL, 0.7);
		var capsule = capsules[state.curSelected];
		if (capsule != null) capsule.setFavorite(Options.freeplayFavorites.contains(name));
		if (FILTERS[filter] == 'fav') changeFilter(0);
	}

	/** Slides everything out, then runs `done`. */
	public function exit(done:Void->Void)
	{
		exiting = true;
		setCardVisible(false);
		FlxTween.tween(pinkBack, {x: -pinkBack.width}, 0.4, {ease: FlxEase.quadIn});
		FlxTween.tween(backImage, {x: FlxG.width * 1.5}, 0.4, {ease: FlxEase.quadIn});
		for (item in [dj, album, stars, albumTitle, modeLeft, modeRight, modeTitle].concat(modeDots))
			FlxTween.tween(item, {y: item.y + FlxG.height}, 0.4, {ease: FlxEase.backIn});
		new FlxTimer().start(0.45, (_) -> done());
	}

	function finishIntro()
	{
		if (confirmed || exiting || !pinkBack.exists) return;
		introDone = true;
		pinkBack.color = 0xFFFFD863;
		setCardVisible(true);
		cardGlow.visible = true;
		FlxTween.tween(cardGlow, {alpha: 0, "scale.x": 1.2, "scale.y": 1.2}, 0.45, {ease: FlxEase.sineOut});
		album.visible = stars.visible = true;
		album.anim.play('intro', true);
		new FlxTimer().start(0.75, (_) -> {
			albumTitle.visible = true;
			albumTitle.animation.play('switch');
		});
	}

	function setCardVisible(value:Bool)
	{
		orange.visible = orangeSmall.visible = glow.visible = glowDark.visible = value;
		for (item in scrollers) item.visible = value;
	}

	static function solid(x:Float, y:Float, w:Float, h:Float, color:FlxColor):FlxSprite
		return new FlxSprite(x, y).makeGraphic(Std.int(w), Std.int(h), color, true);

	static function image(key:String, x:Float = 0, y:Float = 0):FlxSprite
		return new FlxSprite(x, y).loadGraphic(Paths.image(key));

	static function sparrow(key:String, x:Float = 0, y:Float = 0):FlxSprite
	{
		var spr = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas(key);
		return spr;
	}

	/**
	 * `FunkinSprite` applies the stage matrix by default, the base game only does for the DJ.
	 */
	static function atlas(key:String, x:Float, y:Float, stageMatrix:Bool = false):FunkinSprite
	{
		var spr = new FunkinSprite(x, y);
		spr.frames = Paths.getAnimateAtlasAlt(Paths.getPath('images/$key'));
		spr.applyStageMatrix = stageMatrix;
		spr.postStageMatrixApply = false;
		return spr;
	}

	static function text(x:Float, y:Float, width:Float, value:String, size:Int):FlxText
	{
		var item = new FlxText(x, y, width, value, size);
		item.font = Paths.font("vcr.ttf");
		return item;
	}

	/**
	 * Uncached CPU copy. GPU-only bitmaps (default on Android) have no `image`,
	 * so `copyChannel` crashes and `fillRect` silently does nothing on them.
	 */
	static function readableBitmap(key:String):openfl.display.BitmapData
		return openfl.utils.Assets.getBitmapData(Paths.image(key), false, false, false);

	/** Same cut as the base game's AngleMask shader, baked into a copy of the bitmap. */
	static function cutAngle(sprite:FlxSprite, endX:Float)
	{
		var bitmap = readableBitmap('freeplay/freeplayBGweek1-bf');
		for (row in 0...bitmap.height)
			bitmap.fillRect(new Rectangle(0, row, Math.ceil(endX * row / bitmap.height), 1), FlxColor.TRANSPARENT);
		sprite.loadGraphic(bitmap);
	}

	function scroll(y:Float, value:String, width:Float, bold:Bool, size:Int, color:FlxColor, speed:Float)
	{
		var item = new VSliceScrollText(y, value, width, bold, size);
		item.color = color;
		item.speed = speed;
		scrollers.push(item);
		add(item);
	}

	function selector(x:Float, flipped:Bool):FlxSprite
	{
		var arrow = sparrow('freeplay/freeplaySelector', x, 70);
		arrow.animation.addByPrefix('shine', 'arrow pointer loop', 24, true);
		arrow.animation.play('shine');
		arrow.flipX = flipped;
		add(arrow);
		return arrow;
	}

	function difficulty(id:String):FlxSprite
	{
		if (diffSprites.exists(id)) return diffSprites.get(id);
		var key = 'freeplay/freeplay$id';
		var spr:FlxSprite = null;
		if (Assets.exists(Paths.image(key))) {
			if (Assets.exists(Paths.file('images/$key.xml'))) {
				spr = sparrow(key);
				spr.animation.addByPrefix('idle', 'idle0', 24, true);
				spr.animation.play('idle');
			} else
				spr = image(key);
			diffGroup.add(spr);
		}
		diffSprites.set(id, spr);
		return spr;
	}

	public function confirm()
	{
		confirmed = true;
		dj.anim.play('confirm', true);
		setCardVisible(false);
		cardGlow.visible = false;
		FlxTween.color(pinkBack, 0.33, 0xFFFFD0D5, 0xFF171831, {ease: FlxEase.quadOut});
		FlxTween.color(backImage, 0.5, 0xFFA8A8A8, 0xFF646464);
		confirmGlow.visible = confirmGlow2.visible = true;
		confirmGlow.alpha = confirmGlow2.alpha = 0;
		FlxTween.tween(confirmGlow2, {alpha: 0.5}, 0.33, {ease: FlxEase.quadOut, onComplete: (_) -> {
			confirmGlow2.alpha = 0.6;
			confirmGlow.alpha = 1;
			confirmText.visible = true;
			confirmText.alpha = 1;
			FlxTween.tween(confirmText, {alpha: 0.4}, 0.5);
		}});
		var capsule = capsules[state.curSelected];
		if (capsule != null) capsule.confirm();
	}

	/** Entry of the tapped capsule (-1 is Random), or -2. */
	public function tappedSong():Int
	{
		if (!TouchUtil.tapped || filterInput() != 0) return -2;
		var point = TouchUtil.getWorldPosition(FlxG.camera);
		var px = point.x - FlxG.camera.scroll.x;
		var py = point.y - FlxG.camera.scroll.y;
		point.put();
		for (entry in order) {
			var capsule = entry == -1 ? randomCapsule : capsules[entry];
			if (capsule != null && capsule.visible && capsule.hits(px, py)) return entry;
		}
		return -2;
	}

	public var selectedEntry(get, never):Int;
	function get_selectedEntry():Int
		return order[pos];

	public function tappedDiff():Int
	{
		if (TouchUtil.tappedOn(arrowLeft)) return -1;
		if (TouchUtil.tappedOn(arrowRight)) return 1;
		return 0;
	}

	function modeArrow(x:Float, flipped:Bool):FlxSprite
	{
		var arrow = image('menus/freeplayModes/arrow', x, 195);
		arrow.scale.set(0.5, 0.5);
		arrow.updateHitbox();
		arrow.flipX = flipped;
		add(arrow);
		return arrow;
	}

	/** Values of `curCoopMode` that can be picked for the selected song. */
	function availableModes():Array<Int>
	{
		var coop = state.curSong.coopAllowed, enemy = state.curSong.opponentModeAllowed;
		var list = [0];
		if (enemy) list.push(1);
		// co-op needs two sets of keys, so it is desktop only
		#if !mobile
		if (coop) {
			list.push(enemy ? 2 : 1);
			if (enemy) list.push(3);
		}
		#end
		return list;
	}

	/** -1 / 1 when a mode arrow is tapped, else 0. */
	public function tappedMode():Int
	{
		if (!modeLeft.visible) return 0;
		if (TouchUtil.tappedOn(modeLeft)) return -1;
		if (TouchUtil.tappedOn(modeRight)) return 1;
		return 0;
	}

	public function stepMode(change:Int)
	{
		var modes = availableModes();
		var index = Std.int(Math.max(0, modes.indexOf(state.curCoopMode)));
		var target = modes[FlxMath.wrap(index + change, 0, modes.length - 1)];
		state.changeCoopMode(target - state.curCoopMode);
		CoolUtil.playMenuSFX(SCROLL, 0.5);
	}

	function updateModeSelector()
	{
		var modes = availableModes();
		var show = modes.length > 1 && !confirmed;
		modeLeft.visible = modeRight.visible = modeTitle.visible = show;

		// image index: songs without opponent mode use 1 for co-op
		var mode = Std.int(Math.min(state.curSong.opponentModeAllowed ? state.curCoopMode : state.curCoopMode * 2, MODE_IMAGES.length - 1));
		if (shownMode != mode) {
			shownMode = mode;
			modeTitle.loadGraphic(Paths.image('menus/freeplayModes/${MODE_IMAGES[mode]}'));
			modeTitle.updateHitbox();
		}
		var center = (modeLeft.x + modeRight.x + modeRight.width) / 2;
		if (!exiting) modeTitle.setPosition(center - modeTitle.width / 2, modeLeft.y + (modeLeft.height - modeTitle.height) / 2);

		for (i => dot in modeDots) {
			dot.visible = show && i < modes.length;
			if (!exiting) dot.setPosition(center + (i - modes.length / 2) * 30, modeLeft.y + 66);
			dot.color = i == modes.indexOf(state.curCoopMode) ? 0xFFFAFAFA : 0xFF484848;
		}
	}

	/** Rating from `customValues.ratings` in meta.json, else the base game's. */
	static function rating(song:ChartMetaData, diff:String):Int
	{
		var custom:Dynamic = song.customValues != null ? Reflect.field(song.customValues, 'ratings') : null;
		var value:Dynamic = custom != null ? Reflect.field(custom, diff) : null;
		if (value != null) return Std.int(FlxMath.bound(Std.parseFloat('$value'), 0, 99));
		var base = BASE_SONGS.get(baseKey(song));
		var index = ['easy', 'normal', 'hard'].indexOf(diff);
		return base != null && index >= 0 ? base.r[index] : 0;
	}

	static function baseKey(song:ChartMetaData):String
		return StringTools.replace(song.name.toLowerCase(), ' ', '-');

	static function albumOf(song:ChartMetaData):String
	{
		var custom:Dynamic = song.customValues != null ? Reflect.field(song.customValues, 'album') : null;
		if (custom != null) return '$custom';
		var base = BASE_SONGS.get(baseKey(song));
		return base != null ? base.album : 'volume1';
	}

	/** The atlas only holds a placeholder, swap in the album cover. */
	function setAlbumArt(id:String)
	{
		var symbol = album.library.getSymbol('album art placeholder');
		if (symbol == null) return;
		var frame = FlxG.bitmap.add(Paths.image('freeplay/albumRoll/$id')).imageFrame.frame;
		for (element in symbol.timeline.getElementsAtIndex(0))
			element.toAtlasInstance().replaceFrame(frame, true);
	}

	function updateAlbum(song:ChartMetaData)
	{
		var id = albumOf(song);
		if (id == albumId || !Assets.exists(Paths.image('freeplay/albumRoll/$id'))) return;
		albumId = id;
		setAlbumArt(id);
		if (!Assets.exists(Paths.image('freeplay/albumRoll/$id-text'))) return;
		albumTitle.frames = Paths.getSparrowAtlas('freeplay/albumRoll/$id-text');
		albumTitle.animation.destroyAnimations();
		albumTitle.animation.addByPrefix('switch', 'switch0', 24, false);
		albumTitle.animation.play('switch');
	}

	/** The stars atlas has 100 looping frames per rating, frame 1500 is empty. */
	function updateStars(value:Int)
	{
		var count = Std.int(Math.min(value, 15));
		var start = count > 0 ? (count - 1) * 100 : 1500;
		if (count != starCount || (count > 0 && (stars.anim.finished || stars.anim.curAnim.curFrame >= count * 100))) {
			starCount = count;
			stars.anim.play('stars', true, false, start);
		}
	}

	function updateDots()
	{
		var amount = state.curDifficulties.length;
		while (dots.length < amount) {
			var dot = image('freeplay/seperator');
			dots.push(dot);
			insert(members.indexOf(dotPulse), dot);
		}
		var perRow = 8;
		var startX = cutout * 0.44 + 260 - 14.7 * (Math.min(amount, perRow) - 1) - (30 * Math.min(amount, perRow)) / 2;
		for (i => dot in dots) {
			dot.visible = i < amount && !exiting;
			if (i >= amount) continue;
			var id = state.curDifficulties[i].toLowerCase();
			var erect = id == 'erect' || id == 'nightmare';
			var active = i == state.curDifficulty;
			dot.setPosition(startX + 30 * (i % perRow), 170 + 30 * Std.int(i / perRow));
			dot.color = active ? (erect ? 0xFFFF3F8E : FlxColor.WHITE) : (erect ? 0xFF6B1F45 : 0xFF484848);
		}
		var current = dots[state.curDifficulty];
		dotPulse.visible = current != null && current.visible;
		if (dotPulse.visible) {
			dotPulse.setPosition(current.x + (current.width - dotPulse.width) / 2, current.y + (current.height - dotPulse.height) / 2);
			dotPulse.color = current.color;
		}
	}

	/** Highscore changes matching the picked mode, like `FreeplayState.updateScore`. */
	function modeChanges(song:ChartMetaData):Array<HighscoreChange>
	{
		var mode = song.opponentModeAllowed ? state.curCoopMode : state.curCoopMode * 2;
		var changes:Array<HighscoreChange> = [];
		if (mode >= 2 && song.coopAllowed) changes.push(CCoopMode);
		if (mode % 2 == 1) changes.push(COpponentMode);
		return changes;
	}

	public function refresh(elapsed:Float)
	{
		var song = state.curSong;
		if (song == null) return;

		if (dj.anim.finished && dj.anim.name == 'intro') dj.anim.play('idle', true);
		if (album.anim.finished && album.anim.name == 'intro') album.anim.play('idle', true);

		if (introDone && !confirmed && Conductor.curBeat != lastBeat) {
			lastBeat = Conductor.curBeat;
			FlxTween.cancelTweensOf(glow);
			FlxTween.cancelTweensOf(glowDark);
			glow.alpha = 0.8;
			FlxTween.tween(glow, {alpha: 0}, 16 / 24, {ease: FlxEase.quartOut});
			glowDark.alpha = 0;
			FlxTween.tween(glowDark, {alpha: 0.6}, 18 / 24, {ease: FlxEase.quartOut});
		}

		if (lastSelected != state.curSelected) {
			// changed from outside (scripts, etc.)
			lastSelected = state.curSelected;
			var found = order.indexOf(state.curSelected);
			if (found >= 0) pos = found;
		}

		age += elapsed;
		if (exiting) exitSpeed += elapsed * 9000;
		var ratio = 1 - Math.exp(-elapsed * 14);
		for (capsule in capsules) if (capsule != null) capsule.visible = false;
		for (i => entry in order) {
			// the base game keeps the selection in slot 1
			var slot = i - pos + 1;
			var near = slot >= -1 && slot <= 6;
			var capsule = entry == -1 ? randomCapsule : capsules[entry];
			if (capsule == null) {
				if (!near) continue;
				capsule = new VSliceCapsule(entry == -1 ? null : state.songs[entry]);
				if (entry == -1) randomCapsule = capsule;
				else capsules[entry] = capsule;
				capsule.setPosition(FlxG.width, capsule.intendedY(slot));
				capsuleGroup.add(capsule);
			}
			capsule.visible = near;
			if (!near) continue;
			var targetX = 270 + 60 * Math.sin(slot) + cutout * 0.75;
			var targetY = capsule.intendedY(slot);
			if (slot < 0) targetY -= 150;
			else if (slot > 4) targetY += 10;
			if (exiting) capsule.x += exitSpeed * elapsed;
			// capsules fly in one after another on entry
			else if (age > slot * 0.05) capsule.x = FlxMath.lerp(capsule.x, targetX, ratio);
			capsule.y = FlxMath.lerp(capsule.y, targetY, ratio);
			capsule.setSelected(slot == 1);
			capsule.updateClip();
		}

		updateDots();
		updateModeSelector();

		var diff = state.curDifficulties.length > 0 ? state.curDifficulties[state.curDifficulty].toLowerCase() : "";
		for (i => capsule in capsules)
			if (capsule != null && capsule.visible)
				capsule.setRating(rating(i == state.curSelected ? song : state.songs[i], diff));
		updateStars(rating(song, diff));
		if (!exiting) updateAlbum(song);
		var current = difficulty(diff);
		for (spr in diffSprites) if (spr != null) spr.visible = spr == current;
		if (current != null) current.setPosition(cutout * 0.44 + 90, 80);
		diffFallback.visible = current == null;
		diffFallback.text = diff.toUpperCase();
		arrowLeft.visible = arrowRight.visible = state.curDifficulties.length > 1;

		var score = Math.round(state.lerpScore);
		var i = digits.length - 1;
		while (i >= 0) {
			var value = score % 10;
			score = Std.int(score / 10);
			if (digitValues[i] != value) {
				digitValues[i] = value;
				digits[i].animation.play(NUMBERS[value], true);
				digits[i].updateHitbox();
				if (value == 1) digits[i].offset.x -= 15;
			}
			i--;
		}

		var key = '${song.name}:$diff:${state.curCoopMode}';
		if (lastSong != key) {
			lastSong = key;
			var data = FunkinSave.getSongHighscore(song.name, state.curDifficulties.length > 0 ? state.curDifficulties[state.curDifficulty] : "", song.variant, modeChanges(song));
			percent.text = Std.int(Math.max(0, data.accuracy) * 100) + "%";
		}
	}
}

class VSliceCapsule extends FlxTypedSpriteGroup<FlxSprite>
{
	static inline var SCALE:Float = 0.8;

	var capsule:FlxSprite;
	var label:FlxText;
	var icon:FlxSprite;
	var selected:Null<Bool> = null;
	var heart:FlxSprite;
	var ratingDigits:Array<FlxSprite> = [];
	var shownRating:Int = 0;

	public function new(?song:ChartMetaData)
	{
		super();
		capsule = new FlxSprite();
		capsule.frames = Paths.getSparrowAtlas('freeplay/freeplayCapsule/capsule/freeplayCapsule');
		capsule.animation.addByPrefix('selected', 'mp3 capsule w backing0', 24);
		capsule.animation.addByPrefix('unselected', 'mp3 capsule w backing NOT SELECTED', 24);
		capsule.animation.play('unselected');
		capsule.scale.set(SCALE, SCALE);
		add(capsule);

		if (song == null) {
			label = new FlxText(capsule.width * 0.26, 45, 0, 'Random', 32);
			label.font = Paths.font("5by7.ttf");
			add(label);
			return;
		}

		for (entry in [['bpmtext', '144'], ['difficultytext', '414']]) {
			var spr = new FlxSprite(Std.parseInt(entry[1]), 87).loadGraphic(Paths.image('freeplay/freeplayCapsule/${entry[0]}'));
			spr.setGraphicSize(Std.int(spr.width * 0.9));
			add(spr);
		}

		var bpm = Math.round(song.bpm);
		var bpmX = Math.floor(bpm / 100) == 1 ? 186 : 191;
		for (i => divisor in [100, 10, 1])
			add(number('smallnumbers', bpmX + i * 11, 88.5, Std.int(bpm / divisor) % 10));
		for (i in 0...2) {
			var digit = number('bignumbers', 466 + i * 30, 32, 0);
			for (name in @:privateAccess VSliceFreeplayView.NUMBERS)
				digit.animation.addByPrefix(name, name, 24, false);
			ratingDigits.push(digit);
			add(digit);
		}

		label = new FlxText(capsule.width * 0.26, 45, 0, song.displayName, 32);
		label.font = Paths.font("5by7.ttf");
		add(label);

		var pixel = 'freeplay/icons/${song.icon}pixel';
		if (Assets.exists(Paths.image(pixel))) {
			icon = new FlxSprite(160, 35);
			icon.frames = Paths.getSparrowAtlas(pixel);
			icon.animation.addByPrefix('idle', 'idle0', 10, true);
			icon.animation.addByPrefix('confirm', 'confirm0', 10, false);
			icon.animation.play('idle');
			icon.antialiasing = false;
			icon.scale.set(2, 2);
			icon.origin.x = 100;
		} else {
			// songs without a base game pixel icon keep their health icon
			var health = new HealthIcon(song.icon);
			health.setUnstretchedGraphicSize(64, 64);
			health.updateHitbox();
			health.setPosition(62, 34);
			icon = health;
		}
		add(icon);

		heart = new FlxSprite(405, 40);
		heart.frames = Paths.getSparrowAtlas('freeplay/favHeart');
		heart.animation.addByPrefix('fav', 'favorite heart', 24, false);
		heart.animation.play('fav');
		heart.setGraphicSize(50, 50);
		heart.blend = BlendMode.ADD;
		add(heart);
		setFavorite(Options.freeplayFavorites.contains(song.name));

		var rank = rankName(song);
		if (rank != null) {
			var badge = new FlxSprite(420, 41);
			badge.frames = Paths.getSparrowAtlas('freeplay/rankbadges');
			badge.animation.addByPrefix('rank', rank, 24, false);
			badge.animation.play('rank');
			add(badge);
			heart.x -= 35;
		}
	}

	/** Base game rank thresholds applied to the best accuracy over all difficulties. */
	static function rankName(song:ChartMetaData):String
	{
		var best = -1.0;
		for (diff in song.difficulties) {
			var data = FunkinSave.getSongHighscore(song.name, diff, song.variant, []);
			if (data.score > 0 && data.accuracy > best) best = data.accuracy;
		}
		if (best < 0) return null;
		if (best >= 1) return 'PERFECT rank0';
		if (best >= 0.9) return 'EXCELLENT rank';
		if (best >= 0.8) return 'GREAT rank';
		if (best >= 0.6) return 'GOOD rank';
		return 'LOSS rank';
	}

	// `exists`, not `visible`: showing the capsule group resets every child's `visible`
	public function setFavorite(value:Bool)
	{
		if (heart != null) heart.exists = value;
	}

	public function setRating(value:Int)
	{
		if (value == shownRating || ratingDigits.length < 2) return;
		shownRating = value;
		var names = @:privateAccess VSliceFreeplayView.NUMBERS;
		ratingDigits[0].animation.play(names[Std.int(value / 10)], true);
		ratingDigits[1].animation.play(names[value % 10], true);
	}

	static function number(sheet:String, x:Float, y:Float, value:Int):FlxSprite
	{
		var name = @:privateAccess VSliceFreeplayView.NUMBERS[value];
		var spr = new FlxSprite(x, y);
		spr.frames = Paths.getSparrowAtlas('freeplay/freeplayCapsule/$sheet');
		spr.animation.addByPrefix(name, name, 24, false);
		spr.animation.play(name);
		spr.scale.set(0.9, 0.9);
		return spr;
	}

	public function intendedY(slot:Float):Float
		return slot * (capsule.frameHeight * SCALE + 10) + 120;

	public function hits(px:Float, py:Float):Bool
		return px >= x + 160 && px <= x + 160 + capsule.frameWidth / 1.4 && py >= y - 20 && py <= y - 20 + capsule.frameHeight / 1.4;

	public function setSelected(value:Bool)
	{
		if (selected == value) return;
		selected = value;
		capsule.animation.play(value ? 'selected' : 'unselected');
		capsule.offset.x = value ? 0 : -5;
		label.alpha = value ? 1 : 0.6;
		label.setBorderStyle(OUTLINE, value ? 0xFF00CCFF : 0x00000000, 1);
	}

	public function updateClip()
	{
		if (label.clipRect == null && label.width > 290) label.clipRect = FlxRect.get(0, 0, 290, label.height);
	}

	public function confirm()
	{
		if (icon != null && icon.animation.exists('confirm')) icon.animation.play('confirm');
		if (Options.flashingMenu) FlxTween.color(label, 0.5, FlxColor.YELLOW, FlxColor.WHITE);
	}
}

/** Port of `BGScrollingText`: one line repeated across the card. */
class VSliceScrollText extends FlxText
{
	public var speed:Float = 1;
	var positions:Array<Float> = [];

	public function new(y:Float, value:String, areaWidth:Float, bold:Bool, size:Int)
	{
		super(0, y, 0, value, size);
		font = Paths.font("5by7.ttf");
		this.bold = bold;
		regenGraphic();
		for (i in 0...Math.ceil(areaWidth / frameWidth) + 1)
			positions.push(i * frameWidth + i * 20);
	}

	override public function update(elapsed:Float)
	{
		super.update(elapsed);
		for (i in 0...positions.length) {
			positions[i] -= speed * elapsed * 60;
			if (speed > 0 && positions[i] < -frameWidth) positions[i] = max() + frameWidth + 20;
			else if (speed < 0 && positions[i] > frameWidth * 2) positions[i] = min() - frameWidth - 20;
		}
	}

	function max():Float
	{
		var result = positions[0];
		for (p in positions) if (p > result) result = p;
		return result;
	}

	function min():Float
	{
		var result = positions[0];
		for (p in positions) if (p < result) result = p;
		return result;
	}

	override public function draw()
	{
		var origin = x;
		for (p in positions) {
			x = origin + p;
			super.draw();
		}
		x = origin;
	}
}

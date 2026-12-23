package funkin.options.categories;

class MobileOptions extends TreeMenuScreen {
	public function new() {
		super('optionsTree.mobile-name', 'optionsTree.mobile-desc', 'MobileOptions.');

		add(new ArrayOption(getNameID('mobileScheme'), getDescID('mobileScheme'), ['Arrows', 'Lanes'], ['Arrows', 'Lanes'], 'mobileScheme'));
		add(new ArrayOption(getNameID('mobileExtraKey'), getDescID('mobileExtraKey'), ['Off', 'Space', 'Shift', 'Z', 'X'], ['Off', 'Space', 'Shift', 'Z', 'X'], 'mobileExtraKey'));
		add(new NumOption(getNameID('hitboxPressedAlpha'), getDescID('hitboxPressedAlpha'), 0, 1, 0.1, 'hitboxPressedAlpha'));
		add(new Checkbox(getNameID('mobileFullscreen'), getDescID('mobileFullscreen'), 'mobileFullscreen', () -> funkin.backend.system.FunkinRatioScaleMode.refresh()));
		add(new ArrayOption(getNameID('hapticsMode'), getDescID('hapticsMode'), funkin.mobile.Haptics.MODES, funkin.mobile.Haptics.MODES, 'hapticsMode', (_) -> funkin.mobile.Haptics.preview()));
		add(new NumOption(getNameID('hapticsIntensity'), getDescID('hapticsIntensity'), funkin.mobile.Haptics.MIN_INTENSITY, funkin.mobile.Haptics.MAX_INTENSITY, 0.1, 'hapticsIntensity', (_) -> funkin.mobile.Haptics.preview()));
	}
}

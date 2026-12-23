package funkin.options.categories;

class MobileOptions extends TreeMenuScreen {
	public function new() {
		super('optionsTree.mobile-name', 'optionsTree.mobile-desc', 'MobileOptions.');

		add(new ArrayOption(getNameID('mobileScheme'), getDescID('mobileScheme'), ['Arrows', 'Lanes'], ['Arrows', 'Lanes'], 'mobileScheme'));
		add(new ArrayOption(getNameID('mobileExtraKey'), getDescID('mobileExtraKey'), ['Off', 'Space', 'Shift', 'Z', 'X'], ['Off', 'Space', 'Shift', 'Z', 'X'], 'mobileExtraKey'));
		add(new ArrayOption(getNameID('hapticsMode'), getDescID('hapticsMode'), funkin.mobile.Haptics.MODES, funkin.mobile.Haptics.MODES, 'hapticsMode', (_) -> funkin.mobile.Haptics.preview()));
		add(new NumOption(getNameID('hapticsIntensity'), getDescID('hapticsIntensity'), funkin.mobile.Haptics.MIN_INTENSITY, funkin.mobile.Haptics.MAX_INTENSITY, 0.1, 'hapticsIntensity', (_) -> funkin.mobile.Haptics.preview()));
	}
}

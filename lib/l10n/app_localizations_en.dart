// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Prime Lens Camera';

  @override
  String get brandEngrave => 'PRIME LENS';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get reset => 'Reset';

  @override
  String get delete => 'Delete';

  @override
  String get share => 'Share';

  @override
  String get settings => 'Settings';

  @override
  String get editFilter => 'Edit filter';

  @override
  String get myFilterDefault => 'My filter';

  @override
  String myPrefix(String name) {
    return 'My $name';
  }

  @override
  String get mineTag => 'MY';

  @override
  String get cropMode => 'Crop capture';

  @override
  String get editThisFilm => 'Edit this film';

  @override
  String get alias24 => 'Street';

  @override
  String get alias28 => 'Snap';

  @override
  String get alias35 => 'Story';

  @override
  String get alias50 => 'Eye';

  @override
  String get alias75 => 'Portrait';

  @override
  String get flash => 'Flash';

  @override
  String get flashOff => 'Off';

  @override
  String get flashAuto => 'Auto';

  @override
  String get flashOn => 'On';

  @override
  String get tapToChange => 'Double-tap to change';

  @override
  String get grid => 'Grid';

  @override
  String get viewfinder => 'Viewfinder';

  @override
  String get viewfinderHint =>
      'Double-tap to focus, swipe sideways to change film';

  @override
  String get preparing => 'Getting ready';

  @override
  String get retry => 'Try again';

  @override
  String errNoCamera(String code) {
    return 'Couldn\'t find a camera ($code)';
  }

  @override
  String get errNoCameras => 'No camera available';

  @override
  String get errPermission =>
      'Camera permission is needed. Please allow it in Settings.';

  @override
  String errOpen(String code) {
    return 'Couldn\'t open the camera ($code)';
  }

  @override
  String get saved => 'Saved';

  @override
  String get gallerySaveFailed => 'Gallery save failed (kept in the app)';

  @override
  String get recentPhotos => 'Recent photos';

  @override
  String get noRecentPhotos => 'No recent photos';

  @override
  String get switchCamera => 'Switch camera';

  @override
  String get front => 'Front';

  @override
  String get back_ => 'Rear';

  @override
  String get shutter => 'Take photo';

  @override
  String get prevFilm => 'Previous film';

  @override
  String get nextFilm => 'Next film';

  @override
  String filmLabel(String name) {
    return 'Film $name';
  }

  @override
  String get filmPlateHint => 'Double-tap to open films, long-press to edit';

  @override
  String get optical => 'optical';

  @override
  String zoomX(String x) {
    return 'zoom ×$x';
  }

  @override
  String get maxWide => 'widest';

  @override
  String cropX(String x) {
    return 'crop ×$x';
  }

  @override
  String get saveFailed => 'Save failed';

  @override
  String developing(int n) {
    return 'Developing $n';
  }

  @override
  String shotsTodaySem(int n) {
    return '$n shots today';
  }

  @override
  String get frontCameraSem => 'Front camera';

  @override
  String mmSem(int n) {
    return '$n millimeters';
  }

  @override
  String lensOpticalSem(String lens) {
    return '$lens lens, optical';
  }

  @override
  String lensDigitalSem(String lens, String x) {
    return '$lens lens, $x times';
  }

  @override
  String cropSem(String x) {
    return 'crop $x times';
  }

  @override
  String get focalRing => 'Focal length';

  @override
  String saveArea(String x) {
    return 'Saved area ×$x';
  }

  @override
  String get lensUltraWide => 'Ultra-wide';

  @override
  String get lensWide => 'Wide';

  @override
  String get lensTele => 'Tele';

  @override
  String get srcTable => 'Device table';

  @override
  String get srcAuto => 'Auto-detected';

  @override
  String get srcManual => 'Manual';

  @override
  String get filmSelect => 'Choose film';

  @override
  String filmCounts(int a, int b) {
    return 'Built-in $a · Mine $b';
  }

  @override
  String get filmCellHint => 'Double-tap to select, long-press to edit';

  @override
  String get newFilter => 'New filter';

  @override
  String get newFilterCell => '+ New filter';

  @override
  String get sceneStreet => 'Street';

  @override
  String get sceneLandscape => 'Landscape';

  @override
  String get sceneFood => 'Food';

  @override
  String get scenePeople => 'People';

  @override
  String get sceneMine => 'My photo';

  @override
  String get sampleLabel => 'Sample';

  @override
  String sceneSem(String name) {
    return 'Sample scene $name';
  }

  @override
  String get sceneHint => 'Swipe the thumbnails to change scene';

  @override
  String get film_std => 'Standard';

  @override
  String get film_std_d => 'Untouched baseline';

  @override
  String get film_chrome => 'Chrome';

  @override
  String get film_chrome_d => 'Muted color, firm shadows, documentary tone';

  @override
  String get film_vivid => 'Vivid';

  @override
  String get film_vivid_d => 'Rich color and deep contrast for landscapes';

  @override
  String get film_neg => 'Nega';

  @override
  String get film_neg_d => 'Teal shadows, warm highlights, negative-film tone';

  @override
  String get film_cine => 'Cine';

  @override
  String get film_cine_d => 'Low contrast, low saturation movie tone';

  @override
  String get film_mono => 'Mono';

  @override
  String get film_mono_d => 'Delicate fine-grain black & white';

  @override
  String get film_positive => 'Positive';

  @override
  String get film_positive_d => 'Crisp, warm slide-film look';

  @override
  String get film_negative => 'Negative';

  @override
  String get film_negative_d => 'Soft contrast, faded color';

  @override
  String get film_hardmono => 'Hard Mono';

  @override
  String get film_hardmono_d => 'Hard contrast, gritty street black & white';

  @override
  String get tabBasic => 'Basic';

  @override
  String get tabTone => 'Tone';

  @override
  String get tabTexture => 'Texture';

  @override
  String get tabMono => 'B&W';

  @override
  String get tabColor => 'Color';

  @override
  String tabSem(String name) {
    return '$name tab';
  }

  @override
  String get sampleImage => 'Sample image';

  @override
  String get recentPhoto => 'Recent photo';

  @override
  String get pickedPhoto => 'Picked photo';

  @override
  String get resetAllTitle => 'Reset all';

  @override
  String resetAllBody(String name) {
    return 'Go back to the \"$name\" starting values?';
  }

  @override
  String savedNamed(String name) {
    return '\"$name\" saved';
  }

  @override
  String get deleteFilterTitle => 'Delete filter';

  @override
  String deleteFilterBody(String name) {
    return 'Delete the \"$name\" filter?';
  }

  @override
  String get leaveTitle => 'Leave without saving?';

  @override
  String get leaveBody => 'Your changes will be lost.';

  @override
  String get leave => 'Leave';

  @override
  String get preview => 'Preview';

  @override
  String get holdToCompare => 'Hold to compare original';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get original => 'Original';

  @override
  String get name => 'Name';

  @override
  String get startFrom => 'Start from';

  @override
  String get exposure => 'Exposure';

  @override
  String get contrast => 'Contrast';

  @override
  String get saturation => 'Saturation';

  @override
  String get warmth => 'Warmth';

  @override
  String get tint => 'Tint';

  @override
  String get highlights => 'Highlights';

  @override
  String get shadows => 'Shadows';

  @override
  String get fade => 'Fade';

  @override
  String get clarity => 'Clarity';

  @override
  String get grainAmount => 'Grain';

  @override
  String get grainSize => 'Grain size';

  @override
  String get vignette => 'Vignette';

  @override
  String get mono => 'Black & white';

  @override
  String get colorFilter => 'Color filter';

  @override
  String colorFilterSem(String name) {
    return 'Color filter $name';
  }

  @override
  String get monoNone => 'None';

  @override
  String get monoYellow => 'Yellow';

  @override
  String get monoRed => 'Red';

  @override
  String get monoGreen => 'Green';

  @override
  String get shadowHue => 'Shadow hue';

  @override
  String get shadowAmount => 'Shadow tint';

  @override
  String get highlightHue => 'Highlight hue';

  @override
  String get highlightAmount => 'Highlight tint';

  @override
  String get plus => 'plus';

  @override
  String get minus => 'minus';

  @override
  String get deletePhotoTitle => 'Delete photo';

  @override
  String deletePhotoBody(String album) {
    return 'Remove this photo from the app? It stays in the \'$album\' album in your gallery.';
  }

  @override
  String get deletePhotoOk => 'Remove';

  @override
  String get noPhotosYet => 'No photos yet';

  @override
  String get goShoot => 'Go take one';

  @override
  String get deleteFromApp => 'Remove from app';

  @override
  String shareText(String alias, String app, String film, String mm) {
    return '$app · ${mm}mm $alias · $film';
  }

  @override
  String get secLens => 'Lens calibration';

  @override
  String get manualCal => 'Use manual calibration';

  @override
  String get manualCalSub =>
      'Use the value below as the 1× focal length instead of the table or auto-detection';

  @override
  String get baseFocal => 'Main lens equivalent';

  @override
  String get secAssist => 'Shooting aids';

  @override
  String get thirdsGrid => 'Rule-of-thirds grid';

  @override
  String get frameCorners => 'Frame-line corners';

  @override
  String get frameCornersSub => 'Show the four viewfinder corners';

  @override
  String get volumeShutter => 'Volume-key shutter';

  @override
  String get volumeShutterSub =>
      'On the capture screen, volume up/down takes a photo. A long press still takes one shot';

  @override
  String get secFeedback => 'Feedback';

  @override
  String get haptics => 'Haptics';

  @override
  String get hapticsSub => 'Dial and shutter vibration';

  @override
  String get shutterSound => 'Shutter sound';

  @override
  String get shutterSoundSub =>
      'Same level as the stock camera when the ringer is on · silent/vibrate plays no sound';

  @override
  String get followsSystem => 'System';

  @override
  String get shutterSoundSubKr =>
      'Same level as the stock camera · Korea (TTA standard), plays even in silent/vibrate mode';

  @override
  String get shutterSoundSubEnforced =>
      'Same level as the stock camera · plays even in silent/vibrate mode';

  @override
  String get shutterAlwaysOn => 'Always on';

  @override
  String get secSave => 'Saving';

  @override
  String get resolution => 'Resolution';

  @override
  String get resolutionSub => 'Full size develops slower and uses more memory';

  @override
  String get resOriginal => 'Full size';

  @override
  String resLongEdge(int n) {
    return 'Long edge $n';
  }

  @override
  String get jpegQuality => 'JPEG quality';

  @override
  String get proTitle => 'Prime Lens Pro';

  @override
  String get proLead => 'Buy once. Every lens and every film, for good.';

  @override
  String proReasonLens(String alias, int n) {
    return '${n}mm $alias · Pro lens';
  }

  @override
  String proReasonFilm(String name) {
    return '$name · Pro film';
  }

  @override
  String get proReasonEditor => 'Filter editor · Pro feature';

  @override
  String get proRowLenses => 'Lenses';

  @override
  String get proRowFilms => 'Films';

  @override
  String proRowFilmsValue(int a, int n) {
    return '+$n looks · $a in total';
  }

  @override
  String get proRowEditor => 'Editor';

  @override
  String get proRowEditorValue => 'Edit filters · save My filters';

  @override
  String get proRowTerms => 'Payment';

  @override
  String get proRowTermsValue => 'One-time · no subscription, no ads';

  @override
  String proBuy(String price) {
    return 'Buy for $price';
  }

  @override
  String get proBuyNoPrice => 'Buy';

  @override
  String get proPurchasing => 'Processing…';

  @override
  String get proLoading => 'Checking the store…';

  @override
  String get proPending =>
      'Payment pending. Pro unlocks automatically when it completes.';

  @override
  String get proUnavailable =>
      'Can\'t reach the store right now. Free features keep working.';

  @override
  String get proError => 'The purchase didn\'t go through. Please try again.';

  @override
  String get proRestore => 'Restore purchase';

  @override
  String get proRestoreSub => 'Bring back a Pro purchase you already made';

  @override
  String get proRestored => 'Pro restored';

  @override
  String get proNothingToRestore => 'No purchase found for this account';

  @override
  String get proRestoreFailed =>
      'Couldn\'t restore. Check the store connection.';

  @override
  String get proNote =>
      'Payment is handled by Google Play or the App Store. Restore on any device with the same account.';

  @override
  String get proOwned => 'Pro unlocked · thank you';

  @override
  String get proUnlockedNow => 'All lenses and films are unlocked';

  @override
  String get proNotNow => 'Not now';

  @override
  String proLockedSem(String name) {
    return '$name, locked, Pro';
  }

  @override
  String get proLockedHint => 'Double-tap to see Pro';

  @override
  String get secPro => 'Pro';

  @override
  String get proStatusFree => 'Free version';

  @override
  String get proStatusFreeSub =>
      '35mm and 4 films · Pro is a one-time purchase';

  @override
  String get proStatusOwnedSub => 'All lenses, films and the editor';

  @override
  String get proSeeMore => 'See Pro';

  @override
  String get debugPro => '[Debug] Force-unlock Pro';

  @override
  String get debugProSub => 'Debug builds only · for testing';

  @override
  String get secInfo => 'About';

  @override
  String get focalGuide =>
      'For each focal length the app picks the longest lens at or below it and zooms the rest. If the phone won\'t switch to the ultra-wide, 24/28mm stop at the main lens; beyond max zoom the center is cropped when saving (orange frame). Focal length, lens and film are written to EXIF.';

  @override
  String get licenses => 'Open-source licenses';

  @override
  String get licensesSub =>
      'Includes IBM Plex fonts (SIL OFL 1.1) and sample photos (CC0)';

  @override
  String get deviceLens => 'Device lenses';

  @override
  String get detecting => 'Detecting…';

  @override
  String get model => 'Model';

  @override
  String get modelCode => 'Model code';

  @override
  String get calSource => 'Source';

  @override
  String get eq1x => '1× equiv.';

  @override
  String get lenses => 'Lenses';

  @override
  String get lensPerFocal => 'Lens per focal length';

  @override
  String get rawDetect => 'Raw auto-detection';

  @override
  String cameraCount(int n) {
    return '$n cameras';
  }

  @override
  String get rawLogical => 'logical multi';

  @override
  String rawSensor(String v) {
    return 'sensor ${v}mm';
  }

  @override
  String rawHfov(String v) {
    return 'HFOV $v°';
  }

  @override
  String rawEq(String v) {
    return 'equiv. ${v}mm';
  }

  @override
  String rawZoom(String v) {
    return 'zoom $v';
  }

  @override
  String get rawPhysical => 'physical';

  @override
  String get unknownModel => 'Unknown';
}

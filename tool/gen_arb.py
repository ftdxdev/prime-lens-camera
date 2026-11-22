#!/usr/bin/env python3
"""lib/l10n/app_ko.arb, app_en.arb 생성 (한 곳에서 두 언어를 같이 관리)."""
import json, re
S = {
 # 브랜드
 'appName': ('Prime Lens Camera', 'Prime Lens Camera'),
 'brandEngrave': ('PRIME LENS', 'PRIME LENS'),
 # 공통
 'back': ('뒤로', 'Back'), 'close': ('닫기', 'Close'), 'cancel': ('취소', 'Cancel'),
 'save': ('저장', 'Save'), 'reset': ('초기화', 'Reset'), 'delete': ('삭제', 'Delete'),
 'share': ('공유', 'Share'), 'settings': ('설정', 'Settings'), 'editFilter': ('필터 편집', 'Edit filter'),
 'myFilterDefault': ('내 필터', 'My filter'),
 'myPrefix': ('내 {name}', 'My {name}'),
 'mineTag': ('내', 'MY'),
 'cropMode': ('크롭 촬영', 'Crop capture'),
 'editThisFilm': ('이 필름 편집', 'Edit this film'),
 # 화각 별칭
 'alias24': ('Street', 'Street'), 'alias28': ('Snap', 'Snap'), 'alias35': ('Story', 'Story'),
 'alias50': ('Eye', 'Eye'), 'alias75': ('Portrait', 'Portrait'),
 # 촬영 화면
 'flash': ('플래시', 'Flash'), 'flashOff': ('꺼짐', 'Off'), 'flashAuto': ('자동', 'Auto'), 'flashOn': ('켜짐', 'On'),
 'tapToChange': ('두 번 탭하여 변경', 'Double-tap to change'),
 'grid': ('격자', 'Grid'),
 'viewfinder': ('뷰파인더', 'Viewfinder'),
 'viewfinderHint': ('두 번 탭하여 초점 맞추기, 좌우로 밀어 필름 바꾸기', 'Double-tap to focus, swipe sideways to change film'),
 'preparing': ('준비 중', 'Getting ready'),
 'retry': ('다시 시도', 'Try again'),
 'errNoCamera': ('카메라를 찾을 수 없어요 ({code})', "Couldn't find a camera ({code})"),
 'errNoCameras': ('사용 가능한 카메라가 없어요', 'No camera available'),
 'errPermission': ('카메라 권한이 필요해요. 설정에서 권한을 허용해 주세요.', 'Camera permission is needed. Please allow it in Settings.'),
 'errOpen': ('카메라를 열 수 없어요 ({code})', "Couldn't open the camera ({code})"),
 'saved': ('저장됨', 'Saved'),
 'gallerySaveFailed': ('갤러리 저장 실패 (앱 안에는 저장됨)', 'Gallery save failed (kept in the app)'),
 'recentPhotos': ('최근 사진 보기', 'Recent photos'), 'noRecentPhotos': ('최근 사진 없음', 'No recent photos'),
 'switchCamera': ('카메라 전환', 'Switch camera'), 'front': ('전면', 'Front'), 'back_': ('후면', 'Rear'),
 'shutter': ('촬영', 'Take photo'),
 'prevFilm': ('이전 필름', 'Previous film'), 'nextFilm': ('다음 필름', 'Next film'),
 'filmLabel': ('필름 {name}', 'Film {name}'),
 'filmPlateHint': ('두 번 탭하여 필름 목록 열기, 길게 눌러 편집', 'Double-tap to open films, long-press to edit'),
 # 정보 스트립
 'optical': ('광학', 'optical'),
 'zoomX': ('줌 ×{x}', 'zoom ×{x}'),
 'maxWide': ('최대 광각', 'widest'),
 'cropX': ('크롭 ×{x}', 'crop ×{x}'),
 'saveFailed': ('저장 실패', 'Save failed'),
 'developing': ('현상 중 {n}', 'Developing {n}'),
 'shotsTodaySem': ('오늘 {n}장 촬영', '{n} shots today'),
 'frontCameraSem': ('전면 카메라', 'Front camera'),
 'mmSem': ('{n}밀리미터', '{n} millimeters'),
 'lensOpticalSem': ('{lens} 렌즈 광학', '{lens} lens, optical'),
 'lensDigitalSem': ('{lens} 렌즈 {x}배', '{lens} lens, {x} times'),
 'cropSem': ('크롭 {x}배', 'crop {x} times'),
 'focalRing': ('화각', 'Focal length'),
 'saveArea': ('저장 영역 ×{x}', 'Saved area ×{x}'),
 # 렌즈 종류·보정 출처
 'lensUltraWide': ('초광각', 'Ultra-wide'), 'lensWide': ('광각', 'Wide'), 'lensTele': ('망원', 'Tele'),
 'srcTable': ('기기 표', 'Device table'), 'srcAuto': ('자동 감지', 'Auto-detected'), 'srcManual': ('수동 설정', 'Manual'),
 # 필름 시트
 'filmSelect': ('필름 선택', 'Choose film'),
 'filmCounts': ('기본 {a} · 내 필터 {b}', 'Built-in {a} · Mine {b}'),
 'filmCellHint': ('두 번 탭하여 선택, 길게 눌러 편집', 'Double-tap to select, long-press to edit'),
 'newFilter': ('새 필터', 'New filter'), 'newFilterCell': ('+ 새 필터', '+ New filter'),
 'sceneStreet': ('거리', 'Street'), 'sceneLandscape': ('풍경', 'Landscape'), 'sceneFood': ('음식', 'Food'),
 'scenePeople': ('사람', 'People'), 'sceneMine': ('내 사진', 'My photo'),
 'sampleLabel': ('샘플', 'Sample'),
 'sceneSem': ('샘플 장면 {name}', 'Sample scene {name}'),
 'sceneHint': ('썸네일을 좌우로 밀어도 장면이 바뀌어요', 'Swipe the thumbnails to change scene'),
 # 필름 이름·설명
 'film_std': ('스탠다드', 'Standard'), 'film_std_d': ('보정 없는 기본', 'Untouched baseline'),
 'film_chrome': ('크롬', 'Chrome'), 'film_chrome_d': ('차분한 채도, 단단한 섀도의 다큐 톤', 'Muted color, firm shadows, documentary tone'),
 'film_vivid': ('비비드', 'Vivid'), 'film_vivid_d': ('진한 채도와 깊은 대비의 풍경용', 'Rich color and deep contrast for landscapes'),
 'film_neg': ('네거', 'Nega'), 'film_neg_d': ('청록 섀도·따뜻한 하이라이트의 네거티브 필름 톤', 'Teal shadows, warm highlights, negative-film tone'),
 'film_cine': ('시네', 'Cine'), 'film_cine_d': ('낮은 대비·낮은 채도의 영화 톤', 'Low contrast, low saturation movie tone'),
 'film_mono': ('모노', 'Mono'), 'film_mono_d': ('고운 입자의 섬세한 흑백', 'Delicate fine-grain black & white'),
 'film_positive': ('포지티브', 'Positive'), 'film_positive_d': ('선명하고 따뜻한 슬라이드 필름 느낌', 'Crisp, warm slide-film look'),
 'film_negative': ('네거티브', 'Negative'), 'film_negative_d': ('부드러운 대비, 물빠진 컬러', 'Soft contrast, faded color'),
 'film_hardmono': ('하드 모노', 'Hard Mono'), 'film_hardmono_d': ('강한 대비·거친 입자의 스트리트 흑백', 'Hard contrast, gritty street black & white'),
 # 편집기
 'tabBasic': ('기본', 'Basic'), 'tabTone': ('톤', 'Tone'), 'tabTexture': ('질감', 'Texture'),
 'tabMono': ('흑백', 'B&W'), 'tabColor': ('컬러', 'Color'),
 'tabSem': ('{name} 탭', '{name} tab'),
 'sampleImage': ('샘플 이미지', 'Sample image'), 'recentPhoto': ('최근 사진', 'Recent photo'), 'pickedPhoto': ('선택한 사진', 'Picked photo'),
 'resetAllTitle': ('모두 초기화', 'Reset all'), 'resetAllBody': ('"{name}" 시작값으로 되돌릴까요?', 'Go back to the "{name}" starting values?'),
 'savedNamed': ('"{name}" 저장됨', '"{name}" saved'),
 'deleteFilterTitle': ('필터 삭제', 'Delete filter'), 'deleteFilterBody': ('"{name}" 필터를 삭제할까요?', 'Delete the "{name}" filter?'),
 'leaveTitle': ('저장하지 않고 나갈까요?', 'Leave without saving?'), 'leaveBody': ('바꾼 값은 사라져요.', 'Your changes will be lost.'), 'leave': ('나가기', 'Leave'),
 'preview': ('미리보기', 'Preview'), 'holdToCompare': ('길게 눌러 원본 비교', 'Hold to compare original'),
 'changePhoto': ('사진 바꾸기', 'Change photo'), 'original': ('원본', 'Original'),
 'name': ('이름', 'Name'), 'startFrom': ('시작점', 'Start from'),
 'exposure': ('노출', 'Exposure'), 'contrast': ('대비', 'Contrast'), 'saturation': ('채도', 'Saturation'),
 'warmth': ('색온도', 'Warmth'), 'tint': ('틴트', 'Tint'), 'highlights': ('하이라이트', 'Highlights'),
 'shadows': ('섀도', 'Shadows'), 'fade': ('페이드', 'Fade'), 'clarity': ('클래리티', 'Clarity'),
 'grainAmount': ('그레인 양', 'Grain'), 'grainSize': ('입자 크기', 'Grain size'), 'vignette': ('비네팅', 'Vignette'),
 'mono': ('흑백', 'Black & white'), 'colorFilter': ('컬러 필터', 'Color filter'), 'colorFilterSem': ('컬러 필터 {name}', 'Color filter {name}'),
 'monoNone': ('없음', 'None'), 'monoYellow': ('옐로', 'Yellow'), 'monoRed': ('레드', 'Red'), 'monoGreen': ('그린', 'Green'),
 'shadowHue': ('섀도 색상', 'Shadow hue'), 'shadowAmount': ('섀도 색 양', 'Shadow tint'),
 'highlightHue': ('하이라이트 색상', 'Highlight hue'), 'highlightAmount': ('하이라이트 색 양', 'Highlight tint'),
 'plus': ('플러스', 'plus'), 'minus': ('마이너스', 'minus'),
 # 갤러리
 'deletePhotoTitle': ('사진 지우기', 'Delete photo'),
 'deletePhotoBody': ("이 사진을 앱 목록에서 지울까요? 갤러리의 '{album}' 앨범에는 남아 있어요.", "Remove this photo from the app? It stays in the '{album}' album in your gallery."),
 'deletePhotoOk': ('지우기', 'Remove'),
 'noPhotosYet': ('아직 찍은 사진이 없어요', 'No photos yet'), 'goShoot': ('촬영하러 가기', 'Go take one'),
 'deleteFromApp': ('앱에서 삭제', 'Remove from app'),
 'shareText': ('{app} · {mm}mm {alias} · {film}', '{app} · {mm}mm {alias} · {film}'),
 # 설정
 'secLens': ('렌즈 보정', 'Lens calibration'), 'manualCal': ('수동 보정 사용', 'Use manual calibration'),
 'manualCalSub': ('기기 표·자동 감지 대신 아래 값을 1배 화각으로 써요', 'Use the value below as the 1× focal length instead of the table or auto-detection'),
 'baseFocal': ('기본 렌즈 환산 화각', 'Main lens equivalent'),
 'secAssist': ('촬영 보조', 'Shooting aids'), 'thirdsGrid': ('3분할 그리드', 'Rule-of-thirds grid'),
 'frameCorners': ('프레임 라인 코너', 'Frame-line corners'), 'frameCornersSub': ('뷰파인더 네 모서리 표시', 'Show the four viewfinder corners'),
 'volumeShutter': ('볼륨 키로 촬영', 'Volume-key shutter'), 'volumeShutterSub': ('볼륨 업·다운 = 셔터', 'Volume up/down takes a photo'),
 'secFeedback': ('피드백', 'Feedback'), 'haptics': ('햅틱', 'Haptics'), 'hapticsSub': ('다이얼·셔터 진동', 'Dial and shutter vibration'),
 'shutterSound': ('셔터음', 'Shutter sound'),
 'shutterSoundSub': ('부드러운 기계식 셔터음 · 국내 촬영음 권고에 따라 끌 수 없어요', 'Soft mechanical click · always on (Korean camera-sound guideline)'),
 'alwaysOn': ('항상 켬', 'Always on'),
 'secSave': ('저장', 'Saving'), 'resolution': ('저장 해상도', 'Resolution'), 'resolutionSub': ('원본은 현상에 몇 초 더 걸려요', 'Full size takes a few more seconds to develop'),
 'resOriginal': ('원본', 'Full size'), 'resLongEdge': ('긴 변 {n}', 'Long edge {n}'), 'jpegQuality': ('JPEG 품질', 'JPEG quality'),
 'secInfo': ('정보', 'About'),
 'focalGuide': ('각 화각마다 "그 화각 이하에서 가장 긴 렌즈"를 고르고 나머지는 줌으로 맞춰요. 폰이 초광각 전환을 허용하지 않으면 24·28mm는 기본 화각까지만 넓어지고, 최대 줌을 넘으면 저장할 때 가운데를 잘라내요(주황 프레임). 사진에는 화각·렌즈·필름 정보가 EXIF로 함께 저장돼요.',
                'For each focal length the app picks the longest lens at or below it and zooms the rest. If the phone won\'t switch to the ultra-wide, 24/28mm stop at the main lens; beyond max zoom the center is cropped when saving (orange frame). Focal length, lens and film are written to EXIF.'),
 'licenses': ('오픈소스 라이선스', 'Open-source licenses'),
 'licensesSub': ('서체 IBM Plex (SIL OFL 1.1), 샘플 사진 (CC0) 포함', 'Includes IBM Plex fonts (SIL OFL 1.1) and sample photos (CC0)'),
 'deviceLens': ('기기 렌즈 정보', 'Device lenses'), 'detecting': ('감지 중…', 'Detecting…'),
 'model': ('기종', 'Model'), 'modelCode': ('모델 코드', 'Model code'), 'calSource': ('보정 출처', 'Source'), 'eq1x': ('1배 환산', '1× equiv.'),
 'lenses': ('렌즈', 'Lenses'), 'lensPerFocal': ('화각별 사용 렌즈', 'Lens per focal length'),
 'rawDetect': ('자동 감지 원본값', 'Raw auto-detection'), 'cameraCount': ('카메라 {n}개', '{n} cameras'),
 'rawLogical': ('논리 멀티', 'logical multi'), 'rawSensor': ('센서 {v}mm', 'sensor {v}mm'),
 'rawHfov': ('가로화각 {v}°', 'HFOV {v}°'), 'rawEq': ('환산 {v}mm', 'equiv. {v}mm'),
 'rawZoom': ('줌 {v}', 'zoom {v}'), 'rawPhysical': ('물리', 'physical'),
 'unknownModel': ('알 수 없음', 'Unknown'),
}
NUM = {'n', 'a', 'b'}
def entry(v):
    return v
ko = {'@@locale': 'ko'}; en = {'@@locale': 'en'}
for k, (kv, ev) in S.items():
    ko[k] = kv; en[k] = ev
    ph = sorted(set(re.findall(r'\{(\w+)\}', kv)))
    if ph:
        ko['@' + k] = {'placeholders': {p: {'type': 'int' if p in NUM else 'String'} for p in ph}}
json.dump(ko, open('lib/l10n/app_ko.arb', 'w'), ensure_ascii=False, indent=2)
json.dump(en, open('lib/l10n/app_en.arb', 'w'), ensure_ascii=False, indent=2)
print(len(S), 'keys')

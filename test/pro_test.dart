import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/film_params.dart';
import 'package:focal_cam/core/presets.dart';
import 'package:focal_cam/core/pro.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:focal_cam/data/pro_service.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 테스트용 가짜 스토어.
class FakeStore implements ProStore {
  bool available = true;
  bool hasProduct = true;

  /// null 이면 queryPastPurchases 미지원(iOS 흉내) → restorePurchases 경로.
  List<PurchaseDetails>? past = [];
  List<PurchaseDetails> restoreEmits = [];
  final ctrl = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <PurchaseDetails>[];
  int buyCalls = 0;
  bool buyResult = true;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => ctrl.stream;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: hasProduct ? [product] : const [],
        notFoundIDs: hasProduct ? const [] : ids.toList(),
      );
  @override
  Future<bool> buyNonConsumable(ProductDetails product) async {
    buyCalls++;
    return buyResult;
  }

  @override
  Future<void> restorePurchases() async {
    ctrl.add(restoreEmits);
    await Future<void>.delayed(Duration.zero);
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase);
  @override
  Future<List<PurchaseDetails>?> queryPastPurchases() async => past;

  static final product = ProductDetails(
    id: kProProductId,
    title: 'Prime Lens Pro',
    description: 'All lenses and films',
    price: '₩3,900',
    rawPrice: 3900,
    currencyCode: 'KRW',
  );
}

PurchaseDetails purchase(
  PurchaseStatus status, {
  String id = kProProductId,
  bool pending = false,
}) => PurchaseDetails(
  productID: id,
  verificationData: PurchaseVerificationData(
    localVerificationData: 'l',
    serverVerificationData: 's',
    source: 'test',
  ),
  transactionDate: '0',
  status: status,
  purchaseID: 'p1',
)..pendingCompletePurchase = pending;

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  group('ProGate (무료 범위)', () {
    test('무료는 35mm 하나, 나머지 화각은 잠김', () {
      for (final mm in [24, 28, 50, 75]) {
        expect(ProGate.focalLocked(mm, pro: false), isTrue, reason: '$mm');
        expect(ProGate.focalLocked(mm, pro: true), isFalse);
      }
      expect(ProGate.focalLocked(35, pro: false), isFalse);
    });

    test('무료 필름 = 스탠다드 + 3종, Pro 필름 5종, 내 필터는 Pro', () {
      final free = [
        for (final p in kBuiltInPresets)
          if (!ProGate.filmLocked(p, pro: false)) p.id,
      ];
      expect(free, ['std', 'chrome', 'neg', 'mono']);
      expect(ProGate.proFilms.map((p) => p.id), [
        'vivid',
        'cine',
        'positive',
        'negative',
        'hardmono',
      ]);
      const mine = Preset(id: 'c1', name: 'x', params: FilmParams());
      expect(ProGate.filmLocked(mine, pro: false), isTrue);
      expect(ProGate.filmLocked(mine, pro: true), isFalse);
      for (final p in kBuiltInPresets) {
        expect(ProGate.filmLocked(p, pro: true), isFalse);
      }
      expect(ProGate.editorLocked(pro: false), isTrue);
      expect(ProGate.editorLocked(pro: true), isFalse);
    });

    test('상품 id 는 primelens_pro', () {
      expect(kProProductId, 'primelens_pro');
    });
  });

  group('ProService', () {
    test('스토어 없음 → unavailable, 앱은 무료로 계속 동작', () async {
      final s = ProService(prefs, allowDebugOverride: false);
      await s.init();
      expect(s.status, ProStatus.unavailable);
      expect(s.isPro, isFalse);
      expect(s.canBuy, isFalse);
      expect(await s.buy(), isFalse);
      expect(await s.restore(), RestoreResult.failed);
    });

    test('상품 정보 → ready, 가격은 스토어 문자열 그대로', () async {
      final st = FakeStore();
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      await s.init();
      expect(s.status, ProStatus.ready);
      expect(s.price, '₩3,900');
      expect(s.canBuy, isTrue);
    });

    test('구매 성공 → Pro 저장 + completePurchase(acknowledge) 호출', () async {
      final st = FakeStore();
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      await s.init();
      expect(await s.buy(), isTrue);
      expect(s.status, ProStatus.purchasing);
      final p = purchase(PurchaseStatus.purchased, pending: true);
      st.ctrl.add([p]);
      await pump();
      await pump();
      expect(s.isPro, isTrue);
      expect(prefs.getBool(ProService.kEntitledKey), isTrue);
      expect(st.completed, [p]);
      expect(s.verifiedAt, isNotNull);
      // 재시작: 저장값만으로 바로 Pro (오프라인 대비)
      final s2 = ProService(prefs, allowDebugOverride: false);
      expect(s2.isPro, isTrue);
    });

    test('대기(pending) → 잠김 유지, 이후 purchased 오면 열림', () async {
      final st = FakeStore();
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      await s.init();
      await s.buy();
      st.ctrl.add([purchase(PurchaseStatus.pending)]);
      await pump();
      expect(s.status, ProStatus.pending);
      expect(s.isPro, isFalse);
      st.ctrl.add([purchase(PurchaseStatus.purchased, pending: true)]);
      await pump();
      await pump();
      expect(s.isPro, isTrue);
    });

    test('취소 → ready 로 복귀, 오류 → error (재시도 가능)', () async {
      final st = FakeStore();
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      await s.init();
      await s.buy();
      st.ctrl.add([purchase(PurchaseStatus.canceled)]);
      await pump();
      expect(s.status, ProStatus.ready);
      await s.buy();
      st.ctrl.add([
        purchase(PurchaseStatus.error, pending: true)
          ..error = IAPError(source: 't', code: 'x', message: 'declined'),
      ]);
      await pump();
      await pump();
      expect(s.status, ProStatus.error);
      expect(s.lastError, 'declined');
      expect(s.canBuy, isTrue);
      expect(s.isPro, isFalse);
      expect(st.completed.length, 1); // iOS: 오류 트랜잭션도 마무리
    });

    test('buyNonConsumable 가 false → ready', () async {
      final st = FakeStore()..buyResult = false;
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      await s.init();
      expect(await s.buy(), isFalse);
      expect(s.status, ProStatus.ready);
    });

    test('시작 시 재확인 (Android): 과거 구매 있으면 열림 + 미확인 구매 acknowledge', () async {
      final p = purchase(PurchaseStatus.purchased, pending: true);
      final st = FakeStore()..past = [p];
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      await s.init();
      expect(s.isPro, isTrue);
      expect(st.completed, [p]);
    });

    test('시작 시 재확인 (Android): 환불 등으로 목록에 없으면 저장값 회수', () async {
      SharedPreferences.setMockInitialValues({ProService.kEntitledKey: true});
      prefs = await SharedPreferences.getInstance();
      final st = FakeStore()..past = [];
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      expect(s.isPro, isTrue); // 저장값으로 먼저 열림
      await s.init();
      expect(s.isPro, isFalse);
      expect(prefs.getBool(ProService.kEntitledKey), isFalse);
    });

    test('조회 실패(null)·오프라인이면 저장값 유지', () async {
      SharedPreferences.setMockInitialValues({ProService.kEntitledKey: true});
      prefs = await SharedPreferences.getInstance();
      final st = FakeStore()..available = false;
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      await s.init();
      expect(s.status, ProStatus.unavailable);
      expect(s.isPro, isTrue);
    });

    test('복원 (iOS 경로): restorePurchases → restored 로 열림', () async {
      final st = FakeStore()
        ..past = null
        ..restoreEmits = [];
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      await s.init();
      expect(s.isPro, isFalse);
      st.restoreEmits = [purchase(PurchaseStatus.restored, pending: true)];
      expect(await s.restore(), RestoreResult.restored);
      expect(s.isPro, isTrue);
      expect(st.completed.length, 1);
    });

    test('복원: 구매 내역 없음', () async {
      final st = FakeStore();
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      await s.init();
      expect(await s.restore(), RestoreResult.nothingFound);
      expect(s.isPro, isFalse);
    });

    test('다른 상품 구매는 Pro 를 열지 않지만 마무리는 한다', () async {
      final st = FakeStore();
      final s = ProService(prefs, store: st, allowDebugOverride: false);
      await s.init();
      st.ctrl.add([
        purchase(PurchaseStatus.purchased, id: 'other', pending: true),
      ]);
      await pump();
      expect(s.isPro, isFalse);
      expect(st.completed.length, 1);
    });

    test('디버그 강제 열기: 디버그에서만, 릴리스(allow=false)에서는 무시', () async {
      final rel = ProService(prefs, allowDebugOverride: false);
      await rel.setDebugUnlock(true);
      expect(rel.isPro, isFalse);
      final dbg = ProService(prefs, allowDebugOverride: true);
      await dbg.setDebugUnlock(true);
      expect(dbg.isPro, isTrue);
      expect(dbg.owned, isFalse);
      // 저장된 디버그 값이 있어도 릴리스 빌드에서는 무시
      expect(ProService(prefs, allowDebugOverride: false).isPro, isFalse);
    });
  });

  group('AppState × Pro', () {
    test('무료로 시작하면 잠긴 화각·필름 저장값은 35mm·스탠다드로', () async {
      SharedPreferences.setMockInitialValues({
        'focal': 50,
        'selected_preset': 'vivid',
      });
      final s = AppState(
        await SharedPreferences.getInstance(),
        allowDebugPro: false,
      );
      expect(s.focal, 35);
      expect(s.selectedId, 'std');
      expect(s.usablePresets.map((p) => p.id), [
        'std',
        'chrome',
        'neg',
        'mono',
      ]);
    });

    test('Pro 저장값이면 그대로, 디버그 해제 시 무료 범위로 되돌림', () async {
      SharedPreferences.setMockInitialValues({
        'focal': 75,
        'selected_preset': 'hardmono',
      });
      final s = AppState(
        await SharedPreferences.getInstance(),
        allowDebugPro: true,
      );
      expect(s.focal, 35); // 아직 무료
      await s.pro.setDebugUnlock(true);
      expect(s.isPro, isTrue);
      await s.setFocal(75);
      await s.select('hardmono');
      expect(s.focalLocked(75), isFalse);
      await s.pro.setDebugUnlock(false);
      expect(s.focal, 35);
      expect(s.selectedId, 'std');
    });
  });
}

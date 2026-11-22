// Pro 1회 구매 (in_app_purchase): 구매·복원·확인(acknowledge)·로컬 저장·시작 시 재확인.
//
// 흐름
// 1. 앱 시작: 저장된 권한(pro_entitled_v1)을 바로 반영 → 오프라인이어도 Pro 유지.
// 2. 스토어 연결되면 상품 정보(가격 문자열)를 읽고, 과거 구매를 다시 확인한다.
//    - Android: queryPastPurchases 결과가 '정상 응답'이면 그 목록이 진실(환불되면 잠김).
//    - iOS 등: restorePurchases → purchaseStream 으로 restored 가 오면 권한 부여(회수는 하지 않음).
// 3. purchaseStream: purchased/restored → 권한 저장. pendingCompletePurchase 면 completePurchase
//    (Android 는 이것이 acknowledge, 3일 안에 안 하면 자동 환불).
// 4. 스토어가 없거나 오류면 status=unavailable/error 로만 표시하고 앱은 그대로 동작한다.
//
// 서버 영수증 검증은 없다(클라이언트 전용). 출시 후 필요하면 verificationData 를 서버로 보내 확인.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/pro.dart';

/// 스토어 추상화 (실제: [IapProStore], 테스트: 가짜).
abstract class ProStore {
  Stream<List<PurchaseDetails>> get purchaseStream;
  Future<bool> isAvailable();
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids);
  Future<bool> buyNonConsumable(ProductDetails product);
  Future<void> restorePurchases();
  Future<void> completePurchase(PurchaseDetails purchase);

  /// 지금 소유한 구매 목록. 지원하지 않거나(iOS) 조회 실패면 null.
  Future<List<PurchaseDetails>?> queryPastPurchases();
}

/// 스토어가 없는 환경(테스트·데모·스크린샷). 항상 '사용 불가'.
class UnavailableProStore implements ProStore {
  const UnavailableProStore();
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => const Stream.empty();
  @override
  Future<bool> isAvailable() async => false;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: const [],
        notFoundIDs: ids.toList(),
      );
  @override
  Future<bool> buyNonConsumable(ProductDetails product) async => false;
  @override
  Future<void> restorePurchases() async {}
  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {}
  @override
  Future<List<PurchaseDetails>?> queryPastPurchases() async => null;
}

enum ProStatus {
  /// 아직 스토어 확인 전.
  idle,

  /// 상품·과거 구매 확인 중, 또는 복원 중.
  loading,

  /// 스토어 준비됨 (구매 가능).
  ready,

  /// 결제 화면 진행 중.
  purchasing,

  /// 결제 대기 (편의점 결제·가족 승인 등). 완료되면 스트림으로 들어온다.
  pending,

  /// 스토어 연결 불가 / 상품 없음.
  unavailable,

  /// 마지막 결제 시도가 실패.
  error,
}

enum RestoreResult { restored, nothingFound, failed }

class ProService extends ChangeNotifier {
  static const kEntitledKey = 'pro_entitled_v1';
  static const kVerifiedAtKey = 'pro_verified_at';
  static const kDebugUnlockKey = 'pro_debug_unlock';

  final SharedPreferences _prefs;
  final ProStore store;

  /// 디버그 빌드에서만 '테스트용 Pro 열기'를 허용. 릴리스 빌드에서는 항상 false.
  final bool allowDebugOverride;

  ProService(
    this._prefs, {
    this.store = const UnavailableProStore(),
    bool? allowDebugOverride,
  }) : allowDebugOverride = allowDebugOverride ?? kDebugMode {
    _owned = _prefs.getBool(kEntitledKey) ?? false;
    _debugUnlock = _prefs.getBool(kDebugUnlockKey) ?? false;
  }

  bool _owned = false;
  bool _debugUnlock = false;
  ProStatus status = ProStatus.idle;
  ProductDetails? product;
  String? lastError;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  bool _restoredThisRound = false;

  /// 실제 구매(스토어 확인 또는 저장값)로 열린 상태.
  bool get owned => _owned;

  /// 디버그 테스트용 강제 열기 (디버그 빌드에서만 의미 있음).
  bool get debugUnlock => allowDebugOverride && _debugUnlock;

  /// 앱이 쓰는 최종 판단.
  bool get isPro => _owned || debugUnlock;

  /// 스토어가 준 지역 가격 문자열 (예: '₩3,900', '$2.99'). 모르면 null.
  String? get price => product?.price;

  bool get canBuy =>
      !isPro &&
      product != null &&
      (status == ProStatus.ready || status == ProStatus.error);

  DateTime? get verifiedAt {
    final ms = _prefs.getInt(kVerifiedAtKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  void _set(ProStatus s, {String? error}) {
    status = s;
    lastError = error;
    notifyListeners();
  }

  Future<void> _setOwned(bool v, {bool verified = false}) async {
    final changed = v != _owned;
    _owned = v;
    await _prefs.setBool(kEntitledKey, v);
    if (verified) {
      await _prefs.setInt(
        kVerifiedAtKey,
        DateTime.now().millisecondsSinceEpoch,
      );
    }
    if (changed) notifyListeners();
  }

  /// 앱 시작 시 한 번. 실패해도 예외를 밖으로 던지지 않는다.
  Future<void> init() async {
    _sub ??= store.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) => _set(ProStatus.error, error: '$e'),
    );
    _set(ProStatus.loading);
    try {
      if (!await store.isAvailable()) {
        _set(ProStatus.unavailable);
        return;
      }
      final r = await store.queryProductDetails({kProProductId});
      product = r.productDetails
          .where((p) => p.id == kProProductId)
          .firstOrNull;
      await _verifyOwnership();
      _set(product == null ? ProStatus.unavailable : ProStatus.ready);
    } catch (e) {
      debugPrint('pro init failed: $e');
      _set(ProStatus.unavailable, error: '$e');
    }
  }

  /// 소유 여부 재확인. 확정 목록을 받을 수 있으면(Android) 그 결과로 저장값을 덮어쓴다.
  Future<RestoreResult> _verifyOwnership() async {
    final past = await store.queryPastPurchases();
    if (past != null) {
      final mine = past.where((p) => p.productID == kProProductId).toList();
      final has = mine.any(
        (p) =>
            p.status == PurchaseStatus.purchased ||
            p.status == PurchaseStatus.restored,
      );
      // 아직 확인(acknowledge) 안 된 구매가 남아 있으면 여기서 마무리.
      await _handle(past);
      await _setOwned(has, verified: true);
      return has ? RestoreResult.restored : RestoreResult.nothingFound;
    }
    _restoredThisRound = false;
    await store.restorePurchases();
    return _restoredThisRound || _owned
        ? RestoreResult.restored
        : RestoreResult.nothingFound;
  }

  /// 설정 > 구매 복원.
  Future<RestoreResult> restore() async {
    _set(ProStatus.loading);
    try {
      if (!await store.isAvailable()) {
        _set(ProStatus.unavailable);
        return RestoreResult.failed;
      }
      final r = await _verifyOwnership();
      _set(product == null ? ProStatus.unavailable : ProStatus.ready);
      return r;
    } catch (e) {
      _set(ProStatus.error, error: '$e');
      return RestoreResult.failed;
    }
  }

  /// 구매 시작. 결과는 purchaseStream 으로 들어온다.
  Future<bool> buy() async {
    final p = product;
    if (p == null || isPro) return false;
    _set(ProStatus.purchasing);
    try {
      final ok = await store.buyNonConsumable(p);
      if (!ok) _set(ProStatus.ready);
      return ok;
    } catch (e) {
      _set(ProStatus.error, error: '$e');
      return false;
    }
  }

  Future<void> setDebugUnlock(bool v) async {
    if (!allowDebugOverride) return;
    _debugUnlock = v;
    await _prefs.setBool(kDebugUnlockKey, v);
    notifyListeners();
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) => _handle(list);

  Future<void> _handle(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID == kProProductId) {
        switch (p.status) {
          case PurchaseStatus.pending:
            _set(ProStatus.pending);
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            _restoredThisRound = true;
            await _setOwned(true, verified: true);
            _set(product == null ? ProStatus.unavailable : ProStatus.ready);
          case PurchaseStatus.error:
            _set(ProStatus.error, error: p.error?.message ?? 'error');
          case PurchaseStatus.canceled:
            _set(product == null ? ProStatus.unavailable : ProStatus.ready);
        }
      }
      if (p.pendingCompletePurchase) {
        try {
          await store.completePurchase(p);
        } catch (e) {
          debugPrint('completePurchase failed: $e');
        }
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

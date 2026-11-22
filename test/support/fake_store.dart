// 테스트·스크린샷 공용 가짜 스토어 (in_app_purchase 없이 Pro 흐름 재현).
import 'dart:async';

import 'package:focal_cam/core/pro.dart';
import 'package:focal_cam/data/pro_service.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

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

  /// 스토어가 돌려줄 상품 (기본: KRW 3,900).
  ProductDetails productDetails = product;

  FakeStore({String? price, String currency = 'KRW', double? rawPrice}) {
    if (price != null) {
      productDetails = ProductDetails(
        id: kProProductId,
        title: 'Prime Lens Pro',
        description: 'All lenses and films',
        price: price,
        rawPrice: rawPrice ?? 0,
        currencyCode: currency,
      );
    }
  }

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => ctrl.stream;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: hasProduct ? [productDetails] : const [],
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

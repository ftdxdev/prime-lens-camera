# Google Play Console 설정 가이드 — Prime Lens Camera

> 대상: 대표님(계정 소유자). 작성 2026-11-22 15:10 KST, v0.5.0+6 기준.
> 규칙은 아래 **출처**(Play Console 고객센터·Android Developers, 2026-11-22에 확인)를 따랐습니다. Google이 자주 바꾸므로 진행할 때 각 링크를 한 번 더 확인하세요.
> 메뉴 이름은 Play Console 영문 화면 기준이고, 한국어 화면에서는 번역이 조금 다를 수 있습니다.
> **비밀번호·키 파일은 이 문서·저장소·채팅에 넣지 않습니다.** 서명 키 위치와 백업은 [`RELEASE.md`](RELEASE.md) 1장.

## 한눈에 보기

| 순서 | 할 일 | 누가 | 걸리는 시간 |
|---|---|---|---|
| 1 | 계정 유형 정하기 (개인 / 조직) | ⚠️ 대표님 | — |
| 2 | 개발자 계정 만들기 + $25 결제 + 본인 확인 | 대표님 | 수일 (조직은 D-U-N-S 최대 30일) |
| 3 | 결제 프로필·한국 판매자 정보 | 대표님 | 1일 |
| 4 | 앱 만들기 + 앱 콘텐츠(개인정보·데이터 보안·등급) | 대표님 + G | 1일 |
| 5 | 내부 테스트에 AAB 업로드 (Play 앱 서명 등록) | G가 파일 준비, 대표님 업로드 | 1시간 |
| 6 | 인앱 상품 `primelens_pro` 만들기 (₩3,900 / $2.99) | 대표님 | 30분 |
| 7 | 라이선스 테스터 추가 → 테스트 결제 | 대표님 | 30분 |
| 8 | (개인 계정만) 비공개 테스트 12명 × 14일 → 프로덕션 신청 | 대표님 + 테스터 | 14일 이상 |
| 9 | 프로덕션 출시 | 대표님 | 심사 수일 |

---

## 1. 계정 유형 정하기 ⚠️

| | 개인 (Personal) | 조직 (Organization) |
|---|---|---|
| 필요 서류 | 신분증 (+ 주소 증빙을 요구할 수 있음) | **D-U-N-S 번호** + 법인/사업자 등록 서류 + 대표(권한자) 신분증 + 회사 웹사이트 |
| 준비 기간 | 짧음 | D-U-N-S 발급 **최대 30일** (Dun & Bradstreet에서 무료, 유료 대행 업체 주의) |
| 출시 전 테스트 | 2023-11-13 이후 만든 개인 계정은 **비공개 테스트 12명 이상 × 14일 연속** 후에야 프로덕션 신청 가능 | 이 테스트 의무 **없음** |
| 스토어에 공개되는 정보 | 개발자 이름, 이메일 등 (한국 판매 시 전화번호) | 법인명, D-U-N-S, 주소, 이메일, 전화번호 |
| 한국 유료 판매 | 개인도 판매 가능. 다만 국내 법상 통신판매업 신고·사업자등록이 필요한지 세무사 확인 권장 | 사업자등록번호 + **통신판매업 신고번호** + 신고 기관명을 Play Console에 입력해야 함 |
| 앱 소유권 | 대표님 개인 소유 → 나중에 회사로 옮기려면 앱 이전 절차 필요 | 처음부터 회사 소유 |

**추천**: AI App Company가 사업자등록이 되어 있으면 **조직 계정**. 12명×14일 테스트가 없어 출시가 빠르고, 매출·세금(부가세)이 회사로 정리됩니다. D-U-N-S가 없으면 지금 바로 신청해 두세요(무료). 개인으로 먼저 시작하면 테스터 12명을 14일 동안 붙잡아 두는 것이 가장 큰 일입니다.

## 2. 개발자 계정 만들기

1. https://play.google.com/console/signup 에 회사용 Google 계정으로 로그인 (개인 Gmail과 분리 권장).
2. 계정 유형 선택 → 개발자 이름 `AI App Company`(스토어에 표시, 나중에 바꿀 수 있음).
3. 연락처 이메일·전화, 개발자(공개) 이메일·전화 입력 → **각각 일회용 비밀번호로 인증**. 이 연락처는 계정이 있는 동안 계속 살아 있어야 합니다.
   - 공개(개발자) 이메일: **`ftdxdev@gmail.com`** (대표님 결정 2026-11-22, 개인정보처리방침·등록정보의 문의 이메일과 같음).
4. 등록비 **US$25 1회**(환불 불가) 신용·체크카드 결제 (선불카드 불가).
5. **본인 확인**: 결제 프로필의 이름·주소와 **서류가 정확히 일치**해야 합니다. 조직은 등록 서류 + 권한자 신분증. 흑백·복사본·만료 신분증은 거절됩니다.
6. (새 개인 계정) **실제 안드로이드 기기 확인**: Android 10 이상, 루팅 안 된 폰에 Play Console 앱을 설치하고 Console의 QR 코드 과제에서 '확인'을 눌러야 끝납니다.

## 3. 결제 프로필·한국 판매자 정보 (인앱 상품 판매 전에 필수)

1. **Setup → Payments profile**: 결제 프로필을 만들거나 연결 (법인명·주소·담당자·고객 지원 이메일·카드 명세서 표시 이름).
2. **판매자 계정(merchant)** 설정을 끝내야 인앱 상품 가격을 저장할 수 있습니다.
3. **한국 개발자 추가 정보** (Account details → 업체 문의 연락처 세부정보):
   - 개인: 문의 전화번호
   - 업체: 연락처 주소 + 문의 전화번호 + **사업자 등록 번호 + 통신판매 신고 번호 + 신고 기관(시/군/구청)**
   - 한국 사용자에게만 앱 설명 아래에 표시됩니다.
4. **부가세(VAT)**: 한국 Play 가격은 **부가세 포함** 가격입니다. **한국에 있는 개발자는 한국 고객 판매분 부가세를 직접 신고·납부**해야 합니다(Google이 대신 내 주지 않음). 사업자등록번호를 결제 프로필 'South Korea tax info'에 넣지 않으면 Google이 수수료에 10% 부가세를 따로 붙입니다. → 세무사와 확인.
5. **수수료** 참고: 지금 한국은 기존 체계(연 매출 첫 $1M까지 15%). 한국은 **2026-12-31**부터 새 체계로 바뀝니다 — 새로 설치한 사용자의 일회성 구매는 첫 $1M까지 10% + Google Play 결제 수수료(출시된 지역 기준 5%).

## 4. 앱 만들기 + 앱 콘텐츠

1. **Home → Create app**
   - 앱 이름: `Prime Lens Camera`
   - 기본 언어: 한국어 (ko-KR)
   - 앱 / 게임: **앱**
   - 무료 / 유료: **무료** (Pro는 인앱 상품. 한 번 무료로 출시하면 유료 앱으로 바꿀 수 없음)
   - 선언(개발자 프로그램 정책, 미국 수출 법규) 체크
2. 패키지 이름은 첫 AAB를 올릴 때 `com.aac.primelens`로 고정됩니다(나중에 못 바꿈).
3. **Policy → App content** — 저장소 문서를 그대로 옮겨 적으면 됩니다.

| 항목 | 답 | 근거 문서 |
|---|---|---|
| 개인정보처리방침 | **https://primelens-legal.vercel.app/privacy** 입력 (영문: https://primelens-legal.vercel.app/privacy/en). 문의 `ftdxdev@gmail.com` | `store/privacy-policy.md` → `legal-site/` (`RELEASE.md` 1-1장) |
| 앱 액세스 | 로그인 없음 → 모든 기능 제한 없이 이용 가능 (Pro 기능 심사용 안내: "Pro는 인앱 구매. 무료 기능만으로 앱 동작 확인 가능") | — |
| 광고 | 광고 없음 | — |
| 콘텐츠 등급 | IARC 설문 → 전체이용가 / Everyone 예상 | `store/content-rating.md` |
| 타깃 연령 | 13세 이상 (아동 대상 아님) | `store/content-rating.md` |
| 데이터 보안 | 수집·공유 없음 ('No') | `store/data-safety.md` |
| 정부 앱 / 금융 기능 / 건강 / 뉴스 | 모두 아님 | — |

4. **Grow → Store presence → Main store listing**
   - 한국어: `store/listing-ko.md` / 영어(en-US) 번역 추가: `store/listing-en.md`
   - 앱 아이콘 512×512 32비트 PNG: `store/graphics/icon-512.png` (`design/brand/app-icon.png`에서 생성, `tool/build_store_graphics.py`)
   - 그래픽 이미지 1024×500 (알파 없음): `store/graphics/feature-graphic-1024x500.png`
   - 휴대전화 스크린샷 2~8장: `store/graphics/screenshots/` (1080×2160, 위젯 테스트 렌더를 Play 2:1에 맞춤). **실기기 캡처로 바꾸는 것을 권장**
   - 카테고리: 사진 (Photography), 이메일: 공개 개발자 이메일

## 5. 내부 테스트에 AAB 올리기 + Play 앱 서명

1. G가 업로드 키로 서명한 AAB를 만듭니다:
   `build/app/outputs/bundle/release/app-release.aab` (v0.5.0, versionCode 6)
   - 서명 확인 결과와 업로드 인증서 지문은 `RELEASE.md` 1장.
2. **Test and release → Testing → Internal testing → Create new release**
3. **Play 앱 서명(Play App Signing)**: 새 앱은 필수입니다. 처음 화면에서 기본값(**Google이 앱 서명 키를 만들고 관리**)을 고르세요. 그러면 첫 AAB에 서명한 키가 **업로드 키로 자동 등록**됩니다 — 따로 인증서를 올릴 필요가 없습니다.
   - 업로드 후 **Test and release → Setup → App signing**에서 '업로드 키 인증서' SHA-256이 아래와 같은지 확인:
     `99:AB:08:6B:92:6B:E5:46:A8:87:60:DA:C5:63:35:35:24:B9:58:11:11:1C:6A:4D:61:05:93:8D:42:C5:73:64`
   - `upload_certificate.pem`(`/home/box/keys/primelens/`)은 나중에 **업로드 키 재설정**이나 CI 설정 때 씁니다.
   - 같은 화면의 **앱 서명 키** 인증서는 Google 것이므로, Play에서 받은 앱의 서명은 사이드로드 APK(`dist/`, 업로드 키 서명)와 다릅니다. 둘을 같은 폰에 덮어 설치할 수 없습니다 — 테스트 전에 사이드로드 버전을 지우세요.
4. 출시 노트: `CHANGELOG.md`의 0.5.0 요약. 저장 → 검토 → **내부 테스트로 출시**.
5. **Testers** 탭에서 이메일 목록(최대 100명) 만들기 → 참여 링크(opt-in URL)를 테스터에게 보내고, 각자 링크에서 '테스터 되기'를 누른 뒤 Play 스토어에서 설치.

## 6. 인앱 상품 `primelens_pro` 만들기

> Play는 2025년부터 '인앱 상품'을 **일회성 제품(One-time products)** 으로 바꿨습니다: 제품 → 구매 옵션 → (선택) 할인 혜택의 3단 구조. 결제 권한(`BILLING`)이 든 AAB가 한 번 올라가 있어야 메뉴가 열립니다(5단계 먼저).

1. **Monetize with Play → Products → One-time products → Create one-time product**
2. 제품 정보:

| 항목 | 값 |
|---|---|
| Product ID | `primelens_pro` (코드 `lib/core/pro.dart`의 `kProProductId`와 똑같이. **나중에 못 바꾸고, 지워도 같은 ID를 다시 못 씀**) |
| Name | Prime Lens Pro |
| Description (ko) | 24·28·50·75mm 렌즈, 필름 9종 전부, 필터 편집기. 1회 구매. |
| Description (en) | 24/28/50/75mm lenses, all 9 films and the filter editor. One-time purchase. |
| Tax, compliance | 디지털 콘텐츠(앱 기능 잠금 해제) |

3. **Next → Purchase option**
   - Purchase option ID: `lifetime` (예시. 영문 소문자·숫자로 짧게)
   - Purchase type: **Buy** (Rent 아님)
   - 고급 옵션의 '수량 여러 개 허용'은 **끔** (한 번만 사는 상품)
4. **가격**: 기준 국가 대한민국 **₩3,900**, 미국 **$2.99**. 나머지 국가는 Play 자동 환산을 확인하고 끝자리만 다듬기. 한국 가격은 부가세 포함.
5. **Activate**.

'비소모성'은 Play 화면에 따로 고르는 칸이 없습니다 — **앱이 구매를 소비(consume)하지 않고 확인(acknowledge)만 하므로** 비소모성으로 동작합니다(이미 그렇게 구현됨). 3일 안에 확인되지 않은 구매는 Google이 자동 환불하므로, 테스트에서 '구매 → 앱 재시작 → Pro 유지'를 꼭 봅니다.

## 7. 라이선스 테스터 (실제 청구 없이 결제 시험)

1. **Settings(⚙ 계정 관리) → License testing** → 이메일 목록에 테스터 Gmail 추가 → 저장.
   - 5단계 내부 테스트 테스터와 **같은 이메일**이어야 하고, 테스터 폰의 Play 스토어 기본 계정이 그 Gmail이어야 합니다.
2. 테스터 폰에서 내부 테스트 버전 설치 → 잠긴 50mm 누르기 → Pro 시트 → 구매. 결제 화면에 **테스트 결제 수단**(항상 승인 / 항상 거절 / 지연)이 보이면 정상.
3. 확인 목록 (`RELEASE.md` 5장과 같음): 즉시 열림 → 앱 재시작 후 유지 → 다른 기기에서 '구매 복원' → Play Console에서 환불하면 다음 실행 때 잠김.

## 8. (개인 계정만) 비공개 테스트 12명 × 14일 → 프로덕션 신청

1. 앱 설정(4단계)을 끝내면 **Closed testing** 트랙을 만들 수 있습니다. 같은 AAB를 비공개 테스트로 출시.
2. 테스터 **12명 이상**이 참여(opt-in)한 상태로 **14일 연속** 유지. 중간에 나갔다 다시 들어오면 그 사람의 14일은 처음부터 다시 셉니다.
3. 14일이 지나면 **Dashboard → Apply for production**: 테스트를 어떻게 했는지, 받은 피드백, 출시 준비 상태 질문에 답합니다. 실제로 테스터가 앱을 써야 통과가 쉽습니다(피드백 기록 남기기).
4. 조직 계정은 이 단계 없이 바로 프로덕션 출시 가능.

## 9. 프로덕션 출시 전 마지막 확인

- [ ] 대상 API: 2026-08-31부터 새 앱은 **Android 16 (API 36) 이상**을 대상으로 해야 함 → 현재 빌드 `targetSdkVersion 36` ✅
- [x] 문의 이메일(`ftdxdev@gmail.com`)·개인정보처리방침 URL(https://primelens-legal.vercel.app/privacy) 채움
- [ ] 업로드 키 백업 완료 (⚠️ 대표님, `RELEASE.md` 1장)
- [ ] 실기기 점검 (`RELEASE.md` 5장, 한국 셔터음 포함)
- [ ] 국가/지역: 처음엔 대한민국 + 미국 등 소수로 시작해도 됨 (Test and release → Production → Countries/regions)
- [ ] 참고: Android **개발자 인증** — 2026-09-30부터 일부 국가(브라질·인도네시아·싱가포르·태국)에서, 2027년부터 전 세계적으로 Play 밖 설치 앱도 등록된 개발자 앱이어야 합니다. Play 본인 확인을 마친 개발자는 대부분 자동으로 인증되지만, `dist/` APK를 Play 밖에서 나눠 줄 계획이면 Console에서 앱 등록 상태를 확인하세요.

## 출처 (2026-11-22 확인)

1. Play Console 고객센터 — 신규 개인 개발자 계정의 앱 테스트 요건 (12명·14일 연속): https://support.google.com/googleplay/android-developer/answer/14151465
2. Play Console 고객센터 — 개발자 계정 생성에 필요한 정보 (D-U-N-S, 연락처 인증): https://support.google.com/googleplay/android-developer/answer/13628312
3. Android Developer Console 고객센터 — 계정 시작하기 (등록비 US$25, 계정 유형): https://support.google.com/android-developer-console/answer/16604405
4. Play Console 고객센터 — 개발자 본인 확인 서류 (서류·결제 프로필 일치): https://support.google.com/googleplay/android-developer/answer/15633622
5. Play Console 고객센터 — 신규 계정의 기기 확인 요건: https://support.google.com/googleplay/android-developer/answer/14316361
6. Play Console 고객센터 — 한국 앱 개발자가 제공해야 하는 추가 연락처 정보 (사업자·통신판매 신고 번호): https://support.google.com/googleplay/android-developer/answer/3255733?hl=ko
7. Play Console 고객센터 — 세율 및 부가가치세(VAT), 한국 개발자 항목: https://support.google.com/googleplay/android-developer/answer/138000
8. Play Console 고객센터 — Google Play의 낮아진 서비스 수수료 (2026-03-04 발표, 한국 2026-12-31 적용): https://support.google.com/googleplay/android-developer/answer/16954621
9. Android Developers — 앱 서명 / Play 앱 서명 (새 앱 필수, 업로드 키): https://developer.android.com/studio/publish/app-signing
10. Play Console 고객센터 — 일회성 제품 개요 (제품·구매 옵션·혜택, 만들기 순서): https://support.google.com/googleplay/android-developer/answer/16430488
11. Play Console 고객센터 — 제품 유형 (소모성/비소모성): https://support.google.com/googleplay/android-developer/answer/16431770
12. Play Console 고객센터 — 라이선스 테스트로 인앱 결제 테스트: https://support.google.com/googleplay/android-developer/answer/6062777
13. Android Developers — Google Play 결제 라이브러리 통합 테스트: https://developer.android.com/google/play/billing/test
14. Play Console 고객센터 — 공개·비공개·내부 테스트 설정: https://support.google.com/googleplay/android-developer/answer/9845334
15. Play Console 고객센터 — 대상 API 수준 요건 (2026-08-31부터 API 36): https://support.google.com/googleplay/android-developer/answer/11926878
16. Android Developers Blog — Android 개발자 인증 2027 확대: https://developer.android.com/blog/posts/android-developer-verification-2027

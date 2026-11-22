# Google Play — Data safety form answers (데이터 보안 양식)

> Play Console > 앱 콘텐츠 > 데이터 보안. 근거는 코드 기준(v0.5.0): 네트워크 통신은 Google Play 결제 라이브러리뿐이고, 앱이 직접 기기 밖으로 보내는 데이터는 없습니다.
> 출시 전에 SDK를 추가하면(분석·광고·크래시 리포트 등) 이 답을 다시 검토해야 합니다.

## 1. Data collection and security / 데이터 수집 및 보안

| 질문 | 답 | 근거 |
|---|---|---|
| Does your app collect or share any of the required user data types? / 앱이 필수 사용자 데이터 유형을 수집하거나 공유하나요? | **No / 아니요** | 계정·분석·광고 SDK 없음. 사진·설정은 기기 안에만 저장. 운영 서버 없음. |
| Is all of the user data collected by your app encrypted in transit? | 해당 없음 (수집 없음) | 'No'를 고르면 이 질문은 나오지 않음 |
| Do you provide a way for users to request that their data is deleted? | 해당 없음 (수집 없음) | |

### 왜 'No'인가 (검토용 메모)
- **사진·동영상**: 사진은 기기 안(앱 폴더, 갤러리 앨범)에만 저장되고 전송되지 않습니다. Google 정의상 '기기 안에서만 처리'되는 데이터는 수집이 아닙니다.
- **앱 활동·설정**: shared_preferences(기기 내부)에만 저장.
- **구매 내역**: 결제는 Google Play 결제 라이브러리가 처리하고, 앱은 구매 완료 여부를 기기 안에만 저장합니다. 운영자 서버로 영수증을 보내지 않습니다(서버 검증 없음). Google Play 결제 자체가 처리하는 데이터는 개발자 신고 대상이 아닙니다.
- **기기 정보**: 화각 보정을 위해 기기 모델명과 카메라 특성(Camera2)을 읽지만 기기 안에서만 쓰고 전송하지 않습니다.
- **국가 정보**(v0.5.0, 셔터음 지역 판단): SIM·통신망 국가 코드(`TelephonyManager.simCountryIso`/`networkCountryIso`, 권한 불필요), 시간대, 지역 설정. 기기 안에서 '한국인지'만 판단하고 저장·전송하지 않습니다. 위치 권한은 쓰지 않습니다.
- **공유**: 이용자가 직접 시스템 공유 화면으로 보내는 것은 앱의 '공유'(제3자 제공)에 해당하지 않습니다(사용자가 시작한 전송).

## 2. Security practices / 보안 관행
- Data encrypted in transit: 해당 없음
- Users can request data deletion: 해당 없음 (앱 삭제 시 기기 데이터 삭제)
- Committed to Play Families Policy: 아니요 (아동 대상 앱 아님)
- Independent security review: 아니요

## 3. 함께 확인할 항목
- 권한(v0.5.0 릴리스 APK `aapt2 dump badging` 기준): `CAMERA`, `WRITE_EXTERNAL_STORAGE`(Android 9 이하만), `READ_EXTERNAL_STORAGE`(사진 플러그인, 구형 Android 갤러리 접근), `com.android.vending.BILLING`·`INTERNET`·`ACCESS_NETWORK_STATE`(Google Play 결제 라이브러리가 추가 — 결제 통신 전용, 앱 자체 통신 없음). `RECORD_AUDIO`는 매니페스트에서 제거됨.
- 개인정보처리방침 URL: https://primelens-legal.vercel.app/privacy (영문 https://primelens-legal.vercel.app/privacy/en)
- App Store(iOS) '앱 개인정보 보호' 라벨: **Data Not Collected**(데이터를 수집하지 않음).

# 출시 절차 — Prime Lens Camera (Android 먼저)

> 작성: 2026-11-22 (KST), v0.5.0+6 기준. 업로드 키 생성 반영 15:10 KST. **비밀(키 파일·비밀번호)은 저장소·채팅에 절대 넣지 않습니다.**
> 표시: ⚠️ = CEO 결정·승인 필요.

## 0. 지금 상태
- `flutter build appbundle --release` / `flutter build apk --release --split-per-abi` 둘 다 빌드됩니다.
- **업로드 키 생성 완료** (CEO 승인 2026-11-22 14:56 KST). 이 박스에서 빌드하면 업로드 키로 서명됩니다.
- 서명 설정 파일을 못 찾으면 빌드 로그에 경고를 남기고 **디버그 키로 서명**합니다 — 그 AAB는 Play에 올릴 수 없습니다.
- Play Console 계정·앱 등록 절차: [`PLAY_CONSOLE_SETUP.md`](PLAY_CONSOLE_SETUP.md)

## 1. 업로드 키

### 위치 (경로만 적음 — 비밀번호는 이 문서·저장소·채팅 어디에도 없음)
| 파일 | 경로 | 권한 |
|---|---|---|
| 키 저장소 (PKCS12) | `/home/box/keys/primelens/upload-keystore.jks` | 600 |
| 비밀번호·별칭 | `/home/box/keys/primelens/key.properties` | 600 |
| 업로드 인증서 (공개, Play에 보여줘도 됨) | `/home/box/keys/primelens/upload_certificate.pem` | 644 |
| 폴더 | `/home/box/keys/primelens/` | 700 |

- 저장소 밖(`/home/box/keys`)이고 git에 올라가지 않습니다. `android/key.properties`는 위 파일을 가리키는 **심볼릭 링크**이고 `.gitignore`(`android/.gitignore`)에 있습니다.
- 키 정보: RSA 4096, 별칭 `upload`, 유효기간 10000일(2054-04-09까지), `CN=Prime Lens Camera, O=AI App Company, C=KR`. 비밀번호는 `openssl rand`로 만든 무작위 값.
- 업로드 인증서 지문:
  - SHA-256 `99:AB:08:6B:92:6B:E5:46:A8:87:60:DA:C5:63:35:35:24:B9:58:11:11:1C:6A:4D:61:05:93:8D:42:C5:73:64`
  - SHA-1 `A4:B1:35:69:87:E6:6A:02:01:AB:E4:84:24:4F:3C:99:50:12:07:E4`

### ⚠️ 백업은 대표님이 직접
이 박스 한 곳에만 있습니다. **대표님이 `/home/box/keys/primelens/` 폴더(키 저장소 + key.properties)를 회사 비밀 금고(1Password 등)와 오프라인 백업 한 곳에 옮겨 두세요.** 비밀번호는 `key.properties` 안에 있으니 파일째 옮기면 됩니다. Play App Signing을 쓰면 업로드 키를 잃어도 Play Console에서 '업로드 키 재설정'을 요청할 수 있지만, 처리될 때까지 업데이트를 못 올립니다.

### 빌드가 서명 설정을 찾는 순서 (`android/app/build.gradle.kts`)
1. 환경 변수 `PRIMELENS_KEY_PROPERTIES` (절대 경로) — 다른 컴퓨터·CI용
2. `android/key.properties` (이 박스는 위 파일로 가는 심볼릭 링크)
- `storeFile`, `storePassword`, `keyAlias`, `keyPassword` 네 값이 모두 있어야 업로드 키로 서명합니다.

다른 컴퓨터에서 빌드할 때: 백업한 폴더를 저장소 밖에 두고
```bash
export PRIMELENS_KEY_PROPERTIES=/안전한/경로/key.properties   # storeFile 은 절대 경로로 고쳐 둘 것
```

### 서명 확인
```bash
source /etc/profile.d/android.sh
BT=$(ls -d $ANDROID_HOME/build-tools/*/ | tail -1)
${BT}apksigner verify --print-certs dist/primelens-0.5.0-arm64.apk | grep -E "DN|SHA-256"
keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab | grep -E "Owner|SHA256"
```
`CN=Prime Lens Camera` + 위 SHA-256이면 정상, `CN=Android Debug`면 서명 설정을 못 찾은 것입니다.

- CI(`build/prime-lens-apk` 브랜치)를 쓸 경우: `.jks`와 비밀번호를 GitHub Secrets에 넣고 워크플로에서 임시 `key.properties`를 만들어 `PRIMELENS_KEY_PROPERTIES`로 넘깁니다. ⚠️ 키를 CI에 넣을지는 대표님 결정.

## 1-1. 개인정보처리방침 공개 URL (2026-11-22 공개)
| 언어 | URL |
|---|---|
| 한국어 (Play Console에 입력) | **https://primelens-legal.vercel.app/privacy** |
| English | https://primelens-legal.vercel.app/privacy/en |
| 안내 페이지 | https://primelens-legal.vercel.app/ |

- 호스팅: Vercel 팀 `ftdx`의 프로젝트 **`primelens-legal`** (정적 HTML 3장, 인증 보호 없음, 빌드 없음). 다른 Vercel 프로젝트와 무관.
- 원본은 `store/privacy-policy.md`. 고치면:
  1. `python3 tool/build_legal_site.py` → `legal-site/`(index.html, privacy.html, privacy/en.html, vercel.json) 다시 생성
  2. `legal-site/`를 `primelens-legal` 프로젝트에 production 으로 다시 배포 (Vercel 연결 또는 `vercel deploy --prod legal-site`)
  3. `curl -s -o /dev/null -w '%{http_code}' https://primelens-legal.vercel.app/privacy` 가 200인지, 이메일이 보이는지 확인
  4. 내용이 바뀌면 시행일도 바꿉니다.
- 주소가 `*.vercel.app`이라 회사 도메인이 생기면 그쪽으로 옮기고 Play Console URL도 바꾸면 됩니다.

## 2. Play Console 앱 만들기
1. 앱 만들기: 이름 `Prime Lens Camera`, 기본 언어 한국어, 앱(게임 아님), **무료**(유료 앱 아님 — 결제는 인앱 상품).
2. **Play App Signing** 사용(기본값). 첫 AAB 업로드 시 업로드 키가 등록됩니다.
3. 앱 콘텐츠:
   - 개인정보처리방침 URL ← **https://primelens-legal.vercel.app/privacy** (영문 https://primelens-legal.vercel.app/privacy/en). 문의 이메일 `ftdxdev@gmail.com`.
   - 데이터 보안 ← `store/data-safety.md`
   - 콘텐츠 등급 ← `store/content-rating.md`
   - 광고: 없음 / 타깃 연령: 13세 이상 권장(아동 대상 아님) / 뉴스 앱 아님 / 정부 앱 아님 / 금융 기능 없음
4. 스토어 등록정보 ← `store/listing-ko.md`, `store/listing-en.md`
   - 앱 아이콘 512×512 32비트 PNG: `store/graphics/icon-512.png` (`design/brand/app-icon.png`에서 생성, `tool/build_store_graphics.py`)
   - 그래픽 이미지 1024×500 (알파 없음): `store/graphics/feature-graphic-1024x500.png`
   - 휴대전화 스크린샷 2~8장: `store/graphics/screenshots/` (1080×2160). 위젯 테스트 렌더라 **실기기에서 다시 찍는 것을 권장**
5. 테스트 트랙:
   - 내부 테스트 트랙에 첫 AAB 업로드 (인앱 상품을 만들려면 결제 권한이 들어간 빌드가 한 번 올라가 있어야 함)
   - ⚠️ 2023-11-13 이후 만든 **개인** 개발자 계정이면 정식 출시 전에 **비공개 테스트 12명 이상 × 14일 연속**이 필수입니다.

## 3. 인앱 상품 `primelens_pro` (⚠️ 가격 확정)
Play Console > Play를 통해 수익 창출 > 제품 > **일회성 제품** > 일회성 제품 만들기 (자세한 순서: `PLAY_CONSOLE_SETUP.md` 6단계)
| 항목 | 값 |
|---|---|
| 제품 ID | `primelens_pro` (코드 `lib/core/pro.dart`의 `kProProductId`와 같아야 함, 나중에 못 바꿈) |
| 유형 | 일회성 제품, 구매 옵션 '구매(Buy)', 앱이 소비하지 않음 = 비소모성 — 구독 아님 |
| 이름 | Prime Lens Pro |
| 설명 (ko) | 24·28·50·75mm 렌즈, 필름 9종 전부, 필터 편집기. 1회 구매. |
| 설명 (en) | 24/28/50/75mm lenses, all 9 films and the filter editor. One-time purchase. |
| 기본 가격 | **₩3,900** (시장조사 권장 출시가) |
| 미국 가격 | **$2.99** (다른 국가는 Play 가격 템플릿 자동 환산 후 확인) |
| 상태 | 활성 |

- 테스트 결제: Play Console > 계정 관리 > Play 앱 설정 > 수익 창출 설정 > **라이선스 테스트**에 테스터 Gmail 추가 → 실제 청구 없이 구매·환불 시험.
- 앱은 구매 직후 `completePurchase`로 **확인(acknowledge)** 합니다. 3일 안에 확인되지 않은 구매는 Google이 자동 환불하므로, 테스트 때 '구매 → 앱 재시작 → Pro 유지'를 꼭 봅니다.
- 환불하면 다음 실행 때 `queryPastPurchases` 결과로 Pro가 잠깁니다(오프라인이면 마지막 상태 유지).

## 4. 빌드·업로드
```bash
source /etc/profile.d/android.sh
flutter test && flutter analyze
flutter build appbundle --release      # → build/app/outputs/bundle/release/app-release.aab
flutter build apk --release --split-per-abi   # 사이드로드 테스트용
```
- 버전: `pubspec.yaml`의 `version: x.y.z+N` — N(versionCode)은 업로드마다 1씩 올립니다.

## 5. 출시 직전 확인 (실기기)
- [ ] 갤럭시·픽셀 2~3대: 화각 실측, 렌즈 전환, 저장, 볼륨 키 셔터, 큰 사진(50MP 이상) 현상 시간·메모리
- [ ] 무료: 35mm·필름 4종만 열림, 잠긴 렌즈/필름/편집기 → Pro 시트
- [ ] 라이선스 테스터로 구매 → 즉시 열림 → 앱 재시작 후 유지 → 다른 기기에서 '구매 복원'
- [ ] 비행기 모드에서 실행 → 무료/구매 상태 그대로, Pro 시트는 '스토어 연결 불가' 안내
- [ ] 설정의 '[디버그] Pro 강제 열기'가 **릴리스 빌드에서 안 보이는지**
- [ ] 셔터음 (한국 SIM): 벨소리·진동·무음 모드 모두에서 소리 남, 소음계 앱으로 30cm에서 60~68 dBA 근처인지 확인 (국내 출시폰 + 해외폰 각 1대)
- [ ] 셔터음 (해외 SIM 또는 SIM 없이 해외 시간대): 무음·진동 모드에서 소리 안 남
- [ ] 설정 > 셔터음 문구가 지역에 맞게 바뀌는지 ('항상 켬' / '시스템 설정')

## 6. iOS (나중에)
- 맥 + Xcode + Apple Developer Program(연 $99) 필요. ⚠️
- App Store Connect > 앱 내 구입 > **비소모성** `primelens_pro`, 가격 등급 ₩3,900 / $2.99 근처.
- 유료 앱 계약(Paid Apps Agreement)·세금·은행 정보 완료해야 상품이 로드됩니다.
- 권한 문구는 `ios/Runner/{en,ko}.lproj/InfoPlist.strings`. 개인정보 매니페스트(PrivacyInfo.xcprivacy)는 아직 없음 — iOS 빌드 때 추가.

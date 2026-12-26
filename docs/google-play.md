# 구글플레이 출시 준비 (2026-12-26, 공식 문서 확인)

1차 목표: **비공개 테스트에 올릴 AAB**. 수치·규칙은 바꾸지 않는다.

## 1. 구글이 요구하는 것과 지금 상태

| 요구 | 상태 |
|---|---|
| 대상 API 36 이상 ([문서](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)) | Godot 4.7.2 템플릿 기본값이 36 |
| AAB 형식, 앱 서명 ([문서](https://support.google.com/googleplay/android-developer/answer/9859152?hl=en)) | 프리셋 있음. 업로드 키는 **아직 없음** |
| 패키지 이름 (올린 뒤 변경·재사용 불가) | `com.fourkings.pokerdefense` (개발자 결정 2026-12-26) |
| 앱 아이콘 512, 대표 이미지 1024×500 ([문서](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en)) | `art/store/` (`art/build_store_assets.py`로 다시 만듦) |
| 스크린샷 2~8장 (게임 추천 노출은 1080×1920 이상 3장) | 2장 있음. 전투 장면은 폰에서 찍는 것이 좋음 |
| 짧은 설명 80자, 자세한 설명 4000자 | 아래 3장 |
| 개인정보처리방침 주소, 데이터 보안 양식 ([문서](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)) | 초안은 아래 4장. 공개 주소와 문의 이메일 필요. 내부 테스트만 할 때는 양식 면제 |
| 콘텐츠 등급 설문 ([문서](https://support.google.com/googleplay/android-developer/answer/9859655?hl=en)) | 콘솔에서 작성. 포커 족보를 쓰지만 돈을 걸거나 상품을 받지 않는다고 사실대로 답함 |
| 2023-11-13 이후 만든 개인 계정: 테스터 12명, 14일 연속 비공개 테스트 ([문서](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)) | 개인 계정인지 확인 중. 개발자가 테스터 15명쯤 모을 수 있다고 함 |

개인 계정은 스토어에 **법적 이름과 국가, 개발자 이메일이 공개**되고, 수익을 내면 주소 전체도 공개된다 ([문서](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en)).

시험 빌드 결과(2026-12-26, 클라우드): AAB 54MB, 대상 API 36, 64비트 라이브러리 16KB 페이지 정렬 확인. 폰 실행은 아직 확인 못 함.
빌드 도구: JDK 17 이상(21로 확인), SDK `platform-tools`·`build-tools;36.1.0`·`platforms;android-36`.
명령: `godot --headless --path game --install-android-build-template --export-release Android build/android/poker-defense.aab`

## 2. 서명 키
- 업로드 키(`*.jks`, `*.keystore`)와 비밀번호는 저장소에 올리지 않는다 (`.gitignore`에 있음). 개발자가 따로 두 곳 이상에 보관한다.
- 키 만들기 (개발자 PC, JDK 17 필요): `keytool -genkeypair -v -keystore C:\gamedev\keys\pokerdefense-upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Four Kings"`
- 서명 없는 AAB를 받아 PC에서 서명하기: `jarsigner -keystore C:\gamedev\keys\pokerdefense-upload.jks poker-defense-unsigned.aab upload`
- 한 PC에서 빌드와 서명을 같이 할 때는 환경 변수 `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, `_PASSWORD`로 넘긴다.
- 올릴 때마다 `export_presets.cfg`의 `version/code`를 1씩 올린다.

## 3. 스토어 문구
- 이름: 포커 디펜스: 네 왕
- 짧은 설명: 패를 뽑아 병사를 소환하는 세로 도트 디펜스. 높은 패일수록 강한 병사가 나옵니다.
- 자세한 설명: `docs/release.md` 3장의 설명을 쓰되, 완주 확률과 한 판 시간은 출시 때 수치로 다시 확인한다.

## 4. 개인정보처리방침 초안
> '포커 디펜스: 네 왕'은 개인정보를 수집하거나 외부로 보내지 않습니다. 설정, 플레이 기록, 진행 중인 판은 사용자의 기기 안에만 저장되며 앱을 삭제하면 함께 지워집니다. 광고, 결제, 분석 도구를 쓰지 않습니다. 문의: (개발자 이메일)

광고나 분석 도구를 넣으면 이 글과 데이터 보안 양식을 먼저 고친다.

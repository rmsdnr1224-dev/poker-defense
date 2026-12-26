# 안드로이드 내보내기 점검 (2026-11-25, 읽기 전용 확인 — 설치 안 함)

> 2026-12-26: 아래는 그날 PC 기준 점검이다. 지금 상태와 빌드 방법은 `docs/google-play.md`를 본다.
Godot는 self-contained 모드: 데이터는 `D:\gamedev\_tools\editor_data\` (사용자 폴더 아님).

## ① 갖춰진 것
- 내보내기 템플릿 `editor_data\export_templates\4.7.2.stable\`: android_debug.apk(127MB), android_release.apk(105MB), android_source.zip(214MB) 있음
- 에디터 설정 `editor_settings-4.7.tres`: 디버그 키스토어 경로(`editor_data/keystores/debug.keystore`, 비번 android)와 SDK 경로(`C:\Users\rmsdn\AppData\Local/Android/Sdk`) 지정됨
- `project.godot`: 세로 고정(orientation=1), 720x1280, GL Compatibility, etc2/astc 텍스처 압축 켜짐
- `build/`는 gitignore 됨

## ② 없는 것 (개발자가 직접 할 일)
1. **JDK 17**: `java` 없음, JAVA_HOME 없음, 에디터 설정 `java_sdk_path`도 빈 값. JDK 17 설치 후 에디터 설정(Export > Android > Java SDK Path)에 지정
2. **Android SDK**: 설정에 적힌 `%LOCALAPPDATA%\Android\Sdk` 폴더가 실제로는 없음(ANDROID_HOME도 없음). Android Studio 또는 command-line tools(https://developer.android.com/studio)로 설치: platform-tools, build-tools, platforms, cmdline-tools. 필요한 정확한 버전은 Godot 4.7 공식 문서(Exporting for Android) 확인 필요
3. **Android 빌드 템플릿**: `game/android/` 없음 → 에디터 Project > Install Android Build Template
4. **Android 내보내기 프리셋**: `game/export_presets.cfg`에 Web만 있음 → Project > Export > Add > Android
5. **디버그 키스토어 파일**: 설정에 적힌 `editor_data\keystores\debug.keystore` 폴더·파일이 실제로는 없음 → JDK 설치 후 keytool 로 생성(또는 에디터가 안내하는 방법)

## ③ 다 갖춘 뒤 명령 한 줄
`D:\gamedev\_tools\Godot_v4.7.2-stable_win64_console.exe --headless --path D:\gamedev\poker-defense\game --export-debug "Android" D:\gamedev\poker-defense\build\test.apk`

## ④ 프로젝트 쪽에서 미리 할 것
- Android 프리셋 추가 시: 패키지명(예: com.fourkings.pokerdefense), 아키텍처 arm64-v8a, 화면 방향은 project.godot 설정(세로)을 따름
- 앱 이름·아이콘 확인

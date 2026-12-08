# itch.io 업로드 (PC 꺼져 있어도 폰에서 되는 고정 주소)

터널 주소(`play.ps1`)는 PC가 켜져 있어야 하고 재시작하면 바뀐다. itch.io 에 올리면 주소가 고정되고 PC와 무관하게 열린다.

## 올리는 법 (근욱 님, 로그인이 필요해서 제가 못 합니다)

1. zip 준비: `game\tools\pack_itch.ps1` → `game\build\poker-defense-web.zip` (약 15MB)
2. itch.io 로그인 → 오른쪽 위 계정 메뉴 → **Upload new project**
3. 설정
   - **Kind of project**: `HTML`
   - **Uploads**: zip 올리고 **"This file will be played in the browser"** 체크
   - **Embed options**: 세로 모바일이므로 **Fullscreen 버튼 허용** + 프레임 크기는 비워 두거나 `360 × 640`
   - **Mobile friendly**: 체크 (Orientation = portrait)
   - **Visibility**: `Draft` 로 두면 본인만, `Restricted` 는 암호 아는 사람만, `Public` 은 누구나
4. **Save & view page** → 그 주소를 폰에 북마크

## 빌드를 새로 올릴 때

같은 프로젝트 페이지 → **Edit game** → 기존 zip 옆 `Replace file` 로 새 zip 교체 → Save. 주소는 그대로다.

## 참고

- 웹 빌드는 스레드를 끄고 내보내므로(`variant/thread_support=false`) itch.io 에서 특별한 헤더 설정이 필요 없다
- 매번 39MB(gzip 12MB) wasm 을 받으므로 데이터 소모가 있다. 두 번째부터는 브라우저 캐시로 줄어든다

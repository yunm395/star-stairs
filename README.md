# 별까지 계단

노을 언덕에서 은하수까지, 끝없이 이어지는 돌계단을 오르는 반사신경 게임이에요.

**플레이:** https://star-stairs.pages.dev (같은 게임: https://yunm395.github.io/star-stairs/)

## 하는 법

| 버튼 | 키보드 | 동작 |
|---|---|---|
| 오르기 | `J` 또는 `→` | 바라보는 쪽으로 한 칸 |
| 방향 바꾸기 | `F` 또는 `←` | 몸을 돌려 반대쪽으로 한 칸 |

- 처음이라면 **튜토리얼**로 12칸을 연습해요. 시간이 줄지 않고 틀려도 떨어지지 않아요.
- 아래 시간 막대가 다 줄면 끝나요. 오를수록 빨리 줄어요.
- **별**: 시간이 늘어요.
- **깃털**: 50칸쯤부터 가끔 나와요. 한 번 헛디뎌도 버텨요.
- **황금 열쇠**: 100칸쯤부터 가끔 나와요. 코인이 가득한 황금 계단으로 15초 동안 떠나요. 거기서는 떨어져도 원래 계단으로 돌아와요.
- **코인**: 상점에서 캐릭터 10종과 계단 이펙트 10종을 사요. 사기 전에 미리보기로 볼 수 있어요.
- **로그인**: 아이디와 비밀번호로 가입해요. 로그인 없이도 할 수 있지만, 랭킹에 올리려면 로그인해야 해요.
- **랭킹**: 한 계정당 최고 기록 하나가 올라가고, 상위 20명이 보여요.
- **계정 저장**: 코인과 산 물건이 계정에 저장돼서 다른 기기에서 로그인해도 이어져요.

## 구조

```
docs/index.html              게임 전체 (HTML·CSS·JS 한 파일) — GitHub Pages가 이 폴더를 보여 줘요
netlify/functions/scores.mjs 랭킹 API  GET/POST /api/scores
netlify/lib/board.mjs        랭킹 규칙 (검사·정렬·공개용 목록)
tests/board.test.mjs         랭킹 규칙 테스트
netlify.toml                 Netlify 설정
```

- 게임 페이지는 **GitHub Pages**(`아이디.github.io/저장소이름`)에서 열려요.
- 랭킹 서버는 **Netlify Functions**에서 돌고, 기록은 Netlify Blobs에 저장돼요. 따로 데이터베이스가 필요 없어요.
- 코인, 산 물건, 최고 기록은 각자의 브라우저(localStorage)에 저장돼요.
- 랭킹에는 브라우저마다 만든 무작위 id로 기록을 올려요. 다른 사람의 id는 화면에 내보내지 않아요.

## 로그인과 저장 (Supabase)

- 아이디는 Supabase가 요구하는 이메일 모양(`아이디@star-stairs.game`)으로 바꿔 가입시켜요. 진짜 이메일은 받지 않아요.
- `supabase/schema.sql`: 랭킹(`scores`)과 지갑(`wallets`) 표, 자물쇠(RLS), 기록 올리기 함수(`submit_score`).
  - 랭킹은 누구나 읽기만, 내 기록과 내 지갑은 나만 쓸 수 있어요.
- 설정: Authentication에서 **Confirm email을 꺼요**(아이디 방식이라 받을 이메일이 없어요).
- `docs/index.html`에는 Project URL과 **publishable(공개) 키**만 들어 있어요. secret 키는 어디에도 넣지 않아요.
- Supabase를 쓸 수 없을 때는 예전 Netlify 랭킹으로 동작해요.

## 배포

**GitHub Pages (게임 페이지)**
1. 저장소의 **Settings → Pages**로 가요.
2. Source를 **Deploy from a branch**, Branch를 **main**, 폴더를 **/docs**로 고르고 Save를 눌러요.

**Cloudflare Pages (게임 페이지 두 번째 주소, ○○.pages.dev)**
1. dash.cloudflare.com → **Workers & Pages → Create → Pages** 탭 → **Connect to Git**에서 이 저장소를 골라요.
2. Framework preset은 **None**, Build command는 비우고, Build output directory는 **docs**로 적어요.

**Netlify (랭킹 서버)**
1. Netlify에서 **Add new project → Import an existing project → GitHub**를 고르고 이 저장소를 선택해요.
2. 설정은 `netlify.toml`에 들어 있어서 그대로 **Deploy**를 누르면 돼요.
3. 만들어진 사이트 주소(`https://○○○.netlify.app`)를 `docs/index.html`의 `RANK_SERVER`에 적고 다시 올려요.

이후 `main` 브랜치에 올리면 두 곳 모두 자동으로 다시 배포돼요.

## 테스트

```bash
npm test
```

## 알아 둘 점

- 랭킹 서버는 들어온 숫자를 검사(1~100,000칸)만 해요. 마음먹고 조작하는 것까지 막지는 못해요.

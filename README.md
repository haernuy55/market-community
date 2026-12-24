# 시장여행자 — 오일장 · 직거래장터 커뮤니티 (`market-community`)

전국 오일장 379곳과 국내 파머스마켓 8곳을 찾아보고, **도매 경매가(대량·규격)와 다른 오일장·직거래장터만의 다품종 소량 품종과 현장 직거래가**를 판매자·소비자·구경꾼 시선으로 나누는 공개 웹 커뮤니티입니다.

- **웹앱 주소**: https://haernuy55.github.io/market-community/
- **저장소**: https://github.com/haernuy55/market-community (public)
- **백엔드**: Supabase 프로젝트 `market-community` (`https://hiwbmkxkikzvonoazziv.supabase.co`) · 무료(Nano) 플랜
- **프론트엔드**: 외부 빌드 도구 없이 `index.html` 단일 파일 + `@supabase/supabase-js@2` CDN

> 공개 저장소에는 프로젝트 URL과 **publishable(anon) 키만** 들어갑니다.
> 서버 전용 키(RLS를 우회하는 키), DB 비밀번호, 개인 이메일·전화번호, 회사·사업자 정보는 저장소·화면 어디에도 넣지 않습니다.

---

## 화면 구성 (모바일 최적화 · 무인양품 톤)

| 탭 | 내용 |
|---|---|
| 🏮 **오일장** | 전국 오일장 **379곳**. 상단에 **대표 25곳** 카드, **이번 달 5일장 달력**(날짜를 누르면 그날 서는 장만 필터), 시장명·시군구·품목 검색, 권역 필터, 카카오맵·네이버지도 링크, 「✏️ 이 시장 리뷰 쓰기」 버튼 |
| 🌾 **파머스** | 국내 파머스마켓 **8곳**(사실 정보 + 공식 링크 + 지도 링크 + 「이 장터 리뷰 쓰기」) |
| 💬 **시장 리뷰** | **비로그인 전체 열람**. 지역·시장명·시선(소비자/판매자/구경·답사) 필터와 검색. 로그인한 사람은 새 리뷰 작성, **본인 글만 수정·삭제** 버튼이 보임 |
| 📓 **내 이력** | 비로그인 시 로그인 안내. 로그인 시 **개인 방문 이력 작성·수정·삭제**(총 방문 횟수·총 지출·다녀온 시장·품종 기록 수 요약), 구입 품종·직거래 가격 기록, **닉네임 변경** |
| ⚙️ **관리** | `profiles.is_admin = true` 인 로그인 사용자에게만 탭이 나타남. 신고·스팸 리뷰 삭제 |

디자인 토큰: 배경 `#F7F5F0` · 카드 `#FFFFFF` · 본문 `#1F1D1A` · 보조 `#6E685F` · 라인 `#EAE6DE` · 포인트 `#8B5A2B`. 그라데이션 없음, 17px 본문, 터치 영역 44px 이상, 390px 폭 기준.

### 로그인

- **Google로 로그인** (2026-12-24 연결) — 로그인 모달 맨 위의 기본 버튼입니다. 따로 가입하지 않아도 Google 계정으로 바로 시작됩니다. (Supabase Auth Google Provider, OAuth 2.0 웹 클라이언트)
- **이메일 + 비밀번호** 로그인/회원가입은 모달 아래 「이메일로 로그인 · 회원가입」 접기 영역에 보조로 남아 있습니다. (Supabase Auth, 가입 확인 메일 링크로 인증)
- 이메일 주소는 `auth.users` 에만 있고 **`public.profiles` 에는 이메일 컬럼이 없습니다.** 가입 시 닉네임은 `여행자-xxxxxx`(uuid 앞 6자)로 자동 생성되어 이메일 앞부분이 노출되지 않습니다.

---

## 데이터 출처

| 데이터 | 출처 | 기준일 |
|---|---|---|
| 오일장 379곳 (대표 25곳 포함) | 소상공인시장진흥공단 「전국전통시장표준데이터」 (공공데이터포털 15012894) | 2026-11-09 |
| 파머스마켓 8곳 | 각 마켓 공개 공식 채널(홈페이지·SNS·지자체/언론 소개) | 2026-12-17 |

`data/markets.json`, `data/farmers.json` 에 원본 데이터가 있고, `python3 build.py` 가 `src/index.template.html` 에 데이터를 끼워 넣어 단일 `index.html` 을 만듭니다. 전화번호·개인 연락처 컬럼은 넣지 않았습니다.

---

## Supabase RLS 요약

SQL 원문: [`supabase/schema.sql`](supabase/schema.sql), [`supabase/002_role_tag_variety_price_note.sql`](supabase/002_role_tag_variety_price_note.sql), [`supabase/003_owner_admin.sql`](supabase/003_owner_admin.sql)

### `public.profiles`
| 정책 | 대상 | 조건 |
|---|---|---|
| SELECT | public | `true` (id·nickname·is_admin·created_at 만 있는 표, 이메일 없음) |
| INSERT | public | `auth.uid() = id AND is_admin = false` |
| UPDATE | public | USING `auth.uid() = id` · WITH CHECK `auth.uid() = id AND is_admin = (select p.is_admin from public.profiles p where p.id = auth.uid())` → **일반 사용자가 스스로 `is_admin` 을 true 로 못 바꿈** |
| INSERT 트리거 | `auth.users` | `handle_new_user()` SECURITY DEFINER — `'여행자-' \|\| substr(new.id::text,1,6)` 로 프로필 자동 생성. 이메일 인증이 끝난 운영자 이메일이면 `is_admin = true` 로 생성 |
| UPDATE 트리거 | `auth.users` | `grant_owner_admin()` SECURITY DEFINER — `email`·`email_confirmed_at` 이 바뀔 때, 인증된 운영자 이메일이면 `profiles.is_admin = true` (함수 EXECUTE 는 anon·authenticated 에서 revoke) |
| 권한 | — | `anon` 은 SELECT 만. INSERT/UPDATE/DELETE/TRUNCATE 등은 `anon` revoke |

### `public.market_reviews` (누구나 읽는 공개 리뷰)
| 정책 | 대상 | 조건 |
|---|---|---|
| SELECT | public | `true` — 비로그인 전체 열람 |
| INSERT | authenticated | `auth.uid() = user_id` |
| UPDATE | authenticated | USING `auth.uid() = user_id` · WITH CHECK `auth.uid() = user_id` |
| DELETE | authenticated | `auth.uid() = user_id OR exists (select 1 from public.profiles where id = auth.uid() and is_admin = true)` |
| 컬럼 | — | `role_tag` ('소비자'·'판매자'·'구경·답사', 기본 '구경·답사'), `variety_price_note` (희귀 품종·현장 직거래가, 500자) |
| 트리거 | — | `updated_at` 자동 갱신 (`set_updated_at`) |
| 권한 | — | `anon` 은 SELECT 만 (INSERT/UPDATE/DELETE revoke) |

### `public.my_market_logs` (완전 비공개 개인 서랍)
| 정책 | 대상 | 조건 |
|---|---|---|
| SELECT / INSERT / UPDATE / DELETE | authenticated | **오직 `auth.uid() = user_id`** — 관리자도 남의 이력 열람 불가 |
| 테이블 권한 | — | `anon` 은 전부 revoke (비로그인 조회·쓰기 모두 차단) |
| 컬럼 | — | `role_tag`, `variety_price_note`, `bought_items`, `vendor_memo`, `revisit_note`, `spent_krw` |
| 트리거 | — | `updated_at` 자동 갱신 |

---

## 무료 운영 구조

- **GitHub Pages (무료)** — `main` 브랜치 `/` 루트에서 `index.html` 정적 서빙. 서버·호스팅 비용 없음.
- **Supabase Free 플랜 (Nano)** — 무료. DB 500MB·대역폭·인증 MAU 한도 안에서 이 규모(리뷰 수백~수천 건)는 충분합니다.
  - **7일 비활성 일시정지**: 무료 프로젝트는 7일 동안 요청이 없으면 자동으로 일시정지(paused)됩니다. Supabase 대시보드 → 해당 프로젝트 → 「Restore / Resume project」 를 누르면 되살아납니다.
  - 정지 후 다시 열리면 클라이언트는 자동으로 다시 연결됩니다(별도 조치 없음). 프로젝트 URL·키는 바뀌지 않습니다.
  - 상세 정책은 Supabase 문서의 Free 플랜 일시정지 안내를 따릅니다.
- **비용**: 위 두 서비스의 무료 범위 안에서 0원.

---

## 운영 메모

### 관리자 계정 지정 (`is_admin = true`)

운영자 이메일은 [`supabase/003_owner_admin.sql`](supabase/003_owner_admin.sql) 의 트리거로 자동 지정됩니다. (이메일 주소 자체는 저장소에 넣지 않는다)

- 운영자 이메일로 **Google 로그인**을 하면 `auth.users.email_confirmed_at` 이 채워진 계정이 생기고, `on_auth_user_created` · `on_auth_user_owner_admin` 트리거가 `profiles.is_admin = true` 로 프로필을 만듭니다.
- 이미 계정이 있는 운영자는 SQL Editor 에서 한 번 `update public.profiles set is_admin = true where id = (select id from auth.users where email = '운영자_이메일');` 를 실행합니다.
- 지정 뒤 웹앱을 새로고침하면 하단 탭바에 **⚙️ 관리** 탭이 나타납니다. 일반 사용자는 RLS WITH CHECK 때문에 스스로 `is_admin` 을 바꿀 수 없고(RLS 정책이 막아 줌, 검증 완료), 관리자만 리뷰를 삭제할 수 있습니다.

### 이메일 가입 확인 메일 — 꼭 알아 둘 점 (무료 기본 메일 한도)

지금은 Supabase **기본(built-in) 메일 발송 서비스**를 쓰고 있고, **Confirm email(이메일 확인)이 켜져 있습니다.** 기본 서비스에는 두 가지 제한이 있습니다.

- **Supabase 조직 팀원 이메일로만** 확인 메일이 발송됩니다. (그래서 지금은 Supabase 조직에 등록된 운영자 이메일로는 가입·확인이 되지만, 일반 방문자가 가입하면 `email_address_not_authorized` 오류가 납니다.)
- 프로젝트 전체 **시간당 2통** 한도.

**누구나 이메일로 가입하게 하려면** 아래 둘 중 하나를 선택합니다.

1. **무료 커스텀 SMTP 연결 (권장)** — Resend(월 3,000통 무료) · Brevo(일 300통 무료) 같은 발송 서비스에서 계정과 SMTP 키를 만든 뒤, Supabase 대시보드 → **Authentication → Emails → SMTP Settings** → Enable custom SMTP 에서 호스트·포트·사용자·비밀번호·보내는 주소를 넣고 저장. 연결하면 모든 주소로 발송되고 한도도 30통/시간으로 올라갑니다. (무료 플랜에서도 가능)
2. **Confirm email 끄기** — Supabase 대시보드 → **Authentication → Sign In / Providers → Email** 에서 Confirm email OFF. 메일 없이 바로 가입·로그인됩니다. 다만 남의 이메일로도 가입할 수 있어 가입 이메일 소유 확인은 안 됩니다. (공개 닉네임만 쓰는 가벼운 커뮤니티라면 선택지가 됩니다)
3. Google 로그인을 연결하면 Google 계정 확인을 Google이 해 주므로 이 문제와 무관하게 바로 가입됩니다.

### Google 로그인 설정 (2026-12-24 연결 완료)

- **Google Cloud**: 프로젝트 `market-community` · Google Auth Platform OAuth 동의 화면(External, 앱 이름 `시장 리뷰 커뮤니티`, 지원·연락처 이메일은 운영자 계정) · OAuth 2.0 웹 클라이언트
  - 승인된 자바스크립트 출처: `https://haernuy55.github.io` · 승인된 도메인: `haernuy55.github.io`
  - 승인된 리디렉션 URI: `https://hiwbmkxkikzvonoazziv.supabase.co/auth/v1/callback`
  - 앱 홈페이지: `https://haernuy55.github.io/market-community/`
- **Supabase**: Authentication → Sign In / Providers → Google Enabled (클라이언트 ID·보안 비밀은 대시보드에만 저장, 저장소에 없음)
- **URL Configuration**: Site URL `https://haernuy55.github.io/market-community/` · Redirect URLs `https://haernuy55.github.io/market-community/` · `https://haernuy55.github.io/market-community/**` · `https://haernuy55.github.io/market-community/*`
- **동의 화면 게시 상태**: 개인정보처리방침 링크가 없어 「테스트 중」으로 두고 운영자 계정만 테스트 사용자로 등록한 상태. 개인정보처리방침 페이지를 사이트에 올린 뒤 Google Auth Platform → Branding 에 링크를 넣고 Audience → 「앱 게시」를 누르면 일반 방문자에게도 열립니다. (openid·email·profile 비민감 스코프만 사용하므로 Google 심사는 필요 없음)

### 로컬 수정 후 배포

```bash
# 저장소 루트에서
python3 build.py            # data/*.json + src/index.template.html -> index.html
git add -A && git commit -m "..." && git push
```

---

## 파일 구조

```
index.html                              GitHub Pages 로 배포되는 단일 파일 앱 (데이터·CSS·JS 인라인)
src/index.template.html                 앱 템플릿 (데이터 자리 표시자 포함)
data/markets.json                       오일장 379곳 (공공데이터 정리본)
data/farmers.json                       파머스마켓 8곳
build.py                                데이터 + 템플릿 -> index.html 빌드 스크립트
supabase/schema.sql                     최초 스키마 + RLS + 트리거
supabase/002_role_tag_variety_price_note.sql   role_tag · variety_price_note 컬럼 추가
supabase/003_owner_admin.sql            운영자 이메일 자동 관리자 부여 트리거 (이메일은 <OWNER_EMAIL> 자리 표시자)
```

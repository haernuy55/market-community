-- 2026-12-23 : 오일장·직거래장터 다품종 소량 품종·현장 직거래가 기록용 컬럼 추가
-- role_tag            : 소비자 / 판매자 / 구경·답사 (기본 '구경·답사')
-- variety_price_note  : 경매에 없는 다품종·소량·토종 품종명 + 현장 직거래 가격/단위 자유 기록
--                       예) "토종 붉은 갓 1단 4,000원"
alter table public.market_reviews
  add column if not exists role_tag text not null default '구경·답사'
    check (role_tag in ('소비자', '판매자', '구경·답사')),
  add column if not exists variety_price_note text not null default ''
    check (char_length(variety_price_note) <= 500);

alter table public.my_market_logs
  add column if not exists role_tag text not null default '구경·답사'
    check (role_tag in ('소비자', '판매자', '구경·답사')),
  add column if not exists variety_price_note text not null default ''
    check (char_length(variety_price_note) <= 500);

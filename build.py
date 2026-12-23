#!/usr/bin/env python3
"""src/index.template.html + data/*.json -> index.html (단일 파일 앱).

사용법:  python3 build.py
- 데이터는 data/markets.json, data/farmers.json 에서 읽어 템플릿의
  /*__MARKETS__*/null, /*__FARMERS__*/null 자리에 그대로 끼워 넣습니다.
"""
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent


def js(o):
    s = json.dumps(o, ensure_ascii=False, separators=(",", ":"))
    # </script> 조기 종료 방지
    return s.replace("</", "<\\/")


def main():
    tpl = (ROOT / "src" / "index.template.html").read_text(encoding="utf-8")
    markets = json.loads((ROOT / "data" / "markets.json").read_text(encoding="utf-8"))
    farmers = json.loads((ROOT / "data" / "farmers.json").read_text(encoding="utf-8"))
    html = tpl.replace("/*__MARKETS__*/null", js(markets)).replace("/*__FARMERS__*/null", js(farmers))
    out = ROOT / "index.html"
    out.write_text(html, encoding="utf-8")
    print(f"built {out} ({out.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()

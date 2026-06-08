"""
세종시 태양광 발전량·수익·기본소득 계산 엔진

핵심 공식:
    연간 발전량(kWh) = 면적(㎡) × 패널효율 × 연간 일사량(kWh/㎡) × PR

연간 일사량은 같은 폴더의 sejong_solar.json 에서 읽어온다.
"""

import json
from pathlib import Path

# ── 고정/기본 파라미터 ──
PR = 0.8                       # 시스템 성능 계수(고정)
SEJONG_IRRADIATION = 1387.0    # 세종 연간 일사량 kWh/㎡ (JSON 없을 때 대비 기본값)
PRICE_PER_KWH = 150.0          # 판매단가 SMP+REC (원/kWh)
COST_PER_KW = 1_090_000.0      # 설치단가 (원/kW)
SHARE_RATE = 1.0               # 주민 배분율 (1.0=100%, 신안 모델은 약 0.3)
STC = 1.0                      # 표준시험조건 일사강도 1kW/㎡

PANEL_TYPES = {
    "구형 다결정 (15~18%)": 0.165,
    "단결정 (18~22%)": 0.20,
    "최신 n-type (22~25%)": 0.235,
}


def fetch_annual_irradiation() -> float:
    """세종 연간 일사량(kWh/㎡)을 JSON 파일에서 읽어 반환."""
    path = Path(__file__).parent / "sejong_solar.json"
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        return float(data["solar_data"]["total_annual_radiation_kwh"])
    except (FileNotFoundError, KeyError, ValueError):
        return SEJONG_IRRADIATION


def calculate(area_m2: float, efficiency: float, population: int) -> dict:
    irradiation = fetch_annual_irradiation()

    annual_kwh = area_m2 * efficiency * irradiation * PR
    capacity_kw = area_m2 * efficiency * STC
    revenue = annual_kwh * PRICE_PER_KWH
    monthly_income = (
        revenue * SHARE_RATE / population / 12 if population else 0
    )
    investment = capacity_kw * COST_PER_KW
    payback_years = investment / revenue if revenue else 0

    return {
        "irradiation": irradiation,
        "area_m2": area_m2,
        "annual_mwh": round(annual_kwh / 1000, 1),
        "capacity_kw": round(capacity_kw, 1),
        "revenue_won": round(revenue),
        "population": population,
        "monthly_income_won": round(monthly_income),
        "payback_years": round(payback_years, 1),
    }


if __name__ == "__main__":
    r = calculate(
        area_m2=10000,
        efficiency=PANEL_TYPES["단결정 (18~22%)"],
        population=287,
    )
    print(f"(적용 일사량   : {r['irradiation']} kWh/㎡)")
    print(f"유휴부지       : {r['area_m2']:,.0f} ㎡")
    print(f"예상 발전량    : {r['annual_mwh']:,} MWh/년")
    print(f"예상 수익      : {r['revenue_won'] / 1e8:.1f}억원/년")
    print(f"주민 수        : {r['population']}명")
    print(f"예상 기본소득  : 월 {r['monthly_income_won']:,}원/인")
    print(f"투자 회수 기간 : {r['payback_years']}년")

from __future__ import annotations

import argparse
import json
from datetime import datetime
from pathlib import Path
from typing import Any

import requests


WEEKDAY_NAMES = {
    0: "星期一",
    1: "星期二",
    2: "星期三",
    3: "星期四",
    4: "星期五",
    5: "星期六",
    6: "星期日",
}

WEATHER_CODE_MAP = {
    0: "晴",
    1: "基本晴",
    2: "局部多云",
    3: "阴",
    45: "雾",
    48: "冻雾",
    51: "小毛雨",
    53: "毛雨",
    55: "大毛雨",
    56: "小冻毛雨",
    57: "大冻毛雨",
    61: "小雨",
    63: "中雨",
    65: "大雨",
    66: "小冻雨",
    67: "大冻雨",
    71: "小雪",
    73: "中雪",
    75: "大雪",
    77: "冰粒",
    80: "小阵雨",
    81: "中阵雨",
    82: "强阵雨",
    85: "小阵雪",
    86: "强阵雪",
    95: "雷暴",
    96: "雷暴伴小冰雹",
    99: "雷暴伴大冰雹",
}


def load_config(config_path: Path) -> dict[str, Any]:
    with config_path.open("r", encoding="utf-8") as handle:
        config = json.load(handle)

    output_path = Path(config["outputPath"])
    if not output_path.is_absolute():
        output_path = (config_path.parent.parent / output_path).resolve()
    config["resolvedOutputPath"] = output_path
    return config


def load_existing_records(output_path: Path) -> list[dict[str, Any]]:
    if not output_path.exists():
        return []

    with output_path.open("r", encoding="utf-8") as handle:
        return json.load(handle)


def save_records(output_path: Path, records: list[dict[str, Any]]) -> None:
    output_path.parent.mkdir(parents=True, exist_ok=True)
    with output_path.open("w", encoding="utf-8") as handle:
        json.dump(records, handle, ensure_ascii=False, indent=2)


def parse_time_value(value: str) -> tuple[int, int]:
    hour_text, minute_text = value.split(":", maxsplit=1)
    return int(hour_text), int(minute_text)


def resolve_requested_slot(now: datetime, configured_slots: dict[str, str], startup_mode: bool) -> str | None:
    if startup_mode:
        hour = now.hour
        minute = now.minute
        current_minutes = hour * 60 + minute

        morning_hour, morning_minute = parse_time_value(configured_slots["morning"])
        noon_hour, noon_minute = parse_time_value(configured_slots["noon"])
        evening_hour, evening_minute = parse_time_value(configured_slots["evening"])

        morning_minutes = morning_hour * 60 + morning_minute
        noon_minutes = noon_hour * 60 + noon_minute
        evening_minutes = evening_hour * 60 + evening_minute

        if current_minutes >= evening_minutes:
            return "evening"
        if current_minutes >= noon_minutes:
            return "noon"
        if current_minutes >= morning_minutes - 30:
            return "morning"
        return None

    return None


def get_location_for_date(now: datetime, config: dict[str, Any]) -> dict[str, Any]:
    weekday_key = str(now.isoweekday())
    try:
        return config["locationRules"][weekday_key]
    except KeyError as exc:
        raise KeyError(f"Config missing locationRules entry for weekday {weekday_key}") from exc


def fetch_json(url: str, timeout_seconds: int) -> dict[str, Any]:
    response = requests.get(
        url,
        timeout=timeout_seconds,
        headers={
            "User-Agent": "Mozilla/5.0",
        },
    )
    response.raise_for_status()
    return response.json()


def fetch_weather_and_air(location: dict[str, Any], timeout_seconds: int) -> dict[str, Any]:
    lat = location["latitude"]
    lon = location["longitude"]

    weather_url = (
        "https://api.open-meteo.com/v1/forecast"
        f"?latitude={lat}&longitude={lon}"
        "&timezone=Asia%2FShanghai"
        "&forecast_days=1"
        "&current=temperature_2m,relative_humidity_2m,weather_code"
    )
    air_url = (
        "https://air-quality-api.open-meteo.com/v1/air-quality"
        f"?latitude={lat}&longitude={lon}"
        "&timezone=Asia%2FShanghai"
        "&forecast_days=1"
        "&current=us_aqi,pm2_5,pm10"
    )

    weather_data = fetch_json(weather_url, timeout_seconds)
    air_data = fetch_json(air_url, timeout_seconds)

    current_weather = weather_data.get("current", {})
    current_air = air_data.get("current", {})
    weather_code = current_weather.get("weather_code")

    return {
        "Weather": WEATHER_CODE_MAP.get(weather_code, f"未知天气代码 {weather_code}"),
        "Temperature": current_weather.get("temperature_2m"),
        "humidity": current_weather.get("relative_humidity_2m"),
        "airQuality": current_air.get("us_aqi"),
        "pm2_5": current_air.get("pm2_5"),
        "pm10": current_air.get("pm10"),
    }


def parse_baidu_realtime_events(payload: dict[str, Any], max_items: int) -> list[str]:
    cards = payload.get("data", {}).get("cards", [])
    titles: list[str] = []

    for card in cards:
        for content_group in card.get("content", []):
            for item in content_group.get("content", []):
                title = str(item.get("word", "")).strip()
                if not title or title in titles:
                    continue
                titles.append(title)
                if len(titles) >= max_items:
                    return titles

    return titles


def parse_toutiao_hot_board_events(payload: dict[str, Any], max_items: int) -> list[str]:
    titles: list[str] = []

    for item in payload.get("data", []):
        title = str(item.get("Title", "")).strip()
        if not title or title in titles:
            continue
        titles.append(title)
        if len(titles) >= max_items:
            break

    return titles


def fetch_hot_events(config: dict[str, Any], timeout_seconds: int) -> tuple[list[str], str]:
    hot_events_config = config.get("hotEvents", {})
    if not hot_events_config.get("enabled", True):
        return [], "disabled"

    max_items = int(hot_events_config.get("maxItems", 3))
    sources = hot_events_config.get("sources", [])

    for source in sources:
        payload = fetch_json(source["url"], timeout_seconds)
        source_type = source.get("type")

        if source_type == "baidu_realtime":
            titles = parse_baidu_realtime_events(payload, max_items)
        elif source_type == "toutiao_hot_board":
            titles = parse_toutiao_hot_board_events(payload, max_items)
        else:
            continue

        if titles:
            return titles, source.get("name", source_type)

    return [], "unavailable"


def record_exists(records: list[dict[str, Any]], date_text: str, time_slot: str) -> bool:
    for record in records:
        if record.get("LogDate") == date_text and record.get("timeSlot") == time_slot:
            return True
    return False


def build_record(
    now: datetime,
    time_slot: str,
    location: dict[str, Any],
    weather_and_air: dict[str, Any],
    hot_events: list[str],
    hot_events_source: str,
    trigger_reason: str,
) -> dict[str, Any]:
    return {
        "Date": now.strftime("%Y-%m-%d %H:%M:%S"),
        "LogDate": now.strftime("%Y-%m-%d"),
        "dayOfWeek": WEEKDAY_NAMES[now.weekday()],
        "timeSlot": time_slot,
        "Location": location["address"],
        "District": location["district"],
        **weather_and_air,
        "HotEvents": hot_events,
        "HotEventsSource": hot_events_source,
        "triggerReason": trigger_reason,
    }


def write_record(record: dict[str, Any], output_path: Path) -> None:
    records = load_existing_records(output_path)
    if record_exists(records, record["LogDate"], record["timeSlot"]):
        print(f"Skipped duplicate record for {record['LogDate']} {record['timeSlot']}")
        return

    records.append(record)
    save_records(output_path, records)
    print(json.dumps(record, ensure_ascii=False, indent=2))


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Daily work journal agent")
    parser.add_argument(
        "--config",
        default="config/journal_config.json",
        help="Path to the config JSON file.",
    )
    parser.add_argument(
        "--slot",
        choices=["morning", "noon", "evening", "night"],
        help="Explicit time slot to write.",
    )
    parser.add_argument(
        "--startup",
        action="store_true",
        help="Run startup catch-up logic. The script writes the current due slot at most once.",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    config_path = Path(args.config).resolve()
    config = load_config(config_path)
    now = datetime.now()
    time_slot = args.slot or resolve_requested_slot(now, config["timeSlots"], args.startup)

    if time_slot is None:
        print("No slot is due right now. Nothing was written.")
        return 0

    location = get_location_for_date(now, config)
    timeout_seconds = int(config.get("requestTimeoutSeconds", 20))
    weather_and_air = fetch_weather_and_air(location, timeout_seconds)

    try:
        hot_events, hot_events_source = fetch_hot_events(config, timeout_seconds)
    except requests.RequestException:
        hot_events, hot_events_source = [], "unavailable"

    trigger_reason = "startup-catchup" if args.startup and not args.slot else "scheduled"
    record = build_record(
        now=now,
        time_slot=time_slot,
        location=location,
        weather_and_air=weather_and_air,
        hot_events=hot_events,
        hot_events_source=hot_events_source,
        trigger_reason=trigger_reason,
    )
    write_record(record, config["resolvedOutputPath"])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

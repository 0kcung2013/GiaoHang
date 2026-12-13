"""Extract a small road backdrop from the existing local OpenStreetMap graph."""

import json
import pickle
import sys
from pathlib import Path


routes = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
points = [point for case in routes for route in case["routes"].values() for point in route["points"]]
lng, lat = zip(*points)
west, east = min(lng) - 0.009, max(lng) + 0.009
south, north = min(lat) - 0.007, max(lat) + 0.007
graph = pickle.loads(Path(sys.argv[2]).read_bytes())

inside = {
    key: (round((x - west) / (east - west) * 4096), round((north - y) / (north - south) * 4096))
    for key, (x, y) in graph["coords"].items()
    if west <= x <= east and south <= y <= north
}
major_road_types = {"motorway", "trunk", "primary", "secondary", "tertiary"}
roads = {"major": [], "minor": []}
seen = set()
for (a, b), (_, _, kind) in graph["edges"].items():
    if a not in inside or b not in inside or (b, a) in seen:
        continue
    seen.add((a, b))
    roads["major" if kind in major_road_types else "minor"].extend((*inside[a], *inside[b]))

Path(sys.argv[3]).write_text(json.dumps({"bounds": [west, south, east, north], **roads},
                                        separators=(",", ":")), encoding="utf-8")

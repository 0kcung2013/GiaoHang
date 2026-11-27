const urbanCodes = ["01", "31", "48", "56", "79", "92"];
const provinces = [
  ...urbanCodes.map((code) => PROVINCES.find((p) => p.code === code)),
  ...PROVINCES.filter((p) => !urbanCodes.includes(p.code)),
];
const cities = [
  ...provinces.map((p, i) => ({
    ...GEO.cities[i],
    name: p.code === "79" ? "TP. Hồ Chí Minh" : p.name,
  })),
  { name: "Ngoài địa giới" },
  { name: "Chưa có tọa độ" },
];
const outsideZone = provinces.length,
  unknownZone = outsideZone + 1;

function hasPoint(point) {
  return Number.isFinite(point.lat) && Number.isFinite(point.lng) &&
    Math.abs(point.lat) <= 90 && Math.abs(point.lng) <= 180 &&
    (point.lat !== 0 || point.lng !== 0);
}

function zone(point) {
  if (!hasPoint(point)) return unknownZone;
  const index = provinceAt(point.lng, point.lat);
  return index < 0 ? outsideZone : index;
}

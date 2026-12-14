export const fmt = (n: number) => Math.round(n || 0).toLocaleString("da-DK");
export const goldOf = (copper: number) => Math.floor((copper || 0) / 10000);

export function ago(t: number, now = Date.now() / 1000) {
  if (!t) return "aldrig";
  const s = Math.max(0, now - t);
  if (s < 90) return "lige nu";
  if (s < 3600) return `${Math.round(s / 60)} min siden`;
  if (s < 86400 * 1.5) return `${Math.round(s / 3600)} t siden`;
  if (s < 86400 * 30) return `${Math.round(s / 86400)} d siden`;
  return new Date(t * 1000).toLocaleDateString("da-DK", { day: "numeric", month: "short", timeZone: "Europe/Copenhagen" });
}

// Varighed i sekunder som "3 d 4 t", "5 t 12 min" eller "12 min"
export function dur(s: number) {
  s = Math.max(0, Math.round(s || 0));
  const d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600), m = Math.floor((s % 3600) / 60);
  if (d) return h ? `${d} d ${h} t` : `${d} d`;
  if (h) return m ? `${h} t ${m} min` : `${h} t`;
  return `${m} min`;
}

// Timer med én decimal og dansk komma
export const hrs = (s: number) => (s / 3600).toFixed(1).replace(".", ",");

// Dato for et dagnummer (dage siden 1/1-1970, dansk tid), fx "lør. 12. dec."
export function dayLabel(day: number) {
  return new Date(day * 86400000).toLocaleDateString("da-DK", { weekday: "short", day: "numeric", month: "short", timeZone: "UTC" });
}

// Link til en vens side, i samme spilversion
export const venHref = (id: string, flavor?: string) => `/ven/${encodeURIComponent(id)}${flavor ? `?v=${encodeURIComponent(flavor)}` : ""}`;

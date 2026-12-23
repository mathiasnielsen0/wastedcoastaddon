import { timingSafeEqual } from "node:crypto";

export const FLAVOR_RE = /^_[a-z_]{1,30}_$/;
export const MAX_BYTES = 4 * 1024 * 1024; // Vercel tillader 4,5 MB pr. request

export function json(obj: unknown, status = 200) {
  return Response.json(obj, { status, headers: { "cache-control": "no-store" } });
}

export function keyOk(header: string | null): boolean {
  const want = process.env.UPLOAD_KEY || "";
  const got = header?.startsWith("Bearer ") ? header.slice(7).trim() : "";
  if (!want || !got) return false;
  const a = Buffer.from(got), b = Buffer.from(want);
  return a.length === b.length && timingSafeEqual(a, b);
}

export function short(s: string | null, n: number) {
  return String(s || "").replace(/[^\p{L}\p{N} _#.-]/gu, "").slice(0, n);
}

// En ny pc (eller en frisk installation), der endnu ikke har fået vennernes data, sender en fil,
// der er meget mindre end den, siden har. Den springes over, så siden ikke pludselig er tom.
// Er den gemte fil gammel (ingen har sendt i SHRINK_MAX_AGE), tages den mindre alligevel.
export const SHRINK_RATIO = 0.5;
export const SHRINK_MIN_OLD = 20 * 1024; // gzip-bytes; små filer beskyttes ikke
export const SHRINK_MAX_AGE = 2 * 24 * 3600 * 1000;

export function skipShrunk(old: { size: number; t: number } | undefined, size: number, now: number): boolean {
  if (!old || !(old.size >= SHRINK_MIN_OLD)) return false;
  if (now - (old.t || 0) > SHRINK_MAX_AGE) return false;
  return size < old.size * SHRINK_RATIO;
}

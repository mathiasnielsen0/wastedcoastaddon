import { test } from "node:test";
import assert from "node:assert/strict";
import { skipShrunk, SHRINK_MAX_AGE } from "../lib/api.ts";

test("en meget mindre fil fra en ny pc springes over", () => {
  const now = Date.now();
  const old = { size: 200_000, t: now - 3600_000 };
  assert.equal(skipShrunk(old, 50_000, now), true);
  assert.equal(skipShrunk(old, 150_000, now), false);
  assert.equal(skipShrunk(old, 300_000, now), false);
});

test("første upload, små filer og gamle filer beskyttes ikke", () => {
  const now = Date.now();
  assert.equal(skipShrunk(undefined, 10, now), false);
  assert.equal(skipShrunk({ size: 5_000, t: now }, 100, now), false);
  assert.equal(skipShrunk({ size: 200_000, t: now - SHRINK_MAX_AGE - 1 }, 100, now), false);
});

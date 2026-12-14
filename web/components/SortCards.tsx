"use client";
// Banden på forsiden: vennekortene kan sorteres efter andet end level. Kortene tegnes på serveren.
import { useState, type ReactNode } from "react";

export type CardItem = { id: string; name: string; values: Record<string, number>; node: ReactNode };
const SORTS: { k: string; l: string; asc?: boolean }[] = [
  { k: "level", l: "Level" }, { k: "deaths", l: "Døde" }, { k: "deathRate", l: "Døde pr. time" },
  { k: "hours", l: "Timer spillet" }, { k: "gold", l: "Guld" }, { k: "loot", l: "Loot" },
  { k: "pts", l: "Trofæpoint" }, { k: "hat", l: "Skam-indeks" }, { k: "seen", l: "Sidst online" }, { k: "name", l: "Navn", asc: true },
];

export default function SortCards({ items }: { items: CardItem[] }) {
  const [k, setK] = useState("level");
  const s = SORTS.find((x) => x.k === k) || SORTS[0];
  const sorted = k === "name"
    ? [...items].sort((a, b) => a.name.localeCompare(b.name, "da"))
    : [...items].sort((a, b) => (b.values[k] ?? -1) - (a.values[k] ?? -1) || (b.values.level ?? 0) - (a.values.level ?? 0));
  return (
    <>
      <div className="sortbar" role="group" aria-label="Sortér banden">
        <span>Sortér efter</span>
        {SORTS.map((x) => (
          <button key={x.k} type="button" aria-pressed={x.k === s.k} onClick={() => setK(x.k)}>{x.l}</button>
        ))}
      </div>
      <div className="cards">{sorted.map((x) => <div className="cardslot" key={x.id}>{x.node}</div>)}</div>
    </>
  );
}

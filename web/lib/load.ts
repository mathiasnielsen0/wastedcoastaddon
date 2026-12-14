// Henter den valgte spilversion og bygger modellen. Bruges af forsiden og vennesiderne.
import { buildModel, type Model } from "./model";
import { getDB, listFlavors, type Meta } from "./store";

// eslint-disable-next-line @typescript-eslint/no-explicit-any
export type Loaded = { flavors: Meta[]; meta?: Meta; m?: Model; db?: any; error?: string };

export async function load(v?: string): Promise<Loaded> {
  let flavors: Meta[];
  try {
    flavors = await listFlavors();
  } catch (e) {
    console.error(e);
    return { flavors: [], error: "Kunne ikke kontakte databasen." };
  }
  if (!flavors.length) return { flavors, error: "Ingen data endnu. Start WC4ever Sync og log ud af WoW (eller skriv /reload)." };
  const meta = flavors.find((f) => f.flavor === v) || flavors.find((f) => f.flavor === "_forever_") || flavors[0];
  const db = await getDB(meta.flavor, meta);
  if (!db) return { flavors, meta, error: "Filen indeholder ikke WC4ever-data." };
  return { flavors, meta, db, m: buildModel(db, { flavor: meta.flavor }) };
}

import Site, { Header } from "@/components/Site";
import { load } from "@/lib/load";

export const dynamic = "force-dynamic";

export default async function Page({ searchParams }: { searchParams: Promise<{ v?: string }> }) {
  const { v } = await searchParams;
  const { meta, m, error } = await load(v);
  if (!m || !meta) return <div className="wrap"><Header current={meta?.flavor} /><p className="loading">{error}</p></div>;
  return <Site m={m} meta={meta} />;
}

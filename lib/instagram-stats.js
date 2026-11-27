import { cacheLife } from "next/cache";
import { readSavedStats } from "../app/api/instagram-stats/saved-stats.mjs";
import { selectRecentReels } from "../supabase/functions/sync-instagram-stats/reel-showcase.mjs";

export function hasCompleteShowcase(stats) {
  const showcase = stats?.reels?.showcase;
  const recent = showcase?.recent ?? [];
  return (
    showcase?.popular?.length > 0 &&
    selectRecentReels(recent).length === recent.length
  );
}

async function fetchSavedStats() {
  "use cache";
  const stats = await readSavedStats(
    process.env.NEXT_PUBLIC_SUPABASE_URL,
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY,
  );
  // Prerender snapshots while retrying incomplete rankings sooner.
  cacheLife({
    stale: 300,
    revalidate: hasCompleteShowcase(stats) ? 300 : 30,
    expire: 3600,
  });
  return stats;
}

export async function getInstagramStats() {
  try {
    const stats = await fetchSavedStats();
    return { stats, failed: false, complete: hasCompleteShowcase(stats) };
  } catch {
    return { stats: null, failed: true, complete: false };
  }
}

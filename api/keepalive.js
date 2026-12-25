// Vercel Cron から毎日呼ばれ、Supabase に1回接続する（無料プランの自動停止を防ぐ）
export default async function handler(req, res) {
  const secret = process.env.CRON_SECRET;
  if (secret && req.headers.authorization !== `Bearer ${secret}`) {
    return res.status(401).json({ ok: false, error: "unauthorized" });
  }
  const url = process.env.SUPABASE_URL || "https://okpwxfgsqwdvtaqikbyg.supabase.co";
  const key = process.env.SUPABASE_ANON_KEY || "sb_publishable_Pwf_Z31bRhdtM8A2mNW-sA_9HogLv6b"; // 公開前提のキー(app/config.jsと同じ)
  try {
    const r = await fetch(`${url}/rest/v1/tarot_cards?select=idx&limit=1`, {
      headers: { apikey: key, Authorization: `Bearer ${key}` },
    });
    const rows = r.ok ? await r.json() : [];
    return res.status(r.ok ? 200 : 502).json({ ok: r.ok, status: r.status, rows: rows.length, at: new Date().toISOString() });
  } catch (e) {
    return res.status(502).json({ ok: false, error: String(e) });
  }
}

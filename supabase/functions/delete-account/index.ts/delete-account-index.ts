import { createClient } from "npm:@supabase/supabase-js@2";

const url = Deno.env.get("SUPABASE_URL")!;
const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
const reply = (body: unknown, status = 200) => Response.json(body, { status });

Deno.serve(async (req) => {
  const token = req.headers.get("Authorization")?.replace("Bearer ", "") ?? "";
  const { data: { user } } = await admin.auth.getUser(token);
  if (!user?.email) return reply({ error: "Connecte-toi." }, 401);
  const { password } = await req.json().catch(() => ({}));
  const check = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, { auth: { persistSession: false } });
  const { error } = await check.auth.signInWithPassword({ email: user.email, password: String(password ?? "") });
  if (error) return reply({ error: "Mot de passe incorrect." }, 403);
  const keys = await admin.rpc("delete_keys", { p_user: user.id });
  if (keys.error) return reply({ error: "Suppression impossible. Réessaie." }, 500);
  const removed = await admin.auth.admin.deleteUser(user.id);
  if (removed.error) return reply({ error: "Suppression impossible. Réessaie." }, 500);
  return reply({ ok: true });
});

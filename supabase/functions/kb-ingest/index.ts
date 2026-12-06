import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
    const authHeader = req.headers.get("Authorization") ?? "";
    if (!authHeader.startsWith("Bearer ")) {
      return new Response(JSON.stringify({ error: "Missing bearer token" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const supabase = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const { data: authData } = await supabase.auth.getUser();
    if (!authData?.user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { data: profile } = await supabase
      .from("user_profiles")
      .select("active_role, status")
      .eq("auth_user_id", authData.user.id)
      .maybeSingle();

    if (!profile || profile.status !== "APPROVED" || !["ADMIN", "SUPER_ADMIN"].includes(profile.active_role)) {
      return new Response(JSON.stringify({ error: "Forbidden: Admin role required" }), {
        status: 403,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { title, category, source_url, content_hash, chunks } = await req.json();
    const { data: doc, error: docErr } = await supabase
      .from("kb_documents")
      .upsert({ title, category, source_url, content_hash }, { onConflict: "content_hash" })
      .select("id")
      .single();
    if (docErr) throw docErr;

    if (Array.isArray(chunks) && chunks.length > 0) {
      const rows = chunks.map((c: string, idx: number) => ({
        document_id: doc.id,
        chunk_index: idx,
        content: c,
        token_count: c.split(/\s+/).length,
      }));
      await supabase.from("kb_chunks").upsert(rows, { onConflict: "document_id,chunk_index" });
    }

    return new Response(JSON.stringify({ ok: true, document_id: doc.id }), {
      status: 200,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});


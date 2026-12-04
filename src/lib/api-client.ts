/** Small fetch wrapper for the browser: returns `data` or throws an Error with the API's Turkish message. */
export async function api<T>(url: string, init?: { method?: string; body?: unknown }): Promise<T> {
  const res = await fetch(url, {
    method: init?.method ?? (init?.body ? "POST" : "GET"),
    headers: init?.body ? { "Content-Type": "application/json" } : undefined,
    body: init?.body ? JSON.stringify(init.body) : undefined,
  });
  const json = await res.json().catch(() => null);
  if (!res.ok) {
    const details = json?.error?.details;
    const first = Array.isArray(details) && details[0] ? ` (${details[0].path?.join(".")}: ${details[0].message})` : "";
    throw new Error((json?.error?.message ?? `İstek başarısız (${res.status})`) + first);
  }
  return json.data as T;
}

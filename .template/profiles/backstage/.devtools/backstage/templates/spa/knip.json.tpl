{
  "$schema": "https://unpkg.com/knip@6/schema.json",
  "ignore": [".devtools/**"],
  "ignoreDependencies": ["@cloudflare/vite-plugin", "tailwindcss"],
  "workspaces": {
    "apps/site": {
      "entry": ["__CLIENT_ENTRY__", "src/test/setup.ts", "src/lib/utils.ts"],
      "ignoreDependencies": ["shadcn"]
    }
  }
}

{
  "extends": "__ROOT__/.devtools/vite/tsconfig.base.json",
  "compilerOptions": {
    "tsBuildInfoFile": "./node_modules/.tmp/tsconfig.node.tsbuildinfo",
    "lib": ["ES2023"],
    "types": ["node"]
  },
  "include": ["vite.config.ts", "vitest.config.ts", "__ROOT__/.devtools/vite/*.ts", "__ROOT__/.devtools/host/*.ts"]
}

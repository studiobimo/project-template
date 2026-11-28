{
  "extends": "../__ROOT__/.devtools/vite/tsconfig.base.json",
  "compilerOptions": {
    "tsBuildInfoFile": "../node_modules/.tmp/tsconfig.worker.tsbuildinfo",
    "lib": ["ES2024"],
    "types": ["node", "vite/client"],
    "jsx": "react-jsx"
  },
  "include": [".", "../src"]
}

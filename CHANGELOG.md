# Changelog

## [0.19.1](https://github.com/studiobimo/project-template/compare/v0.19.0...v0.19.1) (2026-12-05)


### Bug Fixes

* **devtools:** format the remaining managed web files and keep them formatted ([#171](https://github.com/studiobimo/project-template/issues/171)) ([65c6c89](https://github.com/studiobimo/project-template/commit/65c6c89f24e0e97e8fdfd45714eb3f48e09f3712))

## [0.19.0](https://github.com/studiobimo/project-template/compare/v0.18.1...v0.19.0) (2026-12-05)


### Features

* **devtools:** budget only what startup loads, and report the whole bundle ([#174](https://github.com/studiobimo/project-template/issues/174)) ([178f8c1](https://github.com/studiobimo/project-template/commit/178f8c1074fdaebc1319bef684d867766477cf1e))
* **devtools:** opt-in ci pre-push job and java-gradle duplication hook ([#152](https://github.com/studiobimo/project-template/issues/152)) ([e624465](https://github.com/studiobimo/project-template/commit/e6244651ab90beffdf992c78b623c6bd5fe69923))
* **devtools:** pin the jdk in the java-gradle profile's mise.toml ([#155](https://github.com/studiobimo/project-template/issues/155)) ([e98caa5](https://github.com/studiobimo/project-template/commit/e98caa56d929a8f1ea6cf85bd56bb675ff27bb69))
* **devtools:** static-assets-only cloudflare and a vite-static profile ([#167](https://github.com/studiobimo/project-template/issues/167)) ([01dad8f](https://github.com/studiobimo/project-template/commit/01dad8f5bf71ece4d61167a69a90031aab8e53d5))


### Bug Fixes

* **devtools:** make a new react and workers project pass ci ([#169](https://github.com/studiobimo/project-template/issues/169)) ([c6b9f18](https://github.com/studiobimo/project-template/commit/c6b9f18359d884446d319c95770726f09d41203a))
* **devtools:** pass knip in a new workspace react project ([#170](https://github.com/studiobimo/project-template/issues/170)) ([b426a91](https://github.com/studiobimo/project-template/commit/b426a910d21d7a5fff83f11cb42c0ed5dbbe558b))

## [0.18.1](https://github.com/studiobimo/project-template/compare/v0.18.0...v0.18.1) (2026-11-30)


### Bug Fixes

* **devtools:** include the go profile's go.mk from base.mk ([#150](https://github.com/studiobimo/project-template/issues/150)) ([b9ecb60](https://github.com/studiobimo/project-template/commit/b9ecb606ef099958a27570509eec917d93cf99ae))

## [0.18.0](https://github.com/studiobimo/project-template/compare/v0.17.1...v0.18.0) (2026-11-30)


### Features

* **devtools:** add a go profile ([#147](https://github.com/studiobimo/project-template/issues/147)) ([89ead60](https://github.com/studiobimo/project-template/commit/89ead601b0344d2caca2c8d4f85bde15bd50d5b9))

## [0.17.1](https://github.com/studiobimo/project-template/compare/v0.17.0...v0.17.1) (2026-11-29)


### Bug Fixes

* **devtools:** delete the adk worker in-memory session after each run ([#144](https://github.com/studiobimo/project-template/issues/144)) ([b307744](https://github.com/studiobimo/project-template/commit/b3077447bbcf990cc3289d8d1c75ec953925d1be))

## [0.17.0](https://github.com/studiobimo/project-template/compare/v0.16.0...v0.17.0) (2026-11-29)


### Features

* **devtools:** log and trace every cloudflare worker request ([#137](https://github.com/studiobimo/project-template/issues/137)) ([2db1a1c](https://github.com/studiobimo/project-template/commit/2db1a1c09d79886fe10cca356e5a7fecf5575a78))
* **devtools:** log every adk request and failure with its trace ([#135](https://github.com/studiobimo/project-template/issues/135)) ([2bcf81c](https://github.com/studiobimo/project-template/commit/2bcf81cfb12510590d601a6edc98d59f7b51ae40))
* **devtools:** trace and log every request to the cloud run server ([#136](https://github.com/studiobimo/project-template/issues/136)) ([b269d4e](https://github.com/studiobimo/project-template/commit/b269d4ec2b6ff54ac002f23a5ca66a0fc76eb843))


### Bug Fixes

* **devtools:** start knip from the host's server entry ([#139](https://github.com/studiobimo/project-template/issues/139)) ([421e33d](https://github.com/studiobimo/project-template/commit/421e33d247a07b7df9f667027af8d16149ca4805))


### Performance

* **devtools:** speed up the template tests and bound adk service calls ([#141](https://github.com/studiobimo/project-template/issues/141)) ([47adc40](https://github.com/studiobimo/project-template/commit/47adc401de5e6a5e4560a0ed20316061899439bd))

## [0.16.0](https://github.com/studiobimo/project-template/compare/v0.15.0...v0.16.0) (2026-11-28)


### Features

* **devtools:** add a typescript base profile with turborepo and packages/contracts ([#112](https://github.com/studiobimo/project-template/issues/112)) ([4fc76ff](https://github.com/studiobimo/project-template/commit/4fc76ffe610ccce22d2e8fa4fddb60c8a6e78660))
* **devtools:** add an adk profile for pub/sub-driven google adk agents on cloud run ([#118](https://github.com/studiobimo/project-template/issues/118)) ([3322469](https://github.com/studiobimo/project-template/commit/33224691f40be3e5a18063974eef8ff1bd5ae968))
* **devtools:** add an opt-in cloudsql profile ([#119](https://github.com/studiobimo/project-template/issues/119)) ([f02fec9](https://github.com/studiobimo/project-template/commit/f02fec9bcc1834f8e741567ea94b21c3d8cb407a))
* **devtools:** add an opt-in phoenix profile for adk traces and run evals ([#123](https://github.com/studiobimo/project-template/issues/123)) ([87feb50](https://github.com/studiobimo/project-template/commit/87feb50cee8a2840eab821021a10dcc293d33a4f))
* **devtools:** add the adk contracts, platform and ingress templates ([#117](https://github.com/studiobimo/project-template/issues/117)) ([6032662](https://github.com/studiobimo/project-template/commit/60326624dda10e901be85f9347aa206bafdb7dc0))
* **devtools:** add the adk profile skeleton with its generator, make targets and Cloud Run infra ([#116](https://github.com/studiobimo/project-template/issues/116)) ([65371ac](https://github.com/studiobimo/project-template/commit/65371ace851b815d8a243bd49eecb71241ee5c62))
* **devtools:** add the backstage admin worker and starter registry ([#127](https://github.com/studiobimo/project-template/issues/127)) ([a95120d](https://github.com/studiobimo/project-template/commit/a95120db5905fd3c9f2b45872dab50f6178c408b))
* **devtools:** add the backstage profile skeleton and its generator ([#126](https://github.com/studiobimo/project-template/issues/126)) ([a85fb61](https://github.com/studiobimo/project-template/commit/a85fb61e02d9f518e7c314a8ef8f54871f3f4446))
* **devtools:** add the run-completed contract and the eval worker templates ([#122](https://github.com/studiobimo/project-template/issues/122)) ([aebd6bd](https://github.com/studiobimo/project-template/commit/aebd6bdcf392de6587758fecbe18ed8be5a20229))
* **devtools:** back adk sessions with cloud sql ([#120](https://github.com/studiobimo/project-template/issues/120)) ([cba3694](https://github.com/studiobimo/project-template/commit/cba369482150249799f1622c8dd05aca52612a1d))
* **devtools:** generate a react spa site for the backstage profile ([#129](https://github.com/studiobimo/project-template/issues/129)) ([0db17a3](https://github.com/studiobimo/project-template/commit/0db17a3044aada2667d5fdc6bb16443af33afafb))
* **devtools:** generate a server-rendered hono site for the backstage profile ([#128](https://github.com/studiobimo/project-template/issues/128)) ([1e40a0d](https://github.com/studiobimo/project-template/commit/1e40a0d86c0d47b7a55395adae5416128917f448))
* **devtools:** let a profile manifest require another profile ([#110](https://github.com/studiobimo/project-template/issues/110)) ([81dbdee](https://github.com/studiobimo/project-template/commit/81dbdee6e9886350f205c25bdb701dbac9c7f6c2))
* **devtools:** run the backstage admin and site together in dev ([#132](https://github.com/studiobimo/project-template/issues/132)) ([0d46383](https://github.com/studiobimo/project-template/commit/0d46383cc948a197ce8d34b6eb04edd951d885ce))
* **devtools:** split the gcp profile into gcp-infra and its node server part ([#111](https://github.com/studiobimo/project-template/issues/111)) ([addb71f](https://github.com/studiobimo/project-template/commit/addb71ff5895579097ff66a1fe9595434fee2229))


### Documentation

* **devtools:** describe the backstage spa flavour and test its generator ([#130](https://github.com/studiobimo/project-template/issues/130)) ([1315bab](https://github.com/studiobimo/project-template/commit/1315bab09decc5dce4b2e3b4532ae86070a7c1e3))

## [0.15.0](https://github.com/studiobimo/project-template/compare/v0.14.2...v0.15.0) (2026-11-17)


### Features

* **devtools:** add seed manifest entries and seed the repo-health baseline ([#98](https://github.com/studiobimo/project-template/issues/98)) ([78f27c1](https://github.com/studiobimo/project-template/commit/78f27c159a757ec07835221b83362547037fe38b))


### Bug Fixes

* **ci:** skip spotless in the java-gradle baseline and ignore import lists in jscpd ([#99](https://github.com/studiobimo/project-template/issues/99)) ([76724a7](https://github.com/studiobimo/project-template/commit/76724a75e56a1c08333217fcc1d661952797458a))
* **devtools:** create the repo-health-config-change label in github setup ([#100](https://github.com/studiobimo/project-template/issues/100)) ([f5112b8](https://github.com/studiobimo/project-template/commit/f5112b8455732f13a465cce225bf365de3625040))

## [0.14.2](https://github.com/studiobimo/project-template/compare/v0.14.1...v0.14.2) (2026-11-16)


### Bug Fixes

* **ci:** grant packages read to the repo-health caller ([#96](https://github.com/studiobimo/project-template/issues/96)) ([91e52ff](https://github.com/studiobimo/project-template/commit/91e52ff272bc24ad26f5a4b1df7f7d9b8c873c86))

## [0.14.1](https://github.com/studiobimo/project-template/compare/v0.14.0...v0.14.1) (2026-11-16)


### Bug Fixes

* run tools through mise, keep prettier's cache, and let ci-project read packages ([#93](https://github.com/studiobimo/project-template/issues/93)) ([75ac4d0](https://github.com/studiobimo/project-template/commit/75ac4d0b86cf5b7fe955be7986bfd3cc4c39dd40))

## [0.14.0](https://github.com/studiobimo/project-template/compare/v0.13.0...v0.14.0) (2026-11-16)


### Features

* **ci:** move to the org's ci-project and ci-pr-events workflows ([#91](https://github.com/studiobimo/project-template/issues/91)) ([456ed1b](https://github.com/studiobimo/project-template/commit/456ed1b5a36ca0402e6e2a45e64e026ba0edc630))

## [0.13.0](https://github.com/studiobimo/project-template/compare/v0.12.0...v0.13.0) (2026-11-16)


### Features

* **devtools:** narrow vite tests to what a pull request changes, browser suites in full runs only ([#89](https://github.com/studiobimo/project-template/issues/89)) ([99b6b97](https://github.com/studiobimo/project-template/commit/99b6b978d8cb3fcfd7f82f347db74eefdf7c870a))

## [0.12.0](https://github.com/studiobimo/project-template/compare/v0.11.4...v0.12.0) (2026-11-16)


### Features

* register the shadcn mcp server for claude code and codex in vite projects ([#87](https://github.com/studiobimo/project-template/issues/87)) ([a923ccb](https://github.com/studiobimo/project-template/commit/a923ccb2e9d56063c717b655d7d7d719d7d98c83))

## [0.11.4](https://github.com/studiobimo/project-template/compare/v0.11.3...v0.11.4) (2026-11-16)


### Bug Fixes

* **devtools:** share local D1, KV and R2 between the apps under make dev ([#85](https://github.com/studiobimo/project-template/issues/85)) ([4918fa1](https://github.com/studiobimo/project-template/commit/4918fa19e33911c65456fbebbfe802798c5e6531))

## [0.11.3](https://github.com/studiobimo/project-template/compare/v0.11.2...v0.11.3) (2026-11-08)


### Bug Fixes

* **devtools:** leave the managed devtools out of the comment check ([#81](https://github.com/studiobimo/project-template/issues/81)) ([50bfa5c](https://github.com/studiobimo/project-template/commit/50bfa5c2f29381d28602d960844426759c9264ac))

## [0.11.2](https://github.com/studiobimo/project-template/compare/v0.11.1...v0.11.2) (2026-11-08)


### Bug Fixes

* **devtools:** drop a duplicate knip.json key from the generator ([#79](https://github.com/studiobimo/project-template/issues/79)) ([774b71a](https://github.com/studiobimo/project-template/commit/774b71a9268c871fe320ee8724b50d20994a63f5))

## [0.11.1](https://github.com/studiobimo/project-template/compare/v0.11.0...v0.11.1) (2026-11-08)


### Bug Fixes

* **devtools:** deploy from Workers Builds, which has no mise ([#77](https://github.com/studiobimo/project-template/issues/77)) ([b20e621](https://github.com/studiobimo/project-template/commit/b20e6213246a3c5486a808d45cfda948272df107))

## [0.11.0](https://github.com/studiobimo/project-template/compare/v0.10.0...v0.11.0) (2026-11-08)


### Features

* **devtools:** ban code comments and check for duplication ([#72](https://github.com/studiobimo/project-template/issues/72)) ([d6aca30](https://github.com/studiobimo/project-template/commit/d6aca301c31fc0ce00e28da4883fb7e9d692eea3))
* **devtools:** run repo-health on every pull request ([#74](https://github.com/studiobimo/project-template/issues/74)) ([258bfaa](https://github.com/studiobimo/project-template/commit/258bfaa1fab2cecff69e6973f1061ea494911e86))

## [0.10.0](https://github.com/studiobimo/project-template/compare/v0.9.0...v0.10.0) (2026-11-07)


### Features

* **devtools:** deploy only the environments DEPLOY_ENVS lists on cloud run ([#67](https://github.com/studiobimo/project-template/issues/67)) ([a38fc85](https://github.com/studiobimo/project-template/commit/a38fc852287d7a5bcab171b689c9aa83cc4fbc0d))


### Bug Fixes

* **devtools:** pass actionlint in the cloudflare profile's deploy workflow ([#66](https://github.com/studiobimo/project-template/issues/66)) ([8996c79](https://github.com/studiobimo/project-template/commit/8996c799fd3fdee0dc0739f86ff97a02dd5b96d2))

## [0.9.0](https://github.com/studiobimo/project-template/compare/v0.8.0...v0.9.0) (2026-11-07)


### Features

* **devtools:** deploy production only, without a development environment or a develop branch ([#61](https://github.com/studiobimo/project-template/issues/61)) ([889dcd6](https://github.com/studiobimo/project-template/commit/889dcd63f4917b733bb45799e52d8d6167be1e61))
* **devtools:** make every workspace package extend the full shared config ([#64](https://github.com/studiobimo/project-template/issues/64)) ([c74f561](https://github.com/studiobimo/project-template/commit/c74f561b3d48803db5f3e8d287faba4bcfc89879))

## [0.8.0](https://github.com/studiobimo/project-template/compare/v0.7.0...v0.8.0) (2026-11-07)


### ⚠ BREAKING CHANGES

* **devtools:** deploy to development and production, named after their branches ([#58](https://github.com/studiobimo/project-template/issues/58))

### Features

* **devtools:** build, budget and deploy more than one app in a workspace ([#56](https://github.com/studiobimo/project-template/issues/56)) ([0a4f911](https://github.com/studiobimo/project-template/commit/0a4f911cb6349736a256d53df33b2bd0b358c026))
* **devtools:** deploy to development and production, named after their branches ([#58](https://github.com/studiobimo/project-template/issues/58)) ([08449a2](https://github.com/studiobimo/project-template/commit/08449a200df3f7d9c0f0031f64b1a9b1ee15bce6))

## [0.7.0](https://github.com/studiobimo/project-template/compare/v0.6.0...v0.7.0) (2026-11-07)


### Features

* **ci:** report outdated mise tools weekly ([#50](https://github.com/studiobimo/project-template/issues/50)) ([13a19b9](https://github.com/studiobimo/project-template/commit/13a19b98f0b6659bd631809febfb1a08b6671881))


### Bug Fixes

* **ci:** let a project name its own dependabot target branch ([#46](https://github.com/studiobimo/project-template/issues/46)) ([7f40e9c](https://github.com/studiobimo/project-template/commit/7f40e9cea1302003834add53c1edab135cab9191))
* **devtools:** leave src/components/ui out of the eslint config ([#48](https://github.com/studiobimo/project-template/issues/48)) ([c4c3d46](https://github.com/studiobimo/project-template/commit/c4c3d4608824903494bf2d33b5351429631cf685))
* **devtools:** skip badges in the description and list tailwindcss in the app ([#47](https://github.com/studiobimo/project-template/issues/47)) ([946e309](https://github.com/studiobimo/project-template/commit/946e30917aeb5a41ef5f2d8380b39c6d375b2ed1))
* **docs:** say what a private repository gets and stop naming release-please ([#49](https://github.com/studiobimo/project-template/issues/49)) ([d46b2f5](https://github.com/studiobimo/project-template/commit/d46b2f52f7c21bd66ab9d3c22b3a23cbcec2586c))

## [0.6.0](https://github.com/studiobimo/project-template/compare/v0.5.0...v0.6.0) (2026-11-02)


### Features

* **devtools:** install the playwright browser from one shared target ([#44](https://github.com/studiobimo/project-template/issues/44)) ([aef96a7](https://github.com/studiobimo/project-template/commit/aef96a7409851e896c3545de4bd47c2fac8c49a1))

## [0.5.0](https://github.com/studiobimo/project-template/compare/v0.4.1...v0.5.0) (2026-11-01)


### Features

* **devtools:** add required manifest entries and review override files ([#29](https://github.com/studiobimo/project-template/issues/29)) ([3c0698b](https://github.com/studiobimo/project-template/commit/3c0698b3c7cc163106178472b947ef71a96a8d77))
* **devtools:** add the cloudflare hosting profile ([#23](https://github.com/studiobimo/project-template/issues/23)) ([2f7f161](https://github.com/studiobimo/project-template/commit/2f7f16193d007d210856c04d6de32a4a73423ed3))
* **devtools:** add the gcp hosting profile ([#25](https://github.com/studiobimo/project-template/issues/25)) ([4ec4b65](https://github.com/studiobimo/project-template/commit/4ec4b65cb8713b6378de125560774b3b78120395))
* **devtools:** add the vite-react-tanstack profile ([#22](https://github.com/studiobimo/project-template/issues/22)) ([f83b0e5](https://github.com/studiobimo/project-template/commit/f83b0e53340c42b910347e2ebfb7982d9fc9bffe))
* **devtools:** deploy the cloudflare profile from github actions ([#26](https://github.com/studiobimo/project-template/issues/26)) ([bb5498a](https://github.com/studiobimo/project-template/commit/bb5498a5c8e1e49be7eeefc5fe533cefcd9e531c))
* **devtools:** hold issue titles to conventional commits ([#32](https://github.com/studiobimo/project-template/issues/32)) ([b90ac34](https://github.com/studiobimo/project-template/commit/b90ac34df441aaee02558b0048a1e1aa34af4e8e))
* **devtools:** let the web profiles run from an app directory ([#36](https://github.com/studiobimo/project-template/issues/36)) ([f57c60c](https://github.com/studiobimo/project-template/commit/f57c60cbbc4271fee82315c8f879b90634d3e0d6))
* **devtools:** run the gcp profile from an app directory ([#38](https://github.com/studiobimo/project-template/issues/38)) ([cb55194](https://github.com/studiobimo/project-template/commit/cb55194029c27ed767c7548982b07d4a44363930))
* **devtools:** share the eslint and vitest configs with workspace packages ([#37](https://github.com/studiobimo/project-template/issues/37)) ([6be3f06](https://github.com/studiobimo/project-template/commit/6be3f06eef6fd48a4d74f227d2d32325fa294fbc))


### Bug Fixes

* **deps:** refresh the check-jsonschema lock for certifi 2026.10.19 ([#28](https://github.com/studiobimo/project-template/issues/28)) ([8c8447f](https://github.com/studiobimo/project-template/commit/8c8447f7a45b4d83efb14165796adea518e00852))
* **devtools:** centralize the profiles' strings and pin the shadcn cli ([#33](https://github.com/studiobimo/project-template/issues/33)) ([301fe04](https://github.com/studiobimo/project-template/commit/301fe04bfb9f0c12597012567b3b05913a7b8f5f))
* **devtools:** keep a project's lines when a managed block loses its end marker ([#31](https://github.com/studiobimo/project-template/issues/31)) ([d9fa068](https://github.com/studiobimo/project-template/commit/d9fa068c5dc63d5ffa0c2ee37f6f277c47a8dbe6))
* **devtools:** leave the generated changelog out of typos ([#30](https://github.com/studiobimo/project-template/issues/30)) ([7cea7ca](https://github.com/studiobimo/project-template/commit/7cea7ca5066302eceaaf66d869c4a1b482ea01a2))

## [0.4.1](https://github.com/studiobimo/project-template/compare/v0.4.0...v0.4.1) (2026-10-10)


### Bug Fixes

* **devtools:** pass Spotless a String for the external sources exclude ([#19](https://github.com/studiobimo/project-template/issues/19)) ([0e57686](https://github.com/studiobimo/project-template/commit/0e5768609d7a743a015656c1e963367205c0d39a))

## [0.4.0](https://github.com/studiobimo/project-template/compare/v0.3.2...v0.4.0) (2026-10-09)


### Features

* **devtools:** add the java-gradle profile ([#17](https://github.com/studiobimo/project-template/issues/17)) ([b5ae8cd](https://github.com/studiobimo/project-template/commit/b5ae8cd98efd1053c8d5946511a5778f4a41ffa8))

## [0.3.2](https://github.com/studiobimo/project-template/compare/v0.3.1...v0.3.2) (2026-10-09)


### Bug Fixes

* **docs:** say a change to a managed file must be a fix or feat to ship ([#15](https://github.com/studiobimo/project-template/issues/15)) ([f8f3840](https://github.com/studiobimo/project-template/commit/f8f3840b12695d03884bf5ff03d0c4c3c7c0f758))

## [0.3.1](https://github.com/studiobimo/project-template/compare/v0.3.0...v0.3.1) (2026-10-09)


### Bug Fixes

* **devtools:** follow v1 for the hook rules and make the mise block stand alone ([#11](https://github.com/studiobimo/project-template/issues/11)) ([cd1b01a](https://github.com/studiobimo/project-template/commit/cd1b01a3189bfe315313d538e86016c3d406c9c9))

## [0.3.0](https://github.com/studiobimo/project-template/compare/v0.2.0...v0.3.0) (2026-10-09)


### Features

* **devtools:** pin the tools with mise ([#7](https://github.com/studiobimo/project-template/issues/7)) ([4dbd1df](https://github.com/studiobimo/project-template/commit/4dbd1df47318b5c75fa9a692dfcb9f05dfd8d52e))
* **devtools:** run the hooks with lefthook and commitlint ([#8](https://github.com/studiobimo/project-template/issues/8)) ([0918ebf](https://github.com/studiobimo/project-template/commit/0918ebf2d0b2308f0b2e922ef26ff62e357c3a1e))

## [0.2.0](https://github.com/studiobimo/project-template/compare/v0.1.0...v0.2.0) (2026-10-09)


### Features

* **devtools:** set up the repository on GitHub from init ([#4](https://github.com/studiobimo/project-template/issues/4)) ([9c46c68](https://github.com/studiobimo/project-template/commit/9c46c68f8379acbef8f0e934323d6cc381106eca))


### Documentation

* **readme:** add workflow status badges ([#5](https://github.com/studiobimo/project-template/issues/5)) ([47e9677](https://github.com/studiobimo/project-template/commit/47e9677517be4b413d888e4eca8fc84c580bca30))

## 0.1.0 (2026-10-09)


### Features

* add the project template ([fbb5de0](https://github.com/studiobimo/project-template/commit/fbb5de0d2234d98fc78f07d14eb7101eb43d16a9))

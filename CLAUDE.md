# Control4 ⇄ Modern Forms fan driver

@~/projects/.c4-shared/CLAUDE.md

Custom Control4 DriverWorks driver for Modern Forms (WAC Lighting) Gen 1–3 smart ceiling fans with integrated lights, over the fan's local HTTP API (JSON POSTs to `http://<fan>/mf`). It replaces the stock `wac_mf_fan_and_light_controller(v4).c4z`, whose Button Link connections do nothing: fan speed links and light links work with keypads and their LEDs, and state follows the Modern Forms app, remote and wall control. Personal project for one home, public under Apache-2.0. Process comes from the Hue project (`~/projects/c4-hue-driver`, read-only reference: never change it from a session here).

Specification: `docs/v1-design.md` (decision index first); feature contracts `docs/*-design.md`; research `docs/*-research.md`, `docs/edge-cases-*.md`; index `docs/README.md`; current state `docs/status.md` (update when it changes).

## Hard rules

- **No Modern Forms API fields invented**: a field is verified by a primary source (the `aiomodernforms` source, Home Assistant's `modern_forms` integration) or a read-only query of the fan, and the docs say which. WAC's Gen 1–3 API reference is confidential and forbids reverse engineering: never copy from it, never put its PDFs in the repo. Gen 4 fans use another protocol and are out unless a contract says otherwise.
- **No one-off tooling in a shipped driver** (#45): before adding an action, property, report or module ask whether a dealer other than this house would use it after the first install. House facts come from `tools/`, the dev loop or Windows-session reads.
- Targets: Control4 OS 3.x and 4.x (minimum 3.3.0, #6), Lua 5.1 only, documented APIs only. `<replaces>` is forbidden. Control4 must keep working when the vendor cloud is down.
- **The bedroom keypad's LED scripts and its 1-second settle Timer change only via its migration contract** (`docs/migration-design.md`); never edit them otherwise.
- Never commit secrets or private data: no LAN addresses, MACs, fan client ids, room or project names, keys or certificates. Placeholders (`docs/scaffold-design.md` section 2): 10.0.2.151 fan, 10.0.2.10 controller, 192.0.2.7 VM, 00:00:5e:00:53:01 MAC, MF_00005E005301 client id.
- Never print or commit the dev key (`~/.config/c4-modernforms-driver/devkey`); never hand a `--dev` package to anyone. Never install a dev build as the production driver.
- Probe writes (K11–K15, `tools/mf_probe.py`) run only after the owner has been told what the fan will do and for how long; each restores the state it found. Reads are free.
- Never serve `build/release/`; serve single packages only (`tools/build.sh --serve`, #214), and stop the server afterwards.
- Deploy only through a GitHub release (`docs/cicd-gitops-design.md`); always update in place in Composer, never delete and re-add a device.

## Repo facts

- GitHub: corytron/c4-modernforms-driver, project board 2 "Modern Forms driver" (`gh project item-add 2 --owner corytron --url <issue>`). Codenames in `.github/codenames.json`, meanings in `.github/codename-meanings.json` (`docs/codename-meanings-design.md`), added with the first build of a new X.Y.
- Layout: `src/modernforms_fan/` (driver.lua, driver.xml, www/), `src/common/`; `tests/` (busted, fake C4 in `tests/helpers/fake_c4.lua`, fixtures); `tools/`; `deploy/house.yaml`; `build/` (gitignored); `docs/`.
- Fan polling: 15 s idle, 2 s for 20 s after a change, one request in flight (the fan pushes nothing).
- Controller OS 3.4.3, Composer Pro 3.4.2; the house's one fan runs this driver (cutover: `docs/migration-design.md`).
- References: `~/c4-tools/reference/`; the Hue project's `docs/keypad-design.md`, `src/common/device.lua`, `docs/composer-remote.md`; the dev loop `docs/dev-loop.md` (`tools/devserver.py` port 8081, `tools/devctl.py`).

## Commands

- `tools/setup-checks.sh` once, then `tools/check.sh` before every commit (the four CI jobs; `--strict` in CI; `--only <name>...`). Alone: `luacheck src tests tools`; `busted tests`; `python3 -B -m unittest discover -s tools/tests`; `python3 tools/check_links.py` (`--unlinked`).
- `tools/build.sh` → `build/modernforms_fan.c4z`, `build/modernforms_breeze_fan.c4z`, `build/manifest.json`; `--dev` adds the dev loop. `JOBS=N` caps parallelism, `JOBS=1` is serial. Design new tools parallel from the start.
- Deploy: Release workflow (tag `vX.Y`) → PR sets `deploy/house.yaml` → `python3 tools/deploy.py start|done --devices N|failed --note|status|record --no-manifest`; brief in `build/release/<tag>/BRIEF.md` goes to the Windows session. After a release, `tools/changelog.py stamp`.

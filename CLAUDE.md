# asv-games: notes for Claude

Games cross-built as static AMIX (SVR4 m68k) programs and shipped as `pkgadd`
packages for Atari System V (ASV) on the TT030 and for AMIX. On ASV they run
through the amx module of the service pack (github slaapliedje/atari-sysv-sp1).
The README is the public description; this file is how to work here.

## Layout

- `fetch.sh`: gets each upstream at a pinned commit into `upstream/`, applies
  our patch, runs NetHack's host build (for its data files).
- `mkpkg.sh`: builds everything and writes `dist/*.pkg` (via `tools/asvpkg.py`).
- `common/env.sh`: toolchain paths (MANX, ASV_CROSS, AMIX_SYSROOT); override in
  the environment. `common/nhfix.h` and `common/rt.c`: what SVR4.0's headers and
  libc lack, plus wrappers for calls whose float return GCC reads from the wrong
  register.
- One directory per game (`nethack/`, `city/`, `bsdgames/`): build script, patch, pkginfo,
  README that is installed in `/opt/NAME/doc`.
- `upstream/`, `build/`, `dist/` are git-ignored. **Never commit upstream source**:
  the repo holds only patches, glue and scripts.

## Rules

- Build at **-O1**. GCC 15.2 for m68k miscompiled NetHack at -O2.
- Packages install under `/opt/NAME` with a link in `/usr/bin`; state goes in
  `/var/opt/NAME`. A world-writable directory must be sticky (1777): the sp1
  release gate (`release/permscan.py`) refuses it otherwise.
- Package names at most 9 characters, upper case (`NETHACK`, `TTYCITY`).
- One package per program or suite, built and versioned on its own (user's
  decision, 2026-12-05): NetHack, ttycity, vtcity, the BSD games, OpenUA. An
  OpenUA package carries the engine only: game data is copyrighted and never
  goes into a repo or package.
- ASV's shell is the 1992 SVR4 sh: no `test -e`, no `grep -E` (use egrep), no `\|`
  in grep. ASV's `head` has no `-c`.
- Each fix to an upstream program goes into that game's patch, with a line in the
  README's "What was changed". A bug that is upstream's own is worth reporting
  there; the user's PR rules apply (concise, how found, example, fix, draft to the
  user first).
- Commit messages and PR text: no claude.ai links and no `Claude-Session:` trailer;
  the `Co-Authored-By` line is fine. Commit or push only when the user asks.
- A release = a GitHub release with the three `.pkg` files; the sp1 card build
  (`~/dev/asv-release`, `release/mkpayload.sh`) takes exactly one
  `dist/nethack-*.pkg` from here.

## Testing

Test on emulation first, then the MiSTers, then (only when the user says so in
the conversation) the real TT.

- **Hatari** (`~/dev/hatari-tt/build/src/hatari`): TT, `--scsi 0=IMAGE`,
  `--scsi-net 4=slirp,hostfwd=tcp:2323-:23` for telnet, `--vme atw800` for the
  ATW800/2 and Xatw. Run it under `xvfb-run` with `WAYLAND_DISPLAY` unset and
  `SDL_VIDEODRIVER=x11`, or its window opens on the user's desktop (their pointer
  then reaches the guest and can stop the boot loader at `Boot:`).
  Images: the sp1 card (`~/dev/asv-release/out/HD0.bin`) or a patcher build
  (`~/dev/asv/sp1/builder`, e.g. `~/dev/asv/vanilla-test/full.img`). Telnet with
  `python3 ~/dev/asv/mister/tools/tn.py 127.0.0.1:2323 'cmd' ...` (root, no
  password; command lines over ~250 characters return nothing).
- **MiSTer** (TT030 core, `~/dev/mister`): `~/dev/mister/tools/tt030-run.sh up|down`.
  Use the headless second board for unattended runs; the main board is for
  anything the user must see or type. **Always shut ASV down
  (`shutdown -y -g0 -i0`) before loading another core**, or the next boot fscks.
  Never restart `falcon_fpu` under a running ASV.
- **Real TT**: read-only, only when the user invites it in the current
  conversation; never write its address anywhere. Keep files under `/tmp`.
- `pkill -f PATTERN` matches the calling shell too: use `pkill -x hatari`.

Details (addresses, open bugs, plans) are in this project's memory.

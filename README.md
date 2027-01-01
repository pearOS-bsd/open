# open

Runs Mac applications on pearOS:  `open Notes.app`,  `open -a TextEdit file.txt`.

- `open` — the launcher (installed as `/usr/local/bin/open`); `open-patch.py` rewrites the load commands of an application (AppKit/Cocoa -> `/open/AppKit`, stand-ins for libraries that would pull the real AppKit in).
- `gen-stubs.py`, `stubs-regenerate.sh`, `stubs-*.m` — the stand-in libraries.  `build-appkit.sh` builds `/open/AppKit` from the `AppKit` repository; `deploy.sh` builds and installs on a test VM.
- `build-appkit-bsd.sh` + `stubs-tbd/` — the same `/open/AppKit` built **on FreeBSD without a Mac** (clang for `x86_64-apple-macosx`, `ld64.lld`, the header tree of `dyld/tools/sdk` made from open sources, text stubs of the frameworks): `sh open/build-appkit-bsd.sh OUTDIR`. 2026-11-18: 241 objects compile, 13 of the sources do not yet (a few missing declarations), the dylib links (1.2 MB, 240 Objective-C classes exported, install name `/open/AppKit`, re-exports Foundation and UIFoundation). **Not run yet on a dyld.**
- With the sources of `UIFoundation` in the tree (`deploy.sh` copies them), `build-appkit.sh` builds our text system as `/open/UIFoundation`, re-exports it from `/open/AppKit` in place of the cache's and leaves out of AppKit the classes it has; `open-patch.py` points programs that link UIFoundation there too.  `UIFOUNDATION_DIR=none` keeps the cache's.  Not in `build-appkit-bsd.sh` yet.
- `nibdump.py`, `textsys.m`, `experiments/` — tools and experiments.

`stubs-extra.m` no longer holds the string constants that AppKit exports: `AppKit/decompiled/src/AppKitConstants.m` defines them with the values of the real AppKit (they were wrong in 70 cases and functions in 14).  Check of a build: `constants_dump` (AppKit repository, `decompiled/test`) built for pearOS and run under darwinator against `names.tsv` / `apple.tsv` of the `constants` workflow.

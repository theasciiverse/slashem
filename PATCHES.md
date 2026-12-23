# Changes from upstream

This is the Asciiverse packaging of SLASH'EM (Super Lotsa Added Stuff
Hack, Extended Magic), the NetHack variant by Warren Cheung, J. Ali
Harlow and the SLASH'EM development team.

SLASH'EM was developed in CVS on SourceForge and never had a git
repository of its own. Its history here is the CVS import at
github.com/osgamearchive/slashem (the `upstream` remote), up to
`0e2856a`, "Preparing for 0.0.8E0F1 release" (2006-12-30). On top of it
sits the release tarball, `slashem-source/0.0.8E0F1/se008e0f1.tar.gz`
from SourceForge (sha256
`e9bd3672c866acc5a0d75e245c190c689956319f192cb5d23ea924dd77e426c3`),
tagged `0.0.8E0F1`: it differs from the CVS commit only in expanded CVS
keywords and a stray `src/potion.c.orig`, both kept as released.

Why 0.0.8E0F1: it is the newest SLASH'EM release. It came out on the
same day as 0.0.7E7F3, the last of the 0.0.7 line (what Debian and most
servers carry), and adds the 0.0.8 development work: the dumplog
patch, the autoconf improvements and more bug fixes (`readme.txt`,
`history.txt`). CVS went on
for a year after it without another release; those commits, upstream's
`master` up to `02bc22b` (2007-12-30), are merged in on 2026-12-06: bug
fixes (selling a medical kit, the Lev status showing late for a ring of
levitation, "an a basilisk corpse", "the Rat King" when eating), the
macOS build fixes and configure's `--with-compression`. Upstream's first
of them raised the version to 0.0.8E0F2, so the game names itself that,
though 0.0.8E0F2 was never released.

Licence: the NetHack General Public License, `dat/license` (SPDX
`NGPL`), shipped in the archive. Its section 2a asks that changed files
say so, with the date: every file we changed carries a "Changed for the
Asciiverse, 2026-11-16" notice beside the change.

## From Debian

Debian packages 0.0.7E7F3 (`slashem` 0.0.7E7F3-15; its packaging is
the `debian` remote, salsa.debian.org/games-team/slashem). Its patches
that apply to 0.0.8E0F1 are here as their own commits, with their
authors:

- `fix-libpng15-ftbfs` (Iain Arnell): `png_jmpbuf()` in the OpenGL
  interface and `tile2png`
- `spelling-error` (Vincent Cheng): spelling in the man page and messages
- `reproducible-build` (Reiner Herrmann): C locale for the data library,
  `SOURCE_DATE_EPOCH` for the build date
- `slashem-add-FDECLs-c99` (Peter Fordham, from Fedora): declarations of
  `rename_area` and `remove_area`
- `slashem-c99` (Florian Weimer, from Fedora): more C99 declarations

Not taken: `slashem-debian` (Debian's own paths and setgid layout),
`pointer-truncation-bug-860393` and `clang_FTBFS_Wreturn-type` (they
patch the proxy and GTK interface files of 0.0.7, which 0.0.8E0F1 does
not have).

## Source

- **GCC 14 and later** (`src/potion.c`, `util/lev_comp.y`,
  `sys/share/lev_yacc.c`): `upgrade_obj()` passed an int where
  `artifact_name()` writes a short, so only its low bytes were set; it
  is a short now. The level compiler cast to `struct room_door *`, a tag
  that does not exist; `room_door` is a typedef.
- **Files** (`sys/unix/unixmain.c`, `include/unixconf.h`,
  `src/files.c`): no setgid playground. With `ASCIIVERSE` defined, the
  playground is `slashem` under `$XDG_STATE_HOME` (else
  `~/.local/state`), made on the first run with its `save` folder, the
  empty `record`, `logfile` and `perm` files the game locks by linking to
  them, and a first options file, `slashemrc`, with `OPTIONS=color`
  (SLASH'EM leaves colour off on Unix). The data libraries `nhshare` and
  `nhushare`, the licence and the Guidebook are read from the folder the
  binary is in (`/proc/self/exe`, `_NSGetExecutablePath`, else
  `argv[0]`), else from the folder the game was started in, else from
  `/usr/share/slashem` (the system packages), through the data file
  prefix; `PREFIXES_IN_USE` is turned on for that. `HACKDIR`,
  `NETHACKDIR` and `-d` still choose another playground. Options:
  without `~/.slashemrc`, `slashemrc` in the state folder is read.
- **Saves** (`include/config.h`): on Unix SLASH'EM compressed saves with
  `/usr/bin/compress`, which most systems no longer have; saving then
  stopped at "Exec to compress save/... failed." With `ASCIIVERSE` it
  uses its own compression (`INTERNAL_COMP`).
- **No seduction scene**: no sex content in the Asciiverse catalog, so
  the succubus and incubus seduction scene is built out with the game's
  own option (`--disable-seduce`), as in our UnNetHack. Two things that
  go with it are now under `SEDUCE` too: a nymph, succubus or incubus
  "looks shocked! I'm not that way!" at a leash (`src/apply.c`), and the
  conduct list's "You have remained celibate" (`src/cmd.c`). A nymph
  still "seduces you and you start taking off" your armour to steal it,
  the classic NetHack line; left as it is.

## Packaging (new files)

- `asciiverse/build.sh`: configures and builds in a copy of the tree,
  `out/build`, since the build writes into its source folders, and
  leaves `out/slashem`, `out/nhshare` and `out/nhushare`. tty interface
  only (no X11, Qt, GTK, SDL, OpenGL or proxy), the data librarian on,
  `--disable-seduce`, `--with-compression=no` (configure would
  otherwise pick the `bzip2` or `gzip` found at build time for saves;
  the script stops if one is configured), `-DASCIIVERSE` for our changes, `-std=gnu17`
  (SLASH'EM's old-style C does not build as C23). The game `JOBS` at a
  time, then the level compilers and data libraries serially. No
  Guidebook build (it needs nroff; the shipped `doc/Guidebook.txt` is
  used) and no `recover`.
- Release fixes (v0.0.8E0F1-av.2): configure is told `--with-owner=no
  --with-group=no` (its check for the owner ran `find . -user`, which
  failed in the Alpine container); `sys/autoconf/config.guess` and
  `config.sub` are GNU's 2024 versions (the 2005 ones did not know
  aarch64 Linux); on macOS each architecture builds on its own runner
  (macos-15-intel, macos-15), since the build runs the tools it
  compiles, and Apple clang's errors for old C habits (calls to
  undeclared functions, implicit int) are warnings again, as in GCC's
  C17. On a failed build the script prints the error lines.
- Release fixes (v0.0.8E0F1-av.3): configure is made to use POSIX regex
  (`ac_cv_type_struct_re_pattern_buffer=no`): musl has GNU's
  `struct re_pattern_buffer`, which configure took for GNU regex, but
  not `re_search()`.
- Release fixes (v0.0.8E0F1-av.4): the game links with the Makefile's
  `LFLAGS`, which never saw `LDFLAGS=-static`, so the Alpine build came
  out linked against musl's loader; `build.sh` now passes `LDFLAGS` as
  `LFLAGS`, and for a static build names the terminal library itself
  (`-lncursesw`, with `-ltinfo` where that is separate), since
  configure's own test cannot link statically and falls back to
  `-ltermcap`. The binary is stripped, and the workflow checks that the
  Linux one is static.
- `asciiverse/stage.sh`: the program, both data libraries, `license`,
  `Guidebook.txt`, README.md and this file in `stage/`, the av
  archive's contents.
- `asciiverse/nfpm.yaml`: .deb, .rpm, .apk and Arch packages:
  `/usr/bin/slashem`, the data in `/usr/share/slashem`, the licence in
  `/usr/share/doc/slashem`. No `.desktop` file or icon.
- `README.md`: the README in each archive, game first.
- `asciiverse/record-preview.py` and `asciiverse/slashem.cast`: the
  catalog preview.
- `asciiverse/slashem.toml`, `asciiverse/slashem.md`: the catalog
  manifest and store page, as drafts for hub.
- `.github/workflows/asciiverse-release.yml`: static Linux in Alpine
  (x86_64, aarch64; ncurses linked in), macOS (x86_64, arm64; system
  ncurses) and Windows (x86-64, ARM64; below), Linux system packages,
  on a `*-av.*` tag.
- `.gitignore`: `out/`, `out-win/`, `dist/`, `stage/`.

## Windows (from v0.0.8E0F1+20071230-av.3)

Windows x86-64 and ARM64 run SLASH'EM's own Windows console port
(`sys/winnt`, the tty interface drawing through the console), built on
Linux with cross compilers by `asciiverse/build-windows.sh`: MinGW-w64
gcc for x86-64, llvm-mingw clang for ARM64. Archives are
`slashem-<target>.zip` with `slashem.exe` beside `nhshare`,
`nhushare` and the keyboard handlers (`nhdefkey.dll`, `nh340key.dll`,
`nhraykey.dll`, from v0.0.8E0F1+20071230-av.4); they import only
Windows' own DLLs. Not tested on
Windows here (no Windows at hand); the catalog's smoke test runs it on
both.

The port's own makefile (`sys/winnt/Makefile.gcc`, 2005, run from cmd)
was tried on Windows runners on 2026-12-22 and stopped on today's
compilers (C23, lld). The script does without it:

- The data libraries are made on Linux by `asciiverse/build.sh`, whose
  tools (`makedefs`, `dgn_comp`, `lev_comp`) write C structs as they lie
  in memory; the game reads them back the same way. A `long` is 8 bytes
  on Linux and 4 on Windows, so the script builds in a copy of the tree
  in which the few `long` fields of those files are `int`:
  `struct version_info` (`global.h`), the quest text offsets
  (`qtext.h`, `makedefs.c`, `questpgr.c`), and a level's and an
  object's flags (`sp_lev.h`, `lev_main.c`, `sp_lev.c`). On Windows an
  `int` is a `long`'s size, so the game there is unchanged by it. The
  sizes and offsets of every struct in those files were compared for
  the Linux tools and both Windows targets (all equal), and a Linux game
  built from that copy was played on its data in wizard mode (quest
  text, the Oracle and the castle load).
- The Windows port's `ntconf.h` never reads configure's `autoconf.h`
  (only `unixconf.h` and its kin do, through `system.h`), so the script
  has it read last there, in the copy, as on Linux: the game is built
  with the features the data was built with, and with seduction left
  out (`--disable-seduce`). The script stops if `SEDUCE` is defined for
  Windows. configure's answers about Linux itself (`LINUX`, headers,
  POSIX regex, its `#undef WIN32`) are dropped from it first.
- The game is then compiled from that copy: the Linux build's list of
  game files without its Unix ones, and the Windows port's
  (`pcmain.c`, `pcsys.c`, `pcunix.c`, `random.c`, `nhlan.c`, `winnt.c`,
  `nttty.c`, `ntsound.c`) and the tty interface's, as `Makefile.gcc`
  lists them, with `-std=gnu17` for the K&R C.
- The keyboard handlers are built as DLLs from `sys/winnt`, as the
  port's makefile does (`-std=gnu89`: `nhraykey.c` has a parameter
  without a type, which clang no longer takes otherwise). The console
  port loads `nhdefkey.dll` at start and stops without it (exit 1, "unable to
  load keystroke handler"), which av.3's archives did: the catalog's
  smoke test caught it on both Windows targets.

Source changes for it (marked "Changed for the Asciiverse"):

- `sys/share/pcmain.c`: the data stays beside the program and what the
  player makes (saves, bones, level and lock files, the record, the
  options file) goes to the state folder, `%LOCALAPPDATA%\slashem`,
  through the port's file prefixes.
- `src/files.c`: the options file is `slashemrc` in the state folder,
  as on Linux and macOS (`defaults.nh` there still works).
- `sys/winnt/nttty.c`: when standard input or output is not the
  console (av or another program redirected it), the console's own
  `CONIN$` and `CONOUT$` are opened instead, as the port's disabled code
  beside it would; with a redirected input it never set up the console
  or loaded the keyboard handler.
- `sys/winnt/win32api.h`: today's Windows headers name a parameter
  `Protection` (`memoryapi.h`), which `youprop.h`'s macro of that name
  turned into an expression; the macro is set aside while they are
  read.
- `src/files.c`, `sys/share/pcmain.c`, `sys/winnt/nttty.c`:
  `<sys\stat.h>` and `<sys\types.h>` written with `/`, which Windows'
  compilers take as well and cross compilers need.

v0.0.8E0F1+20071230-av.2 first carried Windows, built without
configure's feature choices: seduction was in. Its two Windows zips were
taken off that release within the hour, before the catalog listed them;
av.3 is the first Windows release.

The macOS archives of this release are those of
v0.0.8E0F1+20071230-av.1, unchanged: GitHub's Mac runners were
oversubscribed and the release changes nothing on the Mac side
(`macos-carry` in the workflow).

## Not built

- The X11, Qt, GTK, GNOME, SDL, OpenGL, GEM and proxy interfaces,
  tiles, sound and `recover`.

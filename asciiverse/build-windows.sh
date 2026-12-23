#!/bin/sh
# Builds SLASH'EM's Windows console game on Linux, cross-compiled, into
# out-win/: slashem.exe and its two data libraries, nhshare and nhushare.
# Used by .github/workflows/asciiverse-release.yml, one target at a time:
#
#   CC=x86_64-w64-mingw32-gcc asciiverse/build-windows.sh
#   CC=aarch64-w64-mingw32-clang asciiverse/build-windows.sh   # llvm-mingw
#
# Needs what asciiverse/build.sh needs (it runs it) and the cross compiler.
#
# How: the data libraries hold files written by SLASH'EM's own tools
# (makedefs, dgn_comp, lev_comp), which write C structs as they are in
# memory, and the game reads them back the same way. Those tools run here,
# on Linux, where a long is 8 bytes; on Windows it is 4. So the build
# works in a copy of the tree in which the few fields of those files that
# are longs (the version header, the quest text offsets, a level's flags
# and an object's flags) are ints: on Windows, where int and long are the
# same size, the game is unchanged by that, and the tools on Linux then
# write the files as the Windows game reads them. asciiverse/build.sh
# builds the tools and the data libraries in that copy; the game is then
# compiled from the same copy with the Windows port's files (sys/winnt,
# sys/share) and the tty interface, as sys/winnt/Makefile.gcc lists them.
set -eu
cd "$(dirname "$0")/.."
ROOT="$PWD"
OUT="$ROOT/out-win"
T="$OUT/tree"
CC="${CC:?set CC to the cross compiler}"
rm -rf "$OUT" && mkdir -p "$T" "$OUT/obj"
tar --exclude=./.git --exclude=./out --exclude=./out-win --exclude=./dist --exclude=./stage -cf - . | (cd "$T" && tar -xf -)

# the longs in the data files become ints (above)
cd "$T"
sed -i 's/^\tunsigned long\t\(incarnation\|feature_set\|entity_count\|struct_sizes\);/\tunsigned int\t\1;/' include/global.h
sed -i 's/^\tlong\toffset, size;/\tint\toffset, size;/; s/^\tlong\toffset\[N_HDR\];/\tint\toffset[N_HDR];/' include/qtext.h
sed -i 's/^\tlong  oflags;/\tint   oflags;/; s/^\tlong flags;/\tint flags;/' include/sp_lev.h
sed -i 's/^long flgs;/int flgs;/' util/lev_main.c
sed -i 's/sizeof(long),/sizeof(qt_hdr.offset[0]),/; s/(sizeof(char)\*LEN_HDR + sizeof(long))/(sizeof(char)*LEN_HDR + sizeof(qt_hdr.offset[0]))/' util/makedefs.c
sed -i 's/^\tlong\tqt_offsets\[N_HDR\];/\tint\tqt_offsets[N_HDR];/; s/Fread(qt_offsets, sizeof(long),/Fread(qt_offsets, sizeof(qt_offsets[0]),/' src/questpgr.c
sed -i 's/^\tlong\tlev_flags;/\tint\tlev_flags;/' src/sp_lev.c
n=$(grep -c 'unsigned int' include/global.h)
[ "$n" -ge 4 ] || { echo "version_info not changed" >&2; exit 1; }
grep -q 'int	offset\[N_HDR\]' include/qtext.h || { echo "qtext.h not changed" >&2; exit 1; }
[ "$(grep -c '^	int  *\(oflags\|flags\);' include/sp_lev.h)" = 3 ] || { echo "sp_lev.h not changed" >&2; exit 1; }
grep -q '^int flgs;' util/lev_main.c || { echo "lev_main.c not changed" >&2; exit 1; }
[ "$(grep -c 'sizeof(qt_hdr.offset\[0\])' util/makedefs.c)" = 2 ] || { echo "makedefs.c not changed" >&2; exit 1; }
grep -q 'sizeof(qt_offsets\[0\])' src/questpgr.c || { echo "questpgr.c not changed" >&2; exit 1; }
grep -q '^	int	lev_flags;' src/sp_lev.c || { echo "sp_lev.c not changed" >&2; exit 1; }
# the Windows port's ntconf.h never reads configure's autoconf.h (only
# unixconf.h and its kin do, through system.h); it is read last there, so
# the game is built with the features the data was built with on Linux
# (and seduction left out, --disable-seduce)
sed -i 's|^#endif /\* NTCONF_H \*/$|#include "autoconf.h"\t/* Asciiverse: configure'"'"'s feature choices */\n#endif /* NTCONF_H */|' include/ntconf.h
grep -q '^#include "autoconf.h"' include/ntconf.h || { echo "ntconf.h not changed" >&2; exit 1; }

# tools, data libraries and the generated headers, on this machine
CC=cc sh asciiverse/build.sh
B="$T/out/build"

# the game, for Windows: the Linux build's list of game files without
# its Unix ones, then the Windows port's and the tty interface's
cd "$B/src"
# configure's answers: the game's features stay as on Linux (the data
# was built with them, and seduction stays out), its answers about this
# machine's system go (Linux, POSIX regex, headers, and its #undef WIN32)
grep -v -E '^#(define|undef) (HAVE_[A-Z0-9_]*|LINUX|SYSV|BSD|PACKAGE_[A-Z_]*|STDC_HEADERS|YYTEXT_POINTER|POSIX_REGEX|USE_REGEX_MATCH|GNU_REGEX|CYGWIN32|WIN32|STRNCMPI)( |$)' \
  ../include/autoconf.h > ../include/autoconf.win
mv ../include/autoconf.win ../include/autoconf.h
grep -q '^#undef SEDUCE' ../include/autoconf.h || { echo "SEDUCE not undefined" >&2; exit 1; }
printf '#include "hack.h"\n#ifdef SEDUCE\n#error SEDUCE is on\n#endif\n#ifndef WIN32\n#error not WIN32\n#endif\n' > "$OUT/check.c"
$CC -E -std=gnu17 -I../include -I../sys/winnt -DWIN32CON -DDLB -DASCIIVERSE "$OUT/check.c" > /dev/null
CORE=$(ls *.o | sed 's/\.o$//' | grep -v -E '^(unix|ioctl|getline|termcap|topl|wintty)')
SRCS=""
for c in $CORE; do SRCS="$SRCS src/$c.c"; done
SRCS="$SRCS sys/share/pcmain.c sys/share/pcsys.c sys/share/pcunix.c sys/share/random.c sys/share/nhlan.c"
SRCS="$SRCS sys/winnt/winnt.c sys/winnt/nttty.c sys/winnt/ntsound.c"
SRCS="$SRCS win/tty/getline.c win/tty/termcap.c win/tty/topl.c win/tty/wintty.c"
for f in $SRCS; do
  o="$OUT/obj/$(basename "$f" .c).o"
  $CC -c -O2 -std=gnu17 -w -I../include -I../sys/winnt -DWIN32CON -DDLB -DASCIIVERSE "$B/$f" -o "$o"
done
$CC -s -o "$OUT/slashem.exe" "$OUT"/obj/*.o -lwinmm
# the keyboard handlers the console port loads beside the program
# (nhdefkey.dll, and the two the altkeyhandler option can pick); without
# nhdefkey.dll it stops at start
for k in nhdefkey nh340key nhraykey; do
  $CC -shared -s -O2 -std=gnu89 -w -I../include -I../sys/winnt -DWIN32CON -DDLB -DASCIIVERSE \
    "$B/sys/winnt/$k.c" -o "$OUT/$k.dll"
done
cp "$T/out/nhshare" "$T/out/nhushare" "$OUT/"
ls -l "$OUT/slashem.exe" "$OUT"/*.dll "$OUT/nhshare" "$OUT/nhushare"

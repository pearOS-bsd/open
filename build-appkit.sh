#!/bin/sh
# Builds AppKit.framework's binary (a Mach-O dylib) from appkit/decompiled/src plus the open backend (libwsclient): run on a Mac.
#   sh open/build-appkit.sh OUTDIR      (from the tree that deploy.sh assembles: include/ with the headers of WindowServer and SkyLight, src/ the client library, appkit/, open/, coreui/)
set -e
OUT="${1:?output directory}"; R="$(cd "$(dirname "$0")/.." && pwd)"; mkdir -p "$OUT/o"
S="$R/appkit/decompiled/src"; WSRV="${WINDOWSERVER_DIR:-$R}"
# the text system: our UIFoundation (built as /open/UIFoundation) when its sources are there, else the one of the cache (UIFOUNDATION_DIR=none forces the cache's)
U="${UIFOUNDATION_DIR:-$R/uifoundation}"; OWN=; DEFS=
if [ -d "$U/src" ]; then
  mkdir -p "$OUT/uif"; uobjs=
  for f in "$U"/src/*.m; do o="$OUT/uif/$(basename "$f" .m).o"; arc=-fobjc-arc; grep -q 'compile without ARC\|compiled without ARC' "$f" && arc=-fno-objc-arc
    cc -arch x86_64 $arc -Wno-everything -c "$f" -o "$o" || echo "FAILED uifoundation $(basename "$f")"; uobjs="$uobjs $o"; done
  cc -arch x86_64 -dynamiclib -install_name /open/UIFoundation -o "$OUT/UIFoundation" $uobjs -framework Foundation -framework CoreFoundation -framework CoreGraphics -framework CoreText
  OWN="$(nm -gU "$OUT/UIFoundation" | sed -n 's/.* _OBJC_CLASS_\$_//p')"; DEFS=-DOPEN_OWN_UIFOUNDATION
fi
for f in "$S"/*.m; do b=$(basename "$f" .m); [ "$b" = NSSliderAccessoryBehavior ] && continue
  if [ "$DEFS" ]; then echo "$OWN" | grep -qx "$b" && continue		# ours has this class
  else grep -qx "$b" "$R/open/uifoundation-classes.txt" && continue; fi	# these classes live in UIFoundation (the cache): the real ones are used
  cc -arch x86_64 -fobjc-arc -Wno-everything $DEFS -I"$S" -I"$WSRV/include" -I"${SKYLIGHT_DIR:-$R}/include" -I"$R/coreui" -c "$f" -o "$OUT/o/$b.o" || echo "FAILED $b"; done
for f in car bvg bitmap lzfse/lzfse_decode lzfse/lzfse_decode_base lzfse/lzfse_fse lzfse/lzvn_decode_base; do cc -arch x86_64 -Wno-everything -std=c99 -D_DEFAULT_SOURCE -I"$R/coreui" -I"$R/coreui/lzfse" -c "$R/coreui/$f.c" -o "$OUT/o/coreui_$(basename $f).o" || echo "FAILED coreui $f"; done
cc -arch x86_64 -fobjc-arc -Wno-everything -I"$S" -c "$R/appkit/decompiled/test/stubs.m" -o "$OUT/o/stubs.o"
for c in client compositor_sw region ipc evrec buffer; do cc -arch x86_64 -Wno-everything -DWS_DARWIN_ON_BSD -I"$WSRV/include" -I"${SKYLIGHT_DIR:-$R}/include" -c "$WSRV/src/$c.c" -o "$OUT/o/ws_$c.o"; done
[ -f "$R/open/stubs-extra.m" ] && cc -arch x86_64 -fobjc-arc -Wno-everything -c "$R/open/stubs-extra.m" -o "$OUT/o/stubs_extra.o"
if [ "$DEFS" ]; then UIF="-Wl,-reexport_library,$OUT/UIFoundation"; else UIF="-F/System/Library/PrivateFrameworks -Wl,-reexport_framework,UIFoundation"; fi
cc -arch x86_64 -dynamiclib -install_name /open/AppKit -Wl,-reexport_framework,Foundation -framework Foundation -framework CoreGraphics -framework CoreFoundation $UIF -Wl,-undefined,dynamic_lookup -o "$OUT/AppKit" "$OUT"/o/*.o
echo built "$OUT/AppKit"
# /open/Cocoa: the umbrella of our AppKit (apps that link Cocoa get ours + Foundation)
echo "" > "$OUT/empty.c"; cc -arch x86_64 -dynamiclib -install_name /open/Cocoa -Wl,-reexport_library,"$OUT/AppKit" -Wl,-reexport_framework,Foundation -o "$OUT/Cocoa" "$OUT/empty.c"
# stand-ins for libraries that would pull the real AppKit into the process (open-patch.py points the load commands here): one dylib per library, from open/stubs-lib-NAME.m
for f in "$R"/open/stubs-lib-*.m; do [ -f "$f" ] || continue; n=$(basename "$f" .m); n=${n#stubs-lib-}
  cc -arch x86_64 -fobjc-arc -Wno-everything -dynamiclib -install_name /open/stub-$n -framework Foundation -o "$OUT/stub-$n" "$f"; done

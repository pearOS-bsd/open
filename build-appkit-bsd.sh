#!/bin/sh
# Builds /open/AppKit (a Mach-O dylib for macOS, x86_64) ON FreeBSD, without a Mac and without a file of Apple's: clang for the target x86_64-apple-macosx, ld64.lld, the header tree of dyld/tools/sdk
# (open sources) and text stubs of the frameworks (open/stubs-tbd: install names only, `-undefined dynamic_lookup` leaves the symbols to the dyld at run time).
#   UIFOUNDATION=own (default): the text system is pearOS' (repository UIFoundation, built as /open/UIFoundation and re-exported); UIFOUNDATION=mac: the one of the Mac's shared cache.
#   Without the UIFoundation sources next to this repository (or in UIFOUNDATION_DIR) the Mac's is used too.
#   sh open/build-appkit-bsd.sh OUTDIR       needs: SDK_WORK (default /root/oss: tools/sdk scripts already run), the repositories next to this one (AppKit, WindowServer, SkyLight, CoreUI, Foundation, CoreGraphics, dyld)
set -e
OUT="${1:?output directory}"; H="$(cd "$(dirname "$0")" && pwd)"; P="$(dirname "$H")"; W="${SDK_WORK:-/root/oss}"; I="$W/sdk/usr/include"
RES=$(ls -d /usr/local/llvm*/lib/clang/*/include 2>/dev/null | tail -1); LD=$(ls /usr/local/llvm*/bin/ld64.lld 2>/dev/null | tail -1)
R="$W/sdk/ravyn"; ST="$W/sdk/stubs"; S="$P/AppKit/decompiled/src"; mkdir -p "$OUT/o" "$OUT/fw"
# the headers: the tree, ravynOS' Foundation / CoreGraphics (MIT) patched, the stubs of CoreText / CoreImage
rm -rf "$R" "$ST"; mkdir -p "$R/Foundation" "$R/CoreGraphics" "$ST/CoreText" "$ST/CoreImage" "$ST/CoreServices"
cp -R "$P/Foundation/upstream/ravynos-Foundation/Headers/Foundation"/* "$R/Foundation/"; cp "$P/CoreGraphics/upstream/ravynos-CoreGraphics"/*.h "$R/CoreGraphics/"
python3 "$P/dyld/tools/sdk/patch-foundation-headers.py" "$R" >/dev/null
# ravynOS' CoreGraphics headers say `typedef float CGFloat` and spell `float` in the drawing prototypes; Apple's CGFloat is a double on 64 bits, and every call into the Mac's CoreGraphics (CGRect, CGContext*) and
# every NSRect of Foundation needs it (with float the frames came out as NaN and CGBitmapContextCreate crashed); the same patch as apps/controlcenter-cocoa/build-bsd.sh
grep -rl "typedef float CGFloat;" "$R" | while read f; do sed -i.bak "s/typedef float CGFloat;/typedef double CGFloat;/" "$f"; rm -f "$f.bak"; done
python3 - "$R/CoreGraphics" <<'PY'
import re, sys, glob
for f in glob.glob(sys.argv[1] + "/*.h"):
    s = open(f, errors="replace").read()
    t = "\n".join(l if re.search(r"typedef (float|double) CGFloat;", l) else re.sub(r"\bfloat\b", "CGFloat", l) for l in s.split("\n"))
    # ravynOS' inline geometry functions are not Apple's (CGRectIntersectsRect and CGRectContainsPoint counted the far edges, CGRectIsNull compared with ==): declarations only, the
    # CoreGraphics of the system answers (it exports them all); CGFloat is a double, and so are its limits
    if f.endswith("/CGGeometry.h"):
        t = re.sub(r"^static (?:inline )?(\w+ (?!CG(?:Rect|Point|Size)Make\b)\w+\([^)]*\)) ?\{\n.*?^\}", r"\1;", t, flags=re.M | re.S)
        t = t.replace("CGFLOAT_MIN FLT_MIN", "CGFLOAT_MIN DBL_MIN").replace("CGFLOAT_MAX FLT_MAX", "CGFLOAT_MAX DBL_MAX")
    if t != s: open(f, "w").write(t)
PY
cp "$P/dyld/tools/sdk/stubs/CoreText/CoreText.h" "$ST/CoreText/"; cp "$P/dyld/tools/sdk/stubs/CoreImage.h" "$ST/CoreImage/CoreImage.h"; for h in CoreServices/CoreServices.h objc_size_alignment.h; do echo "/* stub */" > "$ST/$h"; done
T="--target=x86_64-apple-macosx14.0 -DXNU_PLATFORM_MacOSX -nostdinc -isystem $RES -isystem $I"
OBJC="$T -x objective-c -fobjc-runtime=macosx-14.0 -fobjc-arc -isystem $R -isystem $ST -Wno-everything -Werror=implicit-function-declaration -Werror=int-conversion -include $H/bsd-decls.h -include $H/bsd-objc-decls.h -O1 -I$S -I$P/CoreUI -I$P/WindowServer/include -I$P/SkyLight/include"
ok=0; bad=0; : > "$OUT/compile-failed.txt"
for fw in Foundation CoreFoundation CoreGraphics CoreText UIFoundation; do mkdir -p "$OUT/fw/$fw.framework"; cp "$H/stubs-tbd/$fw.tbd" "$OUT/fw/$fw.framework/"; done
# our UIFoundation first: the classes it has are left out of AppKit
U="${UIFOUNDATION_DIR:-$P/UIFoundation}"; OWN=; DEFS=
if [ "${UIFOUNDATION:-own}" = own ] && [ -d "$U/src" ]; then
	mkdir -p "$OUT/uif"; NM=$(ls /usr/local/llvm*/bin/llvm-nm 2>/dev/null | tail -1); uobjs=
	for f in "$U"/src/*.m; do b=$(basename "$f" .m); arc=-fobjc-arc; grep -q 'compile without ARC\|compiled without ARC' "$f" && arc=-fno-objc-arc
		cc $OBJC $arc -c "$f" -o "$OUT/uif/$b.o" 2>"$OUT/uif/$b.err" || { echo "FAILED uifoundation $b"; grep -m3 error: "$OUT/uif/$b.err"; exit 1; }
		uobjs="$uobjs $OUT/uif/$b.o"; done
	$LD -arch x86_64 -platform_version macos 12.0 14.0 -dylib -install_name /open/UIFoundation -undefined dynamic_lookup -F"$OUT/fw" -L"$P/darwinator/tests/macho-toolchain" -L"$P/darwinator/tests/macho-toolchain/objc" -lSystem -lobjc \
		-framework Foundation -framework CoreFoundation -framework CoreGraphics -framework CoreText -o "$OUT/UIFoundation" $uobjs
	OWN=$("${NM:?llvm-nm of the llvm package}" -gU "$OUT/UIFoundation" | sed -n 's/.* _OBJC_CLASS_\$_//p'); DEFS=-DOPEN_OWN_UIFOUNDATION; OBJC="$OBJC $DEFS"
	echo "UIFoundation: pearOS' ($(echo "$OWN" | wc -l | tr -d ' ') classes)"
else echo "UIFoundation: the Mac's"; fi
for f in "$S"/*.m; do b=$(basename "$f" .m); [ "$b" = NSSliderAccessoryBehavior ] && continue
	if [ "$DEFS" ]; then echo "$OWN" | grep -qx "$b" && continue		# ours has this class
	else grep -qx "$b" "$H/uifoundation-classes.txt" 2>/dev/null && continue; fi	# these classes live in UIFoundation (the cache): the real ones are used
	if cc $OBJC -c "$f" -o "$OUT/o/$b.o" 2>"$OUT/o/$b.err"; then ok=$((ok+1)); rm -f "$OUT/o/$b.err"; else bad=$((bad+1)); echo "$b" >> "$OUT/compile-failed.txt"; fi
done
echo "objects: $ok compiled, $bad failed (list in $OUT/compile-failed.txt)"
for f in car bvg bitmap lzfse/lzfse_decode lzfse/lzfse_decode_base lzfse/lzfse_fse lzfse/lzvn_decode_base; do cc $T -std=c99 -D_DEFAULT_SOURCE -Wno-everything -O1 -I"$P/CoreUI" -I"$P/CoreUI/lzfse" -c "$P/CoreUI/$f.c" -o "$OUT/o/coreui_$(basename $f).o" 2>/dev/null || echo "FAILED coreui $f"; done
for c in client compositor_sw region ipc evrec buffer; do cc $T -std=c99 -D_DEFAULT_SOURCE -DWS_DARWIN_ON_BSD -Wno-everything -O1 -I"$P/WindowServer/include" -I"$P/SkyLight/include" -c "$P/WindowServer/src/$c.c" -o "$OUT/o/ws_$c.o" 2>/dev/null || echo "FAILED ws $c"; done
for x in "$P/AppKit/decompiled/test/stubs.m" "$H/stubs-extra.m"; do [ -f "$x" ] && { cc $OBJC -c "$x" -o "$OUT/o/$(basename "$x" .m).o" 2>/dev/null || echo "FAILED $x"; }; done
if [ "$DEFS" ]; then UIF="-reexport_library $OUT/UIFoundation"; else UIF="-reexport_framework UIFoundation"; fi
$LD -arch x86_64 -platform_version macos 12.0 14.0 -dylib -install_name "${INSTALL_NAME:-/open/AppKit}" -undefined dynamic_lookup -F"$OUT/fw" -L"$P/darwinator/tests/macho-toolchain" -L"$P/darwinator/tests/macho-toolchain/objc" -lSystem -lobjc \
	-reexport_framework Foundation -framework CoreFoundation -framework CoreGraphics $UIF -o "$OUT/AppKit" "$OUT"/o/*.o
file "$OUT/AppKit" | cut -c1-120; ls -la "$OUT/AppKit" | awk '{print $5, "bytes"}'
# /open/Cocoa: the umbrella of our AppKit (apps that link Cocoa get ours + Foundation)
SR="$OUT/sysroot"; rm -rf "$SR"; for p in System/Library/Frameworks/Foundation.framework/Versions/C/Foundation System/Library/PrivateFrameworks/UIFoundation.framework/Versions/A/UIFoundation; do mkdir -p "$SR/$(dirname $p)"; n=$(basename $p); cp "$H/stubs-tbd/$n.tbd" "$SR/$p.tbd"; done   # lld finds the re-exports of /open/AppKit by install name only under a sysroot
if [ "$DEFS" ]; then mkdir -p "$SR/open"; cp "$OUT/UIFoundation" "$SR/open/"; UIF=; fi		# /open/AppKit re-exports ours itself
$LD -arch x86_64 -platform_version macos 12.0 14.0 -dylib -install_name /open/Cocoa -undefined dynamic_lookup -syslibroot "$SR" -F"$OUT/fw" -L"$P/darwinator/tests/macho-toolchain" -lSystem -reexport_framework Foundation $UIF -reexport_library "$OUT/AppKit" -o "$OUT/Cocoa" 2>&1 | grep -v "ld64.lld: warning" | head -3
# stand-ins for libraries that would pull the real AppKit into the process (open-patch.py points the load commands there): one dylib per open/stubs-lib-NAME.m
for f in "$H"/stubs-lib-*.m; do [ -f "$f" ] || continue; n=$(basename "$f" .m); n=${n#stubs-lib-}
	cc $OBJC -c "$f" -o "$OUT/stub-$n.o" 2>/dev/null && $LD -arch x86_64 -platform_version macos 12.0 14.0 -dylib -install_name /open/stub-$n -undefined dynamic_lookup -F"$OUT/fw" -L"$P/darwinator/tests/macho-toolchain" -L"$P/darwinator/tests/macho-toolchain/objc" -lSystem -lobjc -framework Foundation -o "$OUT/stub-$n" "$OUT/stub-$n.o" 2>&1 | grep -v "ld64.lld: warning" | head -3
done
ls "$OUT"/Cocoa "$OUT"/stub-* 2>&1 | head

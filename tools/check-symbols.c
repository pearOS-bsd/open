/* Reads symbol names (nm -u) and prints those that Foundation, CoreFoundation, CoreGraphics and CoreText of this Mac do not export: in /open (built with -undefined dynamic_lookup) a
 * call of such a symbol goes to address 0.  Run on a Mac: clang -o check-symbols check-symbols.c && ./check-symbols < symbols.txt */
#include <dlfcn.h>
#include <stdio.h>
#include <string.h>
int main(void) {
    char l[512];
    dlopen("/System/Library/Frameworks/Foundation.framework/Foundation", RTLD_NOW); dlopen("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", RTLD_NOW); dlopen("/System/Library/Frameworks/CoreText.framework/CoreText", RTLD_NOW);
    while (fgets(l, sizeof l, stdin)) { l[strcspn(l, "\n")] = 0; char *v = strstr(l, "$INODE64"); if (v) *v = 0;    /* x86_64's name of stat and friends; the runner is arm64 */
        if (l[0] == '_' && !dlsym(RTLD_DEFAULT, l + 1)) puts(l); }
    return 0;
}

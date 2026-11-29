/* Declarations that the header tree of the FreeBSD build (dyld/tools/sdk, ravynOS' CoreGraphics / Foundation) lacks: without them clang took each of these functions as returning int,
 * and their pointers came back cut to 32 bits (CGColorSpaceCreateWithName gave 0x3cb5490 for 0x6000_03cb5490: CGBitmapContextCreate crashed).  The prototypes are Apple's public ones
 * (the SDK documentation); build-appkit-bsd.sh includes this file in every object and builds with -Werror=implicit-function-declaration so that a missing one stops the build. */
#pragma once
#include <CoreFoundation/CoreFoundation.h>
#include <CoreGraphics/CoreGraphics.h>
#include <spawn.h>
#ifndef __COREFOUNDATION_CFATTRIBUTEDSTRING__
typedef const struct __CFAttributedString *CFAttributedStringRef;
#endif
CFAttributedStringRef CFAttributedStringCreate(CFAllocatorRef alloc, CFStringRef str, CFDictionaryRef attributes);
CGColorRef CGColorCreateSRGB(CGFloat red, CGFloat green, CGFloat blue, CGFloat alpha);
CFStringRef CGColorSpaceCopyName(CGColorSpaceRef space);
CGColorSpaceRef CGColorSpaceCreateWithName(CFStringRef name);
void CGContextDrawLinearGradient(CGContextRef c, CGGradientRef gradient, CGPoint startPoint, CGPoint endPoint, uint32_t options);
CGGradientRef CGGradientCreateWithColorComponents(CGColorSpaceRef space, const CGFloat *components, const CGFloat *locations, size_t count);
void CGGradientRelease(CGGradientRef gradient);
CGMutablePathRef CGPathCreateMutableCopyByTransformingPath(CGPathRef path, const CGAffineTransform *transform);
CGPathRef CGPathCreateWithRoundedRect(CGRect rect, CGFloat cornerWidth, CGFloat cornerHeight, const CGAffineTransform *transform);
int posix_spawn(pid_t *pid, const char *path, const posix_spawn_file_actions_t *fa, const posix_spawnattr_t *attr, char *const argv[], char *const envp[]);
int posix_spawn_file_actions_init(posix_spawn_file_actions_t *fa);
int posix_spawn_file_actions_addopen(posix_spawn_file_actions_t *fa, int fd, const char *path, int oflag, mode_t mode);
int posix_spawn_file_actions_adddup2(posix_spawn_file_actions_t *fa, int fd, int newfd);

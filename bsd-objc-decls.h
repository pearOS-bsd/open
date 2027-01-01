/* What the Objective-C of /open (AppKit and pearOS' UIFoundation) uses and the header tree of the FreeBSD build lacks (dyld/tools/sdk: ravynOS' Foundation and CoreGraphics headers are older).  The declarations are
 * Apple's public ones (the SDK documentation); they add nothing at run time, where Apple's frameworks answer.  build-appkit-bsd.sh includes this file in every Objective-C object. */
#pragma once
#import <Foundation/Foundation.h>

typedef NSString *NSAttributedStringKey;
typedef NSString *NSNotificationName;

#define NSRectEdgeMinX NSMinXEdge
#define NSRectEdgeMinY NSMinYEdge
#define NSRectEdgeMaxX NSMaxXEdge
#define NSRectEdgeMaxY NSMaxYEdge

enum { NSPointerFunctionsStrongMemory = 0, NSPointerFunctionsObjectPointerPersonality = 2 << 8 };

typedef NSUInteger NSStringEnumerationOptions;
enum {
    NSStringEnumerationByLines = 0, NSStringEnumerationByParagraphs = 1, NSStringEnumerationByComposedCharacterSequences = 2, NSStringEnumerationByWords = 3,
    NSStringEnumerationBySentences = 4, NSStringEnumerationReverse = 1UL << 8, NSStringEnumerationSubstringNotRequired = 1UL << 9, NSStringEnumerationLocalized = 1UL << 10
};

@interface NSMapTable (UIFBuild)
@property (readonly) NSUInteger count;
- (NSEnumerator *)objectEnumerator;
@end

@interface NSCoder (UIFBuild)
- (id)decodeObjectOfClass:(Class)aClass forKey:(NSString *)key;
- (id)decodeObjectOfClasses:(NSSet *)classes forKey:(NSString *)key;
@end

@interface NSAttributedString (UIFBuild)
- (void)enumerateAttribute:(NSString *)attrName inRange:(NSRange)enumerationRange options:(NSUInteger)opts usingBlock:(void (^)(id value, NSRange range, BOOL *stop))block;
- (void)enumerateAttributesInRange:(NSRange)enumerationRange options:(NSUInteger)opts usingBlock:(void (^)(NSDictionary *attrs, NSRange range, BOOL *stop))block;
@end

@interface NSFileWrapper (UIFBuild)
- (instancetype)initWithURL:(NSURL *)url options:(NSUInteger)options error:(NSError **)outError;
- (instancetype)initWithPath:(NSString *)path;
@property (readonly, getter=isRegularFile) BOOL regularFile;
- (instancetype)initRegularFileWithContents:(NSData *)contents;
- (instancetype)initDirectoryWithFileWrappers:(NSDictionary *)childrenByPreferredName;
- (instancetype)initWithSerializedRepresentation:(NSData *)serializeRepresentation;
- (NSString *)addFileWrapper:(NSFileWrapper *)child;
- (NSString *)addRegularFileWithContents:(NSData *)data preferredFilename:(NSString *)fileName;
@property (copy) NSString *preferredFilename;
@property (readonly, getter=isDirectory) BOOL directory;
@property (readonly, copy) NSDictionary *fileWrappers;
@property (readonly, copy) NSData *regularFileContents;
@property (readonly, copy) NSData *serializedRepresentation;
@end

@interface NSMapTable (UIFBuildClass)
+ (NSMapTable *)mapTableWithKeyOptions:(NSUInteger)keyOptions valueOptions:(NSUInteger)valueOptions;
@end

@interface NSString (UIFBuild)
- (void)enumerateSubstringsInRange:(NSRange)range options:(NSStringEnumerationOptions)opts usingBlock:(void (^)(NSString *substring, NSRange substringRange, NSRange enclosingRange, BOOL *stop))block;
@end

@interface NSObject (UIFBuildObserving)
- (void)removeObserver:(NSObject *)observer forKeyPath:(NSString *)keyPath context:(void *)context;
@end

@interface NSMutableOrderedSet : NSObject <NSFastEnumeration>
+ (instancetype)orderedSetWithArray:(NSArray *)array;
- (NSUInteger)count;
- (void)addObject:(id)object;
- (void)addObjectsFromArray:(NSArray *)array;
- (void)removeObject:(id)object;
- (BOOL)containsObject:(id)object;
- (id)objectAtIndex:(NSUInteger)index;
- (NSArray *)array;
@end

/* a static inline function in Apple's headers that ravynOS' declare as a function of the library: Foundation does not export it, the call went to address 0 */
#define NSLocationInRange(loc, range) ((NSUInteger)((loc) - (range).location) < (range).length)

void NSRectFill(CGRect rect);		/* NSRect is CGRect on the Mac */

CGPathRef CGPathCreateWithRect
(CGRect rect, const CGAffineTransform *transform);
bool CGRectMakeWithDictionaryRepresentation(CFDictionaryRef dict, CGRect *rect);
CGColorRef CGColorCreateCopyByMatchingToColorSpace(CGColorSpaceRef space, CGColorRenderingIntent intent, CGColorRef color, CFDictionaryRef options);

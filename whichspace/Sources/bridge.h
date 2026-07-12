#include <CoreFoundation/CoreFoundation.h>

// Private CGS/SkyLight API — verified working on macOS 26.3.1 (see ../spike/).
// Symbols resolve at link time via CoreGraphics.

typedef int CGSConnectionID;

CGSConnectionID CGSMainConnectionID(void);
CFArrayRef CGSCopyManagedDisplaySpaces(CGSConnectionID cid);
CFStringRef CGSCopyActiveMenuBarDisplayIdentifier(CGSConnectionID cid);

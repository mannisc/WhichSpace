#include <CoreFoundation/CoreFoundation.h>

typedef int CGSConnectionID;

CGSConnectionID CGSMainConnectionID(void);
CFArrayRef CGSCopyManagedDisplaySpaces(CGSConnectionID cid);
CFStringRef CGSCopyActiveMenuBarDisplayIdentifier(CGSConnectionID cid);

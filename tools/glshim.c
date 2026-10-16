// Inserted with DYLD_INSERT_LIBRARIES: answers IOGLBundleName (and IOGLESBundleName) for a GPU
// driver that does not publish it, so the OpenGL framework loads Apple's OpenGL-on-Metal renderer
// for the tart guest's paravirtual GPU.  Affects only the process it is inserted into.
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <stdio.h>
#include <stdlib.h>

static CFTypeRef answer(CFStringRef key) {
    if (CFEqual(key, CFSTR("IOGLBundleName"))) return CFRetain(CFSTR("AppleMetalOpenGLRenderer"));
    if (CFEqual(key, CFSTR("IOGLESBundleName"))) return CFRetain(CFSTR("AppleMetalGLRenderer"));
    return NULL;
}
static void trace(const char *fn, CFStringRef key, int faked) {
    if (!getenv("GLSHIM_TRACE")) return;
    char k[128] = ""; CFStringGetCString(key, k, sizeof k, kCFStringEncodingUTF8);
    fprintf(stderr, "glshim %s %s%s\n", fn, k, faked ? " -> faked" : "");
}

static CFTypeRef my_CreateCFProperty(io_registry_entry_t e, CFStringRef key, CFAllocatorRef a, IOOptionBits o) {
    CFTypeRef v = IORegistryEntryCreateCFProperty(e, key, a, o);
    if (!v && (v = answer(key))) { trace("CreateCFProperty", key, 1); return v; }
    trace("CreateCFProperty", key, 0);
    return v;
}
static CFTypeRef my_SearchCFProperty(io_registry_entry_t e, const io_name_t p, CFStringRef key, CFAllocatorRef a, IOOptionBits o) {
    CFTypeRef v = IORegistryEntrySearchCFProperty(e, p, key, a, o);
    if (!v && (v = answer(key))) { trace("SearchCFProperty", key, 1); return v; }
    trace("SearchCFProperty", key, 0);
    return v;
}
static kern_return_t my_CreateCFProperties(io_registry_entry_t e, CFMutableDictionaryRef *props, CFAllocatorRef a, IOOptionBits o) {
    kern_return_t r = IORegistryEntryCreateCFProperties(e, props, a, o);
    if (r == KERN_SUCCESS && *props && CFDictionaryContainsKey(*props, CFSTR("MetalPluginName"))) {
        if (!CFDictionaryContainsKey(*props, CFSTR("IOGLBundleName"))) {
            CFDictionarySetValue(*props, CFSTR("IOGLBundleName"), CFSTR("AppleMetalOpenGLRenderer"));
            if (getenv("GLSHIM_TRACE")) fprintf(stderr, "glshim CreateCFProperties -> faked IOGLBundleName\n");
        }
        if (!CFDictionaryContainsKey(*props, CFSTR("IOGLESBundleName")))
            CFDictionarySetValue(*props, CFSTR("IOGLESBundleName"), CFSTR("AppleMetalGLRenderer"));
    }
    return r;
}

__attribute__((used, section("__DATA,__interpose"))) static struct { const void *n, *o; } interposers[] = {
    {(const void *)my_CreateCFProperty, (const void *)IORegistryEntryCreateCFProperty},
    {(const void *)my_SearchCFProperty, (const void *)IORegistryEntrySearchCFProperty},
    {(const void *)my_CreateCFProperties, (const void *)IORegistryEntryCreateCFProperties},
};

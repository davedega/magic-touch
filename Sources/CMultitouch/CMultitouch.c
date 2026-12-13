#include "CMultitouch.h"

#include <CoreFoundation/CoreFoundation.h>
#include <dlfcn.h>
#include <stdbool.h>

typedef void *MTDeviceRef;
typedef int (*MTContactCallback)(MTDeviceRef, MTTouch *, int, double, int);

typedef CFArrayRef (*MTDeviceCreateList_t)(void);
typedef void (*MTRegisterContactFrameCallback_t)(MTDeviceRef, MTContactCallback);
typedef void (*MTUnregisterContactFrameCallback_t)(MTDeviceRef, MTContactCallback);
typedef int (*MTDeviceStart_t)(MTDeviceRef, int);
typedef int (*MTDeviceStop_t)(MTDeviceRef);
typedef bool (*MTDeviceIsBuiltIn_t)(MTDeviceRef);
typedef int (*MTDeviceGetSensorSurfaceDimensions_t)(MTDeviceRef, int *, int *);
typedef int (*MTDeviceGetDeviceID_t)(MTDeviceRef, uint64_t *);

static MTFrameHandler g_handler;
static void *g_context;
static CFArrayRef g_devices;
static MTUnregisterContactFrameCallback_t g_unregister;
static MTDeviceStop_t g_stop;

static int trampoline(MTDeviceRef device, MTTouch *touches, int count, double timestamp, int frame) {
    (void)frame;
    if (g_handler) g_handler(g_context, (uintptr_t)device, touches, count, timestamp);
    return 0;
}

int32_t mt_start(MTFrameHandler handler, void *context, MTDeviceInfo *outDevices, int32_t maxDevices) {
    void *lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW);
    if (!lib) return -1;

    MTDeviceCreateList_t createList = (MTDeviceCreateList_t)dlsym(lib, "MTDeviceCreateList");
    MTRegisterContactFrameCallback_t reg = (MTRegisterContactFrameCallback_t)dlsym(lib, "MTRegisterContactFrameCallback");
    MTDeviceStart_t start = (MTDeviceStart_t)dlsym(lib, "MTDeviceStart");
    g_unregister = (MTUnregisterContactFrameCallback_t)dlsym(lib, "MTUnregisterContactFrameCallback");
    g_stop = (MTDeviceStop_t)dlsym(lib, "MTDeviceStop");
    // Optional symbols.
    MTDeviceIsBuiltIn_t isBuiltIn = (MTDeviceIsBuiltIn_t)dlsym(lib, "MTDeviceIsBuiltIn");
    MTDeviceGetSensorSurfaceDimensions_t dims = (MTDeviceGetSensorSurfaceDimensions_t)dlsym(lib, "MTDeviceGetSensorSurfaceDimensions");
    MTDeviceGetDeviceID_t getID = (MTDeviceGetDeviceID_t)dlsym(lib, "MTDeviceGetDeviceID");

    if (!createList || !reg || !start) return -1;

    // Restart-safe: stop devices from a previous call (hot-plug, wake from sleep).
    // The old list is intentionally not released; releasing MT devices can crash.
    mt_stop();

    g_handler = handler;
    g_context = context;
    g_devices = createList(); // kept for the process lifetime: devices must stay alive

    CFIndex n = g_devices ? CFArrayGetCount(g_devices) : 0;
    int32_t filled = 0;
    for (CFIndex i = 0; i < n; i++) {
        MTDeviceRef dev = (MTDeviceRef)CFArrayGetValueAtIndex(g_devices, i);
        reg(dev, trampoline);
        start(dev, 0);

        if (outDevices && filled < maxDevices) {
            MTDeviceInfo info = {0};
            info.device = (uintptr_t)dev;
            if (getID) getID(dev, &info.deviceID);
            if (isBuiltIn) info.builtIn = isBuiltIn(dev) ? 1 : 0;
            if (dims) {
                int w = 0, h = 0; // hundredths of a millimetre
                if (dims(dev, &w, &h) == 0 || (w > 0 && h > 0)) {
                    info.widthMM = (float)w / 100.0f;
                    info.heightMM = (float)h / 100.0f;
                }
            }
            outDevices[filled++] = info;
        }
    }
    return (int32_t)n;
}

void mt_stop(void) {
    if (!g_devices) return;
    CFIndex n = CFArrayGetCount(g_devices);
    for (CFIndex i = 0; i < n; i++) {
        MTDeviceRef dev = (MTDeviceRef)CFArrayGetValueAtIndex(g_devices, i);
        if (g_unregister) g_unregister(dev, trampoline);
        if (g_stop) g_stop(dev);
    }
    g_devices = NULL;
    g_handler = NULL;
}

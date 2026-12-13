#ifndef CMULTITOUCH_H
#define CMULTITOUCH_H

#include <stdint.h>

/// Layout of one contact as delivered by MultitouchSupport.framework (private API).
typedef struct { float x, y; } MTPoint;
typedef struct { MTPoint position, velocity; } MTReadout;

typedef struct {
    int32_t frame;
    double timestamp;
    int32_t identifier;   // stable per contact while it is down
    int32_t state;        // 1..7; 3 = make touch, 4 = touching, 5 = breaking, 7 = out of range
    int32_t fingerID;
    int32_t handID;
    MTReadout normalized; // position in 0..1 (x: left→right, y: bottom→top)
    float size;
    int32_t zero1;
    float angle;
    float majorAxis;
    float minorAxis;
    MTReadout mm;
    int32_t zero2[2];
    float unknown2;
} MTTouch;

typedef struct {
    uintptr_t device;     // opaque handle, used to match frames to devices
    uint64_t deviceID;
    int32_t builtIn;      // 1 = internal trackpad
    float widthMM;        // sensor surface size (0 if unknown)
    float heightMM;
} MTDeviceInfo;

typedef void (*MTFrameHandler)(void *context, uintptr_t device,
                               const MTTouch *touches, int32_t count, double timestamp);

/// Loads the framework, registers `handler` on every multitouch device and starts them.
/// Fills up to `maxDevices` entries of `outDevices`.
/// Returns the number of devices found, or -1 if the framework or a symbol is missing.
int32_t mt_start(MTFrameHandler handler, void *context, MTDeviceInfo *outDevices, int32_t maxDevices);

/// Stops all devices started by mt_start.
void mt_stop(void);

#endif

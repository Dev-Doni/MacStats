#include "Sensors.h"
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>

// MARK: Temperatur (IOHIDEventSystem, nicht in den öffentlichen Headern)

typedef struct __IOHIDEventSystemClient *HIDClientRef;
typedef struct __IOHIDServiceClient *HIDServiceRef;
typedef struct __IOHIDEvent *HIDEventRef;

extern HIDClientRef IOHIDEventSystemClientCreate(CFAllocatorRef allocator);
extern int IOHIDEventSystemClientSetMatching(HIDClientRef client, CFDictionaryRef match);
extern CFArrayRef IOHIDEventSystemClientCopyServices(HIDClientRef client);
extern CFTypeRef IOHIDServiceClientCopyProperty(HIDServiceRef service, CFStringRef key);
extern HIDEventRef IOHIDServiceClientCopyEvent(HIDServiceRef service, int64_t type, int32_t options, int64_t timestamp);
extern double IOHIDEventGetFloatValue(HIDEventRef event, int32_t field);

#define kTemperatureEvent 15

static CFArrayRef gServices = NULL;

static void loadServices(void) {
    static HIDClientRef client = NULL;
    if (client) return;
    client = IOHIDEventSystemClientCreate(kCFAllocatorDefault);
    if (!client) return;
    int page = 0xff00, usage = 5;
    CFNumberRef p = CFNumberCreate(NULL, kCFNumberIntType, &page);
    CFNumberRef u = CFNumberCreate(NULL, kCFNumberIntType, &usage);
    const void *keys[] = { CFSTR("PrimaryUsagePage"), CFSTR("PrimaryUsage") };
    const void *values[] = { p, u };
    CFDictionaryRef match = CFDictionaryCreate(NULL, keys, values, 2,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    IOHIDEventSystemClientSetMatching(client, match);
    CFArrayRef all = IOHIDEventSystemClientCopyServices(client);
    if (all) {
        CFMutableArrayRef dies = CFArrayCreateMutable(NULL, 0, &kCFTypeArrayCallBacks);
        for (CFIndex i = 0; i < CFArrayGetCount(all); i++) {
            HIDServiceRef s = (HIDServiceRef)CFArrayGetValueAtIndex(all, i);
            CFTypeRef name = IOHIDServiceClientCopyProperty(s, CFSTR("Product"));
            if (!name) continue;
            if (CFGetTypeID(name) == CFStringGetTypeID() &&
                CFStringFind((CFStringRef)name, CFSTR("tdie"), 0).location != kCFNotFound) {
                CFArrayAppendValue(dies, s);
            }
            CFRelease(name);
        }
        gServices = dies;
        CFRelease(all);
    }
    CFRelease(match); CFRelease(p); CFRelease(u);
}

double MSReadChipTemperature(void) {
    loadServices();
    if (!gServices) return -1;
    double sum = 0; int n = 0;
    for (CFIndex i = 0; i < CFArrayGetCount(gServices); i++) {
        HIDServiceRef s = (HIDServiceRef)CFArrayGetValueAtIndex(gServices, i);
        HIDEventRef e = IOHIDServiceClientCopyEvent(s, kTemperatureEvent, 0, 0);
        if (!e) continue;
        double t = IOHIDEventGetFloatValue(e, kTemperatureEvent << 16);
        CFRelease(e);
        if (t > 5 && t < 130) { sum += t; n++; }
    }
    return n ? sum / n : -1;
}

// MARK: Lüfter (AppleSMC, nur lesend)

typedef struct { uint8_t major, minor, build, reserved; uint16_t release; } SMCVersion;
typedef struct { uint16_t version, length; uint32_t cpu, gpu, mem; } SMCLimits;
typedef struct { uint32_t dataSize, dataType; uint8_t attributes; } SMCKeyInfo;
typedef struct {
    uint32_t key;
    SMCVersion vers;
    SMCLimits limits;
    SMCKeyInfo info;
    uint8_t result, status, command;
    uint32_t data32;
    uint8_t bytes[32];
} SMCParam;

static io_connect_t smcConnection(void) {
    static io_connect_t c = 0;
    if (c) return c;
    io_service_t s = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"));
    if (!s) return 0;
    if (IOServiceOpen(s, mach_task_self(), 0, &c) != KERN_SUCCESS) c = 0;
    IOObjectRelease(s);
    return c;
}

static int smcCall(SMCParam *in, SMCParam *out) {
    io_connect_t c = smcConnection();
    if (!c) return 0;
    size_t size = sizeof(SMCParam);
    return IOConnectCallStructMethod(c, 2, in, sizeof(SMCParam), out, &size) == KERN_SUCCESS && out->result == 0;
}

static double smcRead(const char *k) {
    SMCParam in, out;
    memset(&in, 0, sizeof in); memset(&out, 0, sizeof out);
    in.key = ((uint32_t)k[0] << 24) | ((uint32_t)k[1] << 16) | ((uint32_t)k[2] << 8) | (uint32_t)k[3];
    in.command = 9;
    if (!smcCall(&in, &out)) return -1;
    uint32_t size = out.info.dataSize, type = out.info.dataType;
    in.info.dataSize = size;
    in.command = 5;
    memset(&out, 0, sizeof out);
    if (!smcCall(&in, &out)) return -1;
    if (type == 'flt ' && size == 4) { float f; memcpy(&f, out.bytes, 4); return f; }
    if (type == 'fpe2' && size == 2) return ((out.bytes[0] << 8) | out.bytes[1]) / 4.0;
    if (type == 'ui8 ') return out.bytes[0];
    return -1;
}

int MSFanCount(void) {
    double n = smcRead("FNum");
    return n > 0 ? (int)n : 0;
}

static double fan(int i, const char *suffix) {
    char k[5];
    snprintf(k, sizeof k, "F%d%s", i, suffix);
    return smcRead(k);
}
double MSFanSpeed(int i) { return fan(i, "Ac"); }
double MSFanMaxSpeed(int i) { return fan(i, "Mx"); }

// SPDX-License-Identifier: Apache-2.0
#include <stdint.h>
#include <moonbit.h>
#ifdef _WIN32
#include <windows.h>
#include <psapi.h>
#endif

// Borrowed two-element MoonBit buffer. Both values come from one snapshot.
MOONBIT_FFI_EXPORT int32_t moonoperator_working_set(int64_t *out, int32_t len) {
#ifdef _WIN32
    PROCESS_MEMORY_COUNTERS counters = {0};
    if (len != 2 || !K32GetProcessMemoryInfo(GetCurrentProcess(), &counters,
                                             sizeof(counters))) {
        return 0;
    }
    out[0] = (int64_t)(counters.WorkingSetSize / 1024);
    out[1] = (int64_t)(counters.PeakWorkingSetSize / 1024);
    return 1;
#else
    (void)out;
    (void)len;
    return 0;
#endif
}

// SPDX-License-Identifier: MIT
#include "system_aac_backend.h"

#include <string>

namespace {
thread_local std::string last_error;
}

namespace crisper {
void aac_fail(const std::string& reason) { last_error = reason; }
}

extern "C" void* ca_aac_create(const uint8_t* config, int32_t config_length,
    int32_t core_rate, int32_t channels, int32_t sbr) {
    last_error.clear();
    if (!config || config_length < 2 || config_length > 64 ||
        core_rate < 7350 || core_rate > 96000 || channels < 1 || channels > 2) {
        last_error = "Unsupported AAC configuration";
        return nullptr;
    }
    try {
        return crisper::make_system_aac(
            {config, config + config_length}, core_rate, channels, sbr != 0).release();
    } catch (...) {
        last_error = "The system AAC decoder could not be started";
        return nullptr;
    }
}

extern "C" void ca_aac_destroy(void* context) {
    delete static_cast<crisper::SystemAac*>(context);
}

extern "C" int32_t ca_aac_send(void* context, const uint8_t* data,
    int32_t length, int64_t core_frame) {
    if (!context || !data || length <= 0 || length > 8191 || core_frame < 0)
        return CA_AAC_FAILED;
    try {
        return static_cast<crisper::SystemAac*>(context)->send(data, length, core_frame);
    } catch (...) {
        return CA_AAC_FAILED;
    }
}

extern "C" int32_t ca_aac_finish(void* context) {
    if (!context) return CA_AAC_FAILED;
    try {
        return static_cast<crisper::SystemAac*>(context)->finish();
    } catch (...) {
        return CA_AAC_FAILED;
    }
}

extern "C" int32_t ca_aac_receive(void* context, float* pcm,
    int32_t capacity_frames, ca_aac_info* info, int32_t wait_ms) {
    if (!context || !pcm || !info || capacity_frames <= 0) return CA_AAC_FAILED;
    try {
        return static_cast<crisper::SystemAac*>(context)->receive(
            pcm, capacity_frames, info, wait_ms);
    } catch (...) {
        return CA_AAC_FAILED;
    }
}

extern "C" const char* ca_aac_error(void) { return last_error.c_str(); }

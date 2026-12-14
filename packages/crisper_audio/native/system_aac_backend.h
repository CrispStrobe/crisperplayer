// SPDX-License-Identifier: MIT
#ifndef CRISPER_SYSTEM_AAC_BACKEND_H
#define CRISPER_SYSTEM_AAC_BACKEND_H
#include "system_aac.h"
#include <memory>
#include <string>
#include <vector>

namespace crisper {
class SystemAac {
public:
    virtual ~SystemAac() = default;
    virtual int32_t send(const uint8_t* data, int32_t length, int64_t core_frame) = 0;
    virtual int32_t finish() = 0;
    virtual int32_t receive(float* pcm, int32_t capacity, ca_aac_info* info, int32_t wait_ms) = 0;
};
// Records the reason reported by ca_aac_error().
void aac_fail(const std::string& reason);
// Implemented once per platform; returns null after aac_fail().
std::unique_ptr<SystemAac> make_system_aac(std::vector<uint8_t> config,
    int core_rate, int channels, bool sbr);
}
#endif

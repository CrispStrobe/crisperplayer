// SPDX-License-Identifier: MIT
// The AAC plugin of an installed GStreamer 1.x, loaded at run time: the app
// neither links nor ships GStreamer or an AAC decoder. The few declarations
// below restate GStreamer's stable 1.x ABI.
#include "system_aac_backend.h"

#include <cstddef>
#include <cstdio>
#include <dlfcn.h>
#include <mutex>

namespace {
// GstMiniObject and the public head of GstBuffer (stable since 1.0).
struct MiniObject {
    size_t type;
    int refcount, lockstate;
    unsigned flags;
    void *copy, *dispose, *free;
    unsigned priv_uint;
    void* priv_pointer;
};
struct Buffer {
    MiniObject mini_object;
    void* pool;
    uint64_t pts, dts, duration;
};
static_assert(sizeof(void*) != 8 || offsetof(Buffer, pts) == 72,
              "GstBuffer layout");

constexpr uint64_t kNone = ~uint64_t{0};
constexpr uint64_t kSecond = 1000000000;
constexpr int kStateNull = 1, kStatePlaying = 4, kStateFailure = 0;
constexpr int kMessageError = 1 << 1;

struct Gst {
    int (*init_check)(int*, char***, void**);
    void* (*parse_launch)(const char*, void**);
    void* (*factory_find)(const char*);
    void (*object_unref)(void*);
    void (*mini_object_unref)(void*);
    void* (*bin_get_by_name)(void*, const char*);
    int (*set_state)(void*, int);
    void* (*get_bus)(void*);
    void* (*bus_pop_filtered)(void*, int);
    void* (*buffer_new_allocate)(void*, size_t, void*);
    size_t (*buffer_fill)(void*, size_t, const void*, size_t);
    size_t (*buffer_extract)(void*, size_t, void*, size_t);
    size_t (*buffer_get_size)(void*);
    void* (*sample_get_buffer)(void*);
    void* (*sample_get_caps)(void*);
    void* (*caps_get_structure)(const void*, unsigned);
    int (*structure_get_int)(const void*, const char*, int*);
    int (*push_buffer)(void*, void*);
    int (*end_of_stream)(void*);
    void* (*try_pull_sample)(void*, uint64_t);
    int (*is_eos)(void*);
    const char* decoder = nullptr;
    std::string problem;
};

template <class F>
bool load(void* library, const char* name, F& target) {
    target = reinterpret_cast<F>(dlsym(library, name));
    return target != nullptr;
}

const Gst& gst() {
    static Gst g;
    static std::once_flag once;
    std::call_once(once, [] {
        const char* install =
            "This system has no AAC decoder. Install GStreamer's AAC plugin "
            "(the package gstreamer1.0-libav on Debian and Ubuntu, "
            "gstreamer1-plugin-libav on Fedora, gst-libav on Arch)";
        // The libraries stay loaded: GStreamer cannot be unloaded safely.
        void* core = dlopen("libgstreamer-1.0.so.0", RTLD_NOW | RTLD_LOCAL);
        void* app = dlopen("libgstapp-1.0.so.0", RTLD_NOW | RTLD_LOCAL);
        if (!core || !app) {
            g.problem = install;
            return;
        }
        const bool complete =
            load(core, "gst_init_check", g.init_check) &&
            load(core, "gst_parse_launch", g.parse_launch) &&
            load(core, "gst_element_factory_find", g.factory_find) &&
            load(core, "gst_object_unref", g.object_unref) &&
            load(core, "gst_mini_object_unref", g.mini_object_unref) &&
            load(core, "gst_bin_get_by_name", g.bin_get_by_name) &&
            load(core, "gst_element_set_state", g.set_state) &&
            load(core, "gst_element_get_bus", g.get_bus) &&
            load(core, "gst_bus_pop_filtered", g.bus_pop_filtered) &&
            load(core, "gst_buffer_new_allocate", g.buffer_new_allocate) &&
            load(core, "gst_buffer_fill", g.buffer_fill) &&
            load(core, "gst_buffer_extract", g.buffer_extract) &&
            load(core, "gst_buffer_get_size", g.buffer_get_size) &&
            load(core, "gst_sample_get_buffer", g.sample_get_buffer) &&
            load(core, "gst_sample_get_caps", g.sample_get_caps) &&
            load(core, "gst_caps_get_structure", g.caps_get_structure) &&
            load(core, "gst_structure_get_int", g.structure_get_int) &&
            load(app, "gst_app_src_push_buffer", g.push_buffer) &&
            load(app, "gst_app_src_end_of_stream", g.end_of_stream) &&
            load(app, "gst_app_sink_try_pull_sample", g.try_pull_sample) &&
            load(app, "gst_app_sink_is_eos", g.is_eos);
        if (!complete || !g.init_check(nullptr, nullptr, nullptr)) {
            g.problem = "The installed GStreamer could not be started";
            return;
        }
        for (const char* name : {"avdec_aac", "fdkaacdec", "faad"}) {
            if (void* factory = g.factory_find(name)) {
                g.object_unref(factory);
                g.decoder = name;
                return;
            }
        }
        g.problem = install;
    });
    return g;
}

class GstAac final : public crisper::SystemAac {
public:
    GstAac(const std::vector<uint8_t>& config, int core_rate, int channels)
        : core_rate_(core_rate) {
        std::string hex;
        for (const uint8_t b : config) {
            char text[3];
            std::snprintf(text, sizeof text, "%02x", b);
            hex += text;
        }
        const std::string description =
            "appsrc name=in format=time max-bytes=0 caps=\"audio/mpeg,"
            "mpegversion=(int)4,stream-format=(string)raw,framed=(boolean)true,"
            "rate=(int)" + std::to_string(core_rate) +
            ",channels=(int)" + std::to_string(channels) +
            ",codec_data=(buffer)" + hex + "\" ! " + gst().decoder +
            " ! audioconvert ! appsink name=out sync=false caps=\"audio/x-raw,"
            "format=(string)F32LE,layout=(string)interleaved\"";
        pipeline_ = gst().parse_launch(description.c_str(), nullptr);
        if (!pipeline_) return;
        source_ = gst().bin_get_by_name(pipeline_, "in");
        sink_ = gst().bin_get_by_name(pipeline_, "out");
        bus_ = gst().get_bus(pipeline_);
        started_ = source_ && sink_ && bus_ &&
            gst().set_state(pipeline_, kStatePlaying) != kStateFailure;
    }
    ~GstAac() override {
        if (pipeline_) gst().set_state(pipeline_, kStateNull);
        for (void* object : {bus_, source_, sink_, pipeline_})
            if (object) gst().object_unref(object);
    }
    bool ok() const { return started_; }

    int32_t send(const uint8_t* data, int32_t length, int64_t core_frame) override {
        void* raw = gst().buffer_new_allocate(nullptr, static_cast<size_t>(length), nullptr);
        if (!raw) return CA_AAC_FAILED;
        gst().buffer_fill(raw, 0, data, static_cast<size_t>(length));
        auto* buffer = static_cast<Buffer*>(raw);
        buffer->pts = nanoseconds(core_frame);
        buffer->duration = nanoseconds(core_frame + 1024) - buffer->pts;
        // The source takes ownership; 0 is GST_FLOW_OK.
        return gst().push_buffer(source_, raw) == 0 ? 0 : failed();
    }
    int32_t finish() override {
        return gst().end_of_stream(source_) == 0 ? 0 : failed();
    }
    int32_t receive(float* pcm, int32_t capacity, ca_aac_info* info, int32_t wait_ms) override {
        void* sample = gst().try_pull_sample(sink_, 0);
        for (; !sample && wait_ms > 0; wait_ms -= 50) {
            if (gst().is_eos(sink_)) return CA_AAC_ENDED;
            if (void* message = gst().bus_pop_filtered(bus_, kMessageError)) {
                gst().mini_object_unref(message);
                return failed();
            }
            sample = gst().try_pull_sample(sink_, kSecond / 20);
        }
        if (!sample) return gst().is_eos(sink_) ? CA_AAC_ENDED : CA_AAC_NEED_INPUT;
        const int32_t frames = copy(sample, pcm, capacity, info);
        gst().mini_object_unref(sample);
        return frames;
    }

private:
    uint64_t nanoseconds(int64_t frame) const {
        const auto f = static_cast<uint64_t>(frame), r = static_cast<uint64_t>(core_rate_);
        return f / r * kSecond + f % r * kSecond / r;
    }
    int32_t copy(void* sample, float* pcm, int32_t capacity, ca_aac_info* info) {
        auto* buffer = static_cast<Buffer*>(gst().sample_get_buffer(sample));
        void* caps = gst().sample_get_caps(sample);
        void* structure = caps ? gst().caps_get_structure(caps, 0) : nullptr;
        int rate = 0, channels = 0;
        if (!buffer || !structure ||
            !gst().structure_get_int(structure, "rate", &rate) ||
            !gst().structure_get_int(structure, "channels", &channels) ||
            rate <= 0 || channels < 1 || channels > 2) return failed();
        const size_t bytes = gst().buffer_get_size(buffer);
        const size_t frames = bytes / (4 * static_cast<size_t>(channels));
        if (frames > static_cast<size_t>(capacity)) return CA_AAC_TOO_SMALL;
        gst().buffer_extract(buffer, 0, pcm, bytes);
        int64_t first = next_;
        if (buffer->pts != kNone) {
            const auto r = static_cast<uint64_t>(rate);
            first = static_cast<int64_t>(buffer->pts / kSecond * r +
                (buffer->pts % kSecond * r + kSecond / 2) / kSecond);
        }
        *info = {first, rate, channels};
        next_ = first + static_cast<int64_t>(frames);
        return static_cast<int32_t>(frames);
    }
    int32_t failed() {
        crisper::aac_fail(std::string("GStreamer's ") + gst().decoder +
                          " could not decode the AAC data");
        return CA_AAC_FAILED;
    }

    const int core_rate_;
    void *pipeline_ = nullptr, *source_ = nullptr, *sink_ = nullptr, *bus_ = nullptr;
    int64_t next_ = 0;
    bool started_ = false;
};
}

namespace crisper {
std::unique_ptr<SystemAac> make_system_aac(std::vector<uint8_t> config,
                                           int core_rate, int channels, bool) {
    if (!gst().decoder) {
        aac_fail(gst().problem);
        return nullptr;
    }
    auto decoder = std::make_unique<GstAac>(config, core_rate, channels);
    if (decoder->ok()) return decoder;
    aac_fail(std::string("GStreamer's ") + gst().decoder + " could not be started");
    return nullptr;
}
}

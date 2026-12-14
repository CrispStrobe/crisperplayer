# One shared library from the vendored Whisper core of CrispASR. Listing the
# sources (instead of using their CMake projects) lets Android build the same
# closure twice, for different processors.
set(CRISPER_SPEECH_ROOT "${CMAKE_CURRENT_LIST_DIR}")
function(crisper_speech_library name)
  set(v "${CRISPER_SPEECH_ROOT}/vendor/crispasr")
  set(g "${v}/ggml/src")
  add_library(${name} SHARED
    ${CRISPER_SPEECH_ROOT}/crisper_speech.cpp
    ${CRISPER_SPEECH_ROOT}/crisper_embed.cpp
    ${CRISPER_SPEECH_ROOT}/vendor/crispembed/src/tokenizer.cpp
    ${CRISPER_SPEECH_ROOT}/vendor/crispembed/src/tokenizer_spm.cpp
    ${CRISPER_SPEECH_ROOT}/pcm_source.cpp
    ${CRISPER_SPEECH_ROOT}/pcm_source_apple.cpp
    ${CRISPER_SPEECH_ROOT}/pcm_source_android.cpp
    ${CRISPER_SPEECH_ROOT}/pcm_source_wav.cpp
    ${v}/src/crispasr.cpp ${v}/src/crispasr_imatrix.cpp
    ${g}/ggml.c ${g}/ggml.cpp ${g}/ggml-alloc.c ${g}/ggml-backend.cpp
    ${g}/ggml-backend-meta.cpp ${g}/ggml-backend-reg.cpp
    ${g}/ggml-backend-dl.cpp ${g}/ggml-opt.cpp ${g}/ggml-quants.c
    ${g}/ggml-threading.cpp ${g}/gguf.cpp
    ${g}/ggml-cpu/ggml-cpu.c ${g}/ggml-cpu/ggml-cpu.cpp
    ${g}/ggml-cpu/repack.cpp ${g}/ggml-cpu/hbm.cpp ${g}/ggml-cpu/quants.c
    ${g}/ggml-cpu/traits.cpp ${g}/ggml-cpu/binary-ops.cpp
    ${g}/ggml-cpu/unary-ops.cpp ${g}/ggml-cpu/vec.cpp ${g}/ggml-cpu/ops.cpp
    ${g}/ggml-cpu/tiled/tiled.cpp ${g}/ggml-cpu/tiled/tiled-kernel.cpp)
  if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm)")
    target_sources(${name} PRIVATE
      ${g}/ggml-cpu/arch/arm/quants.c ${g}/ggml-cpu/arch/arm/repack.cpp)
  elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "x86|AMD64|i[3-6]86")
    target_sources(${name} PRIVATE
      ${g}/ggml-cpu/arch/x86/quants.c ${g}/ggml-cpu/arch/x86/repack.cpp)
  endif()
  target_compile_features(${name} PRIVATE c_std_11 cxx_std_17)
  set_target_properties(${name} PROPERTIES
    POSITION_INDEPENDENT_CODE ON
    C_VISIBILITY_PRESET hidden
    CXX_VISIBILITY_PRESET hidden)
  target_include_directories(${name} PRIVATE ${CRISPER_SPEECH_ROOT}
    ${CRISPER_SPEECH_ROOT}/generated
    ${v}/include ${v}/src ${v}/ggml/include ${g} ${g}/ggml-cpu
    ${CRISPER_SPEECH_ROOT}/vendor/crispembed/src)
  target_compile_definitions(${name} PRIVATE GGML_USE_CPU
    GGML_SCHED_MAX_COPIES=4
    CRISPASR_VERSION="0.8.59" _GNU_SOURCE)
  # Unoptimised, this is too slow to use or to test, so debug builds get it too.
  target_compile_options(${name} PRIVATE -O3 -ffunction-sections
    -fdata-sections ${ARGN})
  if(APPLE)
    target_compile_definitions(${name} PRIVATE _DARWIN_C_SOURCE
      GGML_USE_ACCELERATE ACCELERATE_NEW_LAPACK ACCELERATE_LAPACK_ILP64
      GGML_USE_BLAS GGML_BLAS_USE_ACCELERATE)
    target_sources(${name} PRIVATE ${g}/ggml-blas/ggml-blas.cpp)
    target_link_options(${name} PRIVATE -Wl,-dead_strip)
    target_link_libraries(${name} PRIVATE "-framework Accelerate"
      "-framework AudioToolbox" "-framework CoreFoundation")
  else()
    target_link_options(${name} PRIVATE -Wl,--gc-sections)
    if(ANDROID)
      target_link_libraries(${name} PRIVATE mediandk log)
      target_link_options(${name} PRIVATE -Wl,-z,max-page-size=16384)
    else()
      find_package(Threads REQUIRED)
      target_link_libraries(${name} PRIVATE Threads::Threads ${CMAKE_DL_LIBS})
    endif()
  endif()
endfunction()

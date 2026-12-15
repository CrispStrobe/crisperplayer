# Decoder-only Glint closure: MP3, FLAC, Vorbis and Opus. No AAC, CLI,
# encoders, host ISA tuning or GPL codec.
# OBJECT is intentional: Dart FFI symbols have no native link-time callers.
set(CRISPER_GLINT_ROOT "${CMAKE_CURRENT_LIST_DIR}/vendor/glint")
add_library(crisper_glint OBJECT
  "${CMAKE_CURRENT_LIST_DIR}/glint_bridge.cpp"
  "${CRISPER_GLINT_ROOT}/src/mp3_decoder.cpp"
  "${CRISPER_GLINT_ROOT}/src/flac_decoder.cpp"
  # Ogg Vorbis and Opus. glint_ogg.cpp includes vorbis_decoder.cpp itself.
  "${CMAKE_CURRENT_LIST_DIR}/glint_ogg.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_celt_bands.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_celt_decoder.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_celt_energy.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_celt_rate.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_cwrs.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_decoder.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_ec.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_laplace.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_mdct.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_ms_decoder.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_ogg.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_silk_decoder.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_silk_excitation.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_silk_frame.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_silk_indices.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_silk_nlsf.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_silk_plc.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_silk_resampler.cpp"
  "${CRISPER_GLINT_ROOT}/src/opus_silk_stereo.cpp"
)
set_target_properties(crisper_glint PROPERTIES
  POSITION_INDEPENDENT_CODE ON
  CXX_STANDARD 17
  CXX_STANDARD_REQUIRED ON
  CXX_EXTENSIONS OFF
)
target_compile_definitions(crisper_glint PRIVATE CRISPER_FLAC_FRAME_ONLY)
target_include_directories(crisper_glint PUBLIC "${CMAKE_CURRENT_LIST_DIR}")
if(MSVC)
  target_compile_definitions(crisper_glint PRIVATE _USE_MATH_DEFINES)
endif()

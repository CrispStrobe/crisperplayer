Pod::Spec.new do |s|
  s.name             = 'crisper_speech'
  s.version          = '0.1.0'
  s.summary          = 'On-device transcription and text embeddings'
  s.description      = "CrispASR's Whisper core and a text embedder for CrisperPlayer."
  s.homepage         = 'https://github.com/CrispStrobe/crisperplayer'
  s.license          = { :file => '../LICENSE' }
  s.author           = 'CrisperPlayer contributors'
  s.source           = { :path => '.' }
  # Each file in Classes/native includes one shared source from ../native.
  s.source_files = 'Classes/**/*.{h,m,mm,c,cpp}'
  s.public_header_files = 'Classes/CrisperSpeechPlugin.h'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'
  s.frameworks = 'Accelerate', 'AudioToolbox', 'CoreFoundation'
  s.libraries = 'c++'
  s.compiler_flags = '-O3'
  native = '"${PODS_TARGET_SRCROOT}/../native'
  core = native + '/vendor/crispasr'
  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'CLANG_CXX_LANGUAGE_STANDARD' => 'c++17',
    'GCC_SYMBOLS_PRIVATE_EXTERN' => 'YES',
    'HEADER_SEARCH_PATHS' => [
      '$(inherited)', native + '"', native + '/generated"',
      core + '/include"', core + '/src"', core + '/ggml/include"',
      core + '/ggml/src"', core + '/ggml/src/ggml-cpu"',
      native + '/vendor/crispembed/src"'
    ].join(' '),
    'GCC_PREPROCESSOR_DEFINITIONS' => '$(inherited) NDEBUG=1 _DARWIN_C_SOURCE=1 GGML_USE_CPU=1 GGML_SCHED_MAX_COPIES=4 GGML_USE_ACCELERATE=1 ACCELERATE_NEW_LAPACK=1 ACCELERATE_LAPACK_ILP64=1 GGML_USE_BLAS=1 GGML_BLAS_USE_ACCELERATE=1'
  }
end

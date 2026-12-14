# SPDX-License-Identifier: MIT
cmake_minimum_required(VERSION 3.22.1)
project(crisper_speech LANGUAGES C CXX)
include("${CMAKE_CURRENT_LIST_DIR}/../native/speech.cmake")
crisper_speech_library(crisper_speech)

option(CRISPER_SPEECH_TESTS "Build the command-line test program" OFF)
if(CRISPER_SPEECH_TESTS)
  add_executable(transcribe ../native/transcribe_main.cpp)
  target_include_directories(transcribe PRIVATE ../native)
  target_link_libraries(transcribe PRIVATE crisper_speech dl)
endif()

# SPDX-License-Identifier: MIT
# Host build for tests; the apps use ../android and ../darwin.
cmake_minimum_required(VERSION 3.22)
project(crisper_speech_native LANGUAGES C CXX)
include(speech.cmake)
crisper_speech_library(crisper_speech)

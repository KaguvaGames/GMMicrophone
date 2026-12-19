cmake_minimum_required(VERSION 3.18)

# =============================================================================
# GMMicrophone third_party: everything compiled INTO the extension (one binary per platform, no runtime DLL to ship;
# iOS needs it so: the XCFramework holds a STATIC libGMMicrophone.a). Sources vendored in ./vendor:
#   libopus 1.4      the codec                                (BSD)
#   speexdsp 1.2.1   echo cancellation, auto gain             (BSD)
#   RNNoise 0.2      noise suppression + voice probability    (BSD)
#   miniaudio 0.11   microphone + speakers on every platform  (public domain / MIT-0)
# Plain C builds (no SIMD runtime detection): every platform builds the same way.
# =============================================================================
enable_language(C)

add_library(ext_third_party INTERFACE)

# __FILE__ must not put the folders of the computer that builds into the library
if(NOT MSVC)
  add_compile_options("-ffile-prefix-map=${CMAKE_SOURCE_DIR}=.")
  target_compile_options(ext_third_party INTERFACE "-ffile-prefix-map=${CMAKE_SOURCE_DIR}=.")
endif()
get_filename_component(VENDOR "${CMAKE_CURRENT_LIST_DIR}/vendor" ABSOLUTE)

if(MSVC)
  set(_quiet /W0)
else()
  set(_quiet -w)
endif()

function(gmmic_object_library name)
  add_library(${name} OBJECT ${ARGN})
  set_target_properties(${name} PROPERTIES POSITION_INDEPENDENT_CODE ON C_VISIBILITY_PRESET hidden)
  target_compile_options(${name} PRIVATE ${_quiet})
  if(MSVC)
    target_compile_definitions(${name} PRIVATE _CRT_SECURE_NO_WARNINGS)
  elseif(NOT APPLE)
    # Linux / Android: keep libopus and RNNoise private. Exported, another extension's libopus (FFmpeg...) in the same
    # game could replace ours, or ours theirs (ELF symbol interposition)
    target_compile_definitions(${name} PRIVATE OPUS_EXPORT= RNNOISE_EXPORT=)
  endif()
  target_sources(ext_third_party INTERFACE $<TARGET_OBJECTS:${name}>)
endfunction()

# ---- libopus (its own .mk files list the sources, so the list always matches the vendored version) ----
set(OPUS_ROOT "${VENDOR}/opus-1.4")
if(NOT EXISTS "${OPUS_ROOT}/include/opus.h")
  message(FATAL_ERROR "[third_party] libopus not found. Expected: ${OPUS_ROOT}/include/opus.h")
endif()
include("${OPUS_ROOT}/cmake/OpusFunctions.cmake")
get_opus_sources(OPUS_SOURCES "${OPUS_ROOT}/opus_sources.mk" _opus_sources)
get_opus_sources(OPUS_SOURCES_FLOAT "${OPUS_ROOT}/opus_sources.mk" _opus_sources_float)
get_opus_sources(SILK_SOURCES "${OPUS_ROOT}/silk_sources.mk" _silk_sources)
get_opus_sources(SILK_SOURCES_FLOAT "${OPUS_ROOT}/silk_sources.mk" _silk_sources_float)
get_opus_sources(CELT_SOURCES "${OPUS_ROOT}/celt_sources.mk" _celt_sources)
set(_libopus_sources "")
foreach(_src IN LISTS _opus_sources _opus_sources_float _silk_sources _silk_sources_float _celt_sources)
  list(APPEND _libopus_sources "${OPUS_ROOT}/${_src}")
endforeach()
list(LENGTH _libopus_sources _count)
if(_count LESS 50)
  message(FATAL_ERROR "[third_party] libopus source list looks wrong (${_count} files)")
endif()
gmmic_object_library(gmmic_opus ${_libopus_sources})
target_include_directories(gmmic_opus PRIVATE
  "${OPUS_ROOT}/include" "${OPUS_ROOT}" "${OPUS_ROOT}/celt" "${OPUS_ROOT}/silk" "${OPUS_ROOT}/silk/float")
target_compile_definitions(gmmic_opus PRIVATE OPUS_BUILD PACKAGE_VERSION="1.4")
if(MSVC)
  target_compile_definitions(gmmic_opus PRIVATE USE_ALLOCA) # no variable-length arrays in MSVC C
else()
  target_compile_definitions(gmmic_opus PRIVATE VAR_ARRAYS HAVE_LRINT HAVE_LRINTF)
endif()

# ---- speexdsp: echo canceller (mdf), preprocessor (auto gain, residual echo) ----
set(SPEEXDSP_ROOT "${VENDOR}/speexdsp-1.2.1")
# speexdsp_config_types.h is made by its configure script: written here instead (speexdsp_types.h includes it by
# bare name: it must be directly in an include directory)
set(_spx_gen "${CMAKE_CURRENT_BINARY_DIR}/speexdsp_include")
file(WRITE "${_spx_gen}/speexdsp_config_types.h"
  "#ifndef __SPEEX_TYPES_H__\n#define __SPEEX_TYPES_H__\n#include <stdint.h>\n"
  "typedef int16_t spx_int16_t;\ntypedef uint16_t spx_uint16_t;\ntypedef int32_t spx_int32_t;\ntypedef uint32_t spx_uint32_t;\n#endif\n")
gmmic_object_library(gmmic_speexdsp
  "${SPEEXDSP_ROOT}/libspeexdsp/mdf.c"
  "${SPEEXDSP_ROOT}/libspeexdsp/preprocess.c"
  "${SPEEXDSP_ROOT}/libspeexdsp/filterbank.c"
  "${SPEEXDSP_ROOT}/libspeexdsp/fftwrap.c"
  "${SPEEXDSP_ROOT}/libspeexdsp/kiss_fft.c"
  "${SPEEXDSP_ROOT}/libspeexdsp/kiss_fftr.c")
target_include_directories(gmmic_speexdsp PRIVATE "${SPEEXDSP_ROOT}/include" "${_spx_gen}" "${SPEEXDSP_ROOT}/libspeexdsp")
target_compile_definitions(gmmic_speexdsp PRIVATE FLOATING_POINT USE_KISS_FFT EXPORT=)

# ---- RNNoise (model compiled in: rnnoise_data.c) ----
set(RNNOISE_ROOT "${VENDOR}/rnnoise-0.2")
gmmic_object_library(gmmic_rnnoise
  "${RNNOISE_ROOT}/src/denoise.c"
  "${RNNOISE_ROOT}/src/rnn.c"
  "${RNNOISE_ROOT}/src/nnet.c"
  "${RNNOISE_ROOT}/src/nnet_default.c"
  "${RNNOISE_ROOT}/src/parse_lpcnet_weights.c"
  "${RNNOISE_ROOT}/src/rnnoise_data.c"
  "${RNNOISE_ROOT}/src/rnnoise_tables.c"
  "${RNNOISE_ROOT}/src/pitch.c"
  "${RNNOISE_ROOT}/src/celt_lpc.c"
  "${RNNOISE_ROOT}/src/kiss_fft.c")
target_include_directories(gmmic_rnnoise PRIVATE "${RNNOISE_ROOT}/include" "${RNNOISE_ROOT}/src" "${CMAKE_CURRENT_LIST_DIR}/rnnoise_shim")
if(MSVC)
  target_compile_definitions(gmmic_rnnoise PRIVATE RNNOISE_BUILD OPUS_INLINE=__inline)
else()
  target_compile_definitions(gmmic_rnnoise PRIVATE RNNOISE_BUILD OPUS_INLINE=inline)
endif()

# ---- miniaudio: one implementation file (Objective-C on Apple: iOS needs AVAudioSession) ----
set(MINIAUDIO_ROOT "${VENDOR}/miniaudio-0.11.21")
set(_ma_defs MA_NO_DECODING MA_NO_ENCODING MA_NO_GENERATION MA_NO_RESOURCE_MANAGER MA_NO_NODE_GRAPH MA_NO_ENGINE)
if(APPLE)
  enable_language(OBJC)
  list(APPEND _ma_defs MA_NO_RUNTIME_LINKING) # App Store: link the frameworks, no dlopen
  gmmic_object_library(gmmic_miniaudio "${CMAKE_CURRENT_LIST_DIR}/miniaudio_impl.m")
else()
  gmmic_object_library(gmmic_miniaudio "${CMAKE_CURRENT_LIST_DIR}/miniaudio_impl.c")
endif()
target_include_directories(gmmic_miniaudio PRIVATE "${MINIAUDIO_ROOT}")
target_compile_definitions(gmmic_miniaudio PRIVATE ${_ma_defs})

# ---- what src/ sees ----
target_include_directories(ext_third_party INTERFACE
  "${OPUS_ROOT}/include" "${SPEEXDSP_ROOT}/include" "${_spx_gen}" "${RNNOISE_ROOT}/include" "${MINIAUDIO_ROOT}")
target_compile_definitions(ext_third_party INTERFACE ${_ma_defs})

if(APPLE)
  if(IOS)
    target_link_libraries(ext_third_party INTERFACE "-framework AVFoundation" "-framework AudioToolbox" "-framework CoreAudio" "-framework CoreFoundation")
  else()
    target_link_libraries(ext_third_party INTERFACE "-framework CoreFoundation" "-framework CoreAudio" "-framework AudioToolbox" "-framework AudioUnit")
  endif()
elseif(ANDROID)
  # miniaudio opens AAudio / OpenSL ES at run time
  target_link_libraries(ext_third_party INTERFACE dl log m)
  # Google Play: 64-bit native libraries must support 16 KB memory pages (as GMGameNetworkingSockets)
  target_link_options(ext_third_party INTERFACE "LINKER:-z,max-page-size=16384")
  target_link_options(ext_third_party INTERFACE "$<$<CONFIG:Release>:LINKER:--strip-all>")
elseif(UNIX)
  # miniaudio opens PulseAudio / ALSA at run time: a dedicated server without sound still loads the extension
  target_link_libraries(ext_third_party INTERFACE dl pthread m)
endif()

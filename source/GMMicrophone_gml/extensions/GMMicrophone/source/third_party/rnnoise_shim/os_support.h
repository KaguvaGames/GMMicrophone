/* GMMicrophone: RNNoise 0.2's release tarball has no os_support.h (vec.h includes it for OPUS_CLEAR); its configure
   script would also define OPUS_INLINE (done in third_party/CMakeLists.txt). Same macros as libopus' celt/os_support.h. */
#ifndef GMMIC_RNNOISE_OS_SUPPORT_H
#define GMMIC_RNNOISE_OS_SUPPORT_H
#include <string.h>
#include <stdlib.h>
#define OPUS_COPY(dst, src, n) (memcpy((dst), (src), (n)*sizeof(*(dst)) + 0*((dst)-(src)) ))
#define OPUS_MOVE(dst, src, n) (memmove((dst), (src), (n)*sizeof(*(dst)) + 0*((dst)-(src)) ))
#define OPUS_CLEAR(dst, n) (memset((dst), 0, (n)*sizeof(*(dst))))
#endif

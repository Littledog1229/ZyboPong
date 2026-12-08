# Additional clean files
cmake_minimum_required(VERSION 3.16)

if("${CONFIG}" STREQUAL "" OR "${CONFIG}" STREQUAL "")
  file(REMOVE_RECURSE
  "/home/littledog1229/VivadoProjects/ZyboPong/PongSoftware/PongPlatform/ps7_cortexa9_0/standalone_ps7_cortexa9_0/bsp/include/sleep.h"
  "/home/littledog1229/VivadoProjects/ZyboPong/PongSoftware/PongPlatform/ps7_cortexa9_0/standalone_ps7_cortexa9_0/bsp/include/xiltimer.h"
  "/home/littledog1229/VivadoProjects/ZyboPong/PongSoftware/PongPlatform/ps7_cortexa9_0/standalone_ps7_cortexa9_0/bsp/include/xtimer_config.h"
  "/home/littledog1229/VivadoProjects/ZyboPong/PongSoftware/PongPlatform/ps7_cortexa9_0/standalone_ps7_cortexa9_0/bsp/lib/libxiltimer.a"
  )
endif()

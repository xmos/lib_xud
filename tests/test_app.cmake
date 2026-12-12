# Shared build description of a lib_xud simulator test application.
#
# Include this from a test's CMakeLists.txt, after its project() command and
# after setting TEST_FLAGS to the test's own compiler definitions, and call
# XMOS_REGISTER_APP() there afterwards: XCommon CMake takes the application's
# directory from the file that makes that call.
#
# This declares one build configuration for each combination of parameters
# that test_params.json gives the test, named as the pytest test bench names
# it. Nothing is built until a test asks for its configuration
# (Pyxsim.build()).
set(TEST_ARCH xs3)

# The core frequency selects the XN file, and XCommon CMake allows one target
# per application, so there is one build directory for each frequency.
set(TEST_FREQ 600 CACHE STRING "Core frequency in MHz; selects shared/test_xs3_<freq>.xn")

# test_params.cmake is test_support's examples/test_params/test_params.cmake;
# tests/test_build_configs.py checks it against the test bench.
include(${CMAKE_CURRENT_LIST_DIR}/test_params.cmake)
test_params_configs(test_configs ${CMAKE_CURRENT_LIST_DIR}/test_params.json ${PROJECT_NAME}
                    WHERE arch ${TEST_ARCH} core_freq ${TEST_FREQ})

# XCommon CMake looks for the XN file in the application's own directory.
configure_file(${CMAKE_CURRENT_LIST_DIR}/shared/test_${TEST_ARCH}_${TEST_FREQ}.xn
               ${CMAKE_CURRENT_SOURCE_DIR}/src/test_${TEST_ARCH}_${TEST_FREQ}.xn COPYONLY)
set(APP_HW_TARGET test_${TEST_ARCH}_${TEST_FREQ}.xn)

set(XMOS_SANDBOX_DIR ${CMAKE_CURRENT_LIST_DIR}/../..)
set(APP_DEPENDENT_MODULES "lib_xud")
set(APP_INCLUDES src ../shared)

set(COMMON_FLAGS -DDEBUG_PRINT_ENABLE -O3 -g -DUSB_TILE=tile[0] -DXUD_SIM_XSIM=1
                 -Xmapper --retain)

# The legacy xcommon build ran Pre-Compilation Analysis on every XC file, and
# XCommon CMake does not unless asked. Without it the XC compiler generates
# different code for lib_xud and the test application (XUD_Main, for one, is
# several times larger), and the HS tests that have the least timing margin at
# 600MHz (device_attach with hbw_on, iso_rx_basic with 5 dummy threads) NAK or
# drop packets.
set(APP_PCA_ENABLE ON)

foreach(config IN LISTS test_configs)
  if(test_configs_${config}_bus_speed STREQUAL FS)
    set(bus_speed_int 1)
  else()
    set(bus_speed_int 2)
  endif()
  if(test_configs_${config}_hbw_support STREQUAL hbw_on)
    set(iso_max_txns 2)
  else()
    set(iso_max_txns 1)
  endif()
  set(APP_COMPILER_FLAGS_${config} ${TEST_FLAGS} ${COMMON_FLAGS}
      -DXUD_TEST_SPEED=${bus_speed_int}
      -DXUD_STARTUP_ADDRESS=${test_configs_${config}_address}
      -DTEST_DTHREADS=${test_configs_${config}_dummy_threads}
      -DTEST_EP_NUM=${test_configs_${config}_ep}
      -DXUD_CORE_CLOCK=${TEST_FREQ}
      -DXUD_USB_ISO_MAX_TXNS_PER_MICROFRAME=${iso_max_txns})
endforeach()

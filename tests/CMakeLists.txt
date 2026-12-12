cmake_minimum_required(VERSION 3.21)
include($ENV{XMOS_CMAKE_PATH}/xcommon.cmake)
project(lib_xud_tests)

# One build directory for each core frequency, since it selects the XN file:
#
#     cmake -G "Unix Makefiles" -B build_600 -DTEST_FREQ=600
#     cmake -G "Unix Makefiles" -B build_800 -DTEST_FREQ=800
#
# Every directory test_*/ with a CMakeLists.txt is a test application, and
# test_params.json gives the configurations each one runs. The applications are
# excluded from "all": a test run uses a fraction of the configurations, and the
# test bench builds each one when a test first needs it.
set(TEST_FREQ 600 CACHE STRING "Core frequency in MHz; selects shared/test_xs3_<freq>.xn")
include(${CMAKE_CURRENT_LIST_DIR}/test_params.cmake)

file(GLOB test_apps RELATIVE ${CMAKE_CURRENT_LIST_DIR} CONFIGURE_DEPENDS
     ${CMAKE_CURRENT_LIST_DIR}/test_*/CMakeLists.txt)
foreach(test_app IN LISTS test_apps)
    get_filename_component(test ${test_app} DIRECTORY)
    # A test that never runs at this frequency has nothing to build here
    test_params_configs(test_configs ${CMAKE_CURRENT_LIST_DIR}/test_params.json ${test}
                        WHERE core_freq ${TEST_FREQ})
    if(test_configs)
        add_subdirectory(${test} EXCLUDE_FROM_ALL)
    endif()
endforeach()

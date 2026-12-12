# The build configurations of the simulator tests, read from test_params.json.
#
# test_params.json is the one description of the parameters each test runs
# with: conftest.py parametrizes the tests from it, and this file declares the
# builds from it, so that a test's parameters are written once.

set(TEST_ARCH xs3)

# The core frequency selects the XN file, and XCommon CMake allows one target
# per application, so configure one build directory for each frequency.
set(TEST_FREQ 600 CACHE STRING "Core frequency in MHz; selects shared/test_<arch>_<freq>.xn")

set(TEST_PARAMS_FILE ${CMAKE_CURRENT_LIST_DIR}/test_params.json)

# Configure again when the parameters change
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${TEST_PARAMS_FILE})

# Convert a JSON array of numbers or strings into a CMake list
function(xud_json_list json_array out)
    set(result "")
    string(JSON length LENGTH "${json_array}")
    if(length GREATER 0)
        math(EXPR last "${length} - 1")
        foreach(index RANGE ${last})
            string(JSON element GET "${json_array}" ${index})
            list(APPEND result ${element})
        endforeach()
    endif()
    set(${out} ${result} PARENT_SCOPE)
endfunction()

# The values a test uses for one parameter: its own, if it overrides the
# parameter, or else those of every test level.
function(xud_test_param_values json test name out)
    string(JSON override ERROR_VARIABLE error GET "${json}" tests ${test} ${name})
    if(NOT error)
        xud_json_list("${override}" values)
    else()
        set(values "")
        string(JSON level_count LENGTH "${json}" levels)
        math(EXPR last_level "${level_count} - 1")
        foreach(index RANGE ${last_level})
            string(JSON level MEMBER "${json}" levels ${index})
            string(JSON level_array GET "${json}" levels ${level} ${name})
            xud_json_list("${level_array}" level_values)
            list(APPEND values ${level_values})
        endforeach()
        list(REMOVE_DUPLICATES values)
    endif()
    set(${out} ${values} PARENT_SCOPE)
endfunction()

# xud_test_configs(<test> <output variable>)
#
# The names of the configurations <test> runs at TEST_FREQ at any test level,
# named as the test bench names them:
#
#     <arch>_<core freq>_<dummy threads>_<endpoint>_<address>_<bus speed>_<hbw>
#
# The two exclusions match pytest_generate_tests() in conftest.py.
function(xud_test_configs test out)
    file(READ ${TEST_PARAMS_FILE} json)
    foreach(name arch ep address bus_speed dummy_threads core_freq hbw_support)
        xud_test_param_values("${json}" ${test} ${name} ${name}_values)
    endforeach()

    set(configs "")
    if(${TEST_ARCH} IN_LIST arch_values AND ${TEST_FREQ} IN_LIST core_freq_values)
        foreach(dummy_threads ${dummy_threads_values})
            foreach(ep ${ep_values})
                foreach(address ${address_values})
                    foreach(bus_speed ${bus_speed_values})
                        foreach(hbw ${hbw_support_values})
                            if(hbw STREQUAL hbw_on AND NOT bus_speed STREQUAL HS)
                                continue()  # High bandwidth is high speed only
                            endif()
                            if(hbw STREQUAL hbw_off AND test MATCHES "hbw")
                                continue()  # The high-bandwidth tests need it on
                            endif()
                            list(APPEND configs
                                 ${TEST_ARCH}_${TEST_FREQ}_${dummy_threads}_${ep}_${address}_${bus_speed}_${hbw})
                        endforeach()
                    endforeach()
                endforeach()
            endforeach()
        endforeach()
    endif()
    set(${out} ${configs} PARENT_SCOPE)
endfunction()

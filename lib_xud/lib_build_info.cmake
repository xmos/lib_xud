set(LIB_NAME lib_xud)
set(LIB_VERSION 4.0.1)
set(LIB_INCLUDES api src/user src/user/control/msos2 api/legacy src/core src/user/class)

set(LIB_DEPENDENT_MODULES "")

set(LIB_OPTIONAL_HEADERS xud_conf.h)

set(LIB_ASM_SRCS src/core/XUD_IoLoop.S
                 src/core/XUD_IoLoop_vx4b.S
                 src/core/XUD_TestMode.S
                 src/core/XUD_CRC5_Table.S
                 src/core/XUD_USBTile_Support.S
                 src/core/XUD_CRC5_Table_Addr.S)
set(LIB_COMPILER_FLAGS -O3
                       -fasm-linenum
                       -fcomment-asm
                       -DXUD_FULL_PIDTABLE=1
                       -g
                       -Wall
                       -Wextra
                       -Wconversion
                       -Wsign-compare
                       -Wdiv-by-zero
                       -Wfloat-equal
                       -Wshadow)

if(APP_BUILD_ARCH STREQUAL "vx4b")
    # Listing options of the XS assembler
    list(REMOVE_ITEM LIB_COMPILER_FLAGS -fasm-linenum -fcomment-asm)

    # A link of objects alone does not bring in libxc, which the XC sources need
    foreach(target ${APP_BUILD_TARGETS})
        target_link_libraries(${target} PRIVATE xc)
    endforeach()
else()
    set(LIB_COMPILER_FLAGS_XUD_IoLoop.S   ${LIB_COMPILER_FLAGS} -fschedule)

    set(LIB_COMPILER_FLAGS_XUD_Client.xc         ${LIB_COMPILER_FLAGS} -mno-dual-issue)
    set(LIB_COMPILER_FLAGS_XUD_Main.xc           ${LIB_COMPILER_FLAGS} -mno-dual-issue)
    set(LIB_COMPILER_FLAGS_XUD_PhyResetUser.xc   ${LIB_COMPILER_FLAGS} -mno-dual-issue)
    set(LIB_COMPILER_FLAGS_XUD_Support.xc        ${LIB_COMPILER_FLAGS} -mno-dual-issue)
    set(LIB_COMPILER_FLAGS_XUD_IOLoopCall.xc     ${LIB_COMPILER_FLAGS} -mno-dual-issue)
    set(LIB_COMPILER_FLAGS_XUD_Signalling.xc     ${LIB_COMPILER_FLAGS} -mno-dual-issue -Wno-return-type)
    set(LIB_COMPILER_FLAGS_XUD_TestMode.xc       ${LIB_COMPILER_FLAGS} -mno-dual-issue)
    set(LIB_COMPILER_FLAGS_XUD_SetCrcTableAddr.c ${LIB_COMPILER_FLAGS} -mno-dual-issue)
    set(LIB_COMPILER_FLAGS_XUD_User.c            ${LIB_COMPILER_FLAGS} -mno-dual-issue)
endif()

XMOS_REGISTER_MODULE()

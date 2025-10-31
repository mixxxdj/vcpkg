vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO PortAudio/portaudio
    REF 628552cae0e9fefc3d035cc86ad93fa7574928cf
    SHA512 16f33d65cc7da294b11309f2fa9ab289e5ad8498fe0d1e39d56c47433e425e2703056e3a911b85647414ad40a765af8f0f28372f972560388c13c9438216af54
    PATCHES
        use-vcpkg-asiosdk.patch
        0001-Add-basic-support-for-iOS-to-portaudio.patch
        0002-Update-CMakeLists-with-iOS-implementation.patch
        0003-Fix-renamed-memory-allocation-functions.patch
        0004-Add-Android-OBOE.patch # https://github.com/PortAudio/portaudio/pull/1084
)

string(COMPARE EQUAL "${VCPKG_CRT_LINKAGE}" "static" PA_DLL_LINK_WITH_STATIC_RUNTIME)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES
        asio PA_USE_ASIO
)

if(VCPKG_CMAKE_SYSTEM_NAME STREQUAL "Android")
    set(FEATURE_OPTIONS 
        ${FEATURE_OPTIONS}
        -DOBOE_LIBRARIES=${CURRENT_INSTALLED_DIR}/lib/liboboe.a
        -DOBOE_INCLUDE_DIR=${CURRENT_INSTALLED_DIR}/include/
    )
endif()

vcpkg_list(SET options)
if(VCPKG_TARGET_IS_WINDOWS)
    vcpkg_list(APPEND options
        -DPA_DLL_LINK_WITH_STATIC_RUNTIME=${PA_DLL_LINK_WITH_STATIC_RUNTIME}
        -DPA_LIBNAME_ADD_SUFFIX=OFF
        -DPA_USE_ASIO=${PA_USE_ASIO}
    )
elseif(VCPKG_TARGET_IS_IOS OR VCPKG_TARGET_IS_OSX)
    vcpkg_list(APPEND options
        # avoid absolute paths
        -DCOREAUDIO_LIBRARY:STRING=-Wl,-framework,CoreAudio
        -DAUDIOTOOLBOX_LIBRARY:STRING=-Wl,-framework,AudioToolbox
        -DAUDIOUNIT_LIBRARY:STRING=-Wl,-framework,AudioUnit
        -DCOREFOUNDATION_LIBRARY:STRING=-Wl,-framework,CoreFoundation
        -DCORESERVICES_LIBRARY:STRING=-Wl,-framework,CoreServices
    )
else()
    vcpkg_list(APPEND options
        -DPA_USE_JACK=ON
        -DPA_USE_ALSA=OFF
    )
endif()

vcpkg_cmake_configure(
    SOURCE_PATH "${SOURCE_PATH}"
    OPTIONS
        ${options}
    OPTIONS_DEBUG
        -DPA_ENABLE_DEBUG_OUTPUT:BOOL=ON
)

vcpkg_cmake_install()
vcpkg_cmake_config_fixup(CONFIG_PATH lib/cmake/${PORT})
vcpkg_copy_pdbs()
vcpkg_fixup_pkgconfig()

file(REMOVE_RECURSE
    "${CURRENT_PACKAGES_DIR}/debug/include"
    "${CURRENT_PACKAGES_DIR}/debug/share"
    "${CURRENT_PACKAGES_DIR}/share/doc"
)

vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE.txt")

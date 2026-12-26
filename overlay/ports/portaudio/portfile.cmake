vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO PortAudio/portaudio
    REF b0cc303e95fdb7c6c953337051378071c9043e88
    SHA512 fa7b40604ed97c1c5157c4faeb2188e7bbbddd06752811ff8d3facd30151e2f9104737210b7df21cf0f5c0661b28eb6db9b51da09cf015924b4e56835c111c46
    PATCHES
        "0001-Add-basic-support-for-iOS-to-portaudio.patch"
        "0002-Update-CMakeLists-with-iOS-implementation.patch"
        "0003-Fix-renamed-memory-allocation-functions.patch"
        "0004-Add-Android-OBOE.patch" # https://github.com/PortAudio/portaudio/pull/1084
        "0005-Use-provided-ASIO-SDK-zip.patch"
)

string(COMPARE EQUAL ${VCPKG_LIBRARY_LINKAGE} dynamic PA_BUILD_SHARED)
string(COMPARE EQUAL ${VCPKG_LIBRARY_LINKAGE} static PA_BUILD_STATIC)

vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
  FEATURES
    asio PA_USE_ASIO
    jack PA_USE_JACK
)

if(VCPKG_CMAKE_SYSTEM_NAME STREQUAL "Android")
    set(FEATURE_OPTIONS 
        ${FEATURE_OPTIONS}
        -DOBOE_LIBRARIES=${CURRENT_INSTALLED_DIR}/lib/liboboe.a
        -DOBOE_INCLUDE_DIR=${CURRENT_INSTALLED_DIR}/include/
    )
endif()

if(VCPKG_TARGET_IS_WINDOWS AND "asio" IN_LIST FEATURES)
    # Use the same ASIO SDK version as the vcpkg asiosdk port. PortAudio's
    # FindASIO otherwise downloads the current SDK, whose ASIOInt32 changes are
    # not supported by this PortAudio revision.
    vcpkg_download_distfile(ASIO_SDK_ZIP
        URLS "https://download.steinberg.net/sdk_downloads/ASIO-SDK_2.3.4_2025-10-15.zip"
        FILENAME "ASIO-SDK_2.3.4_2025-10-15-57de2c0cd0df.zip"
        SHA512 57de2c0cd0df0783275987e08255abfa49da12982f9d462ac40b7f57300c36e024dcb65d100b799fb3c96a9c7c5ee86e61ceb0e68d2839324206c1629d3905ed
    )
    list(APPEND FEATURE_OPTIONS "-DASIO_SDK_ZIP_PATH=${ASIO_SDK_ZIP}")
endif()

vcpkg_configure_cmake(
    SOURCE_PATH ${SOURCE_PATH}
    OPTIONS
        ${FEATURE_OPTIONS}
        -DPA_USE_DS=ON
        -DPA_USE_WASAPI=ON
        -DPA_USE_WDMKS=ON
        -DPA_USE_WMME=ON
        -DPA_LIBNAME_ADD_SUFFIX=OFF
        -DPA_BUILD_SHARED=${PA_BUILD_SHARED}
        -DPA_BUILD_STATIC=${PA_BUILD_STATIC}
        -DPA_DLL_LINK_WITH_STATIC_RUNTIME=OFF
    OPTIONS_DEBUG
        -DPA_ENABLE_DEBUG_OUTPUT:BOOL=ON
)

vcpkg_install_cmake()
vcpkg_fixup_cmake_targets(CONFIG_PATH "lib/cmake/${PORT}")
vcpkg_fixup_pkgconfig()
vcpkg_copy_pdbs()

file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include")
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/share")

if(VCPKG_LIBRARY_LINKAGE STREQUAL static)
    file(REMOVE_RECURSE ${CURRENT_PACKAGES_DIR}/bin ${CURRENT_PACKAGES_DIR}/debug/bin)
endif()

# Handle copyright
file(INSTALL "${SOURCE_PATH}/LICENSE.txt" DESTINATION "${CURRENT_PACKAGES_DIR}/share/${PORT}" RENAME "copyright")

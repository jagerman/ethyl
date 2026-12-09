find_package(PkgConfig REQUIRED)

# Uses the system's copy of a dependency if pkg-config finds one, and otherwise builds the submodule
# in `subdir`; either way, `smallname` and `smallname::smallname` become targets to link against.
macro(system_or_submodule BIGNAME smallname pkgconf subdir)
    option(FORCE_${BIGNAME}_SUBMODULE "force using ${smallname} submodule" OFF)
    if(NOT BUILD_STATIC_DEPS AND NOT FORCE_${BIGNAME}_SUBMODULE AND NOT FORCE_ALL_SUBMODULES)
        pkg_check_modules(${BIGNAME} ${pkgconf} IMPORTED_TARGET)
    endif()
    if(${BIGNAME}_FOUND)
        add_library(${smallname} INTERFACE)
        # Before CMake 3.21, PkgConfig::THING isn't created when the package needs no flags (CMake
        # bug 22180), and there is nothing to link.
        if(TARGET PkgConfig::${BIGNAME})
            target_link_libraries(${smallname} INTERFACE PkgConfig::${BIGNAME})
        endif()
        message(STATUS "Found system ${smallname} ${${BIGNAME}_VERSION}")
    else()
        message(STATUS "using ${smallname} submodule")
        add_subdirectory(${subdir} EXCLUDE_FROM_ALL)
    endif()
    if(NOT TARGET ${smallname}::${smallname})
        add_library(${smallname}::${smallname} ALIAS ${smallname})
    endif()
endmacro()

# Force shared libs off for any libraries we build inside here so that if we build a shared lib we
# don't end up with a libspdlog.so or whatever that would need to be distributed alongside
# libethyl.so
set(BUILD_SHARED_LIBS OFF)


#
# CPR
#
if(NOT TARGET cpr::cpr)
    set(CPR_USE_SYSTEM_CURL ON CACHE BOOL "")
    add_subdirectory(cpr EXCLUDE_FROM_ALL)
endif()

if(ethyl_ENABLE_SIGNER AND NOT TARGET secp256k1)
    #
    # SECP256k1
    #
    set(SECP256K1_ENABLE_MODULE_RECOVERY ON CACHE BOOL "")
    set(SECP256K1_VALGRIND OFF CACHE BOOL "")
    set(SECP256K1_BUILD_BENCHMARK OFF CACHE BOOL "")
    set(SECP256K1_BUILD_TESTS OFF CACHE BOOL "")
    set(SECP256K1_BUILD_EXHAUSTIVE_TESTS OFF CACHE BOOL "")
    set(SECP256K1_BUILD_CTIME_TESTS OFF CACHE BOOL "")
    set(SECP256K1_BUILD_EXAMPLES OFF CACHE BOOL "")
    system_or_submodule(SECP256K1 secp256k1 libsecp256k1>=0.2 secp256k1)
endif()

#
# Catch2
#
if(ethyl_ENABLE_UNIT_TESTING AND NOT TARGET Catch2)
    add_subdirectory(Catch2 EXCLUDE_FROM_ALL)
endif()

#
# oxen-encoding
#
if(NOT TARGET oxenc::oxenc)
    system_or_submodule(OXENC oxenc liboxenc>=1.1.0 oxen-encoding)
endif()

if(NOT TARGET oxen::logging)
    system_or_submodule(OXENLOGGING oxen-logging liboxen-logging>=1.1.0 oxen-logging)
    if(OXENLOGGING_FOUND)
        # If we load oxen-logging via system lib then we won't necessarily have fmt/spdlog targets, but
        # this script will give us them:
        include(oxen-logging/cmake/load_fmt_spdlog.cmake)

        add_library(oxen-logging-fmt-spdlog INTERFACE)
        target_link_libraries(oxen-logging-fmt-spdlog INTERFACE oxen-logging
            ${OXEN_LOGGING_FMT_TARGE} ${OXEN_LOGGING_SPDLOG_TARGET})
        add_library(oxen::logging ALIAS oxen-logging-fmt-spdlog)
    endif()
endif()

#
# nlohmann_json
#
if(NOT TARGET nlohmann_json::nlohmann_json)
    set(JSON_MultipleHeaders ON CACHE BOOL "") # Allows multi-header nlohmann use
    system_or_submodule(NLOHMANN nlohmann_json nlohmann_json>=3.7.0 json)
endif()

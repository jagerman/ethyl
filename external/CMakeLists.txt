# Force shared libs off for any libraries we build inside here so that if we build a shared lib we
# don't end up with a libspdlog.so or whatever that would need to be distributed alongside
# libethyl.so
set(BUILD_SHARED_LIBS OFF)

if(NOT TARGET cpr::cpr)
    set(CPR_USE_SYSTEM_CURL ON CACHE BOOL "")
    add_subdirectory(cpr EXCLUDE_FROM_ALL)
endif()

if(ethyl_ENABLE_SIGNER AND NOT TARGET secp256k1)
    set(SECP256K1_ENABLE_MODULE_RECOVERY ON CACHE BOOL "")
    set(SECP256K1_VALGRIND OFF CACHE BOOL "")
    set(SECP256K1_BUILD_BENCHMARK OFF CACHE BOOL "")
    set(SECP256K1_BUILD_TESTS OFF CACHE BOOL "")
    set(SECP256K1_BUILD_EXHAUSTIVE_TESTS OFF CACHE BOOL "")
    set(SECP256K1_BUILD_CTIME_TESTS OFF CACHE BOOL "")
    set(SECP256K1_BUILD_EXAMPLES OFF CACHE BOOL "")
    sessiondep_or_submodule(libsecp256k1 0.2 secp256k1 secp256k1)
endif()

if(ethyl_ENABLE_UNIT_TESTING AND NOT TARGET Catch2)
    add_subdirectory(Catch2 EXCLUDE_FROM_ALL)
endif()

if(NOT TARGET oxenc::oxenc)
    sessiondep_or_submodule(liboxenc 1.1.0 oxen-encoding oxenc::oxenc)
endif()

include(oxen-logging/cmake/load.cmake)

if(NOT TARGET nlohmann_json::nlohmann_json)
    set(JSON_MultipleHeaders ON CACHE BOOL "") # Allows multi-header nlohmann use
    sessiondep_or_submodule(nlohmann_json 3.7.0 json nlohmann_json::nlohmann_json)
endif()

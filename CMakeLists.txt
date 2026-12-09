cmake_minimum_required(VERSION 3.18)

# When bumping the version, bump the 3rd version for source-only changes (i.e. no API changes in
# headers), and the 2nd version if anything in the headers change.
project(
  ethyl
  VERSION 0.2.0
  LANGUAGES C CXX
)

if(CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)
    set(ethyl_IS_TOPLEVEL_PROJECT TRUE)
else()
    set(ethyl_IS_TOPLEVEL_PROJECT FALSE)
endif()

# These are choices for whoever is building, so ethyl only makes them when it is that build, and
# leaves them to the parent project when it is a subproject.
if(ethyl_IS_TOPLEVEL_PROJECT)
    if(PROJECT_SOURCE_DIR STREQUAL PROJECT_BINARY_DIR)
        message(FATAL_ERROR "In-source builds not allowed. Please make a new directory (called a build directory) and run CMake from there.\n")
    endif()

    get_property(multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
    if(NOT multi_config AND NOT CMAKE_BUILD_TYPE)
        set(CMAKE_BUILD_TYPE "Debug" CACHE STRING "Build type" FORCE)
    endif()

    set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
    option(BUILD_SHARED_LIBS "Build libraries as shared libraries" ON)
endif()

option(ethyl_WARNINGS_AS_ERRORS "Treat compiler warnings as errors." ${ethyl_IS_TOPLEVEL_PROJECT})
# This is mainly useful for system packaging to create libethyl.so.x.y instead of just libethyl.so:
option(ethyl_VERSION_SO "Add the project major/minor version into the shared library filename" OFF)
option(ethyl_ENABLE_UNIT_TESTING "Enable unit tests for the projects (from the `test` subfolder)." ${ethyl_IS_TOPLEVEL_PROJECT})
option(ethyl_ENABLE_CRYPTO_LIBRARY "Use the internal crypto library" ON)
option(ethyl_ENABLE_SIGNER "Build ethyl::Signer and secp256k1" ON)
option(ethyl_INSTALL "Add libraries/headers to cmake install target; defaults to ON if we are the top-level project"
    ${ethyl_IS_TOPLEVEL_PROJECT})

if(ethyl_ENABLE_UNIT_TESTING AND NOT ethyl_ENABLE_SIGNER)
    message(FATAL_ERROR "Configuration error: ethyl_ENABLE_UNIT_TESTING requires ethyl_ENABLE_SIGNER")
endif()

# ethyl, and the dependencies it builds, need C++20.  This only applies within ethyl's own
# directory, and only raises the standard, so a parent project building with something newer keeps
# it.  target_compile_features can't do this: it never reaches a target's dependencies (such as the
# fmt and spdlog that liblogging builds), and a dependency found through pkg-config doesn't declare
# the standard it needs.
if(NOT CMAKE_CXX_STANDARD OR CMAKE_CXX_STANDARD LESS 20)
    set(CMAKE_CXX_STANDARD 20)
endif()
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# The dependencies in external/ are static libraries, and get linked into libethyl, which may be
# shared.  This only applies within ethyl's own directory.
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

include(cmake/session-deps/Deps.cmake)
add_subdirectory(external)
add_subdirectory(src/ethyl-keccak)

add_library(ethyl
    src/utils.cpp
    src/provider.cpp
    src/transaction.cpp
)
if(ethyl_ENABLE_SIGNER)
    target_sources(ethyl PRIVATE src/signer.cpp)
endif()
target_compile_features(ethyl PUBLIC cxx_std_20)

if(ethyl_VERSION_SO)
    set_target_properties(ethyl PROPERTIES SOVERSION ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR})
endif()

target_compile_options(ethyl PRIVATE
    -Wall
    -Wextra
    -Wnon-virtual-dtor
    -Wcast-align
    -Wunused
    -Woverloaded-virtual
    -Wpedantic
    -Wconversion
    -Wsign-conversion
    -Wnull-dereference
    -Wdouble-promotion
    -Wformat=2
)
if(CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
    target_compile_options(ethyl PRIVATE
        -Wmisleading-indentation
        -Wduplicated-cond
        -Wduplicated-branches
        -Wlogical-op
        -Wuseless-cast
    )
endif()
if(ethyl_WARNINGS_AS_ERRORS)
    target_compile_options(ethyl PRIVATE -Werror)
    # gcc's -Wmaybe-uninitialized has too many false positives to be fatal: it fires inside
    # nlohmann/json.hpp, for instance, when the bundled json is used.
    if(CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
        target_compile_options(ethyl PRIVATE -Wno-error=maybe-uninitialized)
    endif()
endif()

target_link_libraries(
  ethyl
  PUBLIC
    nlohmann_json::nlohmann_json
    oxenc::oxenc
    ethyl-keccak
  PRIVATE
    cpr::cpr
    oxen::logging
)
if(ethyl_ENABLE_SIGNER)
    target_link_libraries(ethyl PUBLIC secp256k1)
endif()

target_include_directories(
    ethyl
    PUBLIC
    $<INSTALL_INTERFACE:include>
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
)

if(ethyl_ENABLE_UNIT_TESTING)
    enable_testing()
    add_subdirectory(test)
endif()

if(ethyl_INSTALL)
    include(GNUInstallDirs)

    install(DIRECTORY include/ethyl TYPE INCLUDE PATTERN signer.hpp EXCLUDE)
    if(ethyl_ENABLE_SIGNER)
        install(FILES include/ethyl/signer.hpp DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/ethyl)
    endif()

    install(
        TARGETS ethyl
        DESTINATION ${CMAKE_INSTALL_LIBDIR})

    configure_file(libethyl.pc.in libethyl.pc @ONLY)
    install(
        FILES ${CMAKE_CURRENT_BINARY_DIR}/libethyl.pc
        DESTINATION ${CMAKE_INSTALL_LIBDIR}/pkgconfig)
endif()

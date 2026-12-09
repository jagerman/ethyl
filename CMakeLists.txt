cmake_minimum_required(VERSION 3.15)

set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

# When bumping the version, bump the 3rd version for source-only changes (i.e. no API changes in
# headers), and the 2nd version if anything in the headers change.
project(
  ethyl
  VERSION 0.1.1
  LANGUAGES C CXX
)

if(CMAKE_PROJECT_NAME STREQUAL PROJECT_NAME)
    set(${PROJECT_NAME}_IS_TOPLEVEL_PROJECT TRUE)
else()
    set(${PROJECT_NAME}_IS_TOPLEVEL_PROJECT FALSE)
endif()

include(cmake/StandardSettings.cmake)
if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE "Debug")
endif()

if(PROJECT_SOURCE_DIR STREQUAL PROJECT_BINARY_DIR)
  message(FATAL_ERROR "In-source builds not allowed. Please make a new directory (called a build directory) and run CMake from there.\n")
endif()

add_subdirectory(external)
add_subdirectory(src/ethyl-keccak)

set(sources
    src/utils.cpp
    src/provider.cpp
    src/transaction.cpp
)
if(${PROJECT_NAME}_ENABLE_SIGNER)
    list(APPEND sources src/signer.cpp)
endif()

add_library(${PROJECT_NAME} ${sources})

if(${PROJECT_NAME}_ENABLE_UNIT_TESTING)
    enable_testing()
    add_subdirectory(test)
endif()

set_target_properties(
    ${PROJECT_NAME}
    PROPERTIES
    ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib/${CMAKE_BUILD_TYPE}"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib/${CMAKE_BUILD_TYPE}"
)
if(${PROJECT_NAME}_VERSION_SO)
  set_target_properties(
      ${PROJECT_NAME}
      PROPERTIES
      SOVERSION ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR})
endif()

include(cmake/CompilerWarnings.cmake)
set_project_warnings(${PROJECT_NAME})

target_link_libraries(
  ${PROJECT_NAME}
  PUBLIC
    nlohmann_json::nlohmann_json
    oxenc::oxenc
    ethyl-keccak
  PRIVATE
    cpr::cpr
    oxen::logging
)
if(${PROJECT_NAME}_ENABLE_SIGNER)
    target_link_libraries(${PROJECT_NAME} PUBLIC secp256k1)
endif()

target_include_directories(
    ${PROJECT_NAME}
    PUBLIC
    $<INSTALL_INTERFACE:include>
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
)

if(${PROJECT_NAME}_INSTALL)
    include(GNUInstallDirs)

    set(header_exclude)
    if(NOT ${PROJECT_NAME}_ENABLE_SIGNER)
        set(header_exclude PATTERN "signer.hpp" EXCLUDE)
    endif()

    install(
        DIRECTORY include/ethyl
        TYPE INCLUDE
        FILES_MATCHING
        PATTERN "*.hpp"
        PATTERN "*.h"
        ${header_exclude})

    install(
        TARGETS ${PROJECT_NAME}
        DESTINATION ${CMAKE_INSTALL_LIBDIR})

    configure_file(libethyl.pc.in libethyl.pc @ONLY)
    install(
        FILES ${CMAKE_CURRENT_BINARY_DIR}/libethyl.pc
        DESTINATION ${CMAKE_INSTALL_LIBDIR}/pkgconfig)
endif()

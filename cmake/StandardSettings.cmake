option(${PROJECT_NAME}_WARNINGS_AS_ERRORS "Treat compiler warnings as errors." ${${PROJECT_NAME}_IS_TOPLEVEL_PROJECT})

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

option(BUILD_SHARED_LIBS "Build libraries as shared libraries" ON)

# This is mainly useful for system packaging to create libethyl.so.x.y instead of just libethyl.so:
option(${PROJECT_NAME}_VERSION_SO "Add the project major/minor version into the shared library filename" OFF)

option(${PROJECT_NAME}_ENABLE_UNIT_TESTING "Enable unit tests for the projects (from the `test` subfolder)." ${${PROJECT_NAME}_IS_TOPLEVEL_PROJECT})

option(${PROJECT_NAME}_ENABLE_CRYPTO_LIBRARY "Use the internal crypto library" ON)

option(${PROJECT_NAME}_ENABLE_SIGNER "Build ethyl::Signer and secp256k1" ON)

if(${PROJECT_NAME}_ENABLE_UNIT_TESTING AND NOT ${PROJECT_NAME}_ENABLE_SIGNER)
    message(FATAL_ERROR "Configuration error: ${PROJECT_NAME}_ENABLE_UNIT_TESTING requires ${PROJECT_NAME}_ENABLE_SIGNER")
endif()

option(${PROJECT_NAME}_INSTALL "Add libraries/headers to cmake install target; defaults to ON if we are the top-level project"
    ${${PROJECT_NAME}_IS_TOPLEVEL_PROJECT})

# The keccak implementation here is copied from oxen-core; we only compile this if building ethyl
# standalone; when building inside oxen-core we set the ENABLE_CRYPTO_LIBRARY to false so that the
# ethyl-keccak just transitively links to cncrypto instead.


if(${PROJECT_NAME}_ENABLE_CRYPTO_LIBRARY)
    add_library(ethyl-keccak STATIC crypto/keccak.cpp)
    # oxenc's headers need C++20, but a system oxenc found through pkg-config doesn't say so.
    target_compile_features(ethyl-keccak PRIVATE cxx_std_20)
    target_include_directories(ethyl-keccak PUBLIC .)
    target_link_libraries(ethyl-keccak PRIVATE oxenc::oxenc)
else()
    add_library(ethyl-keccak INTERFACE)
    target_link_libraries(ethyl-keccak INTERFACE cncrypto)
endif()

# Ethyl

C++ library for communicating with Ethereum.

## Building

Clone the repository `git clone --recursive` or if already cloned, `git
submodule update --init --recursive` at the root to ensure all source code is
retrieved.

Then run the following commands from the root of this repository:

**Linux**

ethyl needs a C++20 compiler (such as g++ 11 or newer), CMake 3.18 or newer, pkg-config, and
libcurl with HTTPS support.  libsecp256k1, nlohmann-json, oxen-encoding and liblogging are used
from the system if pkg-config finds suitable versions, and are otherwise built from the submodules.

```
# Install dependencies
apt install cmake g++ pkg-config libcurl4-openssl-dev libsecp256k1-dev nlohmann-json3-dev

# Build
cmake -B build -S .
cmake --build build --parallel --verbose
```

**Windows via MSYS2 (MinGW, UCRT64, e.t.c)**

```
# Update pacman and install dependencies
pacman -Syuu # Terminal may prompt to restart before proceeding
pacman -S git base-devel libargp-devel cmake gcc libcurl-devel autoconf automake libtool

# Build
cmake -B build -S .
cmake --build build --parallel --verbose
```

Various options can be added to the `cmake` configure line; some common options are:
- `-DCMAKE_BUILD_TYPE=Release` to make a release build (the default is a debug build).
- `-DBUILD_STATIC_DEPS=ON` to build libsecp256k1, nlohmann-json, oxen-encoding and liblogging from
  the submodules even when the system has suitable versions.
- `-Dethyl_ENABLE_SIGNER=OFF` to leave out `ethyl::Signer`, and with it libsecp256k1.  The tests
  need the signer, so this also needs `-Dethyl_ENABLE_UNIT_TESTING=OFF`.
- `-Dethyl_ENABLE_UNIT_TESTING=OFF` to skip building the tests.
- `-Dethyl_WARNINGS_AS_ERRORS=OFF` to stop warnings from failing the build.

When ethyl is built as a subdirectory of another CMake project, the tests, warnings as errors and
installation are off by default, and ethyl leaves build-wide settings (build type, shared libraries,
compiler launchers) to that project.

## Testing

The tests use [Catch2](https://github.com/catchorg/Catch2), and are built in `build/test`:

- `basic_tests` runs on its own.
- `ethereum_client_tests` needs an Ethereum development node, such as anvil (from
  [Foundry](https://github.com/foundry-rs/foundry)), listening at `127.0.0.1:8545` (just run
  `anvil`), or at the address in the `ETH_RPC` environment variable.

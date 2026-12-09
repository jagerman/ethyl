# Linux builds run in our Debian/Ubuntu images on the docker agents, macOS builds directly on the
# Mac agents.

registry = "registry.session.codes/"

events = ["push", "pull_request", "tag", "deployment", "cron", "manual"]

apt_get = "apt-get -o=Dpkg::Use-Pty=0 -q"

lib_deps = ["libcurl4-openssl-dev", "libsecp256k1-dev", "nlohmann-json3-dev"]
default_deps = ["g++"] + lib_deps

default_cmake = {
    "CMAKE_BUILD_TYPE": "Release",
    "CMAKE_CXX_FLAGS": "-fdiagnostics-color=always",
    "CMAKE_C_COMPILER_LAUNCHER": "ccache",
    "CMAKE_CXX_COMPILER_LAUNCHER": "ccache",
}

# The Ethereum client tests need a development node, which the Linux builds run as the anvil
# service; the macOS agents can't run services, so they only run the basic tests.
basic_tests = ["./test/basic_tests --colour-mode ansi"]
all_tests = basic_tests + ["./test/ethereum_client_tests --colour-mode ansi"]

# anvil runs as the container's entrypoint rather than from commands, which Woodpecker runs through
# a shell: as the container's main process, the shell ignores the SIGTERM that stops the service at
# the end of the workflow, gets killed, and the killed service fails the workflow.  anvil itself
# exits cleanly on SIGTERM.
anvil = {
    "name": "anvil",
    "image": "ghcr.io/foundry-rs/foundry:latest",
    "pull": True,
    "entrypoint": ["anvil", "--host", "0.0.0.0"],
}

def cmake_args(opts):
    args = []
    for k, v in opts.items():
        if type(v) == "bool":
            v = "ON" if v else "OFF"
        elif " " in v:
            v = '"%s"' % v
        args.append("-D%s=%s" % (k, v))
    return " ".join(args)

def workflow(name, labels, step, services = []):
    wf = {
        "name": name,
        "labels": labels,
        "when": [{"event": events}],
        "steps": [dict(step, name = "build")],
    }
    if services:
        wf["services"] = services
    return wf

# The build step, without its image: the commands, run from the top of the checkout, run the given
# setup commands, configure and build in build/, and then run the given test commands there.
def build_step(setup, cmake, test):
    return {
        "environment": {"CLICOLOR_FORCE": "1"},  # Lets color through ninja (1.9+)
        "commands": ['echo "Building on $${CI_MACHINE}"'] + setup + [
            "mkdir build",
            "cd build",
            "cmake .. -G Ninja " + cmake_args(dict(default_cmake, **cmake)),
            "ninja -v",
        ] + test,
    }

def linux(name, image, arch = "amd64", deps = default_deps, cmake = {}):
    step = build_step(
        [
            'echo "man-db man-db/auto-update boolean false" | debconf-set-selections',
            apt_get + " update",
            apt_get + " install -y eatmydata",
            "eatmydata " + apt_get + " dist-upgrade -y",
            "eatmydata " + apt_get + " install --no-install-recommends -y " +
            " ".join(["cmake", "git", "ninja-build", "pkg-config", "ccache"] + deps),
        ],
        cmake,
        all_tests,
    )
    step["environment"]["ETH_RPC"] = "anvil:8545"
    return workflow(
        name,
        {"platform": "linux/" + arch, "backend": "docker"},
        dict(step, image = registry + image, pull = True),
        services = [anvil],
    )

def clang(version):
    return linux(
        "Debian sid: clang-%d (amd64)" % version,
        "debian-sid-clang",
        deps = ["clang-%d" % version] + lib_deps,
        cmake = {"CMAKE_C_COMPILER": "clang-%d" % version, "CMAKE_CXX_COMPILER": "clang++-%d" % version},
    )

# Builds against libc++, so the C++ dependencies (fmt and spdlog, in particular) have to be built
# here too, rather than used from the system, where they are built against libstdc++.
def full_llvm(version):
    cmake = {
        "CMAKE_C_COMPILER": "clang-%d" % version,
        "CMAKE_CXX_COMPILER": "clang++-%d" % version,
        "CMAKE_CXX_FLAGS": "-fdiagnostics-color=always -stdlib=libc++",
        "BUILD_STATIC_DEPS": True,
    }
    for kind in ["EXE", "MODULE", "SHARED"]:
        cmake["CMAKE_%s_LINKER_FLAGS" % kind] = "-fuse-ld=lld-%d" % version
    return linux(
        "Debian sid: llvm-%d (amd64)" % version,
        "debian-sid-clang",
        deps = [
            "clang-%d" % version,
            "lld-%d" % version,
            "libc++-%d-dev" % version,
            "libc++abi-%d-dev" % version,
            "libcurl4-openssl-dev",
        ],
        cmake = cmake,
    )

def macos(name, arch, cmake = {}):
    return workflow(
        name,
        {"platform": "darwin/" + arch, "backend": "local"},
        dict(build_step([], cmake, basic_tests), image = "sh"),
    )

def main(ctx):
    return [
        linux("Debian sid (amd64)", "debian-sid"),
        linux("Debian sid: Debug (amd64)", "debian-sid", cmake = {"CMAKE_BUILD_TYPE": "Debug"}),
        clang(21),
        full_llvm(21),
        clang(23),
        full_llvm(23),
        linux("Debian bookworm (amd64)", "debian-bookworm"),
        linux("Debian stable (i386)", "debian-stable/i386"),

        # ARM builds; armhf builds in a 32-bit image on the arm64 agents.
        linux("Debian sid (ARM64)", "debian-sid", arch = "arm64"),
        linux("Debian stable (armhf)", "debian-stable/arm32v7", arch = "arm64"),

        linux("Ubuntu resolute (amd64)", "ubuntu-resolute"),
        linux("Ubuntu noble (amd64)", "ubuntu-noble"),
        linux("Ubuntu jammy (amd64)", "ubuntu-jammy"),

        macos("macOS (Release, Intel)", "amd64"),
        macos("macOS (Debug, Intel)", "amd64", cmake = {"CMAKE_BUILD_TYPE": "Debug"}),
        macos("macOS (Release, ARM)", "arm64"),
        macos("macOS (Debug, ARM)", "arm64", cmake = {"CMAKE_BUILD_TYPE": "Debug"}),
    ]

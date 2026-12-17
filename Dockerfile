# Build recipe for pwilkin/trellis.cpp runtime binaries consumed by blogle/dotfiles.
# Upstream is fetched by commit SHA; this repository never forks or patches it.

FROM nvidia/cuda:12.9.1-devel-ubuntu24.04@sha256:020bc241a628776338f4d4053fed4c38f6f7f3d7eb5919fecb8de313bb8ba47c AS build

ARG TRELLIS_COMMIT

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      ca-certificates \
      cmake \
      g++ \
      git \
      ninja-build \
    && rm -rf /var/lib/apt/lists/*

RUN test -n "${TRELLIS_COMMIT}" \
    && git init /src \
    && git -C /src remote add origin https://github.com/pwilkin/trellis.cpp.git \
    && git -C /src fetch --depth=1 origin "${TRELLIS_COMMIT}" \
    && git -C /src checkout --detach FETCH_HEAD \
    && test "$(git -C /src rev-parse HEAD)" = "${TRELLIS_COMMIT}" \
    && git -C /src submodule update --init --recursive --depth=1

RUN cmake -S /src -B /build -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DGGML_CUDA=ON \
      -DCMAKE_CUDA_ARCHITECTURES="60-real;61-real;70-real" \
      -DCMAKE_EXE_LINKER_FLAGS="-Wl,--no-as-needed -L/usr/local/cuda/targets/x86_64-linux/lib/stubs -lcuda" \
    && cmake --build /build --target trellis-server -j"$(nproc)"

# Flatten real files (resolving symlinks) into a single directory so the
# published tarball is extraction-only. libgomp comes from the toolchain image.
RUN mkdir /dist \
    && cp -L /build/trellis-server \
      /build/libggml.so.0 \
      /build/libggml-base.so.0 \
      /build/libggml-cpu.so.0 \
      /build/libggml-cuda.so.0 \
      /lib/x86_64-linux-gnu/libgomp.so.1 \
      /dist/

FROM scratch AS dist

COPY --from=build /dist/ /

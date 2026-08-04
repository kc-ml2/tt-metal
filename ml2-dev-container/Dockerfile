# syntax=docker/dockerfile:1
# Podman-compatible, source-free TT-Metal development toolchain for ML2.
#
# TT-Metal source, build outputs, Python requirements, and tt-smi are
# intentionally not included. Mount a checkout at /work and create its venv
# and build directory there.

ARG UBUNTU_VERSION=24.04
ARG PYTHON_VERSION=3.12
ARG UV_IMAGE=ghcr.io/astral-sh/uv@sha256:9a23023be68b2ed09750ae636228e903a54a05ea56ed03a934d00fe9fbeded4b

FROM ${UV_IMAGE} AS uv-layer

FROM ubuntu:${UBUNTU_VERSION}

ARG PYTHON_VERSION

LABEL org.opencontainers.image.source="https://github.com/kc-ml2/tt-metal" \
      org.opencontainers.image.licenses="Apache-2.0"

ENV DEBIAN_FRONTEND=noninteractive \
    UV_PYTHON_INSTALL_DIR=/usr/local/share/uv \
    PYTHON_ENV_DIR=/opt/venv \
    CCACHE_TEMPDIR=/tmp/ccache

COPY --from=uv-layer /uv /uvx /usr/local/bin/

# Keep the install script beside its SFPI metadata so its normal (non-Bake)
# path can install CMake, SFPI, OpenMPI/ULFM, and the complete system toolchain.
COPY install_dependencies.sh /opt/tt-metal-infra/install_dependencies.sh
COPY tt_metal/sfpi-info.sh /opt/tt-metal-infra/tt_metal/sfpi-info.sh
COPY tt_metal/sfpi-version /opt/tt-metal-infra/tt_metal/sfpi-version

RUN /bin/bash -euxo pipefail -c '\
        /opt/tt-metal-infra/install_dependencies.sh; \
        apt-get update; \
        apt-get install -y --no-install-recommends \
            bc \
            ccache \
            clang-tidy-20 \
            dialog \
            file \
            gdb \
            graphviz \
            less \
            libclang-20-dev \
            libclang-rt-20-dev \
            llvm-20 \
            mold \
            nano \
            sudo \
            uuid-runtime \
            vim \
            zstd; \
        update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-14 140; \
        update-alternatives --install /usr/bin/g++ g++ /usr/bin/g++-14 140; \
        update-alternatives --install /usr/bin/clang clang /usr/bin/clang-20 200; \
        update-alternatives --install /usr/bin/clang++ clang++ /usr/bin/clang++-20 200; \
        update-alternatives --install /usr/bin/clang-tidy clang-tidy /usr/bin/clang-tidy-20 200; \
        apt-get clean; \
        rm -rf /var/lib/apt/lists/* /tmp/*'

# This venv only supplies common build tooling. Each mounted TT-Metal checkout
# owns and manages its project-specific Python environment.
RUN /bin/bash -euxo pipefail -c '\
        uv python install "${PYTHON_VERSION}"; \
        umask 000; \
        uv venv \
            --python "${PYTHON_VERSION}" \
            --link-mode copy \
            --managed-python \
            --relocatable \
            "${PYTHON_ENV_DIR}"; \
        uv pip install \
            --python "${PYTHON_ENV_DIR}/bin/python" \
            --no-cache-dir \
            uv build numpy setuptools==80.10.2; \
        uv cache clean; \
        rm -rf /root/.cache'

ENV OMPI_VERSION=v5.0.7
ENV OMPI_PREFIX="/opt/openmpi-${OMPI_VERSION}-ulfm"
ENV PATH="${PYTHON_ENV_DIR}/bin:${OMPI_PREFIX}/bin:${PATH}" \
    VIRTUAL_ENV="${PYTHON_ENV_DIR}" \
    LD_LIBRARY_PATH="${OMPI_PREFIX}/lib" \
    CPATH="${OMPI_PREFIX}/include" \
    PKG_CONFIG_PATH="${OMPI_PREFIX}/lib/pkgconfig"

RUN git config --system --add safe.directory '*'

RUN mkdir -p /work

WORKDIR /work
CMD ["/bin/bash"]

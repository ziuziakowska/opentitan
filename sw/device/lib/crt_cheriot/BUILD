# Copyright lowRISC contributors (OpenTitan project).
# Licensed under the Apache License, Version 2.0, see LICENSE for details.
# SPDX-License-Identifier: Apache-2.0

package(default_visibility = ["//visibility:public"])

cc_library(
    name = "crt",
    srcs = ["crt.S"],
    target_compatible_with = ["//toolchain:isa_cheriot"],
    deps = [],
    # TODO: do I need this? RV32 crt.S manages fine without it.
    # `_ottf_start` is only referenced by the linker script's ENTRY().
    alwayslink = True,
)

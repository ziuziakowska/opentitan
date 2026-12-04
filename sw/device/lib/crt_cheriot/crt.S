// Copyright lowRISC contributors (OpenTitan project).
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0

// Load the absolute (integer) address of a symbol.
.macro la_abs reg, symbol
  lui   \reg, %hi(\symbol)
  addi  \reg, \reg, %lo(\symbol)
.endm

  .section .crt, "ax", @progbits

// a0: pointer to start of section
// a1: pointer to the end of section
// clobbers: a0, t0
  .balign 4
  .global crt_section_clear
  .type crt_section_clear, @function
crt_section_clear:

  bgeu a0, a1, .L_clear_nothing

  or   t0, a0, a1
  andi t0, t0, 0x3
  bnez t0, .L_clear_error

  cspecialr  t0, mtdc
  csetaddr   ca0, ct0, a0
  sub        t0, a1, a0
  csetbounds ca0, ca0, t0
.L_clear_loop:
  sw            zero, 0(a0)
  cincoffsetimm ca0, ca0, 4
  bltu          a0, a1, .L_clear_loop
  cret

.L_clear_nothing:
  bne  a0, a1, .L_clear_error
  cret

.L_clear_error:
  unimp

  .size crt_section_clear, .-crt_section_clear

// a0: pointer to start of destination
// a1: pointer to end of destination
// a2: pointer to source data
// clobbers: a0, a2, t0, t1
  .balign 4
  .global crt_section_copy
  .type crt_section_copy, @function
crt_section_copy:

  bgeu a0, a1, .L_copy_nothing

  or   t0, a0, a1
  andi t0, t0, 0x3
  bnez t0, .L_copy_error

  sub  t0, a0, a2
  sub  t1, a1, a0
  bltu t0, t1, .L_copy_error

  cspecialr  t0, mtdc
  csetaddr   ca0, ct0, a0
  csetaddr   ca2, ct0, a2
  sub        t0, a1, a0
  csetbounds ca0, ca0, t0
  csetbounds ca2, ca2, t0

.L_copy_loop:
  lw            t0, 0(a2)
  cincoffsetimm ca2, ca2, 4
  sw            t0, 0(a0)
  cincoffsetimm ca0, ca0, 4
  bltu          a0, a1, .L_copy_loop
  cret

.L_copy_nothing:
  bne a0, a1, .L_copy_error
  cret

.L_copy_error:
  unimp

  .size crt_section_copy, .-crt_section_copy

  .balign 4
  .global crt_cap_relocs
  .type crt_cap_relocs, @function
crt_cap_relocs:
// a0: address of __cap_relocs_start
// a1: address of __cap_relocs_end
// clobbers: a0, t0, t1, t2

  // TODO: check misalignment
  // TODO: check length
  // TODO: zero check
  cspecialr  t0, mtdc
  csetaddr   ca0, ct0, a0
  sub        t0, a1, a0
  csetbounds ca0, ca0, t0
  // Capability relocations are of this form:
  //
  // struct cap_reloc {
  //    unsigned long cr_location;
  //    unsigned long cr_base;
  //    unsigned long cr_offset;
  //    unsigned long cr_length;
  //    unsigned long cr_flags;
  // }
  //
  // The capability to be written is built in t0.


.L_cap_relocs_loop:
  bgeu a0, a1, .L_cap_relocs_done

  lw t0, (4 * 4)(a0)
  li t1, (1 << 31)
  and t1, t0, t1
  bnez t1, .L_cap_reloc_executable
  li t1, (1 << 30)
  and t1, t0, t1
  bnez t1, .L_cap_reloc_data_ro
  // Fallthrough - RW data capability.

.L_cap_reloc_data_rw:
  // RW data capability.
  cspecialr ct0, mtdc
  lw t1, (0 * 4)(a0) // `cr_location`.
  csetaddr ct2, ct0, t1
  csetboundsimm ct2, ct2, 8
  lw t1, (1 * 4)(a0) // `cr_base`.
  csetaddr ct0, ct0, t1
  lw t1, (3 * 4)(a0) // `cr_length`.
  csetbounds ct0, ct0, t1
  lw t1, (2 * 4)(a0) // `cr_offset`.
  cincoffset ct0, ct0, t1
  li t1, ~(__CHERI_CAP_PERMISSION_PERMIT_EXECUTE__)
  candperm ct0, ct0, t1

  sc ct0, 0(ct2)
  cincoffsetimm ca0, ca0, (5 * 4)
  j .L_cap_relocs_loop

.L_cap_reloc_data_ro:
  // RO data capability.
  cspecialr ct0, mtdc
  lw t1, (0 * 4)(a0) // `cr_location`.
  csetaddr ct2, ct0, t1
  csetboundsimm ct2, ct2, 8
  lw t1, (1 * 4)(a0) // `cr_base`.
  csetaddr ct0, ct0, t1
  lw t1, (3 * 4)(a0) // `cr_length`.
  csetbounds ct0, ct0, t1
  lw t1, (2 * 4)(a0) // `cr_offset`.
  cincoffset ct0, ct0, t1
  li t1, ~(__CHERI_CAP_PERMISSION_PERMIT_EXECUTE__ | __CHERI_CAP_PERMISSION_PERMIT_STORE__)
  candperm ct0, ct0, t1

  sc ct0, 0(ct2)
  cincoffsetimm ca0, ca0, (5 * 4)
  j .L_cap_relocs_loop

.L_cap_reloc_executable:
  // Executable capability.
  cspecialr ct0, mtcc
  lw t1, (0 * 4)(a0) // `cr_location`.
  csetaddr ct2, ct0, t1
  csetboundsimm ct2, ct2, 8
  lw t1, (1 * 4)(a0) // `cr_base`.
  csetaddr ct0, ct0, t1
  lw t1, (2 * 4)(a0) // `cr_offset`.
  cincoffset ct0, ct0, t1
  li t1, ~(__CHERI_CAP_PERMISSION_PERMIT_STORE__)
  candperm ct0, ct0, t1

  sc ct0, 0(ct2)
  cincoffsetimm ca0, ca0, (5 * 4)
  j .L_cap_relocs_loop

.L_cap_relocs_done:
  cret

  .size crt_cap_relocs, .-crt_cap_relocs

  .balign 4
  .global crt_save_infinite_cap
  .type crt_save_infinite_cap, @function
crt_save_infinite_cap:
  // Store away root memory capability in `_infinite_memory_cap` for C code.
  cspecialr ct1, mtdc
  la_abs t0, _infinite_memory_cap
  csetaddr ct0, ct1, t0
  sc ct1, 0(ct0)
  cret

  .size crt_save_infinite_cap, .-crt_save_infinite_cap

  .section .bss._infinite_memory_cap, "aw", @nobits
  .balign 8
  .globl _infinite_memory_cap
  .type _infinite_memory_cap, @object
_infinite_memory_cap:
  .zero 8
  .size _infinite_memory_cap, . - _infinite_memory_cap

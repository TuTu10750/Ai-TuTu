┌ 960: sym.func.0011ee7c (int64_t arg1, int64_t arg_1c0h);
 `- args(x0, sp[0x150..0x150]) vars(18:sp[0x10..0x228])
           0x0011ee7c      e923b96d       stp d9, d8, [sp, -0x70]!
           0x0011ee80      fc6f01a9       stp x28, x27, [var_10h_2]
           0x0011ee84      fa6702a9       stp x26, x25, [var_20h_2]
           0x0011ee88      f85f03a9       stp x24, x23, [var_30h_2]
           0x0011ee8c      f65704a9       stp x22, x21, [var_40h_2]
           0x0011ee90      f44f05a9       stp x20, x19, [sp, 0x50]
           0x0011ee94      fd7b06a9       stp x29, x30, [sp, 0x60]
           0x0011ee98      fd830191       add x29, sp, 0x60
           0x0011ee9c      ff0307d1       sub sp, sp, 0x1c0
           0x0011eea0      f30300aa       mov x19, x0                 ; arg1
           0x0011eea4      c80800d0       adrp x8, reloc.objc_release ; 0x238000
           0x0011eea8      081d40f9       ldr x8, [x8, 0x38]
           0x0011eeac      080140f9       ldr x8, [x8]
           0x0011eeb0      a80319f8       stur x8, [x29, -0x70]
           0x0011eeb4      9fde0294       bl sym.imp.objc_retain
       ┌─< 0x0011eeb8      601a00b4       cbz x0, 0x11f204
   0x0011eebc      880a00f0       adrp x8, 0x271000
   0x0011eec0      005543f9       ldr x0, [x8, 0x6a8]
   0x0011eec4      c80a00f0       adrp x8, 0x279000
   0x0011eec8      010145f9       ldr x1, [x8, 0xa00]
   0x0011eecc      a5de0294       bl sym.imp.objc_msgSend
   0x0011eed0      fd031daa       mov x29, x29
   0x0011eed4      a0de0294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0011eed8      f40300aa       mov x20, x0
   0x0011eedc      c80800f0       adrp x8, sym._HushKeyMarkLabel3 ; 0x239000
   0x0011eee0      1f2003d5       nop
   0x0011eee4      029141f9       ldr x2, [x8, 0x320]
   0x0011eee8      c80a00f0       adrp x8, 0x279000
   0x0011eeec      010545f9       ldr x1, [x8, 0xa08]
   0x0011eef0      9cde0294       bl sym.imp.objc_msgSend
   0x0011eef4      f50300aa       mov x21, x0
   0x0011eef8      e00314aa       mov x0, x20
   0x0011eefc      87de0294       bl sym.imp.objc_release
      ┌──< 0x0011ef00      35180034       cbz w21, 0x11f204
   0x0011ef04      c80b00d0       adrp x8, 0x298000
   0x0011ef08      08a545f9       ldr x8, [x8, 0xb48]
   0x0011ef0c      1f0500b1       cmn x8, 1
     ┌───< 0x0011ef10      c1190054       b.ne 0x11f248
   ; CODE XREF from sym.func.0011ee7c @ 0x11f25c(x)
    ┌────> 0x0011ef14      00e4004f       movi v0.16b, 0
   0x0011ef18      e08304ad       stp q0, q0, [sp, 0x90]
   0x0011ef1c      e08303ad       stp q0, q0, [var_70h]
   0x0011ef20      c80b00d0       adrp x8, 0x298000
   0x0011ef24      009d45f9       ldr x0, [x8, 0xb38]
   0x0011ef28      82de0294       bl sym.imp.objc_retain
   0x0011ef2c      c80a00f0       adrp x8, 0x279000
   0x0011ef30      013d45f9       ldr x1, [x8, 0xa78]
   0x0011ef34      e2c30191       add x2, sp, 0x70
   0x0011ef38      a3c303d1       sub x3, x29, 0xf0
   0x0011ef3c      e01700f9       str x0, [var_28h]
   0x0011ef40      e10700f9       str x1, [var_8h]
   0x0011ef44      04028052       mov w4, 0x10
   0x0011ef48      86de0294       bl sym.imp.objc_msgSend
   ┌─────< 0x0011ef4c      801500b4       cbz x0, 0x11f1fc
   0x0011ef50      f50300aa       mov x21, x0
   0x0011ef54      e84340f9       ldr x8, [var_80h]
   0x0011ef58      140140f9       ldr x20, [x8]
   0x0011ef5c      db0a00f0       adrp x27, 0x279000
   0x0011ef60      1f2003d5       nop
   0x0011ef64      e8415c5c       ldr d8, 0x1d77a0            ; [0x1d77a0:8]=0x3f847ae147ae147b
  ┌──────> 0x0011ef68      1c0080d2       mov x28, 0
   0x0011ef6c      c80a00f0       adrp x8, 0x279000
   0x0011ef70      160945f9       ldr x22, [x8, 0xa10]
   0x0011ef74      1f2003d5       nop
   0x0011ef78      170d45f9       ldr x23, [x8, 0xa18]
   0x0011ef7c      1f2003d5       nop
   0x0011ef80      188147f9       ldr x24, [x8, 0xf00]
   0x0011ef84      798747f9       ldr x25, [x27, 0xf08]
 ┌───────> 0x0011ef88      e84340f9       ldr x8, [var_80h]
   0x0011ef8c      080140f9       ldr x8, [x8]
   0x0011ef90      1f0114eb       cmp x8, x20
 ────────< 0x0011ef94      60000054       b.eq 0x11efa0
   0x0011ef98      e01740f9       ldr x0, [var_28h]
   0x0011ef9c      8fde0294       bl sym.imp.objc_enumerationMutation
 ────────> 0x0011efa0      e83f40f9       ldr x8, [var_78h]
   0x0011efa4      01797cf8       ldr x1, [x8, x28, lsl 3]
   0x0011efa8      e00313aa       mov x0, x19
   0x0011efac      3e6ffc97       bl sym._HushKeyValue
   0x0011efb0      fd031daa       mov x29, x29
   0x0011efb4      68de0294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0011efb8      fa0300aa       mov x26, x0
   0x0011efbc      880a00f0       adrp x8, 0x271000
   0x0011efc0      008943f9       ldr x0, [x8, 0x710]
   0x0011efc4      e10316aa       mov x1, x22
   0x0011efc8      66de0294       bl sym.imp.objc_msgSend
   0x0011efcc      e20300aa       mov x2, x0
   0x0011efd0      e0031aaa       mov x0, x26
   0x0011efd4      e10317aa       mov x1, x23
   0x0011efd8      62de0294       bl sym.imp.objc_msgSend
 ────────< 0x0011efdc      40010034       cbz w0, 0x11f004
   0x0011efe0      e0031aaa       mov x0, x26
   0x0011efe4      e10318aa       mov x1, x24
   0x0011efe8      5ede0294       bl sym.imp.objc_msgSend
 ────────< 0x0011efec      c0000037       tbnz w0, 0, 0x11f004
   0x0011eff0      e0031aaa       mov x0, x26
   0x0011eff4      e10319aa       mov x1, x25
   0x0011eff8      5ade0294       bl sym.imp.objc_msgSend
   0x0011effc      0020681e       fcmp d0, d8
 ────────< 0x0011f000      ac020054       b.gt 0x11f054
 ────────> 0x0011f004      e0031aaa       mov x0, x26
   0x0011f008      44de0294       bl sym.imp.objc_release
 ────────> 0x0011f00c      9c070091       add x28, x28, 1
   0x0011f010      bf021ceb       cmp x21, x28
 └───────< 0x0011f014      a1fbff54       b.ne 0x11ef88
 ┌───────< 0x0011f018      06000014       b 0x11f030
..
   ; CODE XREF from sym.func.0011ee7c @ 0x11f018(x)
 └───────> 0x0011f030      e2c30191       add x2, sp, 0x70
   0x0011f034      a3c303d1       sub x3, x29, 0xf0
   0x0011f038      e01740f9       ldr x0, [var_28h]
   0x0011f03c      e10740f9       ldr x1, [var_8h]
   0x0011f040      04028052       mov w4, 0x10
   0x0011f044      47de0294       bl sym.imp.objc_msgSend
   0x0011f048      f50300aa       mov x21, x0
  └──────< 0x0011f04c      e0f8ffb5       cbnz x0, 0x11ef68
  ┌──────< 0x0011f050      6b000014       b 0x11f1fc
 ────────> 0x0011f054      e0031aaa       mov x0, x26
   0x0011f058      30de0294       bl sym.imp.objc_release
   0x0011f05c      e01740f9       ldr x0, [var_28h]
   0x0011f060      2ede0294       bl sym.imp.objc_release
   0x0011f064      00e4004f       movi v0.16b, 0
   0x0011f068      e08302ad       stp q0, q0, [sp, 0x50]
   0x0011f06c      e08301ad       stp q0, q0, [var_30h_2]
   0x0011f070      c80b00b0       adrp x8, 0x298000
   0x0011f074      00a145f9       ldr x0, [x8, 0xb40]
   0x0011f078      2ede0294       bl sym.imp.objc_retain
   0x0011f07c      e2c30091       add x2, sp, 0x30
   0x0011f080      e3c30291       add x3, sp, 0xb0
   0x0011f084      e01700f9       str x0, [var_28h]
   0x0011f088      e10740f9       ldr x1, [var_8h]
   0x0011f08c      04028052       mov w4, 0x10
   0x0011f090      34de0294       bl sym.imp.objc_msgSend
 ┌───────< 0x0011f094      400b00b4       cbz x0, 0x11f1fc
   0x0011f098      f60300aa       mov x22, x0
   0x0011f09c      e82340f9       ldr x8, [var_40h_2]
   0x0011f0a0      140140f9       ldr x20, [x8]
 ────────> 0x0011f0a4      1b0080d2       mov x27, 0
   0x0011f0a8      c80a00d0       adrp x8, 0x279000
   0x0011f0ac      180945f9       ldr x24, [x8, 0xa10]
   0x0011f0b0      1f2003d5       nop
   0x0011f0b4      190d45f9       ldr x25, [x8, 0xa18]
   0x0011f0b8      1f2003d5       nop
   0x0011f0bc      1a8147f9       ldr x26, [x8, 0xf00]
   0x0011f0c0      1f2003d5       nop
   0x0011f0c4      090546f9       ldr x9, [x8, 0xc08]
   0x0011f0c8      1f2003d5       nop
   0x0011f0cc      1c8545f9       ldr x28, [x8, 0xb08]
   0x0011f0d0      1f2003d5       nop
   0x0011f0d4      088d45f9       ldr x8, [x8, 0xb18]
   0x0011f0d8      e8a701a9       stp x8, x9, [var_18h]
   0x0011f0dc      c80a00d0       adrp x8, 0x279000
   0x0011f0e0      088945f9       ldr x8, [x8, 0xb10]
   0x0011f0e4      e80b00f9       str x8, [var_10h_2]
 ────────> 0x0011f0e8      e82340f9       ldr x8, [var_40h_2]
   0x0011f0ec      080140f9       ldr x8, [x8]
   0x0011f0f0      1f0114eb       cmp x8, x20
 ────────< 0x0011f0f4      60000054       b.eq 0x11f100
   0x0011f0f8      e01740f9       ldr x0, [var_28h]
   0x0011f0fc      37de0294       bl sym.imp.objc_enumerationMutation
 ────────> 0x0011f100      e81f40f9       ldr x8, [var_38h]
   0x0011f104      17797bf8       ldr x23, [x8, x27, lsl 3]
   0x0011f108      e00313aa       mov x0, x19
   0x0011f10c      e10317aa       mov x1, x23
   0x0011f110      e56efc97       bl sym._HushKeyValue
   0x0011f114      fd031daa       mov x29, x29
   0x0011f118      0fde0294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0011f11c      f50300aa       mov x21, x0
   0x0011f120      880a00d0       adrp x8, 0x271000
   0x0011f124      008943f9       ldr x0, [x8, 0x710]
   0x0011f128      e10318aa       mov x1, x24
   0x0011f12c      0dde0294       bl sym.imp.objc_msgSend
   0x0011f130      e20300aa       mov x2, x0
   0x0011f134      e00315aa       mov x0, x21
   0x0011f138      e10319aa       mov x1, x25
   0x0011f13c      09de0294       bl sym.imp.objc_msgSend
 ────────< 0x0011f140      80030034       cbz w0, 0x11f1b0
   0x0011f144      e00315aa       mov x0, x21
   0x0011f148      e1031aaa       mov x1, x26
   0x0011f14c      05de0294       bl sym.imp.objc_msgSend
 ────────< 0x0011f150      00030037       tbnz w0, 0, 0x11f1b0
   0x0011f154      e00315aa       mov x0, x21
   0x0011f158      e11340f9       ldr x1, [var_20h_2]
   0x0011f15c      22008052       mov w2, 1
   0x0011f160      00de0294       bl sym.imp.objc_msgSend
   0x0011f164      880a00d0       adrp x8, 0x271000
   0x0011f168      007543f9       ldr x0, [x8, 0x6e8]
   0x0011f16c      e1031caa       mov x1, x28
   0x0011f170      62008052       mov w2, 3
   0x0011f174      fbdd0294       bl sym.imp.objc_msgSend
   0x0011f178      e80300aa       mov x8, x0
   0x0011f17c      890a00d0       adrp x9, 0x271000
   0x0011f180      207543f9       ldr x0, [x9, 0x6e8]
 ────────< 0x0011f184      08010034       cbz w8, 0x11f1a4
   0x0011f188      f70300f9       str x23, [sp]
   0x0011f18c      e10b40f9       ldr x1, [var_10h_2]
   0x0011f190      62008052       mov w2, 3
   0x0011f194      c30900f0       adrp x3, 0x25a000
   0x0011f198      63e01891       add x3, x3, 0x638
   0x0011f19c      f1dd0294       bl sym.imp.objc_msgSend
 ────────< 0x0011f1a0      04000014       b 0x11f1b0
 ────────> 0x0011f1a4      e10f40f9       ldr x1, [var_18h]
   0x0011f1a8      62008052       mov w2, 3
   0x0011f1ac      eddd0294       bl sym.imp.objc_msgSend
   ; CODE XREF from sym.func.0011ee7c @ 0x11f1a0(x)
 ────────> 0x0011f1b0      e00315aa       mov x0, x21
   0x0011f1b4      d9dd0294       bl sym.imp.objc_release
 ────────> 0x0011f1b8      7b070091       add x27, x27, 1
   0x0011f1bc      df021beb       cmp x22, x27
 ────────< 0x0011f1c0      41f9ff54       b.ne 0x11f0e8
 ────────< 0x0011f1c4      06000014       b 0x11f1dc
..
   ; CODE XREF from sym.func.0011ee7c @ 0x11f1c4(x)
 ────────> 0x0011f1dc      e2c30091       add x2, sp, 0x30
   0x0011f1e0      e3c30291       add x3, sp, 0xb0
   0x0011f1e4      e01740f9       ldr x0, [var_28h]
   0x0011f1e8      e10740f9       ldr x1, [var_8h]
   0x0011f1ec      04028052       mov w4, 0x10
   0x0011f1f0      dcdd0294       bl sym.imp.objc_msgSend
   0x0011f1f4      f60300aa       mov x22, x0
 ────────< 0x0011f1f8      60f5ffb5       cbnz x0, 0x11f0a4
   ; CODE XREF from sym.func.0011ee7c @ 0x11f050(x)
 └└└─────> 0x0011f1fc      e01740f9       ldr x0, [var_28h]
   0x0011f200      c6dd0294       bl sym.imp.objc_release
└└─> 0x0011f204      e00313aa       mov x0, x19
     0x0011f208      c4dd0294       bl sym.imp.objc_release
     0x0011f20c      a80359f8       ldur x8, [x29, -0x70]
     0x0011f210      c90800b0       adrp x9, reloc.objc_release ; 0x238000
     0x0011f214      291d40f9       ldr x9, [x9, 0x38]
     0x0011f218      290140f9       ldr x9, [x9]
     0x0011f21c      3f0108eb       cmp x9, x8
 ┌─< 0x0011f220      01020054       b.ne 0x11f260
   0x0011f224      ff030791       add sp, sp, 0x1c0
   0x0011f228      fd7b46a9       ldp x29, x30, [sp, 0x60]
   0x0011f22c      f44f45a9       ldp x20, x19, [sp, 0x50]
   0x0011f230      f65744a9       ldp x22, x21, [var_40h_2]
   0x0011f234      f85f43a9       ldp x24, x23, [var_30h_2]
   0x0011f238      fa6742a9       ldp x26, x25, [var_20h_2]
   0x0011f23c      fc6f41a9       ldp x28, x27, [var_10h_2]
   0x0011f240      e923c76c       ldp d9, d8, [sp], 0x70
   0x0011f244      c0035fd6       ret
    ╎└───> 0x0011f248      c00b00b0       adrp x0, 0x298000
   0x0011f24c      00202d91       add x0, x0, 0xb48
   0x0011f250      010900b0       adrp x1, 0x240000
   0x0011f254      21a00e91       add x1, x1, 0x3a8
   0x0011f258      d4dd0294       bl sym.imp.dispatch_once
    └────< 0x0011f25c      2effff17       b 0x11ef14
└       └─> 0x0011f260      badd0294       bl sym.imp.__stack_chk_fail

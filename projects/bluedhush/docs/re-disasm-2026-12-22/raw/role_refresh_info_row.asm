            ;-- func.0002edc0:
┌ 10924: sym._HushRoleRefreshInfoRow (int64_t arg1, int64_t arg2, int64_t arg_6c0h);
 `- args(x0, x1, sp[0x620..0x620]) vars(76:sp[0x10..0x728])
           0x0002edc0      ef3bb66d       stp d15, d14, [sp, -0xa0]!
           0x0002edc4      ed33016d       stp d13, d12, [sp, 0x10]
           0x0002edc8      eb2b026d       stp d11, d10, [sp, 0x20]
           0x0002edcc      e923036d       stp d9, d8, [sp, 0x30]
           0x0002edd0      fc6f04a9       stp x28, x27, [var_40h_2]
           0x0002edd4      fa6705a9       stp x26, x25, [var_50h_2]
           0x0002edd8      f85f06a9       stp x24, x23, [var_60h_2]
           0x0002eddc      f65707a9       stp x22, x21, [sp, 0x70]
           0x0002ede0      f44f08a9       stp x20, x19, [var_80h_2]
           0x0002ede4      fd7b09a9       stp x29, x30, [var_90h_2]
           0x0002ede8      fd430291       add x29, sp, 0x90
           0x0002edec      ff031bd1       sub sp, sp, 0x6c0
           0x0002edf0      fa0301aa       mov x26, x1                 ; arg2
           0x0002edf4      f30300aa       mov x19, x0                 ; arg1
           0x0002edf8      481000d0       adrp x8, reloc.objc_release ; 0x238000
           0x0002edfc      081d40f9       ldr x8, [x8, 0x38]
           0x0002ee00      080140f9       ldr x8, [x8]
           0x0002ee04      a80316f8       stur x8, [x29, -0xa0]
           0x0002ee08      ca9e0694       bl sym.imp.objc_retain
           0x0002ee0c      e0031aaa       mov x0, x26
           0x0002ee10      c89e0694       bl sym.imp.objc_retain
           0x0002ee14      48130090       adrp x8, 0x296000
           0x0002ee18      142945f9       ldr x20, [x8, 0xa50]
           0x0002ee1c      e00314aa       mov x0, x20
           0x0002ee20      c49e0694       bl sym.imp.objc_retain
           0x0002ee24      081200d0       adrp x8, segment.__DATA     ; 0x270000
           0x0002ee28      009d43f9       ldr x0, [x8, 0x738]
           0x0002ee2c      281200d0       adrp x8, 0x274000
           0x0002ee30      01a142f9       ldr x1, [x8, 0x540]
           0x0002ee34      e19f00f9       str x1, [var_138h]
           0x0002ee38      ca9e0694       bl sym.imp.objc_msgSend
           0x0002ee3c      e20300aa       mov x2, x0
           0x0002ee40      281200d0       adrp x8, 0x274000
           0x0002ee44      01a542f9       ldr x1, [x8, 0x548]
           0x0002ee48      e00313aa       mov x0, x19
           0x0002ee4c      e19b00f9       str x1, [var_130h]
           0x0002ee50      c49e0694       bl sym.imp.objc_msgSend
           0x0002ee54      f46700f9       str x20, [var_c8h]
       ┌─< 0x0002ee58      c0120034       cbz w0, 0x2f0b0
   0x0002ee5c      e00313aa       mov x0, x19
   0x0002ee60      b49e0694       bl sym.imp.objc_retain
   0x0002ee64      b39e0694       bl sym.imp.objc_retain
   0x0002ee68      e0031aaa       mov x0, x26
   0x0002ee6c      b19e0694       bl sym.imp.objc_retain
   0x0002ee70      e00314aa       mov x0, x20
   0x0002ee74      af9e0694       bl sym.imp.objc_retain
   0x0002ee78      281200d0       adrp x8, 0x274000
   0x0002ee7c      f39700f9       str x19, [var_128h]
   0x0002ee80      fa6300f9       str x26, [var_c0h]
      ┌──< 0x0002ee84      131200b4       cbz x19, 0x2f0c4
   0x0002ee88      01b542f9       ldr x1, [x8, 0x568]
   0x0002ee8c      e00314aa       mov x0, x20
   0x0002ee90      e16f00f9       str x1, [var_d8h]
   0x0002ee94      b39e0694       bl sym.imp.objc_msgSend
     ┌───< 0x0002ee98      001100b4       cbz x0, 0x2f0b8
   0x0002ee9c      e00313aa       mov x0, x19
   0x0002eea0      a49e0694       bl sym.imp.objc_retain
   0x0002eea4      081200d0       adrp x8, segment.__DATA     ; 0x270000
   0x0002eea8      00ad43f9       ldr x0, [x8, 0x758]
   0x0002eeac      281200d0       adrp x8, 0x274000
   0x0002eeb0      017d43f9       ldr x1, [x8, 0x6f8]
   0x0002eeb4      ab9e0694       bl sym.imp.objc_msgSend
   0x0002eeb8      fd031daa       mov x29, x29
   0x0002eebc      a69e0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002eec0      e08300f9       str x0, [var_100h]
   0x0002eec4      00e4004f       movi v0.16b, 0
   0x0002eec8      e00314ad       stp q0, q0, [var_280h]
   0x0002eecc      e00315ad       stp q0, q0, [sp, 0x2a0]
   0x0002eed0      281200d0       adrp x8, 0x274000
   0x0002eed4      011543f9       ldr x1, [x8, 0x628]
   0x0002eed8      e00313aa       mov x0, x19
   0x0002eedc      e17f00f9       str x1, [var_f8h]
   0x0002eee0      a09e0694       bl sym.imp.objc_msgSend
   0x0002eee4      fd031daa       mov x29, x29
   0x0002eee8      9b9e0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002eeec      f50300aa       mov x21, x0
   0x0002eef0      281200d0       adrp x8, 0x274000
   0x0002eef4      01e542f9       ldr x1, [x8, 0x5c8]
   0x0002eef8      e2030a91       add x2, sp, 0x280
   0x0002eefc      e3c31691       add x3, sp, 0x5b0
   0x0002ef00      e18b00f9       str x1, [var_110h]
   0x0002ef04      04028052       mov w4, 0x10
   0x0002ef08      969e0694       bl sym.imp.objc_msgSend
    ┌────< 0x0002ef0c      400b00b4       cbz x0, 0x2f074
   0x0002ef10      f90300aa       mov x25, x0
   0x0002ef14      e84b41f9       ldr x8, [var_290h]
   0x0002ef18      140140f9       ldr x20, [x8]
   0x0002ef1c      1c1200d0       adrp x28, segment.__DATA    ; 0x270000
   0x0002ef20      480d00b0       adrp x8, 0x1d7000
   0x0002ef24      08d143fd       ldr d8, [x8, 0x7a0]
   ┌─────> 0x0002ef28      1b0080d2       mov x27, 0
   0x0002ef2c      281200d0       adrp x8, 0x274000
   0x0002ef30      162943f9       ldr x22, [x8, 0x650]
   0x0002ef34      1f2003d5       nop
   0x0002ef38      172d43f9       ldr x23, [x8, 0x658]
   0x0002ef3c      1f2003d5       nop
   0x0002ef40      183143f9       ldr x24, [x8, 0x660]
   0x0002ef44      1f2003d5       nop
   0x0002ef48      091d44f9       ldr x9, [x8, 0x838]
   0x0002ef4c      1f2003d5       nop
   0x0002ef50      083d44f9       ldr x8, [x8, 0x878]
   0x0002ef54      e8a711a9       stp x8, x9, [var_118h]
   0x0002ef58      281200d0       adrp x8, 0x274000
   0x0002ef5c      086d43f9       ldr x8, [x8, 0x6d8]
   0x0002ef60      e88700f9       str x8, [var_108h]
  ┌──────> 0x0002ef64      e84b41f9       ldr x8, [var_290h]
   0x0002ef68      080140f9       ldr x8, [x8]
   0x0002ef6c      1f0114eb       cmp x8, x20
 ┌───────< 0x0002ef70      60000054       b.eq 0x2ef7c
   0x0002ef74      e00315aa       mov x0, x21
   0x0002ef78      989e0694       bl sym.imp.objc_enumerationMutation
 └───────> 0x0002ef7c      e84741f9       ldr x8, [var_288h]
   0x0002ef80      1a797bf8       ldr x26, [x8, x27, lsl 3]
   0x0002ef84      80a343f9       ldr x0, [x28, 0x740]
   0x0002ef88      e19f40f9       ldr x1, [var_138h]
   0x0002ef8c      759e0694       bl sym.imp.objc_msgSend
   0x0002ef90      e20300aa       mov x2, x0
   0x0002ef94      e0031aaa       mov x0, x26
   0x0002ef98      e19b40f9       ldr x1, [var_130h]
   0x0002ef9c      719e0694       bl sym.imp.objc_msgSend
 ┌───────< 0x0002efa0      40050034       cbz w0, 0x2f048
   0x0002efa4      e0031aaa       mov x0, x26
   0x0002efa8      629e0694       bl sym.imp.objc_retain
   0x0002efac      e10316aa       mov x1, x22
   0x0002efb0      6c9e0694       bl sym.imp.objc_msgSend
 ────────< 0x0002efb4      60040037       tbnz w0, 0, 0x2f040
   0x0002efb8      e0031aaa       mov x0, x26
   0x0002efbc      e10317aa       mov x1, x23
   0x0002efc0      689e0694       bl sym.imp.objc_msgSend
   0x0002efc4      0020681e       fcmp d0, d8
 ────────< 0x0002efc8      c9030054       b.ls 0x2f040
   0x0002efcc      e0031aaa       mov x0, x26
   0x0002efd0      e10318aa       mov x1, x24
   0x0002efd4      639e0694       bl sym.imp.objc_msgSend
   0x0002efd8      fd031daa       mov x29, x29
   0x0002efdc      5e9e0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002efe0      f30300aa       mov x19, x0
   0x0002efe4      e16f40f9       ldr x1, [var_d8h]
   0x0002efe8      5e9e0694       bl sym.imp.objc_msgSend
 ────────< 0x0002efec      600200b4       cbz x0, 0x2f038
   0x0002eff0      e0031aaa       mov x0, x26
   0x0002eff4      e19340f9       ldr x1, [var_120h]
   0x0002eff8      5a9e0694       bl sym.imp.objc_msgSend
   0x0002effc      e8498a52       mov w8, 0x524f              ; 'OR'
   0x0002f000      a80aa972       movk w8, 0x4855, lsl 16     ; 'UH'
   0x0002f004      1f0008eb       cmp x0, x8
 ────────< 0x0002f008      80010054       b.eq 0x2f038
   0x0002f00c      e00313aa       mov x0, x19
   0x0002f010      e18f40f9       ldr x1, [var_118h]
   0x0002f014      c2100090       adrp x2, 0x247000
   0x0002f018      42601e91       add x2, x2, 0x798
   0x0002f01c      519e0694       bl sym.imp.objc_msgSend
   0x0002f020      0800f092       mov x8, 0x7fffffffffffffff
   0x0002f024      1f0008eb       cmp x0, x8
 ────────< 0x0002f028      81000054       b.ne 0x2f038
   0x0002f02c      e00750a9       ldp x0, x1, [var_100h]
   0x0002f030      e2031aaa       mov x2, x26
   0x0002f034      4b9e0694       bl sym.imp.objc_msgSend
 ────────> 0x0002f038      e00313aa       mov x0, x19
   0x0002f03c      379e0694       bl sym.imp.objc_release
 ────────> 0x0002f040      e0031aaa       mov x0, x26
   0x0002f044      359e0694       bl sym.imp.objc_release
 └───────> 0x0002f048      7b070091       add x27, x27, 1
   0x0002f04c      3f031beb       cmp x25, x27
  └──────< 0x0002f050      a1f8ff54       b.ne 0x2ef64
   0x0002f054      e2030a91       add x2, sp, 0x280
   0x0002f058      e3c31691       add x3, sp, 0x5b0
   0x0002f05c      e00315aa       mov x0, x21
   0x0002f060      e18b40f9       ldr x1, [var_110h]
   0x0002f064      04028052       mov w4, 0x10
   0x0002f068      3e9e0694       bl sym.imp.objc_msgSend
   0x0002f06c      f90300aa       mov x25, x0
   └─────< 0x0002f070      c0f5ffb5       cbnz x0, 0x2ef28
    └────> 0x0002f074      e00315aa       mov x0, x21
   0x0002f078      289e0694       bl sym.imp.objc_release
   0x0002f07c      281200b0       adrp x8, 0x274000
   0x0002f080      151943f9       ldr x21, [x8, 0x630]
   0x0002f084      f78340f9       ldr x23, [var_100h]
   0x0002f088      e00317aa       mov x0, x23
   0x0002f08c      e10315aa       mov x1, x21
   0x0002f090      349e0694       bl sym.imp.objc_msgSend
   0x0002f094      1f0800f1       cmp x0, 2
    ┌────< 0x0002f098      42020054       b.hs 0x2f0e0
   0x0002f09c      160080d2       mov x22, 0
   0x0002f0a0      090080d2       mov x9, 0
   0x0002f0a4      13008052       mov w19, 0
   0x0002f0a8      fa6340f9       ldr x26, [var_c0h]
   ┌─────< 0x0002f0ac      b5010014       b 0x2f780
└─> 0x0002f0b0      14008052       mov w20, 0
┌─< 0x0002f0b4      a4090014       b 0x31744
└───> 0x0002f0b8      e00313aa       mov x0, x19
   0x0002f0bc      931f0094       bl sym.func.00036f08
   0x0002f0c0      f46740f9       ldr x20, [var_c8h]
 └──> 0x0002f0c4      e00314aa       mov x0, x20
   0x0002f0c8      149e0694       bl sym.imp.objc_release
   0x0002f0cc      e0031aaa       mov x0, x26
   0x0002f0d0      129e0694       bl sym.imp.objc_release
   0x0002f0d4      e00313aa       mov x0, x19
   0x0002f0d8      109e0694       bl sym.imp.objc_release
 ┌──< 0x0002f0dc      e2080014       b 0x31464
└────> 0x0002f0e0      281200b0       adrp x8, 0x274000
   0x0002f0e4      016144f9       ldr x1, [x8, 0x8c0]
   0x0002f0e8      621000d0       adrp x2, 0x23d000
   0x0002f0ec      42e01a91       add x2, x2, 0x6b8
   0x0002f0f0      e00317aa       mov x0, x23
   0x0002f0f4      1b9e0694       bl sym.imp.objc_msgSend
   0x0002f0f8      e00317aa       mov x0, x23
   0x0002f0fc      e10315aa       mov x1, x21
   0x0002f100      189e0694       bl sym.imp.objc_msgSend
   0x0002f104      fa6340f9       ldr x26, [var_c0h]
 ┌───< 0x0002f108      c02b00b4       cbz x0, 0x2f680
   0x0002f10c      140080d2       mov x20, 0
   0x0002f110      281200b0       adrp x8, 0x274000
   0x0002f114      016143f9       ldr x1, [x8, 0x6c0]
   0x0002f118      1f2003d5       nop
   0x0002f11c      1b008092       mov x27, -1
   0x0002f120      193143f9       ldr x25, [x8, 0x660]
   0x0002f124      1800f092       mov x24, 0x7fffffffffffffff
   0x0002f128      e17b00f9       str x1, [var_f0h]
┌────> 0x0002f12c      e00317aa       mov x0, x23
   0x0002f130      e20314aa       mov x2, x20
   0x0002f134      0b9e0694       bl sym.imp.objc_msgSend
   0x0002f138      fd031daa       mov x29, x29
   0x0002f13c      069e0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f140      fc0300aa       mov x28, x0
   0x0002f144      e10319aa       mov x1, x25
   0x0002f148      069e0694       bl sym.imp.objc_msgSend
   0x0002f14c      fd031daa       mov x29, x29
   0x0002f150      019e0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f154      f60300aa       mov x22, x0
   0x0002f158      f69d0694       bl sym.imp.objc_retain
   0x0002f15c      e16f40f9       ldr x1, [var_d8h]
   0x0002f160      009e0694       bl sym.imp.objc_msgSend
  ┌──────< 0x0002f164      600700b4       cbz x0, 0x2f250
   0x0002f168      281300f0       adrp x8, 0x296000
   0x0002f16c      085945f9       ldr x8, [x8, 0xab0]
   0x0002f170      1f0500b1       cmn x8, 1
   0x0002f174      f47700f9       str x20, [var_e8h]
   0x0002f178      fb5700f9       str x27, [var_a8h]
 ┌───────< 0x0002f17c      e1080054       b.ne 0x2f298
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f2ac(x)
 ────────> 0x0002f180      00e4004f       movi v0.16b, 0
   0x0002f184      e00317ad       stp q0, q0, [sp, 0x2e0]
   0x0002f188      e00316ad       stp q0, q0, [var_2c0h]
   0x0002f18c      281300f0       adrp x8, 0x296000
   0x0002f190      145545f9       ldr x20, [x8, 0xaa8]
   0x0002f194      e00314aa       mov x0, x20
   0x0002f198      e69d0694       bl sym.imp.objc_retain
   0x0002f19c      e2030b91       add x2, sp, 0x2c0
   0x0002f1a0      e3c31891       add x3, sp, 0x630
   0x0002f1a4      e18b40f9       ldr x1, [var_110h]
   0x0002f1a8      04028052       mov w4, 0x10
   0x0002f1ac      ed9d0694       bl sym.imp.objc_msgSend
 ────────< 0x0002f1b0      e00300b4       cbz x0, 0x2f22c
   0x0002f1b4      f30300aa       mov x19, x0
   0x0002f1b8      e86b41f9       ldr x8, [var_2d0h]
   0x0002f1bc      1a0140f9       ldr x26, [x8]
 ────────> 0x0002f1c0      1b0080d2       mov x27, 0
   0x0002f1c4      281200b0       adrp x8, 0x274000
   0x0002f1c8      173d44f9       ldr x23, [x8, 0x878]
 ────────> 0x0002f1cc      e86b41f9       ldr x8, [var_2d0h]
   0x0002f1d0      080140f9       ldr x8, [x8]
   0x0002f1d4      1f011aeb       cmp x8, x26
 ────────< 0x0002f1d8      60000054       b.eq 0x2f1e4
   0x0002f1dc      e00314aa       mov x0, x20
   0x0002f1e0      fe9d0694       bl sym.imp.objc_enumerationMutation
 ────────> 0x0002f1e4      e86741f9       ldr x8, [var_2c8h]
   0x0002f1e8      02797bf8       ldr x2, [x8, x27, lsl 3]
   0x0002f1ec      e00316aa       mov x0, x22
   0x0002f1f0      e10317aa       mov x1, x23
   0x0002f1f4      db9d0694       bl sym.imp.objc_msgSend
   0x0002f1f8      1f0018eb       cmp x0, x24
 ────────< 0x0002f1fc      a1050054       b.ne 0x2f2b0
   0x0002f200      7b070091       add x27, x27, 1
   0x0002f204      7f021beb       cmp x19, x27
 ────────< 0x0002f208      21feff54       b.ne 0x2f1cc
   0x0002f20c      e2030b91       add x2, sp, 0x2c0
   0x0002f210      e3c31891       add x3, sp, 0x630
   0x0002f214      e00314aa       mov x0, x20
   0x0002f218      e18b40f9       ldr x1, [var_110h]
   0x0002f21c      04028052       mov w4, 0x10
   0x0002f220      d09d0694       bl sym.imp.objc_msgSend
   0x0002f224      f30300aa       mov x19, x0
 ────────< 0x0002f228      c0fcffb5       cbnz x0, 0x2f1c0
 ────────> 0x0002f22c      e00314aa       mov x0, x20
   0x0002f230      ba9d0694       bl sym.imp.objc_release
   0x0002f234      e00316aa       mov x0, x22
   0x0002f238      b89d0694       bl sym.imp.objc_release
   0x0002f23c      fa6340f9       ldr x26, [var_c0h]
   0x0002f240      f78340f9       ldr x23, [var_100h]
   0x0002f244      f47740f9       ldr x20, [var_e8h]
   0x0002f248      fb5740f9       ldr x27, [var_a8h]
 ────────< 0x0002f24c      03000014       b 0x2f258
└──────> 0x0002f250      e00316aa       mov x0, x22
   0x0002f254      b19d0694       bl sym.imp.objc_release
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f24c(x)
 ────────> 0x0002f258      e00316aa       mov x0, x22
   0x0002f25c      af9d0694       bl sym.imp.objc_release
   0x0002f260      e0031caa       mov x0, x28
   0x0002f264      ad9d0694       bl sym.imp.objc_release
   0x0002f268      94060091       add x20, x20, 1
   0x0002f26c      e00317aa       mov x0, x23
   0x0002f270      e10315aa       mov x1, x21
   0x0002f274      bb9d0694       bl sym.imp.objc_msgSend
   0x0002f278      160080d2       mov x22, 0
   0x0002f27c      090080d2       mov x9, 0
   0x0002f280      13008052       mov w19, 0
   0x0002f284      7b070091       add x27, x27, 1
   0x0002f288      9f0200eb       cmp x20, x0
   0x0002f28c      e17b40f9       ldr x1, [var_f0h]
└────< 0x0002f290      e3f4ff54       b.lo 0x2f12c
┌────< 0x0002f294      3b010014       b 0x2f780
 └───────> 0x0002f298      201300f0       adrp x0, 0x296000
   0x0002f29c      00c02a91       add x0, x0, 0xab0
   0x0002f2a0      611000d0       adrp x1, 0x23d000
   0x0002f2a4      21601b91       add x1, x1, 0x6d8
   0x0002f2a8      c09d0694       bl sym.imp.dispatch_once
 ────────< 0x0002f2ac      b5ffff17       b 0x2f180
 ────────> 0x0002f2b0      e00314aa       mov x0, x20
   0x0002f2b4      999d0694       bl sym.imp.objc_release
   0x0002f2b8      e00316aa       mov x0, x22
   0x0002f2bc      979d0694       bl sym.imp.objc_release
   0x0002f2c0      e00316aa       mov x0, x22
   0x0002f2c4      959d0694       bl sym.imp.objc_release
   0x0002f2c8      e0031caa       mov x0, x28
   0x0002f2cc      939d0694       bl sym.imp.objc_release
   0x0002f2d0      13008052       mov w19, 0
   0x0002f2d4      160080d2       mov x22, 0
   0x0002f2d8      ea7740f9       ldr x10, [var_e8h]
  ┌──────< 0x0002f2dc      aa1d00b4       cbz x10, 0x2f690
   0x0002f2e0      0800f092       mov x8, 0x7fffffffffffffff
   0x0002f2e4      e90316aa       mov x9, x22
   0x0002f2e8      5f0108eb       cmp x10, x8
   0x0002f2ec      fa6340f9       ldr x26, [var_c0h]
   0x0002f2f0      f78340f9       ldr x23, [var_100h]
   0x0002f2f4      f87b40f9       ldr x24, [var_f0h]
 ┌───────< 0x0002f2f8      40240054       b.eq 0x2f780
   0x0002f2fc      281200b0       adrp x8, 0x274000
   0x0002f300      153143f9       ldr x21, [x8, 0x660]
   0x0002f304      1f2003d5       nop
   0x0002f308      08ed42f9       ldr x8, [x8, 0x5d8]
   0x0002f30c      e85b00f9       str x8, [var_b0h]
   0x0002f310      281200b0       adrp x8, 0x274000
   0x0002f314      080944f9       ldr x8, [x8, 0x810]
   0x0002f318      e89300f9       str x8, [var_120h]
   0x0002f31c      0d106e1e       fmov d13, 1.00000000
   0x0002f320      1a1200b0       adrp x26, segment.__DATA    ; 0x270000
   0x0002f324      480d0090       adrp x8, 0x1d7000
   0x0002f328      0fd143fd       ldr d15, [x8, 0x7a0]
   0x0002f32c      0810631e       fmov d8, 6.00000000
   0x0002f330      0e50671e       fmov d14, 26.00000000
   0x0002f334      f6030aaa       mov x22, x10
   0x0002f338      f55300f9       str x21, [var_a0h]
 ────────> 0x0002f33c      d60600d1       sub x22, x22, 1
   0x0002f340      e00317aa       mov x0, x23
   0x0002f344      e10318aa       mov x1, x24
   0x0002f348      e20316aa       mov x2, x22
   0x0002f34c      859d0694       bl sym.imp.objc_msgSend
   0x0002f350      fd031daa       mov x29, x29
   0x0002f354      809d0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f358      fb0300aa       mov x27, x0
   0x0002f35c      e10315aa       mov x1, x21
   0x0002f360      809d0694       bl sym.imp.objc_msgSend
   0x0002f364      fd031daa       mov x29, x29
   0x0002f368      7b9d0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f36c      f30300aa       mov x19, x0
   0x0002f370      fe210094       bl sym.func.00037b68
   0x0002f374      f40300aa       mov x20, x0
   0x0002f378      e00313aa       mov x0, x19
   0x0002f37c      679d0694       bl sym.imp.objc_release
 ────────< 0x0002f380      b4130037       tbnz w20, 0, 0x2f5f4
   0x0002f384      e0031baa       mov x0, x27
   0x0002f388      6a9d0694       bl sym.imp.objc_retain
 ────────< 0x0002f38c      5b1300b4       cbz x27, 0x2f5f4
   0x0002f390      e0031baa       mov x0, x27
   0x0002f394      e15b40f9       ldr x1, [var_b0h]
   0x0002f398      729d0694       bl sym.imp.objc_msgSend
   0x0002f39c      fd031daa       mov x29, x29
   0x0002f3a0      6d9d0694       bl sym.imp.objc_retainAutoreleasedReturnValue
 ────────< 0x0002f3a4      401200b4       cbz x0, 0x2f5ec
   0x0002f3a8      f40300aa       mov x20, x0
   0x0002f3ac      f65f00f9       str x22, [var_b8h]
   0x0002f3b0      e0031baa       mov x0, x27
   0x0002f3b4      f39340f9       ldr x19, [var_120h]
   0x0002f3b8      e10313aa       mov x1, x19
   0x0002f3bc      699d0694       bl sym.imp.objc_msgSend
   0x0002f3c0      4c9e0694       bl sym.imp.CGRectGetMinX
   0x0002f3c4      e08f00fd       str d0, [var_118h]
   0x0002f3c8      e0031baa       mov x0, x27
   0x0002f3cc      e10313aa       mov x1, x19
   0x0002f3d0      649d0694       bl sym.imp.objc_msgSend
   0x0002f3d4      f09d0694       bl sym.imp.CGRectGetMinY
   0x0002f3d8      0940601e       fmov d9, d0
   0x0002f3dc      e0031baa       mov x0, x27
   0x0002f3e0      e10313aa       mov x1, x19
   0x0002f3e4      5f9d0694       bl sym.imp.objc_msgSend
   0x0002f3e8      be9d0694       bl sym.imp.CGRectGetMaxY
   0x0002f3ec      0a40601e       fmov d10, d0
   0x0002f3f0      00e4004f       movi v0.16b, 0
   0x0002f3f4      e00316ad       stp q0, q0, [var_2c0h]
   0x0002f3f8      e00317ad       stp q0, q0, [sp, 0x2e0]
   0x0002f3fc      f46b00f9       str x20, [var_d0h]
   0x0002f400      e00314aa       mov x0, x20
   0x0002f404      e17f40f9       ldr x1, [var_f8h]
   0x0002f408      569d0694       bl sym.imp.objc_msgSend
   0x0002f40c      fd031daa       mov x29, x29
   0x0002f410      519d0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f414      f90300aa       mov x25, x0
   0x0002f418      e2030b91       add x2, sp, 0x2c0
   0x0002f41c      e3c31891       add x3, sp, 0x630
   0x0002f420      e18b40f9       ldr x1, [var_110h]
   0x0002f424      04028052       mov w4, 0x10
   0x0002f428      4e9d0694       bl sym.imp.objc_msgSend
 ────────< 0x0002f42c      a00c00b4       cbz x0, 0x2f5c0
   0x0002f430      fc0300aa       mov x28, x0
   0x0002f434      e86b41f9       ldr x8, [var_2d0h]
   0x0002f438      130140f9       ldr x19, [x8]
   0x0002f43c      20296d1e       fadd d0, d9, d13
   0x0002f440      e08700fd       str d0, [var_108h]
   0x0002f444      00107e1e       fmov d0, -1.00000000
   0x0002f448      4029601e       fadd d0, d10, d0
   0x0002f44c      e07300fd       str d0, [var_e0h]
 ────────> 0x0002f450      150080d2       mov x21, 0
   0x0002f454      281200b0       adrp x8, 0x274000
   0x0002f458      162943f9       ldr x22, [x8, 0x650]
   0x0002f45c      1f2003d5       nop
   0x0002f460      172d43f9       ldr x23, [x8, 0x658]
   0x0002f464      1f2003d5       nop
   0x0002f468      181d44f9       ldr x24, [x8, 0x838]
 ────────> 0x0002f46c      e86b41f9       ldr x8, [var_2d0h]
   0x0002f470      080140f9       ldr x8, [x8]
   0x0002f474      1f0113eb       cmp x8, x19
 ────────< 0x0002f478      60000054       b.eq 0x2f484
   0x0002f47c      e00319aa       mov x0, x25
   0x0002f480      569d0694       bl sym.imp.objc_enumerationMutation
 ────────> 0x0002f484      e86741f9       ldr x8, [var_2c8h]
   0x0002f488      147975f8       ldr x20, [x8, x21, lsl 3]
   0x0002f48c      9f021beb       cmp x20, x27
 ────────< 0x0002f490      60040054       b.eq 0x2f51c
   0x0002f494      40a343f9       ldr x0, [x26, 0x740]
   0x0002f498      e19f40f9       ldr x1, [var_138h]
   0x0002f49c      319d0694       bl sym.imp.objc_msgSend
   0x0002f4a0      e20300aa       mov x2, x0
   0x0002f4a4      e00314aa       mov x0, x20
   0x0002f4a8      e19b40f9       ldr x1, [var_130h]
   0x0002f4ac      2d9d0694       bl sym.imp.objc_msgSend
 ────────< 0x0002f4b0      60030037       tbnz w0, 0, 0x2f51c
   0x0002f4b4      e00314aa       mov x0, x20
   0x0002f4b8      e10316aa       mov x1, x22
   0x0002f4bc      299d0694       bl sym.imp.objc_msgSend
 ────────< 0x0002f4c0      e0020037       tbnz w0, 0, 0x2f51c
   0x0002f4c4      e00314aa       mov x0, x20
   0x0002f4c8      e10317aa       mov x1, x23
   0x0002f4cc      259d0694       bl sym.imp.objc_msgSend
   0x0002f4d0      00206f1e       fcmp d0, d15
 ────────< 0x0002f4d4      49020054       b.ls 0x2f51c
   0x0002f4d8      e00314aa       mov x0, x20
   0x0002f4dc      e10318aa       mov x1, x24
   0x0002f4e0      209d0694       bl sym.imp.objc_msgSend
   0x0002f4e4      e8498a52       mov w8, 0x524f              ; 'OR'
   0x0002f4e8      a80aa972       movk w8, 0x4855, lsl 16     ; 'UH'
   0x0002f4ec      1f0008eb       cmp x0, x8
 ────────< 0x0002f4f0      60010054       b.eq 0x2f51c
   0x0002f4f4      e00314aa       mov x0, x20
   0x0002f4f8      e19340f9       ldr x1, [var_120h]
   0x0002f4fc      199d0694       bl sym.imp.objc_msgSend
   0x0002f500      0940601e       fmov d9, d0
   0x0002f504      40206d1e       fcmp d2, d13
   0x0002f508      0010661e       fmov d0, 16.00000000
   0x0002f50c      4054601e       fccmp d2, d0, 0, pl
   0x0002f510      68d4681e       fccmp d3, d8, 8, le
   0x0002f514      60546e1e       fccmp d3, d14, 0, pl
 ────────< 0x0002f518      ad000054       b.le 0x2f52c
 ────────> 0x0002f51c      b5060091       add x21, x21, 1
   0x0002f520      9f0315eb       cmp x28, x21
 ────────< 0x0002f524      41faff54       b.ne 0x2f46c
 ────────< 0x0002f528      1e000014       b 0x2f5a0
 ────────> 0x0002f52c      2a40601e       fmov d10, d1
   0x0002f530      4b40601e       fmov d11, d2
   0x0002f534      6c40601e       fmov d12, d3
   0x0002f538      2041601e       fmov d0, d9
   0x0002f53c      639d0694       bl sym.imp.CGRectGetMaxX
   0x0002f540      e18f40fd       ldr d1, [var_118h]
   0x0002f544      2038601e       fsub d0, d1, d0
   0x0002f548      01107e1e       fmov d1, -1.00000000
   0x0002f54c      0020611e       fcmp d0, d1
   0x0002f550      0190651e       fmov d1, 14.00000000
   0x0002f554      0054611e       fccmp d0, d1, 0, pl
 ────────< 0x0002f558      2cfeff54       b.gt 0x2f51c
   0x0002f55c      2041601e       fmov d0, d9
   0x0002f560      4141601e       fmov d1, d10
   0x0002f564      6241601e       fmov d2, d11
   0x0002f568      8341601e       fmov d3, d12
   0x0002f56c      5d9d0694       bl sym.imp.CGRectGetMaxY
   0x0002f570      e18740fd       ldr d1, [var_108h]
   0x0002f574      0020611e       fcmp d0, d1
 ────────< 0x0002f578      24fdff54       b.mi 0x2f51c
   0x0002f57c      2041601e       fmov d0, d9
   0x0002f580      4141601e       fmov d1, d10
   0x0002f584      6241601e       fmov d2, d11
   0x0002f588      8341601e       fmov d3, d12
   0x0002f58c      829d0694       bl sym.imp.CGRectGetMinY
   0x0002f590      e17340fd       ldr d1, [var_e0h]
   0x0002f594      0020611e       fcmp d0, d1
 ────────< 0x0002f598      2cfcff54       b.gt 0x2f51c
 ────────< 0x0002f59c      4f000014       b 0x2f6d8
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f528(x)
 ────────> 0x0002f5a0      e2030b91       add x2, sp, 0x2c0
   0x0002f5a4      e3c31891       add x3, sp, 0x630
   0x0002f5a8      e00319aa       mov x0, x25
   0x0002f5ac      e18b40f9       ldr x1, [var_110h]
   0x0002f5b0      04028052       mov w4, 0x10
   0x0002f5b4      eb9c0694       bl sym.imp.objc_msgSend
   0x0002f5b8      fc0300aa       mov x28, x0
 ────────< 0x0002f5bc      a0f4ffb5       cbnz x0, 0x2f450
 ────────> 0x0002f5c0      e00319aa       mov x0, x25
   0x0002f5c4      d59c0694       bl sym.imp.objc_release
   0x0002f5c8      e06b40f9       ldr x0, [var_d0h]
   0x0002f5cc      d39c0694       bl sym.imp.objc_release
   0x0002f5d0      e0031baa       mov x0, x27
   0x0002f5d4      d19c0694       bl sym.imp.objc_release
   0x0002f5d8      f78340f9       ldr x23, [var_100h]
   0x0002f5dc      f87b40f9       ldr x24, [var_f0h]
   0x0002f5e0      f55340f9       ldr x21, [var_a0h]
   0x0002f5e4      f65f40f9       ldr x22, [var_b8h]
 ────────< 0x0002f5e8      03000014       b 0x2f5f4
 ────────> 0x0002f5ec      e0031baa       mov x0, x27
   0x0002f5f0      ca9c0694       bl sym.imp.objc_release
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f5e8(x)
 ────────> 0x0002f5f4      e0031baa       mov x0, x27
   0x0002f5f8      c89c0694       bl sym.imp.objc_release
 ────────< 0x0002f5fc      16eaffb5       cbnz x22, 0x2f33c
   0x0002f600      e87740f9       ldr x8, [var_e8h]
 ────────< 0x0002f604      e80400b4       cbz x8, 0x2f6a0
   0x0002f608      281200b0       adrp x8, 0x274000
   0x0002f60c      193143f9       ldr x25, [x8, 0x660]
   0x0002f610      fa6340f9       ldr x26, [var_c0h]
   0x0002f614      f65740f9       ldr x22, [var_a8h]
 ────────> 0x0002f618      e00317aa       mov x0, x23
   0x0002f61c      e10318aa       mov x1, x24
   0x0002f620      e20316aa       mov x2, x22
   0x0002f624      cf9c0694       bl sym.imp.objc_msgSend
   0x0002f628      fd031daa       mov x29, x29
   0x0002f62c      ca9c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f630      f30300aa       mov x19, x0
   0x0002f634      e10319aa       mov x1, x25
   0x0002f638      ca9c0694       bl sym.imp.objc_msgSend
   0x0002f63c      fd031daa       mov x29, x29
   0x0002f640      c59c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f644      f40300aa       mov x20, x0
   0x0002f648      48210094       bl sym.func.00037b68
   0x0002f64c      f50300aa       mov x21, x0
   0x0002f650      e00314aa       mov x0, x20
   0x0002f654      b19c0694       bl sym.imp.objc_release
   0x0002f658      e00313aa       mov x0, x19
   0x0002f65c      af9c0694       bl sym.imp.objc_release
 ────────< 0x0002f660      d5020034       cbz w21, 0x2f6b8
   0x0002f664      d60600d1       sub x22, x22, 1
   0x0002f668      df0600b1       cmn x22, 1
 ────────< 0x0002f66c      61fdff54       b.ne 0x2f618
   0x0002f670      160080d2       mov x22, 0
   0x0002f674      140080d2       mov x20, 0
   0x0002f678      1b0080d2       mov x27, 0
 ────────< 0x0002f67c      30000014       b 0x2f73c
└───> 0x0002f680      160080d2       mov x22, 0
   0x0002f684      090080d2       mov x9, 0
   0x0002f688      13008052       mov w19, 0
┌───< 0x0002f68c      3d000014       b 0x2f780
└──────> 0x0002f690      e90316aa       mov x9, x22
   0x0002f694      fa6340f9       ldr x26, [var_c0h]
   0x0002f698      f78340f9       ldr x23, [var_100h]
┌──────< 0x0002f69c      39000014       b 0x2f780
 ────────> 0x0002f6a0      160080d2       mov x22, 0
   0x0002f6a4      140080d2       mov x20, 0
   0x0002f6a8      1b0080d2       mov x27, 0
   0x0002f6ac      13008052       mov w19, 0
   0x0002f6b0      fa6340f9       ldr x26, [var_c0h]
 ────────< 0x0002f6b4      30000014       b 0x2f774
 ────────> 0x0002f6b8      e00317aa       mov x0, x23
   0x0002f6bc      e10318aa       mov x1, x24
   0x0002f6c0      e20316aa       mov x2, x22
   0x0002f6c4      a79c0694       bl sym.imp.objc_msgSend
   0x0002f6c8      fd031daa       mov x29, x29
   0x0002f6cc      a29c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f6d0      fb0300aa       mov x27, x0
 ────────< 0x0002f6d4      0b000014       b 0x2f700
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f59c(x)
 ────────> 0x0002f6d8      e00319aa       mov x0, x25
   0x0002f6dc      8f9c0694       bl sym.imp.objc_release
   0x0002f6e0      e06b40f9       ldr x0, [var_d0h]
   0x0002f6e4      8d9c0694       bl sym.imp.objc_release
   0x0002f6e8      e0031baa       mov x0, x27
   0x0002f6ec      8b9c0694       bl sym.imp.objc_release
   0x0002f6f0      fa6340f9       ldr x26, [var_c0h]
   0x0002f6f4      f78340f9       ldr x23, [var_100h]
   0x0002f6f8      f87b40f9       ldr x24, [var_f0h]
   0x0002f6fc      f95340f9       ldr x25, [var_a0h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f6d4(x)
 ────────> 0x0002f700      e0031baa       mov x0, x27
   0x0002f704      e10319aa       mov x1, x25
   0x0002f708      969c0694       bl sym.imp.objc_msgSend
   0x0002f70c      fd031daa       mov x29, x29
   0x0002f710      919c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f714      f30300aa       mov x19, x0
   0x0002f718      e16f40f9       ldr x1, [var_d8h]
   0x0002f71c      919c0694       bl sym.imp.objc_msgSend
   0x0002f720      f40300aa       mov x20, x0
   0x0002f724      e00313aa       mov x0, x19
   0x0002f728      7c9c0694       bl sym.imp.objc_release
   0x0002f72c      9f2200f1       cmp x20, 8
 ────────< 0x0002f730      a9000054       b.ls 0x2f744
   0x0002f734      160080d2       mov x22, 0
   0x0002f738      140080d2       mov x20, 0
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f67c(x)
 ────────> 0x0002f73c      13008052       mov w19, 0
 ────────< 0x0002f740      0d000014       b 0x2f774
 ────────> 0x0002f744      e0031baa       mov x0, x27
   0x0002f748      da9c0694       bl sym.imp.objc_retainAutorelease
   0x0002f74c      e00317aa       mov x0, x23
   0x0002f750      e10318aa       mov x1, x24
   0x0002f754      e27740f9       ldr x2, [var_e8h]
   0x0002f758      829c0694       bl sym.imp.objc_msgSend
   0x0002f75c      fd031daa       mov x29, x29
   0x0002f760      7d9c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f764      f40300aa       mov x20, x0
   0x0002f768      ec9d0694       bl sym.imp.objc_autorelease
   0x0002f76c      33008052       mov w19, 1
   0x0002f770      f6031baa       mov x22, x27
   ; CODE XREFS from sym._HushRoleRefreshInfoRow @ 0x2f6b4(x), 0x2f740(x)
 ────────> 0x0002f774      e0031baa       mov x0, x27
   0x0002f778      689c0694       bl sym.imp.objc_release
   0x0002f77c      e90314aa       mov x9, x20
   ; CODE XREFS from sym._HushRoleRefreshInfoRow @ 0x2f0ac(x), 0x2f294(x), 0x2f68c(x), 0x2f69c(x)
 └└└└└───> 0x0002f780      e00317aa       mov x0, x23
   0x0002f784      f50309aa       mov x21, x9
   0x0002f788      649c0694       bl sym.imp.objc_release
   0x0002f78c      f49740f9       ldr x20, [var_128h]
   0x0002f790      e00314aa       mov x0, x20
   0x0002f794      619c0694       bl sym.imp.objc_release
   0x0002f798      e00316aa       mov x0, x22
   0x0002f79c      659c0694       bl sym.imp.objc_retain
   0x0002f7a0      f55f00f9       str x21, [var_b8h]
   0x0002f7a4      e00315aa       mov x0, x21
   0x0002f7a8      629c0694       bl sym.imp.objc_retain
   0x0002f7ac      f67700f9       str x22, [var_e8h]
     ┌───< 0x0002f7b0      f3020036       tbz w19, 0, 0x2f80c
   0x0002f7b4      281200b0       adrp x8, 0x274000
   0x0002f7b8      01ed42f9       ldr x1, [x8, 0x5d8]
   0x0002f7bc      e00316aa       mov x0, x22
   0x0002f7c0      e14700f9       str x1, [var_88h]
   0x0002f7c4      679c0694       bl sym.imp.objc_msgSend
   0x0002f7c8      fd031daa       mov x29, x29
   0x0002f7cc      629c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f7d0      e05700f9       str x0, [var_a8h]
    ┌────< 0x0002f7d4      600200b4       cbz x0, 0x2f820
   0x0002f7d8      281200b0       adrp x8, 0x274000
   0x0002f7dc      1a0144f9       ldr x26, [x8, 0x800]
   0x0002f7e0      e00316aa       mov x0, x22
   0x0002f7e4      e1031aaa       mov x1, x26
   0x0002f7e8      5e9c0694       bl sym.imp.objc_msgSend
   0x0002f7ec      fd031daa       mov x29, x29
   0x0002f7f0      599c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f7f4      f30300aa       mov x19, x0
   ┌─────< 0x0002f7f8      e00100b4       cbz x0, 0x2f834
   0x0002f7fc      e00313aa       mov x0, x19
   0x0002f800      4c9c0694       bl sym.imp.objc_retain
   0x0002f804      f70313aa       mov x23, x19
  ┌──────< 0x0002f808      16000014       b 0x2f860
└───> 0x0002f80c      e00314aa       mov x0, x20
   0x0002f810      be1d0094       bl sym.func.00036f08
   0x0002f814      15008052       mov w21, 0
   0x0002f818      f30314aa       mov x19, x20
┌───< 0x0002f81c      04070014       b 0x3142c
└────> 0x0002f820      f39740f9       ldr x19, [var_128h]
   0x0002f824      e00313aa       mov x0, x19
   0x0002f828      b81d0094       bl sym.func.00036f08
   0x0002f82c      15008052       mov w21, 0
┌────< 0x0002f830      fd060014       b 0x31424
└─────> 0x0002f834      081200b0       adrp x8, segment.__DATA     ; 0x270000
   0x0002f838      00cd43f9       ldr x0, [x8, 0x798]
   0x0002f83c      281200b0       adrp x8, 0x274000
   0x0002f840      012144f9       ldr x1, [x8, 0x840]
   0x0002f844      00d0641e       fmov d0, 11.00000000
   0x0002f848      469c0694       bl sym.imp.objc_msgSend
   0x0002f84c      fd031daa       mov x29, x29
   0x0002f850      419c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f854      f70300aa       mov x23, x0
   0x0002f858      369c0694       bl sym.imp.objc_retain
   0x0002f85c      2f9c0694       bl sym.imp.objc_release
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f808(x)
  └──────> 0x0002f860      e00313aa       mov x0, x19
   0x0002f864      2d9c0694       bl sym.imp.objc_release
   0x0002f868      281200b0       adrp x8, 0x274000
   0x0002f86c      012544f9       ldr x1, [x8, 0x848]
   0x0002f870      e00316aa       mov x0, x22
   0x0002f874      3b9c0694       bl sym.imp.objc_msgSend
   0x0002f878      fd031daa       mov x29, x29
   0x0002f87c      369c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f880      f30300aa       mov x19, x0
   ┌─────< 0x0002f884      a00000b4       cbz x0, 0x2f898
   0x0002f888      e00313aa       mov x0, x19
   0x0002f88c      299c0694       bl sym.imp.objc_retain
   0x0002f890      f34b00f9       str x19, [var_90h_2]
  ┌──────< 0x0002f894      0e000014       b 0x2f8cc
└─────> 0x0002f898      081200b0       adrp x8, segment.__DATA     ; 0x270000
   0x0002f89c      00d143f9       ldr x0, [x8, 0x7a0]
   0x0002f8a0      281200b0       adrp x8, 0x274000
   0x0002f8a4      01d143f9       ldr x1, [x8, 0x7a0]
   0x0002f8a8      480d0090       adrp x8, 0x1d7000
   0x0002f8ac      000143fd       ldr d0, [x8, 0x600]
   0x0002f8b0      01106e1e       fmov d1, 1.00000000
   0x0002f8b4      2b9c0694       bl sym.imp.objc_msgSend
   0x0002f8b8      fd031daa       mov x29, x29
   0x0002f8bc      269c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f8c0      1c9c0694       bl sym.imp.objc_retain
   0x0002f8c4      e04b00f9       str x0, [var_90h_2]
   0x0002f8c8      149c0694       bl sym.imp.objc_release
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f894(x)
  └──────> 0x0002f8cc      e00313aa       mov x0, x19
   0x0002f8d0      129c0694       bl sym.imp.objc_release
   0x0002f8d4      281200b0       adrp x8, 0x274000
   0x0002f8d8      142944f9       ldr x20, [x8, 0x850]
   0x0002f8dc      e00316aa       mov x0, x22
   0x0002f8e0      e10314aa       mov x1, x20
   0x0002f8e4      1f9c0694       bl sym.imp.objc_msgSend
   0x0002f8e8      fd031daa       mov x29, x29
   0x0002f8ec      1a9c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f8f0      f80300aa       mov x24, x0
   0x0002f8f4      f39740f9       ldr x19, [var_128h]
   0x0002f8f8      e00313aa       mov x0, x19
   0x0002f8fc      0d9c0694       bl sym.imp.objc_retain
   0x0002f900      e00316aa       mov x0, x22
   0x0002f904      0b9c0694       bl sym.imp.objc_retain
   ┌─────< 0x0002f908      d61600b4       cbz x22, 0x2fbe0
   0x0002f90c      f47300f9       str x20, [var_e0h]
   0x0002f910      fa6b00f9       str x26, [var_d0h]
   0x0002f914      f8df09a9       stp x24, x23, [var_98h]
   0x0002f918      00e4004f       movi v0.16b, 0
   0x0002f91c      e07b813d       str q0, [sp, 0x5e0]
   0x0002f920      e077813d       str q0, [sp, 0x5d0]
   0x0002f924      e073813d       str q0, [var_5c0h]
   0x0002f928      e06f813d       str q0, [var_5b0h]
   0x0002f92c      e00313aa       mov x0, x19
   0x0002f930      e17f40f9       ldr x1, [var_f8h]
   0x0002f934      0b9c0694       bl sym.imp.objc_msgSend
   0x0002f938      fd031daa       mov x29, x29
   0x0002f93c      069c0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002f940      fb0300aa       mov x27, x0
   0x0002f944      e2c31691       add x2, sp, 0x5b0
   0x0002f948      e3c31891       add x3, sp, 0x630
   0x0002f94c      e18b40f9       ldr x1, [var_110h]
   0x0002f950      04028052       mov w4, 0x10
   0x0002f954      039c0694       bl sym.imp.objc_msgSend
  ┌──────< 0x0002f958      801400b4       cbz x0, 0x2fbe8
   0x0002f95c      fc0300aa       mov x28, x0
   0x0002f960      ff5b00f9       str xzr, [var_b0h]
   0x0002f964      e8e342f9       ldr x8, [var_5c0h]
   0x0002f968      180140f9       ldr x24, [x8]
   0x0002f96c      171200b0       adrp x23, segment.__DATA    ; 0x270000
   0x0002f970      480d0090       adrp x8, 0x1d7000
   0x0002f974      09d143fd       ldr d9, [x8, 0x7a0]
   0x0002f978      0a106e1e       fmov d10, 1.00000000
   0x0002f97c      0b107e1e       fmov d11, -1.00000000
 ┌───────> 0x0002f980      1a0080d2       mov x26, 0
   0x0002f984      281200b0       adrp x8, 0x274000
   0x0002f988      141d44f9       ldr x20, [x8, 0x838]
   0x0002f98c      1f2003d5       nop
   0x0002f990      152943f9       ldr x21, [x8, 0x650]
   0x0002f994      1f2003d5       nop
   0x0002f998      132d43f9       ldr x19, [x8, 0x658]
   0x0002f99c      1f2003d5       nop
   0x0002f9a0      083143f9       ldr x8, [x8, 0x660]
   0x0002f9a4      e8cf11a9       stp x8, x19, [var_118h]
   0x0002f9a8      281200b0       adrp x8, 0x274000
   0x0002f9ac      082d44f9       ldr x8, [x8, 0x858]
   0x0002f9b0      e85310a9       stp x8, x20, [var_100h]
   0x0002f9b4      281200b0       adrp x8, 0x274000
   0x0002f9b8      160944f9       ldr x22, [x8, 0x810]
 ────────> 0x0002f9bc      e8e342f9       ldr x8, [var_5c0h]
   0x0002f9c0      080140f9       ldr x8, [x8]
   0x0002f9c4      1f0118eb       cmp x8, x24
 ────────< 0x0002f9c8      60000054       b.eq 0x2f9d4
   0x0002f9cc      e0031baa       mov x0, x27
   0x0002f9d0      029c0694       bl sym.imp.objc_enumerationMutation
 ────────> 0x0002f9d4      e8df42f9       ldr x8, [var_5b8h]
   0x0002f9d8      19797af8       ldr x25, [x8, x26, lsl 3]
   0x0002f9dc      e0a243f9       ldr x0, [x23, 0x740]
   0x0002f9e0      e19f40f9       ldr x1, [var_138h]
   0x0002f9e4      df9b0694       bl sym.imp.objc_msgSend
   0x0002f9e8      e20300aa       mov x2, x0
   0x0002f9ec      e00319aa       mov x0, x25
   0x0002f9f0      e19b40f9       ldr x1, [var_130h]
   0x0002f9f4      db9b0694       bl sym.imp.objc_msgSend
 ────────< 0x0002f9f8      c00d0034       cbz w0, 0x2fbb0
   0x0002f9fc      e00319aa       mov x0, x25
   0x0002fa00      cc9b0694       bl sym.imp.objc_retain
   0x0002fa04      e87740f9       ldr x8, [var_e8h]
   0x0002fa08      3f0308eb       cmp x25, x8
 ────────< 0x0002fa0c      e00c0054       b.eq 0x2fba8
   0x0002fa10      e00319aa       mov x0, x25
   0x0002fa14      e10314aa       mov x1, x20
   0x0002fa18      d29b0694       bl sym.imp.objc_msgSend
   0x0002fa1c      e8498a52       mov w8, 0x524f              ; 'OR'
   0x0002fa20      a80aa972       movk w8, 0x4855, lsl 16     ; 'UH'
   0x0002fa24      1f0008eb       cmp x0, x8
 ────────< 0x0002fa28      000c0054       b.eq 0x2fba8
   0x0002fa2c      e00319aa       mov x0, x25
   0x0002fa30      e10315aa       mov x1, x21
   0x0002fa34      cb9b0694       bl sym.imp.objc_msgSend
 ────────< 0x0002fa38      800b0037       tbnz w0, 0, 0x2fba8
   0x0002fa3c      e00319aa       mov x0, x25
   0x0002fa40      e10313aa       mov x1, x19
   0x0002fa44      c79b0694       bl sym.imp.objc_msgSend
   0x0002fa48      0020691e       fcmp d0, d9
 ────────< 0x0002fa4c      e90a0054       b.ls 0x2fba8
   0x0002fa50      f40315aa       mov x20, x21
   0x0002fa54      e00319aa       mov x0, x25
   0x0002fa58      e18f40f9       ldr x1, [var_118h]
   0x0002fa5c      c19b0694       bl sym.imp.objc_msgSend
   0x0002fa60      fd031daa       mov x29, x29
   0x0002fa64      bc9b0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002fa68      f30300aa       mov x19, x0
   0x0002fa6c      e16f40f9       ldr x1, [var_d8h]
   0x0002fa70      bc9b0694       bl sym.imp.objc_msgSend
   0x0002fa74      f50300aa       mov x21, x0
   0x0002fa78      e00313aa       mov x0, x19
   0x0002fa7c      a79b0694       bl sym.imp.objc_release
 ────────< 0x0002fa80      d50700b4       cbz x21, 0x2fb78
   0x0002fa84      e00319aa       mov x0, x25
   0x0002fa88      e17340f9       ldr x1, [var_e0h]
   0x0002fa8c      b59b0694       bl sym.imp.objc_msgSend
   0x0002fa90      fd031daa       mov x29, x29
   0x0002fa94      b09b0694       bl sym.imp.objc_retainAutoreleasedReturnValue
 ────────< 0x0002fa98      800700b4       cbz x0, 0x2fb88
   0x0002fa9c      059c0694       bl sym.imp.objc_retainAutorelease
   0x0002faa0      e07b00f9       str x0, [var_f0h]
   0x0002faa4      e18340f9       ldr x1, [var_100h]
   0x0002faa8      ae9b0694       bl sym.imp.objc_msgSend
   0x0002faac      2a9d0694       bl sym.imp.CGColorGetAlpha
   0x0002fab0      0020691e       fcmp d0, d9
   0x0002fab4      f50314aa       mov x21, x20
 ────────< 0x0002fab8      09070054       b.ls 0x2fb98
   0x0002fabc      e00319aa       mov x0, x25
   0x0002fac0      f30316aa       mov x19, x22
   0x0002fac4      e10316aa       mov x1, x22
   0x0002fac8      a69b0694       bl sym.imp.objc_msgSend
   0x0002facc      059c0694       bl sym.imp.CGRectGetMaxY
   0x0002fad0      0840601e       fmov d8, d0
   0x0002fad4      e07740f9       ldr x0, [var_e8h]
   0x0002fad8      e10316aa       mov x1, x22
   0x0002fadc      a19b0694       bl sym.imp.objc_msgSend
   0x0002fae0      2d9c0694       bl sym.imp.CGRectGetMinY
   0x0002fae4      00286a1e       fadd d0, d0, d10
   0x0002fae8      0021601e       fcmp d8, d0
   0x0002faec      f48740f9       ldr x20, [var_108h]
 ────────< 0x0002faf0      04040054       b.mi 0x2fb70
   0x0002faf4      e00319aa       mov x0, x25
   0x0002faf8      e10313aa       mov x1, x19
   0x0002fafc      999b0694       bl sym.imp.objc_msgSend
   0x0002fb00      259c0694       bl sym.imp.CGRectGetMinY
   0x0002fb04      0840601e       fmov d8, d0
   0x0002fb08      e07740f9       ldr x0, [var_e8h]
   0x0002fb0c      e10313aa       mov x1, x19
   0x0002fb10      949b0694       bl sym.imp.objc_msgSend
   0x0002fb14      f39b0694       bl sym.imp.CGRectGetMaxY
   0x0002fb18      00286b1e       fadd d0, d0, d11
   0x0002fb1c      0021601e       fcmp d8, d0
 ────────< 0x0002fb20      8c020054       b.gt 0x2fb70
   0x0002fb24      f35b40f9       ldr x19, [var_b0h]
 ────────< 0x0002fb28      b30100b4       cbz x19, 0x2fb5c
   0x0002fb2c      e00319aa       mov x0, x25
   0x0002fb30      e10316aa       mov x1, x22
   0x0002fb34      f64300f9       str x22, [var_80h_2]
   0x0002fb38      8a9b0694       bl sym.imp.objc_msgSend
   0x0002fb3c      6d9c0694       bl sym.imp.CGRectGetMinX
   0x0002fb40      0840601e       fmov d8, d0
   0x0002fb44      e00313aa       mov x0, x19
   0x0002fb48      e14340f9       ldr x1, [var_80h_2]
   0x0002fb4c      859b0694       bl sym.imp.objc_msgSend
   0x0002fb50      689c0694       bl sym.imp.CGRectGetMinX
   0x0002fb54      0021601e       fcmp d8, d0
 ────────< 0x0002fb58      c5000054       b.pl 0x2fb70
 ────────> 0x0002fb5c      e00319aa       mov x0, x25
   0x0002fb60      749b0694       bl sym.imp.objc_retain
   0x0002fb64      e00313aa       mov x0, x19
   0x0002fb68      6c9b0694       bl sym.imp.objc_release
   0x0002fb6c      f95b00f9       str x25, [var_b0h]
 ────────> 0x0002fb70      f39340f9       ldr x19, [var_120h]
 ────────< 0x0002fb74      0b000014       b 0x2fba0
 ────────> 0x0002fb78      f39340f9       ldr x19, [var_120h]
   0x0002fb7c      f50314aa       mov x21, x20
   0x0002fb80      f48740f9       ldr x20, [var_108h]
 ────────< 0x0002fb84      09000014       b 0x2fba8
 ────────> 0x0002fb88      f39340f9       ldr x19, [var_120h]
   0x0002fb8c      f50314aa       mov x21, x20
   0x0002fb90      f48740f9       ldr x20, [var_108h]
 ────────< 0x0002fb94      04000014       b 0x2fba4
 ────────> 0x0002fb98      f39340f9       ldr x19, [var_120h]
   0x0002fb9c      f48740f9       ldr x20, [var_108h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2fb74(x)
 ────────> 0x0002fba0      e07b40f9       ldr x0, [var_f0h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2fb94(x)
 ────────> 0x0002fba4      5d9b0694       bl sym.imp.objc_release
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2fb84(x)
 ────────> 0x0002fba8      e00319aa       mov x0, x25
   0x0002fbac      5b9b0694       bl sym.imp.objc_release
 ────────> 0x0002fbb0      5a070091       add x26, x26, 1
   0x0002fbb4      9f031aeb       cmp x28, x26
 ────────< 0x0002fbb8      21f0ff54       b.ne 0x2f9bc
   0x0002fbbc      e2c31691       add x2, sp, 0x5b0
   0x0002fbc0      e3c31891       add x3, sp, 0x630
   0x0002fbc4      e0031baa       mov x0, x27
   0x0002fbc8      e18b40f9       ldr x1, [var_110h]
   0x0002fbcc      04028052       mov w4, 0x10
   0x0002fbd0      649b0694       bl sym.imp.objc_msgSend
   0x0002fbd4      fc0300aa       mov x28, x0
 └───────< 0x0002fbd8      40edffb5       cbnz x0, 0x2f980
 ┌───────< 0x0002fbdc      04000014       b 0x2fbec
└─────> 0x0002fbe0      190080d2       mov x25, 0
┌─────< 0x0002fbe4      09000014       b 0x2fc08
└──────> 0x0002fbe8      ff5b00f9       str xzr, [var_b0h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2fbdc(x)
 └───────> 0x0002fbec      e0031baa       mov x0, x27
   0x0002fbf0      4a9b0694       bl sym.imp.objc_release
   0x0002fbf4      f45b4ea9       ldp x20, x22, [var_e0h]
   0x0002fbf8      f8df49a9       ldp x24, x23, [var_98h]
   0x0002fbfc      f95b40f9       ldr x25, [var_b0h]
   0x0002fc00      fa6b40f9       ldr x26, [var_d0h]
   0x0002fc04      f39740f9       ldr x19, [var_128h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2fbe4(x)
   └─────> 0x0002fc08      e00316aa       mov x0, x22
   0x0002fc0c      439b0694       bl sym.imp.objc_release
   0x0002fc10      e00313aa       mov x0, x19
   0x0002fc14      419b0694       bl sym.imp.objc_release
   ┌─────< 0x0002fc18      790400b4       cbz x25, 0x2fca4
   0x0002fc1c      e00319aa       mov x0, x25
   0x0002fc20      e10314aa       mov x1, x20
   0x0002fc24      4f9b0694       bl sym.imp.objc_msgSend
   0x0002fc28      fd031daa       mov x29, x29
   0x0002fc2c      4a9b0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002fc30      f30300aa       mov x19, x0
   0x0002fc34      399b0694       bl sym.imp.objc_release
  ┌──────< 0x0002fc38      530100b4       cbz x19, 0x2fc60
   0x0002fc3c      e00319aa       mov x0, x25
   0x0002fc40      e10314aa       mov x1, x20
   0x0002fc44      479b0694       bl sym.imp.objc_msgSend
   0x0002fc48      fd031daa       mov x29, x29
   0x0002fc4c      429b0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002fc50      f30300aa       mov x19, x0
   0x0002fc54      e00318aa       mov x0, x24
   0x0002fc58      309b0694       bl sym.imp.objc_release
   0x0002fc5c      f80313aa       mov x24, x19
  └──────> 0x0002fc60      e00319aa       mov x0, x25
   0x0002fc64      e1031aaa       mov x1, x26
   0x0002fc68      3e9b0694       bl sym.imp.objc_msgSend
   0x0002fc6c      fd031daa       mov x29, x29
   0x0002fc70      399b0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002fc74      f30300aa       mov x19, x0
   0x0002fc78      289b0694       bl sym.imp.objc_release
  ┌──────< 0x0002fc7c      530100b4       cbz x19, 0x2fca4
   0x0002fc80      e00319aa       mov x0, x25
   0x0002fc84      e1031aaa       mov x1, x26
   0x0002fc88      369b0694       bl sym.imp.objc_msgSend
   0x0002fc8c      fd031daa       mov x29, x29
   0x0002fc90      319b0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002fc94      f30300aa       mov x19, x0
   0x0002fc98      e00317aa       mov x0, x23
   0x0002fc9c      1f9b0694       bl sym.imp.objc_release
   0x0002fca0      f70313aa       mov x23, x19
 ┌└└─────> 0x0002fca4      b80100b4       cbz x24, 0x2fcd8
   0x0002fca8      e00318aa       mov x0, x24
   0x0002fcac      819b0694       bl sym.imp.objc_retainAutorelease
   0x0002fcb0      281200b0       adrp x8, 0x274000
   0x0002fcb4      012d44f9       ldr x1, [x8, 0x858]
   0x0002fcb8      2a9b0694       bl sym.imp.objc_msgSend
   0x0002fcbc      a69c0694       bl sym.imp.CGColorGetAlpha
   0x0002fcc0      480d0090       adrp x8, 0x1d7000
   0x0002fcc4      01d143fd       ldr d1, [x8, 0x7a0]
   0x0002fcc8      0020611e       fcmp d0, d1
   0x0002fccc      e8d79f1a       cset w8, gt
   0x0002fcd0      e87700b9       str w8, [var_74h]
 ┌─────< 0x0002fcd4      02000014       b 0x2fcdc
 └───────> 0x0002fcd8      ff7700b9       str wzr, [var_74h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2fcd4(x)
   └─────> 0x0002fcdc      0890641e       fmov d8, 10.00000000
   ┌─────< 0x0002fce0      990900b4       cbz x25, 0x2fe10
   0x0002fce4      281200b0       adrp x8, 0x274000
   0x0002fce8      133143f9       ldr x19, [x8, 0x660]
   0x0002fcec      e00319aa       mov x0, x25
   0x0002fcf0      e10313aa       mov x1, x19
   0x0002fcf4      1b9b0694       bl sym.imp.objc_msgSend
   0x0002fcf8      fd031daa       mov x29, x29
   0x0002fcfc      169b0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002fd00      f40300aa       mov x20, x0
   0x0002fd04      e16f40f9       ldr x1, [var_d8h]
   0x0002fd08      169b0694       bl sym.imp.objc_msgSend
   0x0002fd0c      f50300aa       mov x21, x0
   0x0002fd10      e00314aa       mov x0, x20
   0x0002fd14      019b0694       bl sym.imp.objc_release
  ┌──────< 0x0002fd18      d50700b4       cbz x21, 0x2fe10
   0x0002fd1c      e00319aa       mov x0, x25
   0x0002fd20      e1031aaa       mov x1, x26
   0x0002fd24      0f9b0694       bl sym.imp.objc_msgSend
   0x0002fd28      fd031daa       mov x29, x29
   0x0002fd2c      0a9b0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002fd30      f50300aa       mov x21, x0
   0x0002fd34      1f0000f1       cmp x0, 0
   0x0002fd38      f402809a       csel x20, x23, x0, eq
   0x0002fd3c      e00314aa       mov x0, x20
   0x0002fd40      fc9a0694       bl sym.imp.objc_retain
   0x0002fd44      e00315aa       mov x0, x21
   0x0002fd48      f49a0694       bl sym.imp.objc_release
   0x0002fd4c      e00319aa       mov x0, x25
   0x0002fd50      e10313aa       mov x1, x19
   0x0002fd54      039b0694       bl sym.imp.objc_msgSend
   0x0002fd58      fd031daa       mov x29, x29
   0x0002fd5c      fe9a0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002fd60      f30300aa       mov x19, x0
   0x0002fd64      481000b0       adrp x8, reloc.objc_release ; 0x238000
   0x0002fd68      087140f9       ldr x8, [x8, 0xe0]
   0x0002fd6c      080140f9       ldr x8, [x8]
   0x0002fd70      e8d302f9       str x8, [var_5a0h]
   0x0002fd74      f4d702f9       str x20, [var_5a8h]
   0x0002fd78      081200b0       adrp x8, segment.__DATA     ; 0x270000
   0x0002fd7c      00b543f9       ldr x0, [x8, 0x768]
   0x0002fd80      281200b0       adrp x8, 0x274000
   0x0002fd84      013144f9       ldr x1, [x8, 0x860]
   0x0002fd88      e2a31691       add x2, sp, 0x5a8
   0x0002fd8c      e3831691       add x3, sp, 0x5a0
   0x0002fd90      24008052       mov w4, 1
   0x0002fd94      f39a0694       bl sym.imp.objc_msgSend
   0x0002fd98      fd031daa       mov x29, x29
   0x0002fd9c      ee9a0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002fda0      f50300aa       mov x21, x0
   0x0002fda4      281200b0       adrp x8, 0x274000
   0x0002fda8      013544f9       ldr x1, [x8, 0x868]
   0x0002fdac      e00313aa       mov x0, x19
   0x0002fdb0      e20315aa       mov x2, x21
   0x0002fdb4      eb9a0694       bl sym.imp.objc_msgSend
   0x0002fdb8      09c0641e       frintp d9, d0
   0x0002fdbc      e00315aa       mov x0, x21
   0x0002fdc0      d69a0694       bl sym.imp.objc_release
   0x0002fdc4      e00313aa       mov x0, x19
   0x0002fdc8      d49a0694       bl sym.imp.objc_release
   0x0002fdcc      2821601e       fcmp d9, 0.0
 ┌───────< 0x0002fdd0      cd010054       b.le 0x2fe08
   0x0002fdd4      281200b0       adrp x8, 0x274000
   0x0002fdd8      130944f9       ldr x19, [x8, 0x810]
   0x0002fddc      e00319aa       mov x0, x25
   0x0002fde0      e10313aa       mov x1, x19
   0x0002fde4      df9a0694       bl sym.imp.objc_msgSend
   0x0002fde8      00106e1e       fmov d0, 1.00000000
   0x0002fdec      2029601e       fadd d0, d9, d0
   0x0002fdf0      4020601e       fcmp d2, d0
 ────────< 0x0002fdf4      ad000054       b.le 0x2fe08
   0x0002fdf8      e00319aa       mov x0, x25
   0x0002fdfc      e10313aa       mov x1, x19
   0x0002fe00      d89a0694       bl sym.imp.objc_msgSend
   0x0002fe04      4838691e       fsub d8, d2, d9
 └───────> 0x0002fe08      e00314aa       mov x0, x20
   0x0002fe0c      c39a0694       bl sym.imp.objc_release
  └└─────> 0x0002fe10      f95b00f9       str x25, [var_b0h]
   0x0002fe14      f8df09a9       stp x24, x23, [var_98h]
   0x0002fe18      e06740f9       ldr x0, [var_c8h]
   0x0002fe1c      e10317aa       mov x1, x23
   0x0002fe20      e24b40f9       ldr x2, [var_90h_2]
   0x0002fe24      e5f4ff97       bl sym._HushRoleAttributedDisplay
   0x0002fe28      fd031daa       mov x29, x29
   0x0002fe2c      ca9a0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002fe30      281200b0       adrp x8, 0x274000
   0x0002fe34      013944f9       ldr x1, [x8, 0x870]
   0x0002fe38      e03f00f9       str x0, [var_78h]
   0x0002fe3c      c99a0694       bl sym.imp.objc_msgSend
   0x0002fe40      2940601e       fmov d9, d1
   0x0002fe44      00c0641e       frintp d0, d0
   0x0002fe48      0c106e1e       fmov d12, 1.00000000
   0x0002fe4c      00286c1e       fadd d0, d0, d12
   0x0002fe50      0829601e       fadd d8, d8, d0
   0x0002fe54      281200b0       adrp x8, 0x274000
   0x0002fe58      170944f9       ldr x23, [x8, 0x810]
   0x0002fe5c      e00316aa       mov x0, x22
   0x0002fe60      e10317aa       mov x1, x23
   0x0002fe64      bf9a0694       bl sym.imp.objc_msgSend
   0x0002fe68      20c1641e       frintp d0, d9
   0x0002fe6c      6020601e       fcmp d3, d0
   0x0002fe70      0b4c631e       fcsel d11, d0, d3, mi
   0x0002fe74      e00316aa       mov x0, x22
   0x0002fe78      e10317aa       mov x1, x23
   0x0002fe7c      b99a0694       bl sym.imp.objc_msgSend
   0x0002fe80      129b0694       bl sym.imp.CGRectGetMaxX
   0x0002fe84      0110601e       fmov d1, 2.00000000
   0x0002fe88      0128611e       fadd d1, d0, d1
   0x0002fe8c      00e4004f       movi v0.16b, 0
   0x0002fe90      e00312ad       stp q0, q0, [var_240h]
   0x0002fe94      e123066d       stp d1, d8, [var_60h_2]
   0x0002fe98      0e29611e       fadd d14, d8, d1
   0x0002fe9c      e00313ad       stp q0, q0, [sp, 0x260]
   0x0002fea0      f39740f9       ldr x19, [var_128h]
   0x0002fea4      e00313aa       mov x0, x19
   0x0002fea8      e17f40f9       ldr x1, [var_f8h]
   0x0002feac      ad9a0694       bl sym.imp.objc_msgSend
   0x0002feb0      fd031daa       mov x29, x29
   0x0002feb4      a89a0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002feb8      f40300aa       mov x20, x0
   0x0002febc      e2030991       add x2, sp, 0x240
   0x0002fec0      e3831491       add x3, sp, 0x520
   0x0002fec4      e18b40f9       ldr x1, [var_110h]
   0x0002fec8      04028052       mov w4, 0x10
   0x0002fecc      a59a0694       bl sym.imp.objc_msgSend
   0x0002fed0      f76b00f9       str x23, [var_d0h]
   ┌─────< 0x0002fed4      201100b4       cbz x0, 0x300f8
   0x0002fed8      f50300aa       mov x21, x0
   0x0002fedc      e82b41f9       ldr x8, [var_250h]
   0x0002fee0      180140f9       ldr x24, [x8]
   0x0002fee4      0802f092       mov x8, 0x7fefffffffffffff
   0x0002fee8      0801679e       fmov d8, x8
   0x0002feec      480d0090       adrp x8, 0x1d7000
   0x0002fef0      09d143fd       ldr d9, [x8, 0x7a0]
   0x0002fef4      1f2003d5       nop
   0x0002fef8      0ddd42fd       ldr d13, [x8, 0x5b8]
  ┌──────> 0x0002fefc      1a0080d2       mov x26, 0
   0x0002ff00      281200b0       adrp x8, 0x274000
   0x0002ff04      1b2943f9       ldr x27, [x8, 0x650]
   0x0002ff08      1f2003d5       nop
   0x0002ff0c      192d43f9       ldr x25, [x8, 0x658]
   0x0002ff10      1f2003d5       nop
   0x0002ff14      1c1d44f9       ldr x28, [x8, 0x838]
   0x0002ff18      1f2003d5       nop
   0x0002ff1c      093143f9       ldr x9, [x8, 0x660]
   0x0002ff20      1f2003d5       nop
   0x0002ff24      083d44f9       ldr x8, [x8, 0x878]
   0x0002ff28      e88700f9       str x8, [var_108h]
   0x0002ff2c      281200b0       adrp x8, 0x274000
   0x0002ff30      085543f9       ldr x8, [x8, 0x6a8]
   0x0002ff34      e9a311a9       stp x9, x8, [var_118h]
 ┌───────> 0x0002ff38      e82b41f9       ldr x8, [var_250h]
   0x0002ff3c      080140f9       ldr x8, [x8]
   0x0002ff40      1f0118eb       cmp x8, x24
 ────────< 0x0002ff44      60000054       b.eq 0x2ff50
   0x0002ff48      e00314aa       mov x0, x20
   0x0002ff4c      a39a0694       bl sym.imp.objc_enumerationMutation
 ────────> 0x0002ff50      e82741f9       ldr x8, [var_248h]
   0x0002ff54      16797af8       ldr x22, [x8, x26, lsl 3]
   0x0002ff58      e00316aa       mov x0, x22
   0x0002ff5c      e1031baa       mov x1, x27
   0x0002ff60      809a0694       bl sym.imp.objc_msgSend
 ────────< 0x0002ff64      a0000036       tbz w0, 0, 0x2ff78
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x300b0(x)
 ────────> 0x0002ff68      5a070091       add x26, x26, 1
   0x0002ff6c      bf021aeb       cmp x21, x26
 └───────< 0x0002ff70      41feff54       b.ne 0x2ff38
 ┌───────< 0x0002ff74      50000014       b 0x300b4
 ────────> 0x0002ff78      e00316aa       mov x0, x22
   0x0002ff7c      e10319aa       mov x1, x25
   0x0002ff80      789a0694       bl sym.imp.objc_msgSend
   0x0002ff84      e87740f9       ldr x8, [var_e8h]
   0x0002ff88      df0208eb       cmp x22, x8
 ────────< 0x0002ff8c      e0feff54       b.eq 0x2ff68
   0x0002ff90      0020691e       fcmp d0, d9
 ────────< 0x0002ff94      a9feff54       b.ls 0x2ff68
   0x0002ff98      e00316aa       mov x0, x22
   0x0002ff9c      e1031caa       mov x1, x28
   0x0002ffa0      709a0694       bl sym.imp.objc_msgSend
   0x0002ffa4      e8498a52       mov w8, 0x524f              ; 'OR'
   0x0002ffa8      a80aa972       movk w8, 0x4855, lsl 16     ; 'UH'
   0x0002ffac      1f0008eb       cmp x0, x8
 ────────< 0x0002ffb0      c0fdff54       b.eq 0x2ff68
   0x0002ffb4      081200b0       adrp x8, segment.__DATA     ; 0x270000
   0x0002ffb8      00a143f9       ldr x0, [x8, 0x740]
   0x0002ffbc      e19f40f9       ldr x1, [var_138h]
   0x0002ffc0      689a0694       bl sym.imp.objc_msgSend
   0x0002ffc4      e20300aa       mov x2, x0
   0x0002ffc8      e00316aa       mov x0, x22
   0x0002ffcc      e19b40f9       ldr x1, [var_130h]
   0x0002ffd0      649a0694       bl sym.imp.objc_msgSend
 ────────< 0x0002ffd4      60030034       cbz w0, 0x30040
   0x0002ffd8      e00316aa       mov x0, x22
   0x0002ffdc      e18f40f9       ldr x1, [var_118h]
   0x0002ffe0      609a0694       bl sym.imp.objc_msgSend
   0x0002ffe4      fd031daa       mov x29, x29
   0x0002ffe8      5b9a0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0002ffec      f30300aa       mov x19, x0
   0x0002fff0      1f0000f1       cmp x0, 0
   0x0002fff4      881000f0       adrp x8, 0x242000
   0x0002fff8      08610691       add x8, x8, 0x198
   0x0002fffc      1701809a       csel x23, x8, x0, eq
   0x00030000      e00317aa       mov x0, x23
   0x00030004      4b9a0694       bl sym.imp.objc_retain
   0x00030008      e00313aa       mov x0, x19
   0x0003000c      439a0694       bl sym.imp.objc_release
   0x00030010      e00317aa       mov x0, x23
   0x00030014      e18740f9       ldr x1, [var_108h]
   0x00030018      a21000f0       adrp x2, 0x247000
   0x0003001c      42601e91       add x2, x2, 0x798
   0x00030020      509a0694       bl sym.imp.objc_msgSend
   0x00030024      f30300aa       mov x19, x0
   0x00030028      e00317aa       mov x0, x23
   0x0003002c      3b9a0694       bl sym.imp.objc_release
   0x00030030      0800f092       mov x8, 0x7fffffffffffffff
   0x00030034      7f0208eb       cmp x19, x8
   0x00030038      f39740f9       ldr x19, [var_128h]
 ────────< 0x0003003c      61f9ff54       b.ne 0x2ff68
 ────────> 0x00030040      e00316aa       mov x0, x22
   0x00030044      f76b40f9       ldr x23, [var_d0h]
   0x00030048      e10317aa       mov x1, x23
   0x0003004c      459a0694       bl sym.imp.objc_msgSend
   0x00030050      be9b0694       bl sym.imp.CGRectGetWidth
   0x00030054      0a40601e       fmov d10, d0
   0x00030058      e00313aa       mov x0, x19
   0x0003005c      e19340f9       ldr x1, [var_120h]
   0x00030060      409a0694       bl sym.imp.objc_msgSend
   0x00030064      40086d1e       fmul d0, d2, d13
   0x00030068      4021601e       fcmp d10, d0
 ────────< 0x0003006c      ecf7ff54       b.gt 0x2ff68
   0x00030070      e00316aa       mov x0, x22
   0x00030074      e10317aa       mov x1, x23
   0x00030078      3a9a0694       bl sym.imp.objc_msgSend
   0x0003007c      1d9b0694       bl sym.imp.CGRectGetMinX
   0x00030080      0a40601e       fmov d10, d0
   0x00030084      e00316aa       mov x0, x22
   0x00030088      431d0094       bl sym.func.00037594
   0x0003008c      4a39601e       fsub d10, d10, d0
   0x00030090      e07740f9       ldr x0, [var_e8h]
   0x00030094      e10317aa       mov x1, x23
   0x00030098      329a0694       bl sym.imp.objc_msgSend
   0x0003009c      8b9a0694       bl sym.imp.CGRectGetMaxX
   0x000300a0      00286c1e       fadd d0, d0, d12
   0x000300a4      00216a1e       fcmp d8, d10
   0x000300a8      4855601e       fccmp d10, d0, 8, pl
   0x000300ac      084d6a1e       fcsel d8, d8, d10, mi
 ────────< 0x000300b0      aeffff17       b 0x2ff68
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2ff74(x)
 └───────> 0x000300b4      e2030991       add x2, sp, 0x240
   0x000300b8      e3831491       add x3, sp, 0x520
   0x000300bc      e00314aa       mov x0, x20
   0x000300c0      e18b40f9       ldr x1, [var_110h]
   0x000300c4      04028052       mov w4, 0x10
   0x000300c8      269a0694       bl sym.imp.objc_msgSend
   0x000300cc      f50300aa       mov x21, x0
  └──────< 0x000300d0      60f1ffb5       cbnz x0, 0x2fefc
   0x000300d4      e00314aa       mov x0, x20
   0x000300d8      109a0694       bl sym.imp.objc_release
   0x000300dc      0802f092       mov x8, 0x7fefffffffffffff
   0x000300e0      0001679e       fmov d0, x8
   0x000300e4      0021601e       fcmp d8, d0
   0x000300e8      f67740f9       ldr x22, [var_e8h]
   0x000300ec      f76b40f9       ldr x23, [var_d0h]
  ┌──────< 0x000300f0      80000054       b.eq 0x30100
 ┌───────< 0x000300f4      09000014       b 0x30118
└─────> 0x000300f8      e00314aa       mov x0, x20
   0x000300fc      079a0694       bl sym.imp.objc_release
└──────> 0x00030100      e00316aa       mov x0, x22
   0x00030104      e10317aa       mov x1, x23
   0x00030108      169a0694       bl sym.imp.objc_msgSend
   0x0003010c      6f9a0694       bl sym.imp.CGRectGetMaxX
   0x00030110      0110601e       fmov d1, 2.00000000
   0x00030114      0828611e       fadd d8, d0, d1
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x300f4(x)
 └───────> 0x00030118      0010631e       fmov d0, 6.00000000
   0x0003011c      c029601e       fadd d0, d14, d0
   0x00030120      0038681e       fsub d0, d0, d8
   0x00030124      ef03679e       fmov d15, xzr
   0x00030128      01e4004f       movi v1.16b, 0
   0x0003012c      e10711ad       stp q1, q1, [sp, 0x220]
   0x00030130      0a686f1e       fmaxnm d10, d0, d15
   0x00030134      e10710ad       stp q1, q1, [var_200h]
   0x00030138      e00313aa       mov x0, x19
   0x0003013c      e17f40f9       ldr x1, [var_f8h]
   0x00030140      089a0694       bl sym.imp.objc_msgSend
   0x00030144      fd031daa       mov x29, x29
   0x00030148      039a0694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003014c      f40300aa       mov x20, x0
   0x00030150      e2030891       add x2, sp, 0x200
   0x00030154      e3831291       add x3, sp, 0x4a0
   0x00030158      e18b40f9       ldr x1, [var_110h]
   0x0003015c      04028052       mov w4, 0x10
   0x00030160      009a0694       bl sym.imp.objc_msgSend
   ┌─────< 0x00030164      e00d00b4       cbz x0, 0x30320
   0x00030168      f50300aa       mov x21, x0
   0x0003016c      e80b41f9       ldr x8, [var_210h]
   0x00030170      180140f9       ldr x24, [x8]
   0x00030174      00107e1e       fmov d0, -1.00000000
   0x00030178      0929601e       fadd d9, d8, d0
   0x0003017c      280d00f0       adrp x8, 0x1d7000
   0x00030180      0dd143fd       ldr d13, [x8, 0x7a0]
  ┌──────> 0x00030184      190080d2       mov x25, 0
   0x00030188      28120090       adrp x8, 0x274000
   0x0003018c      1a2943f9       ldr x26, [x8, 0x650]
   0x00030190      1f2003d5       nop
   0x00030194      1b2d43f9       ldr x27, [x8, 0x658]
   0x00030198      1f2003d5       nop
   0x0003019c      1c1d44f9       ldr x28, [x8, 0x838]
   0x000301a0      1f2003d5       nop
   0x000301a4      093143f9       ldr x9, [x8, 0x660]
   0x000301a8      1f2003d5       nop
   0x000301ac      083d44f9       ldr x8, [x8, 0x878]
   0x000301b0      e8a711a9       stp x8, x9, [var_118h]
 ┌───────> 0x000301b4      e80b41f9       ldr x8, [var_210h]
   0x000301b8      080140f9       ldr x8, [x8]
   0x000301bc      1f0118eb       cmp x8, x24
 ────────< 0x000301c0      60000054       b.eq 0x301cc
   0x000301c4      e00314aa       mov x0, x20
   0x000301c8      049a0694       bl sym.imp.objc_enumerationMutation
 ────────> 0x000301cc      e80741f9       ldr x8, [var_208h]
   0x000301d0      167979f8       ldr x22, [x8, x25, lsl 3]
   0x000301d4      e00316aa       mov x0, x22
   0x000301d8      e1031aaa       mov x1, x26
   0x000301dc      e1990694       bl sym.imp.objc_msgSend
 ────────< 0x000301e0      a0080037       tbnz w0, 0, 0x302f4
   0x000301e4      e00316aa       mov x0, x22
   0x000301e8      e1031baa       mov x1, x27
   0x000301ec      dd990694       bl sym.imp.objc_msgSend
   0x000301f0      00206d1e       fcmp d0, d13
 ────────< 0x000301f4      09080054       b.ls 0x302f4
   0x000301f8      e00316aa       mov x0, x22
   0x000301fc      e1031caa       mov x1, x28
   0x00030200      d8990694       bl sym.imp.objc_msgSend
   0x00030204      e8498a52       mov w8, 0x524f              ; 'OR'
   0x00030208      a80aa972       movk w8, 0x4855, lsl 16     ; 'UH'
   0x0003020c      1f0008eb       cmp x0, x8
 ────────< 0x00030210      20070054       b.eq 0x302f4
   0x00030214      08120090       adrp x8, segment.__DATA     ; 0x270000
   0x00030218      00a143f9       ldr x0, [x8, 0x740]
   0x0003021c      e19f40f9       ldr x1, [var_138h]
   0x00030220      d0990694       bl sym.imp.objc_msgSend
   0x00030224      e20300aa       mov x2, x0
   0x00030228      e00316aa       mov x0, x22
   0x0003022c      e19b40f9       ldr x1, [var_130h]
   0x00030230      cc990694       bl sym.imp.objc_msgSend
 ────────< 0x00030234      60030034       cbz w0, 0x302a0
   0x00030238      e00316aa       mov x0, x22
   0x0003023c      e19340f9       ldr x1, [var_120h]
   0x00030240      c8990694       bl sym.imp.objc_msgSend
   0x00030244      fd031daa       mov x29, x29
   0x00030248      c3990694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003024c      f30300aa       mov x19, x0
   0x00030250      1f0000f1       cmp x0, 0
   0x00030254      881000d0       adrp x8, 0x242000
   0x00030258      08610691       add x8, x8, 0x198
   0x0003025c      1701809a       csel x23, x8, x0, eq
   0x00030260      e00317aa       mov x0, x23
   0x00030264      b3990694       bl sym.imp.objc_retain
   0x00030268      e00313aa       mov x0, x19
   0x0003026c      ab990694       bl sym.imp.objc_release
   0x00030270      e00317aa       mov x0, x23
   0x00030274      e18f40f9       ldr x1, [var_118h]
   0x00030278      a21000f0       adrp x2, 0x247000
   0x0003027c      42601e91       add x2, x2, 0x798
   0x00030280      b8990694       bl sym.imp.objc_msgSend
   0x00030284      f30300aa       mov x19, x0
   0x00030288      e00317aa       mov x0, x23
   0x0003028c      a3990694       bl sym.imp.objc_release
   0x00030290      0800f092       mov x8, 0x7fffffffffffffff
   0x00030294      7f0208eb       cmp x19, x8
   0x00030298      f39740f9       ldr x19, [var_128h]
 ────────< 0x0003029c      c1020054       b.ne 0x302f4
 ────────> 0x000302a0      e00316aa       mov x0, x22
   0x000302a4      f76b40f9       ldr x23, [var_d0h]
   0x000302a8      e10317aa       mov x1, x23
   0x000302ac      ad990694       bl sym.imp.objc_msgSend
   0x000302b0      909a0694       bl sym.imp.CGRectGetMinX
   0x000302b4      0c40601e       fmov d12, d0
   0x000302b8      e00316aa       mov x0, x22
   0x000302bc      b61c0094       bl sym.func.00037594
   0x000302c0      8c39601e       fsub d12, d12, d0
   0x000302c4      e00316aa       mov x0, x22
   0x000302c8      e10317aa       mov x1, x23
   0x000302cc      a5990694       bl sym.imp.objc_msgSend
   0x000302d0      1e9b0694       bl sym.imp.CGRectGetWidth
   0x000302d4      8029601e       fadd d0, d12, d0
   0x000302d8      8021691e       fcmp d12, d9
   0x000302dc      0800f0d2       mov x8, -0x8000000000000000
   0x000302e0      0101679e       fmov d1, x8
   0x000302e4      21bc6a1e       fcsel d1, d1, d10, lt
   0x000302e8      0028611e       fadd d0, d0, d1
   0x000302ec      e021601e       fcmp d15, d0
   0x000302f0      0f4c6f1e       fcsel d15, d0, d15, mi
 ────────> 0x000302f4      39070091       add x25, x25, 1
   0x000302f8      bf0219eb       cmp x21, x25
 └───────< 0x000302fc      c1f5ff54       b.ne 0x301b4
   0x00030300      e2030891       add x2, sp, 0x200
   0x00030304      e3831291       add x3, sp, 0x4a0
   0x00030308      e00314aa       mov x0, x20
   0x0003030c      e18b40f9       ldr x1, [var_110h]
   0x00030310      04028052       mov w4, 0x10
   0x00030314      93990694       bl sym.imp.objc_msgSend
   0x00030318      f50300aa       mov x21, x0
  └──────< 0x0003031c      40f3ffb5       cbnz x0, 0x30184
   └─────> 0x00030320      e00314aa       mov x0, x20
   0x00030324      7d990694       bl sym.imp.objc_release
   0x00030328      e00313aa       mov x0, x19
   0x0003032c      e14740f9       ldr x1, [var_88h]
   0x00030330      8c990694       bl sym.imp.objc_msgSend
   0x00030334      fd031daa       mov x29, x29
   0x00030338      87990694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003033c      f40300aa       mov x20, x0
   0x00030340      00e4004f       movi v0.16b, 0
   0x00030344      e0030ead       stp q0, q0, [var_1c0h]
   0x00030348      e0030fad       stp q0, q0, [sp, 0x1e0]
   ┌─────< 0x0003034c      400100b4       cbz x0, 0x30374
   0x00030350      f30b02f9       str x19, [var_410h]
   0x00030354      f40f02f9       str x20, [sp, 0x418]
   0x00030358      08120090       adrp x8, segment.__DATA     ; 0x270000
   0x0003035c      009943f9       ldr x0, [x8, 0x730]
   0x00030360      28120090       adrp x8, 0x274000
   0x00030364      01e142f9       ldr x1, [x8, 0x5c0]
   0x00030368      e2431091       add x2, sp, 0x410
   0x0003036c      43008052       mov w3, 2
  ┌──────< 0x00030370      08000014       b 0x30390
└─────> 0x00030374      f30702f9       str x19, [var_408h]
   0x00030378      08120090       adrp x8, segment.__DATA     ; 0x270000
   0x0003037c      009943f9       ldr x0, [x8, 0x730]
   0x00030380      28120090       adrp x8, 0x274000
   0x00030384      01e142f9       ldr x1, [x8, 0x5c0]
   0x00030388      e2231091       add x2, sp, 0x408
   0x0003038c      23008052       mov w3, 1
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x30370(x)
  └──────> 0x00030390      74990694       bl sym.imp.objc_msgSend
   0x00030394      fd031daa       mov x29, x29
   0x00030398      6f990694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003039c      f44300f9       str x20, [var_80h_2]
   0x000303a0      f40300aa       mov x20, x0
   0x000303a4      63990694       bl sym.imp.objc_retain
   0x000303a8      5c990694       bl sym.imp.objc_release
   0x000303ac      e2030791       add x2, sp, 0x1c0
   0x000303b0      e3831091       add x3, sp, 0x420
   0x000303b4      f47300f9       str x20, [var_e0h]
   0x000303b8      e00314aa       mov x0, x20
   0x000303bc      e18b40f9       ldr x1, [var_110h]
   0x000303c0      04028052       mov w4, 0x10
   0x000303c4      67990694       bl sym.imp.objc_msgSend
   0x000303c8      e08300f9       str x0, [var_100h]
   ┌─────< 0x000303cc      801000b4       cbz x0, 0x305dc
   0x000303d0      e8eb40f9       ldr x8, [var_1d0h]
   0x000303d4      080140f9       ldr x8, [x8]
   0x000303d8      e87b00f9       str x8, [var_f0h]
   0x000303dc      0802f092       mov x8, 0x7fefffffffffffff
   0x000303e0      0c01679e       fmov d12, x8
   0x000303e4      280d00f0       adrp x8, 0x1d7000
   0x000303e8      0dd143fd       ldr d13, [x8, 0x7a0]
   0x000303ec      0910731e       fmov d9, -6.00000000
  ┌──────> 0x000303f0      140080d2       mov x20, 0
 ┌───────> 0x000303f4      e8eb40f9       ldr x8, [var_1d0h]
   0x000303f8      080140f9       ldr x8, [x8]
   0x000303fc      e97b40f9       ldr x9, [var_f0h]
   0x00030400      1f0109eb       cmp x8, x9
 ────────< 0x00030404      60000054       b.eq 0x30410
   0x00030408      e07340f9       ldr x0, [var_e0h]
   0x0003040c      73990694       bl sym.imp.objc_enumerationMutation
 ────────> 0x00030410      e8e740f9       ldr x8, [var_1c8h]
   0x00030414      f48700f9       str x20, [var_108h]
   0x00030418      007974f8       ldr x0, [x8, x20, lsl 3]
   0x0003041c      00e4004f       movi v0.16b, 0
   0x00030420      e0030cad       stp q0, q0, [var_180h]
   0x00030424      e0030dad       stp q0, q0, [sp, 0x1a0]
   0x00030428      e17f40f9       ldr x1, [var_f8h]
   0x0003042c      4d990694       bl sym.imp.objc_msgSend
   0x00030430      fd031daa       mov x29, x29
   0x00030434      48990694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00030438      f90300aa       mov x25, x0
   0x0003043c      e2030691       add x2, sp, 0x180
   0x00030440      e3230e91       add x3, sp, 0x388
   0x00030444      e18b40f9       ldr x1, [var_110h]
   0x00030448      04028052       mov w4, 0x10
   0x0003044c      45990694       bl sym.imp.objc_msgSend
 ────────< 0x00030450      800a00b4       cbz x0, 0x305a0
   0x00030454      fa0300aa       mov x26, x0
   0x00030458      e8cb40f9       ldr x8, [var_190h]
   0x0003045c      160140f9       ldr x22, [x8]
 ────────> 0x00030460      170080d2       mov x23, 0
   0x00030464      28120090       adrp x8, 0x274000
   0x00030468      1c2943f9       ldr x28, [x8, 0x650]
   0x0003046c      1f2003d5       nop
   0x00030470      142d43f9       ldr x20, [x8, 0x658]
   0x00030474      1f2003d5       nop
   0x00030478      153143f9       ldr x21, [x8, 0x660]
   0x0003047c      1f2003d5       nop
   0x00030480      183d44f9       ldr x24, [x8, 0x878]
   0x00030484      1f2003d5       nop
   0x00030488      095543f9       ldr x9, [x8, 0x6a8]
   0x0003048c      1f2003d5       nop
   0x00030490      08f943f9       ldr x8, [x8, 0x7f0]
   0x00030494      e8a711a9       stp x8, x9, [var_118h]
 ────────> 0x00030498      e8cb40f9       ldr x8, [var_190h]
   0x0003049c      080140f9       ldr x8, [x8]
   0x000304a0      1f0116eb       cmp x8, x22
 ────────< 0x000304a4      60000054       b.eq 0x304b0
   0x000304a8      e00319aa       mov x0, x25
   0x000304ac      4b990694       bl sym.imp.objc_enumerationMutation
 ────────> 0x000304b0      e8c740f9       ldr x8, [var_188h]
   0x000304b4      1b7977f8       ldr x27, [x8, x23, lsl 3]
   0x000304b8      7f0313eb       cmp x27, x19
 ────────< 0x000304bc      c0050054       b.eq 0x30574
   0x000304c0      e0031baa       mov x0, x27
   0x000304c4      e1031caa       mov x1, x28
   0x000304c8      26990694       bl sym.imp.objc_msgSend
 ────────< 0x000304cc      40050037       tbnz w0, 0, 0x30574
   0x000304d0      e0031baa       mov x0, x27
   0x000304d4      e10314aa       mov x1, x20
   0x000304d8      22990694       bl sym.imp.objc_msgSend
   0x000304dc      00206d1e       fcmp d0, d13
 ────────< 0x000304e0      a9040054       b.ls 0x30574
   0x000304e4      08120090       adrp x8, segment.__DATA     ; 0x270000
   0x000304e8      00a143f9       ldr x0, [x8, 0x740]
   0x000304ec      e19f40f9       ldr x1, [var_138h]
   0x000304f0      1c990694       bl sym.imp.objc_msgSend
   0x000304f4      e20300aa       mov x2, x0
   0x000304f8      e0031baa       mov x0, x27
   0x000304fc      e19b40f9       ldr x1, [var_130h]
   0x00030500      18990694       bl sym.imp.objc_msgSend
 ────────< 0x00030504      80030034       cbz w0, 0x30574
   0x00030508      e0031baa       mov x0, x27
   0x0003050c      e10315aa       mov x1, x21
   0x00030510      14990694       bl sym.imp.objc_msgSend
   0x00030514      fd031daa       mov x29, x29
   0x00030518      0f990694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003051c      f30300aa       mov x19, x0
   0x00030520      e10318aa       mov x1, x24
   0x00030524      a21000f0       adrp x2, 0x247000
   0x00030528      42601e91       add x2, x2, 0x798
   0x0003052c      0d990694       bl sym.imp.objc_msgSend
   0x00030530      0800f092       mov x8, 0x7fffffffffffffff
   0x00030534      1f0008eb       cmp x0, x8
 ────────< 0x00030538      80010054       b.eq 0x30568
   0x0003053c      e0031baa       mov x0, x27
   0x00030540      e19340f9       ldr x1, [var_120h]
   0x00030544      07990694       bl sym.imp.objc_msgSend
   0x00030548      e0031baa       mov x0, x27
   0x0003054c      e18f40f9       ldr x1, [var_118h]
   0x00030550      e29740f9       ldr x2, [var_128h]
   0x00030554      03990694       bl sym.imp.objc_msgSend
   0x00030558      e6990694       bl sym.imp.CGRectGetMinX
   0x0003055c      0028691e       fadd d0, d0, d9
   0x00030560      8021601e       fcmp d12, d0
   0x00030564      8c4d601e       fcsel d12, d12, d0, mi
 ────────> 0x00030568      e00313aa       mov x0, x19
   0x0003056c      eb980694       bl sym.imp.objc_release
   0x00030570      f39740f9       ldr x19, [var_128h]
 ────────> 0x00030574      f7060091       add x23, x23, 1
   0x00030578      5f0317eb       cmp x26, x23
 ────────< 0x0003057c      e1f8ff54       b.ne 0x30498
   0x00030580      e2030691       add x2, sp, 0x180
   0x00030584      e3230e91       add x3, sp, 0x388
   0x00030588      e00319aa       mov x0, x25
   0x0003058c      e18b40f9       ldr x1, [var_110h]
   0x00030590      04028052       mov w4, 0x10
   0x00030594      f3980694       bl sym.imp.objc_msgSend
   0x00030598      fa0300aa       mov x26, x0
 ────────< 0x0003059c      20f6ffb5       cbnz x0, 0x30460
 ────────> 0x000305a0      e00319aa       mov x0, x25
   0x000305a4      dd980694       bl sym.imp.objc_release
   0x000305a8      e85350a9       ldp x8, x20, [var_100h]
   0x000305ac      94060091       add x20, x20, 1
   0x000305b0      9f0208eb       cmp x20, x8
 └───────< 0x000305b4      01f2ff54       b.ne 0x303f4
   0x000305b8      e2030791       add x2, sp, 0x1c0
   0x000305bc      e3831091       add x3, sp, 0x420
   0x000305c0      e07340f9       ldr x0, [var_e0h]
   0x000305c4      e18b40f9       ldr x1, [var_110h]
   0x000305c8      04028052       mov w4, 0x10
   0x000305cc      e5980694       bl sym.imp.objc_msgSend
   0x000305d0      e08300f9       str x0, [var_100h]
  └──────< 0x000305d4      e0f0ffb5       cbnz x0, 0x303f0
  ┌──────< 0x000305d8      03000014       b 0x305e4
└─────> 0x000305dc      0802f092       mov x8, 0x7fefffffffffffff
   0x000305e0      0c01679e       fmov d12, x8
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x305d8(x)
  └──────> 0x000305e4      e07340f9       ldr x0, [var_e0h]
   0x000305e8      cc980694       bl sym.imp.objc_release
   0x000305ec      f44340f9       ldr x20, [var_80h_2]
   ┌─────< 0x000305f0      f40100b4       cbz x20, 0x3062c
   0x000305f4      28120090       adrp x8, 0x274000
   0x000305f8      015543f9       ldr x1, [x8, 0x6a8]
   0x000305fc      e00314aa       mov x0, x20
   0x00030600      d8980694       bl sym.imp.objc_msgSend
   0x00030604      28120090       adrp x8, 0x274000
   0x00030608      01f943f9       ldr x1, [x8, 0x7f0]
   0x0003060c      e00314aa       mov x0, x20
   0x00030610      e20313aa       mov x2, x19
   0x00030614      d3980694       bl sym.imp.objc_msgSend
   0x00030618      2c990694       bl sym.imp.CGRectGetMaxX
   0x0003061c      0110721e       fmov d1, -4.00000000
   0x00030620      0028611e       fadd d0, d0, d1
   0x00030624      8021601e       fcmp d12, d0
   0x00030628      8c4d601e       fcsel d12, d12, d0, mi
   └─────> 0x0003062c      fa6340f9       ldr x26, [var_c0h]
   0x00030630      e0216c1e       fcmp d15, d12
   ┌─────< 0x00030634      4d020054       b.le 0x3067c
   0x00030638      13120090       adrp x19, segment.__DATA    ; 0x270000
   0x0003063c      60aa43f9       ldr x0, [x19, 0x750]
   0x00030640      28120090       adrp x8, 0x274000
   0x00030644      010143f9       ldr x1, [x8, 0x600]
   0x00030648      82008052       mov w2, 4
   0x0003064c      c5980694       bl sym.imp.objc_msgSend
   0x00030650      e80300aa       mov x8, x0
   0x00030654      60aa43f9       ldr x0, [x19, 0x750]
  ┌──────< 0x00030658      08020034       cbz w8, 0x30698
   0x0003065c      28120090       adrp x8, 0x274000
   0x00030660      010543f9       ldr x1, [x8, 0x608]
   0x00030664      ef33006d       stp d15, d12, [sp]
   0x00030668      a31000f0       adrp x3, 0x247000
   0x0003066c      63e01e91       add x3, x3, 0x7b8
   0x00030670      82008052       mov w2, 4
   0x00030674      bb980694       bl sym.imp.objc_msgSend
 ┌───────< 0x00030678      0c000014       b 0x306a8
 ──└─────> 0x0003067c      1a0200b4       cbz x26, 0x306bc
   0x00030680      e0031aaa       mov x0, x26
   0x00030684      e15740f9       ldr x1, [var_a8h]
   0x00030688      79040094       bl sym.func.0003186c
   0x0003068c      fd031daa       mov x29, x29
   0x00030690      b1980694       bl sym.imp.objc_retainAutoreleasedReturnValue
┌─────< 0x00030694      0e000014       b 0x306cc
└──────> 0x00030698      28120090       adrp x8, 0x274000
   0x0003069c      010943f9       ldr x1, [x8, 0x610]
   0x000306a0      82008052       mov w2, 4
   0x000306a4      af980694       bl sym.imp.objc_msgSend
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x30678(x)
 └───────> 0x000306a8      f39740f9       ldr x19, [var_128h]
   0x000306ac      e00313aa       mov x0, x19
   0x000306b0      161a0094       bl sym.func.00036f08
   0x000306b4      15008052       mov w21, 0
  ┌──────< 0x000306b8      4f030014       b 0x313f4
 ────────> 0x000306bc      e05740f9       ldr x0, [var_a8h]
   0x000306c0      a2f5ff97       bl sym.func.0002dd48
   0x000306c4      fd031daa       mov x29, x29
   0x000306c8      a3980694       bl sym.imp.objc_retainAutoreleasedReturnValue
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x30694(x)
└─────> 0x000306cc      fc0300aa       mov x28, x0
   0x000306d0      98980694       bl sym.imp.objc_retain
   0x000306d4      91980694       bl sym.imp.objc_release
   0x000306d8      9f0300f1       cmp x28, 0
   0x000306dc      f5079f1a       cset w21, ne
┌─────< 0x000306e0      7c6800b4       cbz x28, 0x313ec
   0x000306e4      f54f00b9       str w21, [var_4ch]
   0x000306e8      28120090       adrp x8, 0x274000
   0x000306ec      133543f9       ldr x19, [x8, 0x668]
   0x000306f0      e0031caa       mov x0, x28
   0x000306f4      e10313aa       mov x1, x19
   0x000306f8      9a980694       bl sym.imp.objc_msgSend
   0x000306fc      fd031daa       mov x29, x29
   0x00030700      95980694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00030704      f40300aa       mov x20, x0
   0x00030708      e16f40f9       ldr x1, [var_d8h]
   0x0003070c      95980694       bl sym.imp.objc_msgSend
 ┌───────< 0x00030710      a00200b4       cbz x0, 0x30764
   0x00030714      e0031caa       mov x0, x28
   0x00030718      e10313aa       mov x1, x19
   0x0003071c      91980694       bl sym.imp.objc_msgSend
   0x00030720      fd031daa       mov x29, x29
   0x00030724      8c980694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00030728      f30300aa       mov x19, x0
   0x0003072c      28120090       adrp x8, 0x274000
   0x00030730      013943f9       ldr x1, [x8, 0x670]
   0x00030734      8b980694       bl sym.imp.objc_msgSend
   0x00030738      fd031daa       mov x29, x29
   0x0003073c      86980694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00030740      f50300aa       mov x21, x0
   0x00030744      7b980694       bl sym.imp.objc_retain
   0x00030748      74980694       bl sym.imp.objc_release
   0x0003074c      f77740f9       ldr x23, [var_e8h]
   0x00030750      f6634aa9       ldp x22, x24, [var_a0h]
   0x00030754      f94f40f9       ldr x25, [var_98h]
   0x00030758      9a1000d0       adrp x26, 0x242000
   0x0003075c      5a630691       add x26, x26, 0x198
 ────────< 0x00030760      11000014       b 0x307a4
 └───────> 0x00030764      28120090       adrp x8, 0x274000
   0x00030768      013143f9       ldr x1, [x8, 0x660]
   0x0003076c      e0031caa       mov x0, x28
   0x00030770      7c980694       bl sym.imp.objc_msgSend
   0x00030774      fd031daa       mov x29, x29
   0x00030778      77980694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003077c      f30300aa       mov x19, x0
   0x00030780      1f0000f1       cmp x0, 0
   0x00030784      9a1000d0       adrp x26, 0x242000
   0x00030788      5a630691       add x26, x26, 0x198
   0x0003078c      5503809a       csel x21, x26, x0, eq
   0x00030790      e00315aa       mov x0, x21
   0x00030794      67980694       bl sym.imp.objc_retain
   0x00030798      f77740f9       ldr x23, [var_e8h]
   0x0003079c      f6634aa9       ldp x22, x24, [var_a0h]
   0x000307a0      f94f40f9       ldr x25, [var_98h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x30760(x)
 ────────> 0x000307a4      e00313aa       mov x0, x19
   0x000307a8      5c980694       bl sym.imp.objc_release
   0x000307ac      e00314aa       mov x0, x20
   0x000307b0      5a980694       bl sym.imp.objc_release
   0x000307b4      e86740f9       ldr x8, [var_c8h]
   0x000307b8      1f0100f1       cmp x8, 0
   0x000307bc      4203889a       csel x2, x26, x8, eq
   0x000307c0      28120090       adrp x8, 0x274000
   0x000307c4      01b942f9       ldr x1, [x8, 0x570]
   0x000307c8      e00315aa       mov x0, x21
   0x000307cc      e12b00f9       str x1, [var_50h_2]
   0x000307d0      64980694       bl sym.imp.objc_msgSend
 ┌───────< 0x000307d4      60010037       tbnz w0, 0, 0x30800
   0x000307d8      28120090       adrp x8, 0x274000
   0x000307dc      01e942f9       ldr x1, [x8, 0x5d0]
   0x000307e0      e0031caa       mov x0, x28
   0x000307e4      020080d2       mov x2, 0
   0x000307e8      5e980694       bl sym.imp.objc_msgSend
   0x000307ec      28120090       adrp x8, 0x274000
   0x000307f0      014144f9       ldr x1, [x8, 0x880]
   0x000307f4      e0031caa       mov x0, x28
   0x000307f8      e23f40f9       ldr x2, [var_78h]
   0x000307fc      59980694       bl sym.imp.objc_msgSend
 └───────> 0x00030800      e00315aa       mov x0, x21
   0x00030804      45980694       bl sym.imp.objc_release
   0x00030808      28120090       adrp x8, 0x274000
   0x0003080c      01cd43f9       ldr x1, [x8, 0x798]
   0x00030810      e0031caa       mov x0, x28
   0x00030814      e20316aa       mov x2, x22
   0x00030818      52980694       bl sym.imp.objc_msgSend
   0x0003081c      28120090       adrp x8, 0x274000
   0x00030820      01d543f9       ldr x1, [x8, 0x7a8]
   0x00030824      e0031caa       mov x0, x28
   0x00030828      e24b40f9       ldr x2, [var_90h_2]
   0x0003082c      4d980694       bl sym.imp.objc_msgSend
   0x00030830      28120090       adrp x8, 0x274000
   0x00030834      011944f9       ldr x1, [x8, 0x830]
   0x00030838      e0031caa       mov x0, x28
   0x0003083c      22008052       mov w2, 1
   0x00030840      48980694       bl sym.imp.objc_msgSend
   0x00030844      e87740b9       ldr w8, [var_74h]
 ┌───────< 0x00030848      e8000034       cbz w8, 0x30864
   0x0003084c      28120090       adrp x8, 0x274000
   0x00030850      014944f9       ldr x1, [x8, 0x890]
   0x00030854      e0031caa       mov x0, x28
   0x00030858      e20319aa       mov x2, x25
   0x0003085c      41980694       bl sym.imp.objc_msgSend
 ────────< 0x00030860      10000014       b 0x308a0
 └───────> 0x00030864      08120090       adrp x8, segment.__DATA     ; 0x270000
   0x00030868      00d143f9       ldr x0, [x8, 0x7a0]
   0x0003086c      28120090       adrp x8, 0x274000
   0x00030870      014544f9       ldr x1, [x8, 0x888]
   0x00030874      3b980694       bl sym.imp.objc_msgSend
   0x00030878      fd031daa       mov x29, x29
   0x0003087c      36980694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00030880      f30300aa       mov x19, x0
   0x00030884      28120090       adrp x8, 0x274000
   0x00030888      014944f9       ldr x1, [x8, 0x890]
   0x0003088c      e0031caa       mov x0, x28
   0x00030890      e20313aa       mov x2, x19
   0x00030894      33980694       bl sym.imp.objc_msgSend
   0x00030898      e00313aa       mov x0, x19
   0x0003089c      1f980694       bl sym.imp.objc_release
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x30860(x)
 ────────> 0x000308a0      28120090       adrp x8, 0x274000
   0x000308a4      144d44f9       ldr x20, [x8, 0x898]
   0x000308a8      e00317aa       mov x0, x23
   0x000308ac      e10314aa       mov x1, x20
   0x000308b0      2c980694       bl sym.imp.objc_msgSend
   0x000308b4      fd031daa       mov x29, x29
   0x000308b8      27980694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000308bc      f50300aa       mov x21, x0
   0x000308c0      28120090       adrp x8, 0x274000
   0x000308c4      165144f9       ldr x22, [x8, 0x8a0]
   0x000308c8      e10316aa       mov x1, x22
   0x000308cc      25980694       bl sym.imp.objc_msgSend
   0x000308d0      0c40601e       fmov d12, d0
   0x000308d4      0820601e       fcmp d0, 0.0
 ┌───────< 0x000308d8      6d010054       b.le 0x30904
   0x000308dc      e00317aa       mov x0, x23
   0x000308e0      e10314aa       mov x1, x20
   0x000308e4      1f980694       bl sym.imp.objc_msgSend
   0x000308e8      fd031daa       mov x29, x29
   0x000308ec      1a980694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000308f0      f30300aa       mov x19, x0
   0x000308f4      e10316aa       mov x1, x22
   0x000308f8      1a980694       bl sym.imp.objc_msgSend
   0x000308fc      0d40601e       fmov d13, d0
 ────────< 0x00030900      02000014       b 0x30908
 └───────> 0x00030904      0d10631e       fmov d13, 6.00000000
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x30900(x)
 ────────> 0x00030908      e0031caa       mov x0, x28
   0x0003090c      e10314aa       mov x1, x20
   0x00030910      14980694       bl sym.imp.objc_msgSend
   0x00030914      fd031daa       mov x29, x29
   0x00030918      0f980694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003091c      f60300aa       mov x22, x0
   0x00030920      28120090       adrp x8, 0x274000
   0x00030924      015544f9       ldr x1, [x8, 0x8a8]
   0x00030928      a041601e       fmov d0, d13
   0x0003092c      0d980694       bl sym.imp.objc_msgSend
   0x00030930      e00316aa       mov x0, x22
   0x00030934      f9970694       bl sym.imp.objc_release
   0x00030938      8821601e       fcmp d12, 0.0
 ┌───────< 0x0003093c      6d000054       b.le 0x30948
   0x00030940      e00313aa       mov x0, x19
   0x00030944      f5970694       bl sym.imp.objc_release
 └───────> 0x00030948      e00315aa       mov x0, x21
   0x0003094c      f3970694       bl sym.imp.objc_release
   0x00030950      e0031caa       mov x0, x28
   0x00030954      e10314aa       mov x1, x20
   0x00030958      02980694       bl sym.imp.objc_msgSend
   0x0003095c      fd031daa       mov x29, x29
   0x00030960      fd970694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00030964      f30300aa       mov x19, x0
   0x00030968      28120090       adrp x8, 0x274000
   0x0003096c      015944f9       ldr x1, [x8, 0x8b0]
   0x00030970      42018052       mov w2, 0xa
   0x00030974      fb970694       bl sym.imp.objc_msgSend
   0x00030978      e00313aa       mov x0, x19
   0x0003097c      e7970694       bl sym.imp.objc_release
   0x00030980      28120090       adrp x8, 0x274000
   0x00030984      015d44f9       ldr x1, [x8, 0x8b8]
   0x00030988      e0031caa       mov x0, x28
   0x0003098c      e27740b9       ldr w2, [var_74h]
   0x00030990      f4970694       bl sym.imp.objc_msgSend
   0x00030994      28120090       adrp x8, 0x274000
   0x00030998      01f142f9       ldr x1, [x8, 0x5e0]
   0x0003099c      e0031caa       mov x0, x28
   0x000309a0      e12300f9       str x1, [var_40h_2]
   0x000309a4      02008052       mov w2, 0
   0x000309a8      ee970694       bl sym.imp.objc_msgSend
   0x000309ac      28120090       adrp x8, 0x274000
   0x000309b0      01f542f9       ldr x1, [x8, 0x5e8]
   0x000309b4      00106e1e       fmov d0, 1.00000000
   0x000309b8      e0031caa       mov x0, x28
   0x000309bc      e9970694       bl sym.imp.objc_msgSend
   0x000309c0      e00318aa       mov x0, x24
   0x000309c4      e17f40f9       ldr x1, [var_f8h]
   0x000309c8      e6970694       bl sym.imp.objc_msgSend
   0x000309cc      fd031daa       mov x29, x29
   0x000309d0      e1970694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000309d4      f30300aa       mov x19, x0
   0x000309d8      28120090       adrp x8, 0x274000
   0x000309dc      012143f9       ldr x1, [x8, 0x640]
   0x000309e0      e0970694       bl sym.imp.objc_msgSend
   0x000309e4      fd031daa       mov x29, x29
   0x000309e8      db970694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000309ec      f50300aa       mov x21, x0
   0x000309f0      ca970694       bl sym.imp.objc_release
   0x000309f4      e00313aa       mov x0, x19
   0x000309f8      c8970694       bl sym.imp.objc_release
   0x000309fc      bf021ceb       cmp x21, x28
 ┌───────< 0x00030a00      c0000054       b.eq 0x30a18
   0x00030a04      28120090       adrp x8, 0x274000
   0x00030a08      010d44f9       ldr x1, [x8, 0x818]
   0x00030a0c      e00318aa       mov x0, x24
   0x00030a10      e2031caa       mov x2, x28
   0x00030a14      d3970694       bl sym.imp.objc_msgSend
 └───────> 0x00030a18      fc2f00f9       str x28, [var_58h]
   0x00030a1c      00e4004f       movi v0.16b, 0
   0x00030a20      e0030bad       stp q0, q0, [sp, 0x160]
   0x00030a24      e0030aad       stp q0, q0, [arg_6c0h]
   0x00030a28      f39740f9       ldr x19, [var_128h]
   0x00030a2c      e00313aa       mov x0, x19
   0x00030a30      e17f40f9       ldr x1, [var_f8h]
   0x00030a34      cb970694       bl sym.imp.objc_msgSend
   0x00030a38      fd031daa       mov x29, x29
   0x00030a3c      c6970694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00030a40      f50300aa       mov x21, x0
   0x00030a44      e2030591       add x2, sp, 0x140
   0x00030a48      e3230c91       add x3, sp, 0x308
   0x00030a4c      e18b40f9       ldr x1, [var_110h]
   0x00030a50      04028052       mov w4, 0x10
   0x00030a54      c3970694       bl sym.imp.objc_msgSend
 ┌───────< 0x00030a58      c00f00b4       cbz x0, 0x30c50
   0x00030a5c      f90300aa       mov x25, x0
   0x00030a60      e8ab40f9       ldr x8, [var_150h]
   0x00030a64      180140f9       ldr x24, [x8]
   0x00030a68      00107e1e       fmov d0, -1.00000000
   0x00030a6c      0829601e       fadd d8, d8, d0
   0x00030a70      280d00f0       adrp x8, 0x1d7000
   0x00030a74      09d143fd       ldr d9, [x8, 0x7a0]
   0x00030a78      17120090       adrp x23, segment.__DATA    ; 0x270000
   0x00030a7c      1f2003d5       nop
   0x00030a80      0ddd42fd       ldr d13, [x8, 0x5b8]
 ────────> 0x00030a84      140080d2       mov x20, 0
   0x00030a88      28120090       adrp x8, 0x274000
   0x00030a8c      1b2943f9       ldr x27, [x8, 0x650]
   0x00030a90      1f2003d5       nop
   0x00030a94      1c2d43f9       ldr x28, [x8, 0x658]
   0x00030a98      1f2003d5       nop
   0x00030a9c      1a1d44f9       ldr x26, [x8, 0x838]
   0x00030aa0      1f2003d5       nop
   0x00030aa4      083143f9       ldr x8, [x8, 0x660]
   0x00030aa8      e8f311a9       stp x8, x28, [var_118h]
   0x00030aac      28120090       adrp x8, 0x274000
   0x00030ab0      093d44f9       ldr x9, [x8, 0x878]
   0x00030ab4      1f2003d5       nop
   0x00030ab8      085543f9       ldr x8, [x8, 0x6a8]
   0x00030abc      e82710a9       stp x8, x9, [var_100h]
 ────────> 0x00030ac0      e8ab40f9       ldr x8, [var_150h]
   0x00030ac4      080140f9       ldr x8, [x8]
   0x00030ac8      1f0118eb       cmp x8, x24
 ────────< 0x00030acc      60000054       b.eq 0x30ad8
   0x00030ad0      e00315aa       mov x0, x21
   0x00030ad4      c1970694       bl sym.imp.objc_enumerationMutation
 ────────> 0x00030ad8      e8a740f9       ldr x8, [var_148h]
   0x00030adc      167974f8       ldr x22, [x8, x20, lsl 3]
   0x00030ae0      e00316aa       mov x0, x22
   0x00030ae4      e1031baa       mov x1, x27
   0x00030ae8      9e970694       bl sym.imp.objc_msgSend
 ────────< 0x00030aec      c0090037       tbnz w0, 0, 0x30c24
   0x00030af0      e00316aa       mov x0, x22
   0x00030af4      e1031caa       mov x1, x28
   0x00030af8      9a970694       bl sym.imp.objc_msgSend
   0x00030afc      0020691e       fcmp d0, d9
 ────────< 0x00030b00      29090054       b.ls 0x30c24
   0x00030b04      e00316aa       mov x0, x22
   0x00030b08      e1031aaa       mov x1, x26
   0x00030b0c      95970694       bl sym.imp.objc_msgSend
   0x00030b10      e8498a52       mov w8, 0x524f              ; 'OR'
   0x00030b14      a80aa972       movk w8, 0x4855, lsl 16     ; 'UH'
   0x00030b18      1f0008eb       cmp x0, x8
 ────────< 0x00030b1c      40080054       b.eq 0x30c24
   0x00030b20      e0a243f9       ldr x0, [x23, 0x740]
   0x00030b24      e19f40f9       ldr x1, [var_138h]
   0x00030b28      8e970694       bl sym.imp.objc_msgSend
   0x00030b2c      e20300aa       mov x2, x0
   0x00030b30      e00316aa       mov x0, x22
   0x00030b34      e19b40f9       ldr x1, [var_130h]
   0x00030b38      8a970694       bl sym.imp.objc_msgSend
 ────────< 0x00030b3c      40040034       cbz w0, 0x30bc4
   0x00030b40      e00316aa       mov x0, x22
   0x00030b44      e18f40f9       ldr x1, [var_118h]
   0x00030b48      86970694       bl sym.imp.objc_msgSend
   0x00030b4c      fd031daa       mov x29, x29
   0x00030b50      81970694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00030b54      f30300aa       mov x19, x0
   0x00030b58      1f0000f1       cmp x0, 0
   0x00030b5c      881000d0       adrp x8, 0x242000
   0x00030b60      08610691       add x8, x8, 0x198
   0x00030b64      fc0315aa       mov x28, x21
   0x00030b68      f5031aaa       mov x21, x26
   0x00030b6c      fa0317aa       mov x26, x23
   0x00030b70      1701809a       csel x23, x8, x0, eq
   0x00030b74      e00317aa       mov x0, x23
   0x00030b78      6e970694       bl sym.imp.objc_retain
   0x00030b7c      e00313aa       mov x0, x19
   0x00030b80      66970694       bl sym.imp.objc_release
   0x00030b84      e00317aa       mov x0, x23
   0x00030b88      e18740f9       ldr x1, [var_108h]
   0x00030b8c      a21000f0       adrp x2, 0x247000
   0x00030b90      42601e91       add x2, x2, 0x798
   0x00030b94      73970694       bl sym.imp.objc_msgSend
   0x00030b98      f30300aa       mov x19, x0
   0x00030b9c      e00317aa       mov x0, x23
   0x00030ba0      f7031aaa       mov x23, x26
   0x00030ba4      fa0315aa       mov x26, x21
   0x00030ba8      f5031caa       mov x21, x28
   0x00030bac      fc9340f9       ldr x28, [var_120h]
   0x00030bb0      5a970694       bl sym.imp.objc_release
   0x00030bb4      0800f092       mov x8, 0x7fffffffffffffff
   0x00030bb8      7f0208eb       cmp x19, x8
   0x00030bbc      f39740f9       ldr x19, [var_128h]
 ────────< 0x00030bc0      21030054       b.ne 0x30c24
 ────────> 0x00030bc4      e00316aa       mov x0, x22
   0x00030bc8      e16b40f9       ldr x1, [var_d0h]
   0x00030bcc      65970694       bl sym.imp.objc_msgSend
   0x00030bd0      48980694       bl sym.imp.CGRectGetMinX
   0x00030bd4      0c40601e       fmov d12, d0
   0x00030bd8      e00316aa       mov x0, x22
   0x00030bdc      6e1a0094       bl sym.func.00037594
   0x00030be0      8039601e       fsub d0, d12, d0
   0x00030be4      0020681e       fcmp d0, d8
 ────────< 0x00030be8      e4010054       b.mi 0x30c24
   0x00030bec      e00316aa       mov x0, x22
   0x00030bf0      e16b40f9       ldr x1, [var_d0h]
   0x00030bf4      5b970694       bl sym.imp.objc_msgSend
   0x00030bf8      d4980694       bl sym.imp.CGRectGetWidth
   0x00030bfc      0c40601e       fmov d12, d0
   0x00030c00      e00313aa       mov x0, x19
   0x00030c04      e18340f9       ldr x1, [var_100h]
   0x00030c08      56970694       bl sym.imp.objc_msgSend
   0x00030c0c      40086d1e       fmul d0, d2, d13
   0x00030c10      8021601e       fcmp d12, d0
 ────────< 0x00030c14      8c000054       b.gt 0x30c24
   0x00030c18      e00316aa       mov x0, x22
   0x00030c1c      4041601e       fmov d0, d10
   0x00030c20      a81a0094       bl sym.func.000376c0
 ────────> 0x00030c24      94060091       add x20, x20, 1
   0x00030c28      3f0314eb       cmp x25, x20
 ────────< 0x00030c2c      a1f4ff54       b.ne 0x30ac0
   0x00030c30      e2030591       add x2, sp, 0x140
   0x00030c34      e3230c91       add x3, sp, 0x308
   0x00030c38      e00315aa       mov x0, x21
   0x00030c3c      e18b40f9       ldr x1, [var_110h]
   0x00030c40      04028052       mov w4, 0x10
   0x00030c44      47970694       bl sym.imp.objc_msgSend
   0x00030c48      f90300aa       mov x25, x0
 ────────< 0x00030c4c      c0f1ffb5       cbnz x0, 0x30a84
 └───────> 0x00030c50      e00315aa       mov x0, x21
   0x00030c54      31970694       bl sym.imp.objc_release
   0x00030c58      f47740f9       ldr x20, [var_e8h]
   0x00030c5c      e00314aa       mov x0, x20
   0x00030c60      f66b40f9       ldr x22, [var_d0h]
   0x00030c64      e10316aa       mov x1, x22
   0x00030c68      3e970694       bl sym.imp.objc_msgSend
   0x00030c6c      b8970694       bl sym.imp.CGRectGetMidY
   0x00030c70      01107c1e       fmov d1, -0.50000000
   0x00030c74      6109611e       fmul d1, d11, d1
   0x00030c78      0c28611e       fadd d12, d0, d1
   0x00030c7c      fc2f40f9       ldr x28, [var_58h]
   0x00030c80      e0031caa       mov x0, x28
   0x00030c84      e10316aa       mov x1, x22
   0x00030c88      36970694       bl sym.imp.objc_msgSend
   0x00030c8c      e91b466d       ldp d9, d6, [var_60h_2]
   0x00030c90      2441601e       fmov d4, d9
   0x00030c94      8541601e       fmov d5, d12
   0x00030c98      6741601e       fmov d7, d11
   0x00030c9c      a0970694       bl sym.imp.CGRectEqualToRect
 ┌───────< 0x00030ca0      20010037       tbnz w0, 0, 0x30cc4
   0x00030ca4      28120090       adrp x8, 0x274000
   0x00030ca8      01fd43f9       ldr x1, [x8, 0x7f8]
   0x00030cac      e0031caa       mov x0, x28
   0x00030cb0      2041601e       fmov d0, d9
   0x00030cb4      8141601e       fmov d1, d12
   0x00030cb8      e23740fd       ldr d2, [var_68h]
   0x00030cbc      6341601e       fmov d3, d11
   0x00030cc0      28970694       bl sym.imp.objc_msgSend
 └───────> 0x00030cc4      0810621e       fmov d8, 4.00000000
   0x00030cc8      c029681e       fadd d0, d14, d8
   0x00030ccc      e05740f9       ldr x0, [var_a8h]
   0x00030cd0      091b0094       bl sym.func.000378f4
   0x00030cd4      e029681e       fadd d0, d15, d8
   0x00030cd8      e00313aa       mov x0, x19
   0x00030cdc      061b0094       bl sym.func.000378f4
   0x00030ce0      e00313aa       mov x0, x19
   0x00030ce4      13970694       bl sym.imp.objc_retain
   0x00030ce8      e00314aa       mov x0, x20
   0x00030cec      11970694       bl sym.imp.objc_retain
   0x00030cf0      f55f40f9       ldr x21, [var_b8h]
   0x00030cf4      e00315aa       mov x0, x21
   0x00030cf8      0e970694       bl sym.imp.objc_retain
   0x00030cfc      e06740f9       ldr x0, [var_c8h]
   0x00030d00      0c970694       bl sym.imp.objc_retain
   0x00030d04      190080d2       mov x25, 0
   0x00030d08      fa6340f9       ldr x26, [var_c0h]
 ┌───────< 0x00030d0c      f41700b4       cbz x20, 0x31008
   0x00030d10      e06740f9       ldr x0, [var_c8h]
 ────────< 0x00030d14      951800b4       cbz x21, 0x31024
   0x00030d18      e16f40f9       ldr x1, [var_d8h]
   0x00030d1c      11970694       bl sym.imp.objc_msgSend
 ────────< 0x00030d20      201700b4       cbz x0, 0x31004
   0x00030d24      e07740f9       ldr x0, [var_e8h]
   0x00030d28      e10316aa       mov x1, x22
   0x00030d2c      0d970694       bl sym.imp.objc_msgSend
   0x00030d30      66970694       bl sym.imp.CGRectGetMaxX
   0x00030d34      0b40601e       fmov d11, d0
   0x00030d38      e05f40f9       ldr x0, [var_b8h]
   0x00030d3c      e10316aa       mov x1, x22
   0x00030d40      08970694       bl sym.imp.objc_msgSend
   0x00030d44      eb970694       bl sym.imp.CGRectGetMinX
   0x00030d48      00206b1e       fcmp d0, d11
 ────────< 0x00030d4c      c9150054       b.ls 0x31004
   0x00030d50      0c40601e       fmov d12, d0
   0x00030d54      00e4004f       movi v0.16b, 0
   0x00030d58      e07b813d       str q0, [sp, 0x5e0]
   0x00030d5c      e077813d       str q0, [sp, 0x5d0]
   0x00030d60      e073813d       str q0, [var_5c0h]
   0x00030d64      e06f813d       str q0, [var_5b0h]
   0x00030d68      e00313aa       mov x0, x19
   0x00030d6c      e17f40f9       ldr x1, [var_f8h]
   0x00030d70      fc960694       bl sym.imp.objc_msgSend
   0x00030d74      fd031daa       mov x29, x29
   0x00030d78      f7960694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00030d7c      e2c31691       add x2, sp, 0x5b0
   0x00030d80      e3c31891       add x3, sp, 0x630
   0x00030d84      f70300aa       mov x23, x0
   0x00030d88      e18b40f9       ldr x1, [var_110h]
   0x00030d8c      04028052       mov w4, 0x10
   0x00030d90      f4960694       bl sym.imp.objc_msgSend
 ────────< 0x00030d94      e01300b4       cbz x0, 0x31010
   0x00030d98      fb0300aa       mov x27, x0
   0x00030d9c      190080d2       mov x25, 0
   0x00030da0      e8e342f9       ldr x8, [var_5c0h]
   0x00030da4      160140f9       ldr x22, [x8]
   0x00030da8      00107e1e       fmov d0, -1.00000000
   0x00030dac      6829601e       fadd d8, d11, d0
   0x00030db0      00106e1e       fmov d0, 1.00000000
   0x00030db4      8029601e       fadd d0, d12, d0
   0x00030db8      e01f00fd       str d0, [var_38h]
   0x00030dbc      18120090       adrp x24, segment.__DATA    ; 0x270000
   0x00030dc0      280d00f0       adrp x8, 0x1d7000
   0x00030dc4      0fd143fd       ldr d15, [x8, 0x7a0]
   0x00030dc8      941000d0       adrp x20, 0x242000
   0x00030dcc      94620691       add x20, x20, 0x198
 ────────> 0x00030dd0      1c0080d2       mov x28, 0
   0x00030dd4      28120090       adrp x8, 0x274000
   0x00030dd8      091d44f9       ldr x9, [x8, 0x838]
   0x00030ddc      1f2003d5       nop
   0x00030de0      082943f9       ldr x8, [x8, 0x650]
   0x00030de4      e8a711a9       stp x8, x9, [var_118h]
   0x00030de8      28120090       adrp x8, 0x274000
   0x00030dec      092d43f9       ldr x9, [x8, 0x658]
   0x00030df0      1f2003d5       nop
   0x00030df4      083143f9       ldr x8, [x8, 0x660]
   0x00030df8      e82710a9       stp x8, x9, [var_100h]
   0x00030dfc      28120090       adrp x8, 0x274000
   0x00030e00      085543f9       ldr x8, [x8, 0x6a8]
   0x00030e04      e87b00f9       str x8, [var_f0h]
   0x00030e08      28120090       adrp x8, 0x274000
   0x00030e0c      08f943f9       ldr x8, [x8, 0x7f0]
   0x00030e10      e87300f9       str x8, [var_e0h]
 ────────> 0x00030e14      e8e342f9       ldr x8, [var_5c0h]
   0x00030e18      080140f9       ldr x8, [x8]
   0x00030e1c      1f0116eb       cmp x8, x22
 ────────< 0x00030e20      60000054       b.eq 0x30e2c
   0x00030e24      e00317aa       mov x0, x23
   0x00030e28      ec960694       bl sym.imp.objc_enumerationMutation
 ────────> 0x00030e2c      e8df42f9       ldr x8, [var_5b8h]
   0x00030e30      15797cf8       ldr x21, [x8, x28, lsl 3]
   0x00030e34      00a343f9       ldr x0, [x24, 0x740]
   0x00030e38      e19f40f9       ldr x1, [var_138h]
   0x00030e3c      c9960694       bl sym.imp.objc_msgSend
   0x00030e40      e20300aa       mov x2, x0
   0x00030e44      e00315aa       mov x0, x21
   0x00030e48      e19b40f9       ldr x1, [var_130h]
   0x00030e4c      c5960694       bl sym.imp.objc_msgSend
 ────────< 0x00030e50      200c0034       cbz w0, 0x30fd4
   0x00030e54      e00315aa       mov x0, x21
   0x00030e58      b6960694       bl sym.imp.objc_retain
   0x00030e5c      e87740f9       ldr x8, [var_e8h]
   0x00030e60      bf0208eb       cmp x21, x8
 ────────< 0x00030e64      400b0054       b.eq 0x30fcc
   0x00030e68      e00315aa       mov x0, x21
   0x00030e6c      e19340f9       ldr x1, [var_120h]
   0x00030e70      bc960694       bl sym.imp.objc_msgSend
   0x00030e74      e8498a52       mov w8, 0x524f              ; 'OR'
   0x00030e78      a80aa972       movk w8, 0x4855, lsl 16     ; 'UH'
   0x00030e7c      1f0008eb       cmp x0, x8
 ────────< 0x00030e80      600a0054       b.eq 0x30fcc
   0x00030e84      e00315aa       mov x0, x21
   0x00030e88      e18f40f9       ldr x1, [var_118h]
   0x00030e8c      b5960694       bl sym.imp.objc_msgSend
 ────────< 0x00030e90      e0090037       tbnz w0, 0, 0x30fcc
   0x00030e94      e00315aa       mov x0, x21
   0x00030e98      e18740f9       ldr x1, [var_108h]
   0x00030e9c      b1960694       bl sym.imp.objc_msgSend
   0x00030ea0      00206f1e       fcmp d0, d15
 ────────< 0x00030ea4      49090054       b.ls 0x30fcc
   0x00030ea8      e00315aa       mov x0, x21
   0x00030eac      e18340f9       ldr x1, [var_100h]
   0x00030eb0      ac960694       bl sym.imp.objc_msgSend
   0x00030eb4      fd031daa       mov x29, x29
   0x00030eb8      a7960694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00030ebc      f30300aa       mov x19, x0
   0x00030ec0      1f0000f1       cmp x0, 0
   0x00030ec4      9a02809a       csel x26, x20, x0, eq
   0x00030ec8      e0031aaa       mov x0, x26
   0x00030ecc      99960694       bl sym.imp.objc_retain
   0x00030ed0      e00313aa       mov x0, x19
   0x00030ed4      91960694       bl sym.imp.objc_release
   0x00030ed8      e0031aaa       mov x0, x26
   0x00030edc      f36f40f9       ldr x19, [var_d8h]
   0x00030ee0      e10313aa       mov x1, x19
   0x00030ee4      9f960694       bl sym.imp.objc_msgSend
 ────────< 0x00030ee8      a00600b4       cbz x0, 0x30fbc
   0x00030eec      e0031aaa       mov x0, x26
   0x00030ef0      e10313aa       mov x1, x19
   0x00030ef4      9b960694       bl sym.imp.objc_msgSend
   0x00030ef8      1f1000f1       cmp x0, 4
   0x00030efc      f39740f9       ldr x19, [var_128h]
 ────────< 0x00030f00      08060054       b.hi 0x30fc0
   0x00030f04      e0031aaa       mov x0, x26
   0x00030f08      e12b40f9       ldr x1, [var_50h_2]
   0x00030f0c      e26740f9       ldr x2, [var_c8h]
   0x00030f10      94960694       bl sym.imp.objc_msgSend
 ────────< 0x00030f14      60050034       cbz w0, 0x30fc0
   0x00030f18      e00315aa       mov x0, x21
   0x00030f1c      e17b40f9       ldr x1, [var_f0h]
   0x00030f20      90960694       bl sym.imp.objc_msgSend
   0x00030f24      e00315aa       mov x0, x21
   0x00030f28      e17340f9       ldr x1, [var_e0h]
   0x00030f2c      e20313aa       mov x2, x19
   0x00030f30      8c960694       bl sym.imp.objc_msgSend
   0x00030f34      0b40601e       fmov d11, d0
   0x00030f38      2c40601e       fmov d12, d1
   0x00030f3c      4d40601e       fmov d13, d2
   0x00030f40      6e40601e       fmov d14, d3
   0x00030f44      6b970694       bl sym.imp.CGRectGetMinX
   0x00030f48      0020681e       fcmp d0, d8
 ────────< 0x00030f4c      a4030054       b.mi 0x30fc0
   0x00030f50      6041601e       fmov d0, d11
   0x00030f54      8141601e       fmov d1, d12
   0x00030f58      a241601e       fmov d2, d13
   0x00030f5c      c341601e       fmov d3, d14
   0x00030f60      da960694       bl sym.imp.CGRectGetMaxX
   0x00030f64      e11f40fd       ldr d1, [var_38h]
   0x00030f68      0020611e       fcmp d0, d1
 ────────< 0x00030f6c      ac020054       b.gt 0x30fc0
 ────────< 0x00030f70      b90100b4       cbz x25, 0x30fa4
   0x00030f74      6041601e       fmov d0, d11
   0x00030f78      8141601e       fmov d1, d12
   0x00030f7c      a241601e       fmov d2, d13
   0x00030f80      c341601e       fmov d3, d14
   0x00030f84      5b970694       bl sym.imp.CGRectGetMinX
   0x00030f88      0b40601e       fmov d11, d0
   0x00030f8c      e00319aa       mov x0, x25
   0x00030f90      e16b40f9       ldr x1, [var_d0h]
   0x00030f94      73960694       bl sym.imp.objc_msgSend
   0x00030f98      56970694       bl sym.imp.CGRectGetMinX
   0x00030f9c      6021601e       fcmp d11, d0
 ────────< 0x00030fa0      05010054       b.pl 0x30fc0
 ────────> 0x00030fa4      e00315aa       mov x0, x21
   0x00030fa8      62960694       bl sym.imp.objc_retain
   0x00030fac      e00319aa       mov x0, x25
   0x00030fb0      5a960694       bl sym.imp.objc_release
   0x00030fb4      f90315aa       mov x25, x21
 ────────< 0x00030fb8      02000014       b 0x30fc0
 ────────> 0x00030fbc      f39740f9       ldr x19, [var_128h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x30fb8(x)
 ────────> 0x00030fc0      e0031aaa       mov x0, x26
   0x00030fc4      55960694       bl sym.imp.objc_release
   0x00030fc8      fa6340f9       ldr x26, [var_c0h]
 ────────> 0x00030fcc      e00315aa       mov x0, x21
   0x00030fd0      52960694       bl sym.imp.objc_release
 ────────> 0x00030fd4      9c070091       add x28, x28, 1
   0x00030fd8      7f031ceb       cmp x27, x28
 ────────< 0x00030fdc      c1f1ff54       b.ne 0x30e14
   0x00030fe0      e2c31691       add x2, sp, 0x5b0
   0x00030fe4      e3c31891       add x3, sp, 0x630
   0x00030fe8      e00317aa       mov x0, x23
   0x00030fec      e18b40f9       ldr x1, [var_110h]
   0x00030ff0      04028052       mov w4, 0x10
   0x00030ff4      5b960694       bl sym.imp.objc_msgSend
   0x00030ff8      fb0300aa       mov x27, x0
 ────────< 0x00030ffc      a0eeffb5       cbnz x0, 0x30dd0
 ────────< 0x00031000      05000014       b 0x31014
 ────────> 0x00031004      190080d2       mov x25, 0
 └───────> 0x00031008      e06740f9       ldr x0, [var_c8h]
 ┌───────< 0x0003100c      06000014       b 0x31024
 ────────> 0x00031010      190080d2       mov x25, 0
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x31000(x)
 ────────> 0x00031014      e00317aa       mov x0, x23
   0x00031018      40960694       bl sym.imp.objc_release
   0x0003101c      e0db4ca9       ldp x0, x22, [var_c8h]
   0x00031020      fc2f40f9       ldr x28, [var_58h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x3100c(x)
 └───────> 0x00031024      3d960694       bl sym.imp.objc_release
   0x00031028      e05f40f9       ldr x0, [var_b8h]
   0x0003102c      3b960694       bl sym.imp.objc_release
   0x00031030      e07740f9       ldr x0, [var_e8h]
   0x00031034      39960694       bl sym.imp.objc_release
   0x00031038      e00313aa       mov x0, x19
   0x0003103c      37960694       bl sym.imp.objc_release
 ┌───────< 0x00031040      991700b4       cbz x25, 0x31330
   0x00031044      e00319aa       mov x0, x25
   0x00031048      3a960694       bl sym.imp.objc_retain
   0x0003104c      e81100f0       adrp x8, segment.__DATA     ; 0x270000
   0x00031050      00ad43f9       ldr x0, [x8, 0x758]
   0x00031054      081200f0       adrp x8, 0x274000
   0x00031058      011d43f9       ldr x1, [x8, 0x638]
   0x0003105c      e20319aa       mov x2, x25
   0x00031060      40960694       bl sym.imp.objc_msgSend
   0x00031064      fd031daa       mov x29, x29
   0x00031068      3b960694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003106c      fb0300aa       mov x27, x0
   0x00031070      e00319aa       mov x0, x25
   0x00031074      e14740f9       ldr x1, [var_88h]
   0x00031078      3a960694       bl sym.imp.objc_msgSend
   0x0003107c      fd031daa       mov x29, x29
   0x00031080      35960694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00031084      f70300aa       mov x23, x0
 ────────< 0x00031088      c00e00b4       cbz x0, 0x31260
   0x0003108c      e00319aa       mov x0, x25
   0x00031090      e10316aa       mov x1, x22
   0x00031094      33960694       bl sym.imp.objc_msgSend
   0x00031098      0b40601e       fmov d11, d0
   0x0003109c      2c40601e       fmov d12, d1
   0x000310a0      4d40601e       fmov d13, d2
   0x000310a4      6e40601e       fmov d14, d3
   0x000310a8      00e4004f       movi v0.16b, 0
   0x000310ac      e00316ad       stp q0, q0, [var_2c0h]
   0x000310b0      e00317ad       stp q0, q0, [sp, 0x2e0]
   0x000310b4      f78700f9       str x23, [var_108h]
   0x000310b8      e00317aa       mov x0, x23
   0x000310bc      e17f40f9       ldr x1, [var_f8h]
   0x000310c0      28960694       bl sym.imp.objc_msgSend
   0x000310c4      fd031daa       mov x29, x29
   0x000310c8      23960694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000310cc      f50300aa       mov x21, x0
   0x000310d0      e2030b91       add x2, sp, 0x2c0
   0x000310d4      e3c31891       add x3, sp, 0x630
   0x000310d8      e18b40f9       ldr x1, [var_110h]
   0x000310dc      04028052       mov w4, 0x10
   0x000310e0      20960694       bl sym.imp.objc_msgSend
 ────────< 0x000310e4      200b00b4       cbz x0, 0x31248
   0x000310e8      fa0300aa       mov x26, x0
   0x000310ec      e86b41f9       ldr x8, [var_2d0h]
   0x000310f0      130140f9       ldr x19, [x8]
   0x000310f4      280d00d0       adrp x8, 0x1d7000
   0x000310f8      08d143fd       ldr d8, [x8, 0x7a0]
   0x000310fc      0910641e       fmov d9, 8.00000000
   0x00031100      0f10661e       fmov d15, 16.00000000
 ────────> 0x00031104      140080d2       mov x20, 0
   0x00031108      081200f0       adrp x8, 0x274000
   0x0003110c      162943f9       ldr x22, [x8, 0x650]
   0x00031110      1f2003d5       nop
   0x00031114      172d43f9       ldr x23, [x8, 0x658]
   0x00031118      1f2003d5       nop
   0x0003111c      181d44f9       ldr x24, [x8, 0x838]
   0x00031120      1f2003d5       nop
   0x00031124      097944f9       ldr x9, [x8, 0x8f0]
   0x00031128      1f2003d5       nop
   0x0003112c      086d43f9       ldr x8, [x8, 0x6d8]
   0x00031130      e8a711a9       stp x8, x9, [var_118h]
 ────────> 0x00031134      e86b41f9       ldr x8, [var_2d0h]
   0x00031138      080140f9       ldr x8, [x8]
   0x0003113c      1f0113eb       cmp x8, x19
 ────────< 0x00031140      60000054       b.eq 0x3114c
   0x00031144      e00315aa       mov x0, x21
   0x00031148      24960694       bl sym.imp.objc_enumerationMutation
 ────────> 0x0003114c      e86741f9       ldr x8, [var_2c8h]
   0x00031150      1c7974f8       ldr x28, [x8, x20, lsl 3]
   0x00031154      9f0319eb       cmp x28, x25
 ────────< 0x00031158      60050054       b.eq 0x31204
   0x0003115c      e0031caa       mov x0, x28
   0x00031160      e10316aa       mov x1, x22
   0x00031164      ff950694       bl sym.imp.objc_msgSend
 ────────< 0x00031168      e0040037       tbnz w0, 0, 0x31204
   0x0003116c      e0031caa       mov x0, x28
   0x00031170      e10317aa       mov x1, x23
   0x00031174      fb950694       bl sym.imp.objc_msgSend
   0x00031178      0020681e       fcmp d0, d8
 ────────< 0x0003117c      49040054       b.ls 0x31204
   0x00031180      e81100f0       adrp x8, segment.__DATA     ; 0x270000
   0x00031184      00a143f9       ldr x0, [x8, 0x740]
   0x00031188      e19f40f9       ldr x1, [var_138h]
   0x0003118c      f5950694       bl sym.imp.objc_msgSend
   0x00031190      e20300aa       mov x2, x0
   0x00031194      e0031caa       mov x0, x28
   0x00031198      e19b40f9       ldr x1, [var_130h]
   0x0003119c      f1950694       bl sym.imp.objc_msgSend
 ────────< 0x000311a0      20030037       tbnz w0, 0, 0x31204
   0x000311a4      e0031caa       mov x0, x28
   0x000311a8      e10318aa       mov x1, x24
   0x000311ac      ed950694       bl sym.imp.objc_msgSend
   0x000311b0      e8498a52       mov w8, 0x524f              ; 'OR'
   0x000311b4      a80aa972       movk w8, 0x4855, lsl 16     ; 'UH'
   0x000311b8      1f0008eb       cmp x0, x8
 ────────< 0x000311bc      40020054       b.eq 0x31204
   0x000311c0      e00319aa       mov x0, x25
   0x000311c4      e19340f9       ldr x1, [var_120h]
   0x000311c8      e2031caa       mov x2, x28
   0x000311cc      e5950694       bl sym.imp.objc_msgSend
 ────────< 0x000311d0      a0010037       tbnz w0, 0, 0x31204
   0x000311d4      e0031caa       mov x0, x28
   0x000311d8      e16b40f9       ldr x1, [var_d0h]
   0x000311dc      e1950694       bl sym.imp.objc_msgSend
   0x000311e0      00d4eb7e       fabd d0, d0, d11
   0x000311e4      0020691e       fcmp d0, d9
   0x000311e8      20d4ec7e       fabd d0, d1, d12
   0x000311ec      00d4691e       fccmp d0, d9, 0, le
   0x000311f0      40d4ed7e       fabd d0, d2, d13
   0x000311f4      00d46f1e       fccmp d0, d15, 0, le
   0x000311f8      60d4ee7e       fabd d0, d3, d14
   0x000311fc      00d4691e       fccmp d0, d9, 0, le
 ────────< 0x00031200      ad000054       b.le 0x31214
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x31224(x)
 ────────> 0x00031204      94060091       add x20, x20, 1
   0x00031208      5f0314eb       cmp x26, x20
 ────────< 0x0003120c      41f9ff54       b.ne 0x31134
 ────────< 0x00031210      06000014       b 0x31228
 ────────> 0x00031214      e0031baa       mov x0, x27
   0x00031218      e18f40f9       ldr x1, [var_118h]
   0x0003121c      e2031caa       mov x2, x28
   0x00031220      d0950694       bl sym.imp.objc_msgSend
 ────────< 0x00031224      f8ffff17       b 0x31204
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x31210(x)
 ────────> 0x00031228      e2030b91       add x2, sp, 0x2c0
   0x0003122c      e3c31891       add x3, sp, 0x630
   0x00031230      e00315aa       mov x0, x21
   0x00031234      e18b40f9       ldr x1, [var_110h]
   0x00031238      04028052       mov w4, 0x10
   0x0003123c      c9950694       bl sym.imp.objc_msgSend
   0x00031240      fa0300aa       mov x26, x0
 ────────< 0x00031244      00f6ffb5       cbnz x0, 0x31104
 ────────> 0x00031248      e00315aa       mov x0, x21
   0x0003124c      b3950694       bl sym.imp.objc_release
   0x00031250      fa6340f9       ldr x26, [var_c0h]
   0x00031254      e93340fd       ldr d9, [var_60h_2]
   0x00031258      fc2f40f9       ldr x28, [var_58h]
   0x0003125c      f78740f9       ldr x23, [var_108h]
 ────────> 0x00031260      00e4004f       movi v0.16b, 0
   0x00031264      e00315ad       stp q0, q0, [sp, 0x2a0]
   0x00031268      e00314ad       stp q0, q0, [var_280h]
   0x0003126c      e0031baa       mov x0, x27
   0x00031270      b0950694       bl sym.imp.objc_retain
   0x00031274      e2030a91       add x2, sp, 0x280
   0x00031278      e3c31691       add x3, sp, 0x5b0
   0x0003127c      e18b40f9       ldr x1, [var_110h]
   0x00031280      04028052       mov w4, 0x10
   0x00031284      b7950694       bl sym.imp.objc_msgSend
   0x00031288      f62340f9       ldr x22, [var_40h_2]
 ────────< 0x0003128c      600300b4       cbz x0, 0x312f8
   0x00031290      f30300aa       mov x19, x0
   0x00031294      e84b41f9       ldr x8, [var_290h]
   0x00031298      140140f9       ldr x20, [x8]
 ────────> 0x0003129c      150080d2       mov x21, 0
 ────────> 0x000312a0      e84b41f9       ldr x8, [var_290h]
   0x000312a4      080140f9       ldr x8, [x8]
   0x000312a8      1f0114eb       cmp x8, x20
 ────────< 0x000312ac      60000054       b.eq 0x312b8
   0x000312b0      e0031baa       mov x0, x27
   0x000312b4      c9950694       bl sym.imp.objc_enumerationMutation
 ────────> 0x000312b8      e84741f9       ldr x8, [var_288h]
   0x000312bc      007975f8       ldr x0, [x8, x21, lsl 3]
   0x000312c0      e10316aa       mov x1, x22
   0x000312c4      22008052       mov w2, 1
   0x000312c8      a6950694       bl sym.imp.objc_msgSend
   0x000312cc      b5060091       add x21, x21, 1
   0x000312d0      7f0215eb       cmp x19, x21
 ────────< 0x000312d4      61feff54       b.ne 0x312a0
   0x000312d8      e2030a91       add x2, sp, 0x280
   0x000312dc      e3c31691       add x3, sp, 0x5b0
   0x000312e0      e0031baa       mov x0, x27
   0x000312e4      e18b40f9       ldr x1, [var_110h]
   0x000312e8      04028052       mov w4, 0x10
   0x000312ec      9d950694       bl sym.imp.objc_msgSend
   0x000312f0      f30300aa       mov x19, x0
 ────────< 0x000312f4      40fdffb5       cbnz x0, 0x3129c
 ────────> 0x000312f8      e0031baa       mov x0, x27
   0x000312fc      87950694       bl sym.imp.objc_release
   0x00031300      88120090       adrp x8, 0x281000
   0x00031304      014943f9       ldr x1, [x8, 0x690]
   0x00031308      e00319aa       mov x0, x25
   0x0003130c      e2031baa       mov x2, x27
   0x00031310      23008052       mov w3, 1
   0x00031314      b7950694       bl sym.imp.objc_setAssociatedObject
   0x00031318      e00317aa       mov x0, x23
   0x0003131c      7f950694       bl sym.imp.objc_release
   0x00031320      e0031baa       mov x0, x27
   0x00031324      7d950694       bl sym.imp.objc_release
   0x00031328      e00319aa       mov x0, x25
   0x0003132c      7b950694       bl sym.imp.objc_release
 └───────> 0x00031330      f54f40b9       ldr w21, [var_4ch]
 ┌───────< 0x00031334      9a0000b4       cbz x26, 0x31344
   0x00031338      e0031aaa       mov x0, x26
   0x0003133c      e1031caa       mov x1, x28
   0x00031340      c7010094       bl sym.func.00031a5c
 └───────> 0x00031344      f31100f0       adrp x19, segment.__DATA    ; 0x270000
   0x00031348      60aa43f9       ldr x0, [x19, 0x750]
   0x0003134c      081200f0       adrp x8, 0x274000
   0x00031350      010143f9       ldr x1, [x8, 0x600]
   0x00031354      82008052       mov w2, 4
   0x00031358      82950694       bl sym.imp.objc_msgSend
   0x0003135c      e80300aa       mov x8, x0
   0x00031360      60aa43f9       ldr x0, [x19, 0x750]
 ┌───────< 0x00031364      48030034       cbz w8, 0x313cc
   0x00031368      a81000d0       adrp x8, 0x247000
   0x0003136c      08610491       add x8, x8, 0x118
   0x00031370      a91000d0       adrp x9, 0x247000
   0x00031374      29e10391       add x9, x9, 0xf8
   0x00031378      ea7740b9       ldr w10, [var_74h]
   0x0003137c      5f010071       cmp w10, 0
   0x00031380      2911889a       csel x9, x9, x8, ne
   0x00031384      aa1000d0       adrp x10, 0x247000
   0x00031388      4ae11f91       add x10, x10, 0x7f8
   0x0003138c      3f0300f1       cmp x25, 0
   0x00031390      08018a9a       csel x8, x8, x10, eq
   0x00031394      0a1200f0       adrp x10, 0x274000
   0x00031398      410543f9       ldr x1, [x10, 0x608]
   0x0003139c      e81700f9       str x8, [sp, 0x28]
   0x000313a0      ea1300fd       str d10, [sp, 0x20]
   0x000313a4      e90f00f9       str x9, [sp, 0x18]
   0x000313a8      e03740fd       ldr d0, [var_68h]
   0x000313ac      e983006d       stp d9, d0, [sp, 8]
   0x000313b0      e86740f9       ldr x8, [var_c8h]
   0x000313b4      e80300f9       str x8, [sp]
   0x000313b8      a31000d0       adrp x3, 0x247000
   0x000313bc      63601f91       add x3, x3, 0x7d8
   0x000313c0      82008052       mov w2, 4
   0x000313c4      67950694       bl sym.imp.objc_msgSend
 ────────< 0x000313c8      05000014       b 0x313dc
 └───────> 0x000313cc      081200f0       adrp x8, 0x274000
   0x000313d0      010943f9       ldr x1, [x8, 0x610]
   0x000313d4      82008052       mov w2, 4
   0x000313d8      62950694       bl sym.imp.objc_msgSend
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x313c8(x)
 ────────> 0x000313dc      e00319aa       mov x0, x25
   0x000313e0      4e950694       bl sym.imp.objc_release
   0x000313e4      f39740f9       ldr x19, [var_128h]
   0x000313e8      f44340f9       ldr x20, [var_80h_2]
└─────> 0x000313ec      e0031caa       mov x0, x28
   0x000313f0      4a950694       bl sym.imp.objc_release
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x306b8(x)
  └──────> 0x000313f4      e00314aa       mov x0, x20
   0x000313f8      48950694       bl sym.imp.objc_release
   0x000313fc      e03f40f9       ldr x0, [var_78h]
   0x00031400      46950694       bl sym.imp.objc_release
   0x00031404      e05b40f9       ldr x0, [var_b0h]
   0x00031408      44950694       bl sym.imp.objc_release
   0x0003140c      e04f40f9       ldr x0, [var_98h]
   0x00031410      42950694       bl sym.imp.objc_release
   0x00031414      e04b40f9       ldr x0, [var_90h_2]
   0x00031418      40950694       bl sym.imp.objc_release
   0x0003141c      e05340f9       ldr x0, [var_a0h]
   0x00031420      3e950694       bl sym.imp.objc_release
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f830(x)
    └────> 0x00031424      e05740f9       ldr x0, [var_a8h]
   0x00031428      3c950694       bl sym.imp.objc_release
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f81c(x)
     └───> 0x0003142c      e05f40f9       ldr x0, [var_b8h]
   0x00031430      3a950694       bl sym.imp.objc_release
   0x00031434      e07740f9       ldr x0, [var_e8h]
   0x00031438      38950694       bl sym.imp.objc_release
   0x0003143c      f46740f9       ldr x20, [var_c8h]
   0x00031440      e00314aa       mov x0, x20
   0x00031444      35950694       bl sym.imp.objc_release
   0x00031448      e0031aaa       mov x0, x26
   0x0003144c      33950694       bl sym.imp.objc_release
   0x00031450      e00313aa       mov x0, x19
   0x00031454      31950694       bl sym.imp.objc_release
     ┌───< 0x00031458      75000036       tbz w21, 0, 0x31464
   0x0003145c      34008052       mov w20, 1
    ┌────< 0x00031460      b7000014       b 0x3173c
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f0dc(x)
└└──> 0x00031464      081200f0       adrp x8, 0x274000
   0x00031468      01b542f9       ldr x1, [x8, 0x568]
   0x0003146c      e00314aa       mov x0, x20
   0x00031470      e18f00f9       str x1, [var_118h]
   0x00031474      3b950694       bl sym.imp.objc_msgSend
 ┌──< 0x00031478      001600b4       cbz x0, 0x31738
   0x0003147c      081200f0       adrp x8, 0x274000
   0x00031480      01ed42f9       ldr x1, [x8, 0x5d8]
   0x00031484      e00313aa       mov x0, x19
   0x00031488      36950694       bl sym.imp.objc_msgSend
   0x0003148c      fd031daa       mov x29, x29
   0x00031490      31950694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00031494      f50300aa       mov x21, x0
┌───< 0x00031498      801400b4       cbz x0, 0x31728
   0x0003149c      081200f0       adrp x8, 0x274000
   0x000314a0      145543f9       ldr x20, [x8, 0x6a8]
   0x000314a4      e00315aa       mov x0, x21
   0x000314a8      e10314aa       mov x1, x20
   0x000314ac      2d950694       bl sym.imp.objc_msgSend
   0x000314b0      4840601e       fmov d8, d2
   0x000314b4      e00313aa       mov x0, x19
   0x000314b8      f47b00f9       str x20, [var_f0h]
   0x000314bc      e10314aa       mov x1, x20
   0x000314c0      28950694       bl sym.imp.objc_msgSend
   0x000314c4      0021621e       fcmp d8, d2
   ┌─────< 0x000314c8      04130054       b.mi 0x31728
   0x000314cc      e00313aa       mov x0, x19
   0x000314d0      18950694       bl sym.imp.objc_retain
  ┌──────< 0x000314d4      b31200b4       cbz x19, 0x31728
   0x000314d8      f57300f9       str x21, [var_e0h]
   0x000314dc      00e4004f       movi v0.16b, 0
   0x000314e0      e07b813d       str q0, [sp, 0x5e0]
   0x000314e4      e077813d       str q0, [sp, 0x5d0]
   0x000314e8      e073813d       str q0, [var_5c0h]
   0x000314ec      e06f813d       str q0, [var_5b0h]
   0x000314f0      081200f0       adrp x8, 0x274000
   0x000314f4      011543f9       ldr x1, [x8, 0x628]
   0x000314f8      e00313aa       mov x0, x19
   0x000314fc      19950694       bl sym.imp.objc_msgSend
   0x00031500      fd031daa       mov x29, x29
   0x00031504      14950694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00031508      fa0300aa       mov x26, x0
   0x0003150c      081200f0       adrp x8, 0x274000
   0x00031510      01e542f9       ldr x1, [x8, 0x5c8]
   0x00031514      e2c31691       add x2, sp, 0x5b0
   0x00031518      e3c31891       add x3, sp, 0x630
   0x0003151c      e17f00f9       str x1, [var_f8h]
   0x00031520      04028052       mov w4, 0x10
   0x00031524      0f950694       bl sym.imp.objc_msgSend
 ┌───────< 0x00031528      001400b4       cbz x0, 0x317a8
   0x0003152c      fc0300aa       mov x28, x0
   0x00031530      ff7700f9       str xzr, [var_e8h]
   0x00031534      e8e342f9       ldr x8, [var_5c0h]
   0x00031538      170140f9       ldr x23, [x8]
   0x0003153c      08107e1e       fmov d8, -1.00000000
   0x00031540      f41100f0       adrp x20, segment.__DATA    ; 0x270000
   0x00031544      280d00d0       adrp x8, 0x1d7000
   0x00031548      0dd143fd       ldr d13, [x8, 0x7a0]
 ────────> 0x0003154c      1b0080d2       mov x27, 0
   0x00031550      081200f0       adrp x8, 0x274000
   0x00031554      182943f9       ldr x24, [x8, 0x650]
   0x00031558      1f2003d5       nop
   0x0003155c      192d43f9       ldr x25, [x8, 0x658]
   0x00031560      1f2003d5       nop
   0x00031564      083143f9       ldr x8, [x8, 0x660]
   0x00031568      e89300f9       str x8, [var_120h]
   0x0003156c      081200f0       adrp x8, 0x274000
   0x00031570      093d44f9       ldr x9, [x8, 0x878]
   0x00031574      1f2003d5       nop
   0x00031578      081d44f9       ldr x8, [x8, 0x838]
   0x0003157c      e8a710a9       stp x8, x9, [var_108h]
   0x00031580      081200f0       adrp x8, 0x274000
   0x00031584      08f943f9       ldr x8, [x8, 0x7f0]
   0x00031588      e88300f9       str x8, [var_100h]
 ────────> 0x0003158c      e8e342f9       ldr x8, [var_5c0h]
   0x00031590      080140f9       ldr x8, [x8]
   0x00031594      1f0117eb       cmp x8, x23
 ────────< 0x00031598      60000054       b.eq 0x315a4
   0x0003159c      e0031aaa       mov x0, x26
   0x000315a0      0e950694       bl sym.imp.objc_enumerationMutation
 ────────> 0x000315a4      e8df42f9       ldr x8, [var_5b8h]
   0x000315a8      15797bf8       ldr x21, [x8, x27, lsl 3]
   0x000315ac      80a243f9       ldr x0, [x20, 0x740]
   0x000315b0      e19f40f9       ldr x1, [var_138h]
   0x000315b4      eb940694       bl sym.imp.objc_msgSend
   0x000315b8      e20300aa       mov x2, x0
   0x000315bc      e00315aa       mov x0, x21
   0x000315c0      e19b40f9       ldr x1, [var_130h]
   0x000315c4      e7940694       bl sym.imp.objc_msgSend
 ────────< 0x000315c8      80090034       cbz w0, 0x316f8
   0x000315cc      e00315aa       mov x0, x21
   0x000315d0      d8940694       bl sym.imp.objc_retain
   0x000315d4      e10318aa       mov x1, x24
   0x000315d8      e2940694       bl sym.imp.objc_msgSend
 ────────< 0x000315dc      a0080037       tbnz w0, 0, 0x316f0
   0x000315e0      e00315aa       mov x0, x21
   0x000315e4      e10319aa       mov x1, x25
   0x000315e8      de940694       bl sym.imp.objc_msgSend
   0x000315ec      00206d1e       fcmp d0, d13
 ────────< 0x000315f0      09080054       b.ls 0x316f0
   0x000315f4      e00315aa       mov x0, x21
   0x000315f8      e19340f9       ldr x1, [var_120h]
   0x000315fc      d9940694       bl sym.imp.objc_msgSend
   0x00031600      fd031daa       mov x29, x29
   0x00031604      d4940694       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00031608      f30300aa       mov x19, x0
   0x0003160c      1f0000f1       cmp x0, 0
   0x00031610      881000b0       adrp x8, 0x242000
   0x00031614      08610691       add x8, x8, 0x198
   0x00031618      1601809a       csel x22, x8, x0, eq
   0x0003161c      e00316aa       mov x0, x22
   0x00031620      c4940694       bl sym.imp.objc_retain
   0x00031624      e00313aa       mov x0, x19
   0x00031628      bc940694       bl sym.imp.objc_release
   0x0003162c      e00316aa       mov x0, x22
   0x00031630      e18f40f9       ldr x1, [var_118h]
   0x00031634      cb940694       bl sym.imp.objc_msgSend
 ────────< 0x00031638      600500b4       cbz x0, 0x316e4
   0x0003163c      e00316aa       mov x0, x22
   0x00031640      e18b40f9       ldr x1, [var_110h]
   0x00031644      a21000d0       adrp x2, 0x247000
   0x00031648      42601e91       add x2, x2, 0x798
   0x0003164c      c5940694       bl sym.imp.objc_msgSend
   0x00031650      0800f092       mov x8, 0x7fffffffffffffff
   0x00031654      1f0008eb       cmp x0, x8
   0x00031658      f39740f9       ldr x19, [var_128h]
 ────────< 0x0003165c      61040054       b.ne 0x316e8
   0x00031660      e00315aa       mov x0, x21
   0x00031664      e18740f9       ldr x1, [var_108h]
   0x00031668      be940694       bl sym.imp.objc_msgSend
   0x0003166c      e8498a52       mov w8, 0x524f              ; 'OR'
   0x00031670      a80aa972       movk w8, 0x4855, lsl 16     ; 'UH'
   0x00031674      1f0008eb       cmp x0, x8
 ────────< 0x00031678      80030054       b.eq 0x316e8
   0x0003167c      e00315aa       mov x0, x21
   0x00031680      e17b40f9       ldr x1, [var_f0h]
   0x00031684      b7940694       bl sym.imp.objc_msgSend
   0x00031688      e00315aa       mov x0, x21
   0x0003168c      e18340f9       ldr x1, [var_100h]
   0x00031690      e20313aa       mov x2, x19
   0x00031694      b3940694       bl sym.imp.objc_msgSend
   0x00031698      0940601e       fmov d9, d0
   0x0003169c      2a40601e       fmov d10, d1
   0x000316a0      4b40601e       fmov d11, d2
   0x000316a4      6c40601e       fmov d12, d3
   0x000316a8      08950694       bl sym.imp.CGRectGetMaxX
   0x000316ac      0020681e       fcmp d0, d8
 ────────< 0x000316b0      cd010054       b.le 0x316e8
   0x000316b4      2041601e       fmov d0, d9
   0x000316b8      4141601e       fmov d1, d10
   0x000316bc      6241601e       fmov d2, d11
   0x000316c0      8341601e       fmov d3, d12
   0x000316c4      01950694       bl sym.imp.CGRectGetMaxX
   0x000316c8      0840601e       fmov d8, d0
   0x000316cc      e00315aa       mov x0, x21
   0x000316d0      98940694       bl sym.imp.objc_retain
   0x000316d4      e07740f9       ldr x0, [var_e8h]
   0x000316d8      90940694       bl sym.imp.objc_release
   0x000316dc      f57700f9       str x21, [var_e8h]
 ────────< 0x000316e0      02000014       b 0x316e8
 ────────> 0x000316e4      f39740f9       ldr x19, [var_128h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x316e0(x)
 ────────> 0x000316e8      e00316aa       mov x0, x22
   0x000316ec      8b940694       bl sym.imp.objc_release
 ────────> 0x000316f0      e00315aa       mov x0, x21
   0x000316f4      89940694       bl sym.imp.objc_release
 ────────> 0x000316f8      7b070091       add x27, x27, 1
   0x000316fc      9f031beb       cmp x28, x27
 ────────< 0x00031700      61f4ff54       b.ne 0x3158c
   0x00031704      e2c31691       add x2, sp, 0x5b0
   0x00031708      e3c31891       add x3, sp, 0x630
   0x0003170c      e0031aaa       mov x0, x26
   0x00031710      e17f40f9       ldr x1, [var_f8h]
   0x00031714      04028052       mov w4, 0x10
   0x00031718      92940694       bl sym.imp.objc_msgSend
   0x0003171c      fc0300aa       mov x28, x0
 ────────< 0x00031720      60f1ffb5       cbnz x0, 0x3154c
 ────────< 0x00031724      22000014       b 0x317ac
└└─└───> 0x00031728      14008052       mov w20, 0
   ; CODE XREFS from sym._HushRoleRefreshInfoRow @ 0x317f4(x), 0x31864(x)
 ┌─┌───> 0x0003172c      e00315aa       mov x0, x21
   0x00031730      7a940694       bl sym.imp.objc_release
┌──────< 0x00031734      02000014       b 0x3173c
╎└──> 0x00031738      14008052       mov w20, 0
   ; CODE XREFS from sym._HushRoleRefreshInfoRow @ 0x31460(x), 0x31734(x)
└─└────> 0x0003173c      e00313aa       mov x0, x19
   0x00031740      76940694       bl sym.imp.objc_release
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x2f0b4(x)
 ╎ ╎ └─> 0x00031744      e06740f9       ldr x0, [var_c8h]
 ╎ ╎     0x00031748      74940694       bl sym.imp.objc_release
 ╎ ╎     0x0003174c      e0031aaa       mov x0, x26
 ╎ ╎     0x00031750      72940694       bl sym.imp.objc_release
 ╎ ╎     0x00031754      e00313aa       mov x0, x19
 ╎ ╎     0x00031758      70940694       bl sym.imp.objc_release
 ╎ ╎     0x0003175c      a80356f8       ldur x8, [x29, -0xa0]
 ╎ ╎     0x00031760      291000f0       adrp x9, reloc.objc_release ; 0x238000
 ╎ ╎     0x00031764      291d40f9       ldr x9, [x9, 0x38]
 ╎ ╎     0x00031768      290140f9       ldr x9, [x9]
 ╎ ╎     0x0003176c      3f0108eb       cmp x9, x8
 ╎ ╎ ┌─< 0x00031770      c1070054       b.ne 0x31868
   0x00031774      e00314aa       mov x0, x20
   0x00031778      ff031b91       add sp, sp, 0x6c0
   0x0003177c      fd7b49a9       ldp x29, x30, [var_90h_2]
   0x00031780      f44f48a9       ldp x20, x19, [var_80h_2]
   0x00031784      f65747a9       ldp x22, x21, [sp, 0x70]
   0x00031788      f85f46a9       ldp x24, x23, [var_60h_2]
   0x0003178c      fa6745a9       ldp x26, x25, [var_50h_2]
   0x00031790      fc6f44a9       ldp x28, x27, [var_40h_2]
   0x00031794      e923436d       ldp d9, d8, [sp, 0x30]
   0x00031798      eb2b426d       ldp d11, d10, [sp, 0x20]
   0x0003179c      ed33416d       ldp d13, d12, [sp, 0x10]
   0x000317a0      ef3bca6c       ldp d15, d14, [sp], 0xa0
   0x000317a4      c0035fd6       ret
 └───────> 0x000317a8      ff7700f9       str xzr, [var_e8h]
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x31724(x)
 ────────> 0x000317ac      e0031aaa       mov x0, x26
   0x000317b0      5a940694       bl sym.imp.objc_release
   0x000317b4      e00313aa       mov x0, x19
   0x000317b8      58940694       bl sym.imp.objc_release
   0x000317bc      f67740f9       ldr x22, [var_e8h]
   ╎ ╎┌──< 0x000317c0      560100b4       cbz x22, 0x317e8
   0x000317c4      fa6340f9       ldr x26, [var_c0h]
   0x000317c8      f57340f9       ldr x21, [var_e0h]
   ╎┌────< 0x000317cc      7a0100b4       cbz x26, 0x317f8
   0x000317d0      e0031aaa       mov x0, x26
   0x000317d4      e10315aa       mov x1, x21
   0x000317d8      25000094       bl sym.func.0003186c
   0x000317dc      fd031daa       mov x29, x29
   0x000317e0      5d940694       bl sym.imp.objc_retainAutoreleasedReturnValue
  ┌──────< 0x000317e4      09000014       b 0x31808
╎└──> 0x000317e8      14008052       mov w20, 0
   0x000317ec      fa6340f9       ldr x26, [var_c0h]
   0x000317f0      f57340f9       ldr x21, [var_e0h]
└─────< 0x000317f4      ceffff17       b 0x3172c
 └────> 0x000317f8      e00315aa       mov x0, x21
   0x000317fc      53f1ff97       bl sym.func.0002dd48
   0x00031800      fd031daa       mov x29, x29
   0x00031804      54940694       bl sym.imp.objc_retainAutoreleasedReturnValue
   ; CODE XREF from sym._HushRoleRefreshInfoRow @ 0x317e4(x)
  └──────> 0x00031808      f30300aa       mov x19, x0
   0x0003180c      49940694       bl sym.imp.objc_retain
   0x00031810      42940694       bl sym.imp.objc_release
   0x00031814      7f0200f1       cmp x19, 0
   0x00031818      f4079f1a       cset w20, ne
     ╎┌──< 0x0003181c      b30100b4       cbz x19, 0x31850
   0x00031820      081200f0       adrp x8, 0x274000
   0x00031824      01e942f9       ldr x1, [x8, 0x5d0]
   0x00031828      e00313aa       mov x0, x19
   0x0003182c      e26740f9       ldr x2, [var_c8h]
   0x00031830      4c940694       bl sym.imp.objc_msgSend
   0x00031834      e00313aa       mov x0, x19
   0x00031838      e10316aa       mov x1, x22
   0x0003183c      c7f1ff97       bl sym.func.0002df58
    ┌────< 0x00031840      9a0000b4       cbz x26, 0x31850
   0x00031844      e0031aaa       mov x0, x26
   0x00031848      e10313aa       mov x1, x19
   0x0003184c      84000094       bl sym.func.00031a5c
    └─└──> 0x00031850      e00313aa       mov x0, x19
   0x00031854      31940694       bl sym.imp.objc_release
   0x00031858      e00316aa       mov x0, x22
   0x0003185c      2f940694       bl sym.imp.objc_release
   0x00031860      f39740f9       ldr x19, [var_128h]
     └───< 0x00031864      b2ffff17       b 0x3172c
└       └─> 0x00031868      38940694       bl sym.imp.__stack_chk_fail

            ;-- func.0002d96c:
┌ 840: sym._HushApplyRoleToVisitorCell (int64_t arg1);
│ `- args(x0) vars(5:sp[0x10..0x50])
│           0x0002d96c      fc6fbaa9       stp x28, x27, [sp, -0x60]!
│           0x0002d970      fa6701a9       stp x26, x25, [var_10h]
│           0x0002d974      f85f02a9       stp x24, x23, [var_20h]
│           0x0002d978      f65703a9       stp x22, x21, [var_30h]
│           0x0002d97c      f44f04a9       stp x20, x19, [var_40h]
│           0x0002d980      fd7b05a9       stp x29, x30, [var_50h]
│           0x0002d984      fd430191       add x29, sp, 0x50
│           0x0002d988      f30300aa       mov x19, x0                 ; arg1
│           0x0002d98c      e9a30694       bl sym.imp.objc_retain
│           0x0002d990      1c1200f0       adrp x28, segment.__DATA    ; 0x270000
│           0x0002d994      809f43f9       ldr x0, [x28, 0x738]
│           0x0002d998      281200f0       adrp x8, 0x274000
│           0x0002d99c      18a142f9       ldr x24, [x8, 0x540]
│           0x0002d9a0      e10318aa       mov x1, x24
│           0x0002d9a4      efa30694       bl sym.imp.objc_msgSend
│           0x0002d9a8      e20300aa       mov x2, x0
│           0x0002d9ac      281200f0       adrp x8, 0x274000
│           0x0002d9b0      17a542f9       ldr x23, [x8, 0x548]
│           0x0002d9b4      e00313aa       mov x0, x19
│           0x0002d9b8      e10317aa       mov x1, x23
│           0x0002d9bc      e9a30694       bl sym.imp.objc_msgSend
│       ┌─< 0x0002d9c0      a0160034       cbz w0, 0x2dc94
│       │   0x0002d9c4      a11000b0       adrp x1, 0x242000
│       │   0x0002d9c8      21601e91       add x1, x1, 0x798
│       │   0x0002d9cc      e00313aa       mov x0, x19
│       │   0x0002d9d0      b5340094       bl sym._HushKeyValue
│       │   0x0002d9d4      fd031daa       mov x29, x29
│       │   0x0002d9d8      dfa30694       bl sym.imp.objc_retainAutoreleasedReturnValue
│       │   0x0002d9dc      f40300aa       mov x20, x0
│       │   0x0002d9e0      e00314aa       mov x0, x20
│       │   0x0002d9e4      7dfeff97       bl sym._HushUserRoleRaw
│       │   0x0002d9e8      fd031daa       mov x29, x29
│       │   0x0002d9ec      daa30694       bl sym.imp.objc_retainAutoreleasedReturnValue
│       │   0x0002d9f0      f60300aa       mov x22, x0
│       │   0x0002d9f4      4afdff97       bl sym._HushRoleDisplayText
│       │   0x0002d9f8      fd031daa       mov x29, x29
│       │   0x0002d9fc      d6a30694       bl sym.imp.objc_retainAutoreleasedReturnValue
│       │   0x0002da00      f50300aa       mov x21, x0
│       │   0x0002da04      e00316aa       mov x0, x22
│       │   0x0002da08      c4a30694       bl sym.imp.objc_release
│       │   0x0002da0c      281200f0       adrp x8, 0x274000
│       │   0x0002da10      01b542f9       ldr x1, [x8, 0x568]
│       │   0x0002da14      e00315aa       mov x0, x21
│       │   0x0002da18      d2a30694       bl sym.imp.objc_msgSend
│      ┌──< 0x0002da1c      401300b4       cbz x0, 0x2dc84
│      ││   0x0002da20      c11000b0       adrp x1, 0x246000
│      ││   0x0002da24      21603891       add x1, x1, 0xe18
│      ││   0x0002da28      e00313aa       mov x0, x19
│      ││   0x0002da2c      9e340094       bl sym._HushKeyValue
│      ││   0x0002da30      fd031daa       mov x29, x29
│      ││   0x0002da34      c8a30694       bl sym.imp.objc_retainAutoreleasedReturnValue
│      ││   0x0002da38      f60300aa       mov x22, x0
│      ││   0x0002da3c      081200f0       adrp x8, segment.__DATA     ; 0x270000
│      ││   0x0002da40      00a143f9       ldr x0, [x8, 0x740]
│      ││   0x0002da44      e10318aa       mov x1, x24
│      ││   0x0002da48      c6a30694       bl sym.imp.objc_msgSend
│      ││   0x0002da4c      e20300aa       mov x2, x0
│      ││   0x0002da50      e00316aa       mov x0, x22
│      ││   0x0002da54      e10317aa       mov x1, x23
│      ││   0x0002da58      c2a30694       bl sym.imp.objc_msgSend
│     ┌───< 0x0002da5c      c0070036       tbz w0, 0, 0x2db54
│     │││   0x0002da60      281200f0       adrp x8, 0x274000
│     │││   0x0002da64      01e942f9       ldr x1, [x8, 0x5d0]
│     │││   0x0002da68      e00316aa       mov x0, x22
│     │││   0x0002da6c      e20315aa       mov x2, x21
│     │││   0x0002da70      bca30694       bl sym.imp.objc_msgSend
│     │││   0x0002da74      281200f0       adrp x8, 0x274000
│     │││   0x0002da78      1bf142f9       ldr x27, [x8, 0x5e0]
│     │││   0x0002da7c      e00316aa       mov x0, x22
│     │││   0x0002da80      e1031baa       mov x1, x27
│     │││   0x0002da84      02008052       mov w2, 0
│     │││   0x0002da88      b6a30694       bl sym.imp.objc_msgSend
│     │││   0x0002da8c      281200f0       adrp x8, 0x274000
│     │││   0x0002da90      01f542f9       ldr x1, [x8, 0x5e8]
│     │││   0x0002da94      00106e1e       fmov d0, 1.00000000
│     │││   0x0002da98      e00316aa       mov x0, x22
│     │││   0x0002da9c      b1a30694       bl sym.imp.objc_msgSend
│     │││   0x0002daa0      281200f0       adrp x8, 0x274000
│     │││   0x0002daa4      01f942f9       ldr x1, [x8, 0x5f0]
│     │││   0x0002daa8      e00316aa       mov x0, x22
│     │││   0x0002daac      ada30694       bl sym.imp.objc_msgSend
│     │││   0x0002dab0      c11000b0       adrp x1, 0x246000
│     │││   0x0002dab4      21603991       add x1, x1, 0xe58
│     │││   0x0002dab8      e00313aa       mov x0, x19
│     │││   0x0002dabc      7a340094       bl sym._HushKeyValue
│     │││   0x0002dac0      fd031daa       mov x29, x29
│     │││   0x0002dac4      a4a30694       bl sym.imp.objc_retainAutoreleasedReturnValue
│     │││   0x0002dac8      f90300aa       mov x25, x0
│     │││   0x0002dacc      081200f0       adrp x8, segment.__DATA     ; 0x270000
│     │││   0x0002dad0      00a543f9       ldr x0, [x8, 0x748]
│     │││   0x0002dad4      e10318aa       mov x1, x24
│     │││   0x0002dad8      a2a30694       bl sym.imp.objc_msgSend
│     │││   0x0002dadc      e20300aa       mov x2, x0
│     │││   0x0002dae0      e00319aa       mov x0, x25
│     │││   0x0002dae4      e10317aa       mov x1, x23
│     │││   0x0002dae8      9ea30694       bl sym.imp.objc_msgSend
│    ┌────< 0x0002daec      c0000034       cbz w0, 0x2db04
│    ││││   0x0002daf0      281200f0       adrp x8, 0x274000
│    ││││   0x0002daf4      01fd42f9       ldr x1, [x8, 0x5f8]
│    ││││   0x0002daf8      0010631e       fmov d0, 6.00000000
│    ││││   0x0002dafc      e00319aa       mov x0, x25
│    ││││   0x0002db00      98a30694       bl sym.imp.objc_msgSend
│    └────> 0x0002db04      c11000b0       adrp x1, 0x246000
│     │││   0x0002db08      21e03991       add x1, x1, 0xe78
│     │││   0x0002db0c      e00313aa       mov x0, x19
│     │││   0x0002db10      65340094       bl sym._HushKeyValue
│     │││   0x0002db14      fd031daa       mov x29, x29
│     │││   0x0002db18      8fa30694       bl sym.imp.objc_retainAutoreleasedReturnValue
│     │││   0x0002db1c      fa0300aa       mov x26, x0
│     │││   0x0002db20      809f43f9       ldr x0, [x28, 0x738]
│     │││   0x0002db24      e10318aa       mov x1, x24
│     │││   0x0002db28      8ea30694       bl sym.imp.objc_msgSend
│     │││   0x0002db2c      e20300aa       mov x2, x0
│     │││   0x0002db30      e0031aaa       mov x0, x26
│     │││   0x0002db34      e10317aa       mov x1, x23
│     │││   0x0002db38      8aa30694       bl sym.imp.objc_msgSend
│    ┌────< 0x0002db3c      80090034       cbz w0, 0x2dc6c
│    ││││   0x0002db40      e0031aaa       mov x0, x26
│    ││││   0x0002db44      e1031baa       mov x1, x27
│    ││││   0x0002db48      02008052       mov w2, 0
│    ││││   0x0002db4c      85a30694       bl sym.imp.objc_msgSend
│   ┌─────< 0x0002db50      47000014       b 0x2dc6c
│   ││└───> 0x0002db54      c11000b0       adrp x1, 0x246000
│   ││ ││   0x0002db58      21e03891       add x1, x1, 0xe38
│   ││ ││   0x0002db5c      e00313aa       mov x0, x19
│   ││ ││   0x0002db60      51340094       bl sym._HushKeyValue
│   ││ ││   0x0002db64      fd031daa       mov x29, x29
│   ││ ││   0x0002db68      7ba30694       bl sym.imp.objc_retainAutoreleasedReturnValue
│   ││ ││   0x0002db6c      f90300aa       mov x25, x0
│   ││ ││   0x0002db70      809f43f9       ldr x0, [x28, 0x738]
│   ││ ││   0x0002db74      e10318aa       mov x1, x24
│   ││ ││   0x0002db78      7aa30694       bl sym.imp.objc_msgSend
│   ││ ││   0x0002db7c      e20300aa       mov x2, x0
│   ││ ││   0x0002db80      e00319aa       mov x0, x25
│   ││ ││   0x0002db84      e10317aa       mov x1, x23
│   ││ ││   0x0002db88      76a30694       bl sym.imp.objc_msgSend
│   ││ ││   0x0002db8c      1f000071       cmp w0, 0
│   ││ ││   0x0002db90      3a13939a       csel x26, x25, x19, ne
│   ││ ││   0x0002db94      e0031aaa       mov x0, x26
│   ││ ││   0x0002db98      66a30694       bl sym.imp.objc_retain
│   ││ ││   0x0002db9c      6b000094       bl sym.func.0002dd48
│   ││ ││   0x0002dba0      fd031daa       mov x29, x29
│   ││ ││   0x0002dba4      6ca30694       bl sym.imp.objc_retainAutoreleasedReturnValue
│   ││ ││   0x0002dba8      fb0300aa       mov x27, x0
│   ││┌───< 0x0002dbac      c00500b4       cbz x0, 0x2dc64
│   │││││   0x0002dbb0      281200f0       adrp x8, 0x274000
│   │││││   0x0002dbb4      01e942f9       ldr x1, [x8, 0x5d0]
│   │││││   0x0002dbb8      e0031baa       mov x0, x27
│   │││││   0x0002dbbc      e20315aa       mov x2, x21
│   │││││   0x0002dbc0      68a30694       bl sym.imp.objc_msgSend
│   │││││   0x0002dbc4      a11000b0       adrp x1, 0x242000
│   │││││   0x0002dbc8      21e01e91       add x1, x1, 0x7b8
│   │││││   0x0002dbcc      e00313aa       mov x0, x19
│   │││││   0x0002dbd0      35340094       bl sym._HushKeyValue
│   │││││   0x0002dbd4      fd031daa       mov x29, x29
│   │││││   0x0002dbd8      5fa30694       bl sym.imp.objc_retainAutoreleasedReturnValue
│   │││││   0x0002dbdc      fc0300aa       mov x28, x0
│   │││││   0x0002dbe0      081200f0       adrp x8, segment.__DATA     ; 0x270000
│   │││││   0x0002dbe4      00a143f9       ldr x0, [x8, 0x740]
│   │││││   0x0002dbe8      e10318aa       mov x1, x24
│   │││││   0x0002dbec      5da30694       bl sym.imp.objc_msgSend
│   │││││   0x0002dbf0      e20300aa       mov x2, x0
│   │││││   0x0002dbf4      e0031caa       mov x0, x28
│   │││││   0x0002dbf8      e10317aa       mov x1, x23
│   │││││   0x0002dbfc      59a30694       bl sym.imp.objc_msgSend
│   │││││   0x0002dc00      1f000071       cmp w0, 0
│   │││││   0x0002dc04      97139a9a       csel x23, x28, x26, ne
│   │││││   0x0002dc08      e00317aa       mov x0, x23
│   │││││   0x0002dc0c      49a30694       bl sym.imp.objc_retain
│   │││││   0x0002dc10      281200f0       adrp x8, 0x274000
│   │││││   0x0002dc14      01ed42f9       ldr x1, [x8, 0x5d8]
│   │││││   0x0002dc18      52a30694       bl sym.imp.objc_msgSend
│   │││││   0x0002dc1c      fd031daa       mov x29, x29
│   │││││   0x0002dc20      4da30694       bl sym.imp.objc_retainAutoreleasedReturnValue
│   │││││   0x0002dc24      f80300aa       mov x24, x0
│   │││││   0x0002dc28      3ca30694       bl sym.imp.objc_release
│   │││││   0x0002dc2c      1f031aeb       cmp x24, x26
│  ┌──────< 0x0002dc30      c0000054       b.eq 0x2dc48
│  ││││││   0x0002dc34      e0031aaa       mov x0, x26
│  ││││││   0x0002dc38      3ea30694       bl sym.imp.objc_retain
│  ││││││   0x0002dc3c      e00317aa       mov x0, x23
│  ││││││   0x0002dc40      36a30694       bl sym.imp.objc_release
│  ││││││   0x0002dc44      f7031aaa       mov x23, x26
│  └──────> 0x0002dc48      e0031baa       mov x0, x27
│   │││││   0x0002dc4c      e10317aa       mov x1, x23
│   │││││   0x0002dc50      c2000094       bl sym.func.0002df58
│   │││││   0x0002dc54      e00317aa       mov x0, x23
│   │││││   0x0002dc58      30a30694       bl sym.imp.objc_release
│   │││││   0x0002dc5c      e0031caa       mov x0, x28
│   │││││   0x0002dc60      2ea30694       bl sym.imp.objc_release
│   ││└───> 0x0002dc64      e0031baa       mov x0, x27
│   ││ ││   0x0002dc68      2ca30694       bl sym.imp.objc_release
│   ││ ││   ; CODE XREF from sym._HushApplyRoleToVisitorCell @ 0x2db50(x)
│   └└────> 0x0002dc6c      e0031aaa       mov x0, x26
│      ││   0x0002dc70      2aa30694       bl sym.imp.objc_release
│      ││   0x0002dc74      e00319aa       mov x0, x25
│      ││   0x0002dc78      28a30694       bl sym.imp.objc_release
│      ││   0x0002dc7c      e00316aa       mov x0, x22
│      ││   0x0002dc80      26a30694       bl sym.imp.objc_release
│      └──> 0x0002dc84      e00315aa       mov x0, x21
│       │   0x0002dc88      24a30694       bl sym.imp.objc_release
│       │   0x0002dc8c      e00314aa       mov x0, x20
│       │   0x0002dc90      22a30694       bl sym.imp.objc_release
│       └─> 0x0002dc94      e00313aa       mov x0, x19
│           0x0002dc98      fd7b45a9       ldp x29, x30, [var_50h]
│           0x0002dc9c      f44f44a9       ldp x20, x19, [var_40h]
│           0x0002dca0      f65743a9       ldp x22, x21, [var_30h]
│           0x0002dca4      f85f42a9       ldp x24, x23, [var_20h]
│           0x0002dca8      fa6741a9       ldp x26, x25, [var_10h]
│           0x0002dcac      fc6fc6a8       ldp x28, x27, [sp], 0x60
└       ┌─< 0x0002dcb0      1aa30614       b sym.imp.objc_release

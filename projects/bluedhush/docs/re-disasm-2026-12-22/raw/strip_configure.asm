            ;-- method.HushNAStripView.configureWithURLs::
            ;-- func.000e0924:
            0x000e0924      ffc307d1       sub sp, sp, 0x1f0
            0x000e0928      ef3b156d       stp d15, d14, [sp, 0x150]
            0x000e092c      ed33166d       stp d13, d12, [sp, 0x160]
            0x000e0930      eb2b176d       stp d11, d10, [sp, 0x170]
            0x000e0934      e923186d       stp d9, d8, [sp, 0x180]
            0x000e0938      fc6f19a9       stp x28, x27, [sp, 0x190]
            0x000e093c      fa671aa9       stp x26, x25, [sp, 0x1a0]
            0x000e0940      f85f1ba9       stp x24, x23, [sp, 0x1b0]
            0x000e0944      f6571ca9       stp x22, x21, [sp, 0x1c0]
            0x000e0948      f44f1da9       stp x20, x19, [sp, 0x1d0]
            0x000e094c      fd7b1ea9       stp x29, x30, [sp, 0x1e0]
            0x000e0950      fd830791       add x29, sp, 0x1e0
            0x000e0954      f90302aa       mov x25, x2
            0x000e0958      fa0300aa       mov x26, x0
            0x000e095c      e00302aa       mov x0, x2
            0x000e0960      f4d70394       bl sym.imp.objc_retain
            0x000e0964      880c00b0       adrp x8, 0x271000
            0x000e0968      00c941f9       ldr x0, [x8, 0x390]
            0x000e096c      c80c0090       adrp x8, 0x278000
            0x000e0970      01f543f9       ldr x1, [x8, 0x7e8]
            0x000e0974      fbd70394       bl sym.imp.objc_msgSend
            0x000e0978      e20300aa       mov x2, x0
            0x000e097c      c80c0090       adrp x8, 0x278000
            0x000e0980      01f943f9       ldr x1, [x8, 0x7f0]
            0x000e0984      e00319aa       mov x0, x25
            0x000e0988      f6d70394       bl sym.imp.objc_msgSend
            0x000e098c      c80a0090       adrp x8, reloc.objc_release ; 0x238000
            0x000e0990      089940f9       ldr x8, [x8, 0x130]
            0x000e0994      080140f9       ldr x8, [x8]
            0x000e0998      1f000071       cmp w0, 0
            0x000e099c      3513889a       csel x21, x25, x8, ne
            0x000e09a0      e00315aa       mov x0, x21
            0x000e09a4      e3d70394       bl sym.imp.objc_retain
            0x000e09a8      c80c0090       adrp x8, 0x278000
            0x000e09ac      16fd43f9       ldr x22, [x8, 0x7f8]
            0x000e09b0      e0031aaa       mov x0, x26
            0x000e09b4      e10316aa       mov x1, x22
            0x000e09b8      ead70394       bl sym.imp.objc_msgSend
            0x000e09bc      fd031daa       mov x29, x29
            0x000e09c0      e5d70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e09c4      f30300aa       mov x19, x0
            0x000e09c8      c80c0090       adrp x8, 0x278000
            0x000e09cc      140144f9       ldr x20, [x8, 0x800]
            0x000e09d0      e10314aa       mov x1, x20
            0x000e09d4      e3d70394       bl sym.imp.objc_msgSend
            0x000e09d8      f70300aa       mov x23, x0
            0x000e09dc      e00315aa       mov x0, x21
            0x000e09e0      f40f00f9       str x20, [sp, 0x18]
            0x000e09e4      e10314aa       mov x1, x20
            0x000e09e8      ded70394       bl sym.imp.objc_msgSend
            0x000e09ec      d40c0090       adrp x20, 0x278000
            0x000e09f0      ff0200eb       cmp x23, x0
        ┌─< 0x000e09f4      41060054       b.ne 0xe0abc
   0x000e09f8      e0031aaa       mov x0, x26
   0x000e09fc      e10316aa       mov x1, x22
   0x000e0a00      d8d70394       bl sym.imp.objc_msgSend
   0x000e0a04      fd031daa       mov x29, x29
   0x000e0a08      d3d70394       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000e0a0c      f60300aa       mov x22, x0
   0x000e0a10      c80c0090       adrp x8, 0x278000
   0x000e0a14      010544f9       ldr x1, [x8, 0x808]
   0x000e0a18      e20315aa       mov x2, x21
   0x000e0a1c      d1d70394       bl sym.imp.objc_msgSend
   0x000e0a20      f70300aa       mov x23, x0
   0x000e0a24      e00316aa       mov x0, x22
   0x000e0a28      bcd70394       bl sym.imp.objc_release
   0x000e0a2c      e00313aa       mov x0, x19
   0x000e0a30      bad70394       bl sym.imp.objc_release
   0x000e0a34      c80c0090       adrp x8, 0x278000
   0x000e0a38      010944f9       ldr x1, [x8, 0x810]
   0x000e0a3c      e0031aaa       mov x0, x26
   0x000e0a40      e20315aa       mov x2, x21
   0x000e0a44      c7d70394       bl sym.imp.objc_msgSend
   0x000e0a48      c80c0090       adrp x8, 0x278000
   0x000e0a4c      1b0d44f9       ldr x27, [x8, 0x818]
   0x000e0a50      97040034       cbz w23, 0xe0ae0
   0x000e0a54      e0031aaa       mov x0, x26
   0x000e0a58      e1031baa       mov x1, x27
   0x000e0a5c      c1d70394       bl sym.imp.objc_msgSend
   0x000e0a60      fd031daa       mov x29, x29
   0x000e0a64      bcd70394       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000e0a68      f30300aa       mov x19, x0
   0x000e0a6c      811244f9       ldr x1, [x20, 0x820]
   0x000e0a70      bcd70394       bl sym.imp.objc_msgSend
   0x000e0a74      fd031daa       mov x29, x29
   0x000e0a78      b7d70394       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000e0a7c      f60300aa       mov x22, x0
   0x000e0a80      f80f40f9       ldr x24, [sp, 0x18]
   0x000e0a84      e10318aa       mov x1, x24
   0x000e0a88      b6d70394       bl sym.imp.objc_msgSend
   0x000e0a8c      f70300aa       mov x23, x0
   0x000e0a90      e00315aa       mov x0, x21
   0x000e0a94      e10318aa       mov x1, x24
   0x000e0a98      b2d70394       bl sym.imp.objc_msgSend
   0x000e0a9c      f80300aa       mov x24, x0
   0x000e0aa0      e00316aa       mov x0, x22
   0x000e0aa4      9dd70394       bl sym.imp.objc_release
   0x000e0aa8      e00313aa       mov x0, x19
   0x000e0aac      9bd70394       bl sym.imp.objc_release
   0x000e0ab0      ff0218eb       cmp x23, x24
   0x000e0ab4      61010054       b.ne 0xe0ae0
   0x000e0ab8      c8010014       b 0xe11d8
        └─> 0x000e0abc      e00313aa       mov x0, x19
            0x000e0ac0      96d70394       bl sym.imp.objc_release
            0x000e0ac4      c80c0090       adrp x8, 0x278000
            0x000e0ac8      010944f9       ldr x1, [x8, 0x810]
            0x000e0acc      e0031aaa       mov x0, x26
            0x000e0ad0      e20315aa       mov x2, x21
            0x000e0ad4      a3d70394       bl sym.imp.objc_msgSend
            0x000e0ad8      c80c0090       adrp x8, 0x278000
            0x000e0adc      1b0d44f9       ldr x27, [x8, 0x818]
            0x000e0ae0      f90700f9       str x25, [sp, 8]
            0x000e0ae4      080d00b0       adrp x8, 0x281000
            0x000e0ae8      01ed45f9       ldr x1, [x8, 0xbd8]
            0x000e0aec      e0031aaa       mov x0, x26
            0x000e0af0      020080d2       mov x2, 0
            0x000e0af4      23008052       mov w3, 1
            0x000e0af8      bed70394       bl sym.imp.objc_setAssociatedObject
            0x000e0afc      e0031aaa       mov x0, x26
            0x000e0b00      e1031baa       mov x1, x27
            0x000e0b04      97d70394       bl sym.imp.objc_msgSend
            0x000e0b08      fd031daa       mov x29, x29
            0x000e0b0c      92d70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0b10      f30300aa       mov x19, x0
            0x000e0b14      811244f9       ldr x1, [x20, 0x820]
            0x000e0b18      92d70394       bl sym.imp.objc_msgSend
            0x000e0b1c      fd031daa       mov x29, x29
            0x000e0b20      8dd70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0b24      f60300aa       mov x22, x0
            0x000e0b28      c80c0090       adrp x8, 0x278000
            0x000e0b2c      021544f9       ldr x2, [x8, 0x828]
            0x000e0b30      1f2003d5       nop
            0x000e0b34      011944f9       ldr x1, [x8, 0x830]
            0x000e0b38      8ad70394       bl sym.imp.objc_msgSend
            0x000e0b3c      e00316aa       mov x0, x22
            0x000e0b40      76d70394       bl sym.imp.objc_release
            0x000e0b44      e00313aa       mov x0, x19
            0x000e0b48      74d70394       bl sym.imp.objc_release
            0x000e0b4c      e0031aaa       mov x0, x26
            0x000e0b50      e1031baa       mov x1, x27
            0x000e0b54      83d70394       bl sym.imp.objc_msgSend
            0x000e0b58      fd031daa       mov x29, x29
            0x000e0b5c      7ed70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0b60      f30300aa       mov x19, x0
            0x000e0b64      c80c0090       adrp x8, 0x278000
            0x000e0b68      011d44f9       ldr x1, [x8, 0x838]
            0x000e0b6c      22008052       mov w2, 1
            0x000e0b70      7cd70394       bl sym.imp.objc_msgSend
            0x000e0b74      e00313aa       mov x0, x19
            0x000e0b78      68d70394       bl sym.imp.objc_release
            0x000e0b7c      e0031aaa       mov x0, x26
            0x000e0b80      e1031baa       mov x1, x27
            0x000e0b84      77d70394       bl sym.imp.objc_msgSend
            0x000e0b88      fd031daa       mov x29, x29
            0x000e0b8c      72d70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0b90      f30300aa       mov x19, x0
            0x000e0b94      c80c0090       adrp x8, 0x278000
            0x000e0b98      012144f9       ldr x1, [x8, 0x840]
            0x000e0b9c      22008052       mov w2, 1
            0x000e0ba0      70d70394       bl sym.imp.objc_msgSend
            0x000e0ba4      e00313aa       mov x0, x19
            0x000e0ba8      5cd70394       bl sym.imp.objc_release
            0x000e0bac      e0031aaa       mov x0, x26
            0x000e0bb0      e1031baa       mov x1, x27
            0x000e0bb4      6bd70394       bl sym.imp.objc_msgSend
            0x000e0bb8      fd031daa       mov x29, x29
            0x000e0bbc      66d70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0bc0      f30300aa       mov x19, x0
            0x000e0bc4      c80c0090       adrp x8, 0x278000
            0x000e0bc8      01ed43f9       ldr x1, [x8, 0x7d8]
            0x000e0bcc      22008052       mov w2, 1
            0x000e0bd0      64d70394       bl sym.imp.objc_msgSend
            0x000e0bd4      e00313aa       mov x0, x19
            0x000e0bd8      50d70394       bl sym.imp.objc_release
            0x000e0bdc      e0031aaa       mov x0, x26
            0x000e0be0      e1031baa       mov x1, x27
            0x000e0be4      5fd70394       bl sym.imp.objc_msgSend
            0x000e0be8      fd031daa       mov x29, x29
            0x000e0bec      5ad70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0bf0      f30300aa       mov x19, x0
            0x000e0bf4      c80c0090       adrp x8, 0x278000
            0x000e0bf8      012544f9       ldr x1, [x8, 0x848]
            0x000e0bfc      02008052       mov w2, 0
            0x000e0c00      58d70394       bl sym.imp.objc_msgSend
            0x000e0c04      e00313aa       mov x0, x19
            0x000e0c08      44d70394       bl sym.imp.objc_release
            0x000e0c0c      e0031aaa       mov x0, x26
            0x000e0c10      e1031baa       mov x1, x27
            0x000e0c14      53d70394       bl sym.imp.objc_msgSend
            0x000e0c18      fd031daa       mov x29, x29
            0x000e0c1c      4ed70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0c20      f30300aa       mov x19, x0
            0x000e0c24      c80c0090       adrp x8, 0x278000
            0x000e0c28      01e943f9       ldr x1, [x8, 0x7d0]
            0x000e0c2c      02008052       mov w2, 0
            0x000e0c30      4cd70394       bl sym.imp.objc_msgSend
            0x000e0c34      e00313aa       mov x0, x19
            0x000e0c38      38d70394       bl sym.imp.objc_release
            0x000e0c3c      e0031aaa       mov x0, x26
            0x000e0c40      e1031baa       mov x1, x27
            0x000e0c44      47d70394       bl sym.imp.objc_msgSend
            0x000e0c48      fd031daa       mov x29, x29
            0x000e0c4c      42d70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0c50      f30300aa       mov x19, x0
            0x000e0c54      c80c0090       adrp x8, 0x278000
            0x000e0c58      012944f9       ldr x1, [x8, 0x850]
            0x000e0c5c      02008052       mov w2, 0
            0x000e0c60      40d70394       bl sym.imp.objc_msgSend
            0x000e0c64      e00313aa       mov x0, x19
            0x000e0c68      2cd70394       bl sym.imp.objc_release
            0x000e0c6c      940c00b0       adrp x20, 0x271000
            0x000e0c70      80c241f9       ldr x0, [x20, 0x380]
            0x000e0c74      c80c0090       adrp x8, 0x278000
            0x000e0c78      13d543f9       ldr x19, [x8, 0x7a8]
            0x000e0c7c      e10313aa       mov x1, x19
            0x000e0c80      38d70394       bl sym.imp.objc_msgSend
            0x000e0c84      fd031daa       mov x29, x29
            0x000e0c88      33d70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0c8c      f60300aa       mov x22, x0
            0x000e0c90      c80c0090       adrp x8, 0x278000
            0x000e0c94      17d943f9       ldr x23, [x8, 0x7b0]
            0x000e0c98      e0031aaa       mov x0, x26
            0x000e0c9c      e10317aa       mov x1, x23
            0x000e0ca0      e20316aa       mov x2, x22
            0x000e0ca4      2fd70394       bl sym.imp.objc_msgSend
            0x000e0ca8      e00316aa       mov x0, x22
            0x000e0cac      1bd70394       bl sym.imp.objc_release
            0x000e0cb0      80c241f9       ldr x0, [x20, 0x380]
            0x000e0cb4      e10313aa       mov x1, x19
            0x000e0cb8      2ad70394       bl sym.imp.objc_msgSend
            0x000e0cbc      fd031daa       mov x29, x29
            0x000e0cc0      25d70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0cc4      f30300aa       mov x19, x0
            0x000e0cc8      e0031aaa       mov x0, x26
            0x000e0ccc      fb4b00f9       str x27, [sp, 0x90]
            0x000e0cd0      e1031baa       mov x1, x27
            0x000e0cd4      23d70394       bl sym.imp.objc_msgSend
            0x000e0cd8      fd031daa       mov x29, x29
            0x000e0cdc      1ed70394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0ce0      f60300aa       mov x22, x0
            0x000e0ce4      f74700f9       str x23, [sp, 0x88]
            0x000e0ce8      e10317aa       mov x1, x23
            0x000e0cec      e20313aa       mov x2, x19
            0x000e0cf0      1cd70394       bl sym.imp.objc_msgSend
            0x000e0cf4      e00316aa       mov x0, x22
            0x000e0cf8      08d70394       bl sym.imp.objc_release
            0x000e0cfc      e00313aa       mov x0, x19
            0x000e0d00      06d70394       bl sym.imp.objc_release
            0x000e0d04      e00315aa       mov x0, x21
            0x000e0d08      f30f40f9       ldr x19, [sp, 0x18]
            0x000e0d0c      e10313aa       mov x1, x19
            0x000e0d10      14d70394       bl sym.imp.objc_msgSend
            0x000e0d14      f4031aaa       mov x20, x26
            0x000e0d18      fa0313aa       mov x26, x19
            0x000e0d1c      601d00b4       cbz x0, 0xe10c8
            0x000e0d20      190080d2       mov x25, 0
            0x000e0d24      c80c0090       adrp x8, 0x278000
            0x000e0d28      082d44f9       ldr x8, [x8, 0x858]
            0x000e0d2c      e84f00f9       str x8, [sp, 0x98]
            0x000e0d30      c80c0090       adrp x8, 0x278000
            0x000e0d34      1b3144f9       ldr x27, [x8, 0x860]
            0x000e0d38      1f2003d5       nop
            0x000e0d3c      09d143f9       ldr x9, [x8, 0x7a0]
            0x000e0d40      1f2003d5       nop
            0x000e0d44      083544f9       ldr x8, [x8, 0x868]
            0x000e0d48      e8a707a9       stp x8, x9, [sp, 0x78]
            0x000e0d4c      c80c0090       adrp x8, 0x278000
            0x000e0d50      09dd43f9       ldr x9, [x8, 0x7b8]
            0x000e0d54      1f2003d5       nop
            0x000e0d58      083944f9       ldr x8, [x8, 0x870]
            0x000e0d5c      e8a706a9       stp x8, x9, [sp, 0x68]
            0x000e0d60      c80c0090       adrp x8, 0x278000
            0x000e0d64      093d44f9       ldr x9, [x8, 0x878]
            0x000e0d68      1f2003d5       nop
            0x000e0d6c      084144f9       ldr x8, [x8, 0x880]
            0x000e0d70      e8a705a9       stp x8, x9, [sp, 0x58]
            0x000e0d74      c80c0090       adrp x8, 0x278000
            0x000e0d78      094544f9       ldr x9, [x8, 0x888]
            0x000e0d7c      1f2003d5       nop
            0x000e0d80      084944f9       ldr x8, [x8, 0x890]
            0x000e0d84      e8a704a9       stp x8, x9, [sp, 0x48]
            0x000e0d88      c80c0090       adrp x8, 0x278000
            0x000e0d8c      094d44f9       ldr x9, [x8, 0x898]
            0x000e0d90      1f2003d5       nop
            0x000e0d94      085144f9       ldr x8, [x8, 0x8a0]
            0x000e0d98      e8a703a9       stp x8, x9, [sp, 0x38]
            0x000e0d9c      c80c0090       adrp x8, 0x278000
            0x000e0da0      095544f9       ldr x9, [x8, 0x8a8]
            0x000e0da4      1f2003d5       nop
            0x000e0da8      08f143f9       ldr x8, [x8, 0x7e0]
            0x000e0dac      e8a702a9       stp x8, x9, [sp, 0x28]
            0x000e0db0      c80c0090       adrp x8, 0x278000
            0x000e0db4      c90c0090       adrp x9, 0x278000
            0x000e0db8      085944f9       ldr x8, [x8, 0x8b0]
            0x000e0dbc      e81300f9       str x8, [sp, 0x20]
            0x000e0dc0      285d44f9       ldr x8, [x9, 0x8b8]
            0x000e0dc4      e80b00f9       str x8, [sp, 0x10]
            0x000e0dc8      1f2003d5       nop
            0x000e0dcc      28407b5c       ldr d8, 0x1d75d0            ; [0x1d75d0:8]=0x3fbeb851eb851eb8
            0x000e0dd0      1f2003d5       nop
            0x000e0dd4      ab617b5c       ldr d11, 0x1d7a08           ; [0x1d7a08:8]=0x3fc1eb851eb851ec
            0x000e0dd8      1f2003d5       nop
            0x000e0ddc      a9447b5c       ldr d9, 0x1d7670            ; [0x1d7670:8]=0x3feccccccccccccd
            0x000e0de0      1f2003d5       nop
            0x000e0de4      ec527b5c       ldr d12, 0x1d7840           ; [0x1d7840:8]=0x41cdcd6500000000
            0x000e0de8      1f2003d5       nop
            0x000e0dec      ad3b7b5c       ldr d13, 0x1d7560           ; [0x1d7560:8]=0xc2000000
            0x000e0df0      e00315aa       mov x0, x21
            0x000e0df4      e14f40f9       ldr x1, [sp, 0x98]
            0x000e0df8      e20319aa       mov x2, x25
            0x000e0dfc      d9d60394       bl sym.imp.objc_msgSend
            0x000e0e00      fd031daa       mov x29, x29
            0x000e0e04      d4d60394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0e08      f80300aa       mov x24, x0
            0x000e0e0c      880c00b0       adrp x8, 0x271000
            0x000e0e10      00cd41f9       ldr x0, [x8, 0x398]
            0x000e0e14      e1031baa       mov x1, x27
            0x000e0e18      e20318aa       mov x2, x24
            0x000e0e1c      d1d60394       bl sym.imp.objc_msgSend
            0x000e0e20      fd031daa       mov x29, x29
            0x000e0e24      ccd60394       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x000e0e28      f70300aa       mov x23, x0
            0x000e0e2c      a01300b4       cbz x0, 0xe10a0
            0x000e0e30      2e03639e       ucvtf d14, x25
            0x000e0e34      c809e8d2       mov x8, 0x404e000000000000
            0x000e0e38      0001679e       fmov d0, x8
            0x000e0e3c      ca09601e       fmul d10, d14, d0
            0x000e0e40      880c00b0       adrp x8, 0x271000
            0x000e0e44      00d141f9       ldr x0, [x8, 0x3a0]
            0x000e0e48      f0d60394       bl sym.imp.objc_alloc
            0x000e0e4c      6809e8d2       mov x8, 0x404b000000000000
            0x000e0e50      0201679e       fmov d2, x8
            0x000e0e54      0190621e       fmov d1, 5.00000000
            0x000e0e58      e14340f9       ldr x1, [sp, 0x80]
            0x000e0e5c      4041601e       fmov d0, d10
            0x000e0e60      4340601e       fmov d3, d2
            0x000e0e64      bfd60394       bl sym.imp.objc_msgSend
            0x000e0e68      fc0300aa       mov x28, x0
            0x000e0e6c      e13f40f9       ldr x1, [sp, 0x78]
            0x000e0e70      42008052       mov w2, 2

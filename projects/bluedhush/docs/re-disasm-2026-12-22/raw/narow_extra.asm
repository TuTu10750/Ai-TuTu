            ;-- func.000e4778:
┌ 488: sym._HushNARowExtraHeight (int64_t arg1, int64_t arg2, int64_t arg3, int64_t arg_60h);
 `- args(x0, x1, x2, sp[0x60..0x60]) vars(5:sp[0x10..0x50])
           0x000e4778      ff8301d1       sub sp, sp, 0x60
           0x000e477c      e923016d       stp d9, d8, [var_10h]
           0x000e4780      f85f02a9       stp x24, x23, [var_20h]
           0x000e4784      f65703a9       stp x22, x21, [var_30h]
           0x000e4788      f44f04a9       stp x20, x19, [var_40h]
           0x000e478c      fd7b05a9       stp x29, x30, [var_50h]
           0x000e4790      fd430191       add x29, sp, 0x50
           0x000e4794      f50302aa       mov x21, x2                 ; arg3
           0x000e4798      f40301aa       mov x20, x1                 ; arg2
           0x000e479c      f30300aa       mov x19, x0                 ; arg1
           0x000e47a0      64c80394       bl sym.imp.objc_retain
           0x000e47a4      e00314aa       mov x0, x20
           0x000e47a8      62c80394       bl sym.imp.objc_retain
           0x000e47ac      e00315aa       mov x0, x21
           0x000e47b0      60c80394       bl sym.imp.objc_retain
           0x000e47b4      680c00b0       adrp x8, 0x271000
           0x000e47b8      00f941f9       ldr x0, [x8, 0x3f0]
           0x000e47bc      a80c0090       adrp x8, 0x278000
           0x000e47c0      018d45f9       ldr x1, [x8, 0xb18]
           0x000e47c4      67c80394       bl sym.imp.objc_msgSend
           0x000e47c8      fd031daa       mov x29, x29
           0x000e47cc      62c80394       bl sym.imp.objc_retainAutoreleasedReturnValue
           0x000e47d0      f60300aa       mov x22, x0
           0x000e47d4      a80a0090       adrp x8, reloc.objc_release ; 0x238000
           0x000e47d8      1f2003d5       nop
           0x000e47dc      02e947f9       ldr x2, [x8, 0xfd0]
           0x000e47e0      a80c0090       adrp x8, 0x278000
           0x000e47e4      019145f9       ldr x1, [x8, 0xb20]
           0x000e47e8      5ec80394       bl sym.imp.objc_msgSend
           0x000e47ec      f70300aa       mov x23, x0
           0x000e47f0      e00316aa       mov x0, x22
           0x000e47f4      49c80394       bl sym.imp.objc_release
           0x000e47f8      e803679e       fmov d8, xzr
       ┌─< 0x000e47fc      77090036       tbz w23, 0, 0xe4928
      ┌──< 0x000e4800      540900b4       cbz x20, 0xe4928
     ┌───< 0x000e4804      350900b4       cbz x21, 0xe4928
   0x000e4808      a80c0090       adrp x8, 0x278000
   0x000e480c      01a145f9       ldr x1, [x8, 0xb40]
   0x000e4810      e00315aa       mov x0, x21
   0x000e4814      53c80394       bl sym.imp.objc_msgSend
    ┌────< 0x000e4818      800800b5       cbnz x0, 0xe4928
   0x000e481c      e00314aa       mov x0, x20
   0x000e4820      44c80394       bl sym.imp.objc_retain
   0x000e4824      e80c00b0       adrp x8, 0x281000
   0x000e4828      011146f9       ldr x1, [x8, 0xc20]
   0x000e482c      74c80394       bl sym.imp.objc_getAssociatedObject
   0x000e4830      fd031daa       mov x29, x29
   0x000e4834      48c80394       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000e4838      f60300aa       mov x22, x0
   0x000e483c      e00314aa       mov x0, x20
   0x000e4840      36c80394       bl sym.imp.objc_release
   0x000e4844      a80c0090       adrp x8, 0x278000
   0x000e4848      010144f9       ldr x1, [x8, 0x800]
   0x000e484c      e00316aa       mov x0, x22
   0x000e4850      44c80394       bl sym.imp.objc_msgSend
   ┌─────< 0x000e4854      600600b4       cbz x0, 0xe4920
   0x000e4858      a80c0090       adrp x8, 0x278000
   0x000e485c      01a545f9       ldr x1, [x8, 0xb48]
   0x000e4860      e00316aa       mov x0, x22
   0x000e4864      e20315aa       mov x2, x21
   0x000e4868      3ec80394       bl sym.imp.objc_msgSend
   0x000e486c      fd031daa       mov x29, x29
   0x000e4870      39c80394       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000e4874      f70300aa       mov x23, x0
   0x000e4878      a80c0090       adrp x8, 0x278000
   0x000e487c      01a945f9       ldr x1, [x8, 0xb50]
   0x000e4880      38c80394       bl sym.imp.objc_msgSend
   0x000e4884      0840601e       fmov d8, d0
   0x000e4888      e00317aa       mov x0, x23
   0x000e488c      23c80394       bl sym.imp.objc_release
   0x000e4890      00106c1e       fmov d0, 0.50000000
   0x000e4894      0021601e       fcmp d8, d0
  ┌──────< 0x000e4898      4d040054       b.le 0xe4920
   0x000e489c      a80d0090       adrp x8, 0x298000
   0x000e48a0      096d41f9       ldr x9, [x8, 0x2d8]
   0x000e48a4      3f9d00f1       cmp x9, 0x27
 ┌───────< 0x000e48a8      cc030054       b.gt 0xe4920
   0x000e48ac      29050091       add x9, x9, 1
   0x000e48b0      096d01f9       str x9, [x8, 0x2d8]
   0x000e48b4      770c00b0       adrp x23, 0x271000
   0x000e48b8      e0da41f9       ldr x0, [x23, 0x3b0]
   0x000e48bc      a80c0090       adrp x8, 0x278000
   0x000e48c0      017d44f9       ldr x1, [x8, 0x8f8]
   0x000e48c4      82008052       mov w2, 4
   0x000e48c8      26c80394       bl sym.imp.objc_msgSend
   0x000e48cc      f7da41f9       ldr x23, [x23, 0x3b0]
 ────────< 0x000e48d0      e0010034       cbz w0, 0xe490c
   0x000e48d4      a80c0090       adrp x8, 0x278000
   0x000e48d8      01ad45f9       ldr x1, [x8, 0xb58]
   0x000e48dc      e00315aa       mov x0, x21
   0x000e48e0      20c80394       bl sym.imp.objc_msgSend
   0x000e48e4      a80c0090       adrp x8, 0x278000
   0x000e48e8      018144f9       ldr x1, [x8, 0x900]
   0x000e48ec      e80700fd       str d8, [sp, 8]
   0x000e48f0      e00300f9       str x0, [sp]
   0x000e48f4      830b00d0       adrp x3, 0x256000
   0x000e48f8      63e02f91       add x3, x3, 0xbf8
   0x000e48fc      e00317aa       mov x0, x23
   0x000e4900      82008052       mov w2, 4
   0x000e4904      17c80394       bl sym.imp.objc_msgSend
 ────────< 0x000e4908      06000014       b 0xe4920
 ────────> 0x000e490c      a80c0090       adrp x8, 0x278000
   0x000e4910      018544f9       ldr x1, [x8, 0x908]
   0x000e4914      e00317aa       mov x0, x23
   0x000e4918      82008052       mov w2, 4
   0x000e491c      11c80394       bl sym.imp.objc_msgSend
   ; CODE XREF from sym._HushNARowExtraHeight @ 0xe4908(x)
 └└└─────> 0x000e4920      e00316aa       mov x0, x22
   0x000e4924      fdc70394       bl sym.imp.objc_release
    └└└└─> 0x000e4928      e00315aa       mov x0, x21
           0x000e492c      fbc70394       bl sym.imp.objc_release
           0x000e4930      e00314aa       mov x0, x20
           0x000e4934      f9c70394       bl sym.imp.objc_release
           0x000e4938      e00313aa       mov x0, x19
           0x000e493c      f7c70394       bl sym.imp.objc_release
           0x000e4940      0041601e       fmov d0, d8
           0x000e4944      fd7b45a9       ldp x29, x30, [var_50h]
           0x000e4948      f44f44a9       ldp x20, x19, [var_40h]
           0x000e494c      f65743a9       ldp x22, x21, [var_30h]
           0x000e4950      f85f42a9       ldp x24, x23, [var_20h]
           0x000e4954      e923416d       ldp d9, d8, [var_10h]
           0x000e4958      ff830191       add sp, sp, 0x60
└           0x000e495c      c0035fd6       ret

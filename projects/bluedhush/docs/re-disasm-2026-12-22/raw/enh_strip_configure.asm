            0x00036004      e00314aa       mov x0, x20
            0x00036008      5c430294       bl sym.imp._Unwind_Resume
            ;-- method.HeIsAlbumStripView.configureWithURLs::
            ;-- func.0003600c:
            0x0003600c      7f2303d5       pacibsp
            0x00036010      ff0302d1       sub sp, sp, 0x80
            0x00036014      e923016d       stp d9, d8, [sp, 0x10]
            0x00036018      fc6f02a9       stp x28, x27, [sp, 0x20]
            0x0003601c      fa6703a9       stp x26, x25, [sp, 0x30]
            0x00036020      f85f04a9       stp x24, x23, [sp, 0x40]
            0x00036024      f65705a9       stp x22, x21, [sp, 0x50]
            0x00036028      f44f06a9       stp x20, x19, [sp, 0x60]
            0x0003602c      fd7b07a9       stp x29, x30, [sp, 0x70]
            0x00036030      fdc30191       add x29, sp, 0x70
            0x00036034      f50300aa       mov x21, x0
            0x00036038      e00302aa       mov x0, x2
            0x0003603c      83440294       bl sym.imp.objc_retain
            0x00036040      f30300aa       mov x19, x0
            0x00036044      c80900d0       adrp x8, 0x170000
            0x00036048      004143f9       ldr x0, [x8, 0x680]
            0x0003604c      67440294       bl sym.imp.objc_opt_class
            0x00036050      e10300aa       mov x1, x0
            0x00036054      e00313aa       mov x0, x19
            0x00036058      68440294       bl sym.imp.objc_opt_isKindOfClass
            0x0003605c      68090090       adrp x8, reloc.CLLocationCoordinate2DIsValid ; 0x162000
            0x00036060      084140f9       ldr x8, [x8, 0x80]
            0x00036064      1f000072       tst w0, 1
            0x00036068      6012889a       csel x0, x19, x8, ne
            0x0003606c      77440294       bl sym.imp.objc_retain
            0x00036070      f40300aa       mov x20, x0
            0x00036074      e00315aa       mov x0, x21
            0x00036078      624e0294       bl 0xc9a00
            0x0003607c      fd031daa       mov x29, x29
            0x00036080      7e440294       bl sym.imp.objc_retainAutoreleasedReturnValue
            0x00036084      f60300aa       mov x22, x0
            0x00036088      e00314aa       mov x0, x20
            0x0003608c      e20316aa       mov x2, x22
            0x00036090      ac560294       bl 0xcbb40
            0x00036094      f70300aa       mov x23, x0
            0x00036098      e00316aa       mov x0, x22
            0x0003609c      67440294       bl sym.imp.objc_release
        ┌─< 0x000360a0      f71a0037       tbnz w23, 0, 0x363fc
   0x000360a4      e00314aa       mov x0, x20
   0x000360a8      e64d0294       bl 0xc9840
   0x000360ac      f60300aa       mov x22, x0
   0x000360b0      e00315aa       mov x0, x21
   0x000360b4      e20316aa       mov x2, x22
   0x000360b8      aa660294       bl 0xcfb60
   0x000360bc      e00316aa       mov x0, x22
   0x000360c0      5e440294       bl sym.imp.objc_release
   0x000360c4      e00315aa       mov x0, x21
   0x000360c8      9e610294       bl 0xce740
   0x000360cc      fd031daa       mov x29, x29
   0x000360d0      6a440294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000360d4      f60300aa       mov x22, x0
   0x000360d8      fa750294       bl 0xd38c0
   0x000360dc      fd031daa       mov x29, x29
   0x000360e0      66440294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000360e4      f70300aa       mov x23, x0
   0x000360e8      c8090090       adrp x8, 0x16e000
   0x000360ec      02ed40f9       ldr x2, [x8, 0x1d8]
   0x000360f0      54590294       bl 0xcc640
   0x000360f4      e00317aa       mov x0, x23
   0x000360f8      50440294       bl sym.imp.objc_release
   0x000360fc      e00316aa       mov x0, x22
   0x00036100      4e440294       bl sym.imp.objc_release
   0x00036104      e00315aa       mov x0, x21
   0x00036108      8e610294       bl 0xce740
   0x0003610c      fd031daa       mov x29, x29
   0x00036110      5a440294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00036114      f60300aa       mov x22, x0
   0x00036118      22008052       mov w2, 1
   0x0003611c      496e0294       bl 0xd1a40
   0x00036120      e00316aa       mov x0, x22
   0x00036124      45440294       bl sym.imp.objc_release
   0x00036128      e00315aa       mov x0, x21
   0x0003612c      85610294       bl 0xce740
   0x00036130      fd031daa       mov x29, x29
   0x00036134      51440294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00036138      f60300aa       mov x22, x0
   0x0003613c      22008052       mov w2, 1
   0x00036140      b8640294       bl 0xcf420
   0x00036144      e00316aa       mov x0, x22
   0x00036148      3c440294       bl sym.imp.objc_release
   0x0003614c      e00315aa       mov x0, x21
   0x00036150      7c610294       bl 0xce740
   0x00036154      fd031daa       mov x29, x29
   0x00036158      48440294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003615c      f60300aa       mov x22, x0
   0x00036160      22008052       mov w2, 1
   0x00036164      47630294       bl 0xcee80
   0x00036168      e00316aa       mov x0, x22
   0x0003616c      33440294       bl sym.imp.objc_release
   0x00036170      e00315aa       mov x0, x21
   0x00036174      73610294       bl 0xce740
   0x00036178      fd031daa       mov x29, x29
   0x0003617c      3f440294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00036180      f60300aa       mov x22, x0
   0x00036184      02008052       mov w2, 0
   0x00036188      3e6f0294       bl 0xd1e80
   0x0003618c      e00316aa       mov x0, x22
   0x00036190      2a440294       bl sym.imp.objc_release
   0x00036194      e00315aa       mov x0, x21
   0x00036198      6a610294       bl 0xce740
   0x0003619c      fd031daa       mov x29, x29
   0x000361a0      36440294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000361a4      f60300aa       mov x22, x0
   0x000361a8      02008052       mov w2, 0
   0x000361ac      456f0294       bl 0xd1ec0
   0x000361b0      e00316aa       mov x0, x22
   0x000361b4      21440294       bl sym.imp.objc_release
   0x000361b8      68090090       adrp x8, reloc.CLLocationCoordinate2DIsValid ; 0x162000
   0x000361bc      087940f9       ldr x8, [x8, 0xf0]
   0x000361c0      0825406d       ldp d8, d9, [x8]
   0x000361c4      e00315aa       mov x0, x21
   0x000361c8      5e610294       bl 0xce740
   0x000361cc      fd031daa       mov x29, x29
   0x000361d0      2a440294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000361d4      f60300aa       mov x22, x0
   0x000361d8      f30700f9       str x19, [sp, 8]
   0x000361dc      001da84e       mov v0.16b, v8.16b
   0x000361e0      211da94e       mov v1.16b, v9.16b
   0x000361e4      e7650294       bl 0xcf980
   0x000361e8      e00316aa       mov x0, x22
   0x000361ec      13440294       bl sym.imp.objc_release
   0x000361f0      170080d2       mov x23, 0
   0x000361f4      a80900b0       adrp x8, 0x16b000
   0x000361f8      18d945f9       ldr x24, [x8, 0xbb0]
   0x000361fc      dc0900d0       adrp x28, 0x170000
   0x00036200      c809e8d2       mov x8, 0x404e000000000000
   0x00036204      0901679e       fmov d9, x8
   0x00036208      6809e8d2       mov x8, 0x404b000000000000
   0x0003620c      0801679e       fmov d8, x8
   0x00036210      d30900d0       adrp x19, 0x170000
   0x00036214      e00314aa       mov x0, x20
   0x00036218      9a4d0294       bl 0xc9880
   0x0003621c      ff0200eb       cmp x23, x0
   0x00036220      e20b0054       b.hs 0x3639c
   0x00036224      967343f9       ldr x22, [x28, 0x6e0]
   0x00036228      e00314aa       mov x0, x20
   0x0003622c      e20317aa       mov x2, x23
   0x00036230      245b0294       bl 0xccec0
   0x00036234      fd031daa       mov x29, x29
   0x00036238      10440294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003623c      f90300aa       mov x25, x0
   0x00036240      e00316aa       mov x0, x22
   0x00036244      e20319aa       mov x2, x25
   0x00036248      56450294       bl 0xc77a0
   0x0003624c      fd031daa       mov x29, x29
   0x00036250      0a440294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00036254      f60300aa       mov x22, x0
   0x00036258      e00319aa       mov x0, x25
   0x0003625c      f7430294       bl sym.imp.objc_release
   0x00036260      760900b4       cbz x22, 0x3638c
   0x00036264      c80900d0       adrp x8, 0x170000
   0x00036268      007543f9       ldr x0, [x8, 0x6e8]
   0x0003626c      93430294       bl sym.imp.objc_alloc
   0x00036270      e002639e       ucvtf d0, x23
   0x00036274      0008691e       fmul d0, d0, d9
   0x00036278      0190621e       fmov d1, 5.00000000
   0x0003627c      021da84e       mov v2.16b, v8.16b
   0x00036280      031da84e       mov v3.16b, v8.16b
   0x00036284      9f540294       bl 0xcb500
   0x00036288      f90300aa       mov x25, x0
   0x0003628c      42008052       mov w2, 2
   0x00036290      b4650294       bl 0xcf960
   0x00036294      e00319aa       mov x0, x25
   0x00036298      22008052       mov w2, 1
   0x0003629c      11650294       bl 0xcf6e0
   0x000362a0      e00319aa       mov x0, x25
   0x000362a4      6f570294       bl 0xcc060
   0x000362a8      fd031daa       mov x29, x29
   0x000362ac      f3430294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000362b0      fa0300aa       mov x26, x0
   0x000362b4      0010641e       fmov d0, 8.00000000
   0x000362b8      0a660294       bl 0xcfae0
   0x000362bc      e0031aaa       mov x0, x26
   0x000362c0      de430294       bl sym.imp.objc_release
   0x000362c4      e00319aa       mov x0, x25
   0x000362c8      22008052       mov w2, 1
   0x000362cc      a5710294       bl 0xd2960
   0x000362d0      e00319aa       mov x0, x25
   0x000362d4      e20317aa       mov x2, x23
   0x000362d8      22700294       bl 0xd2360
   0x000362dc      c80900d0       adrp x8, 0x170000
   0x000362e0      004d43f9       ldr x0, [x8, 0x698]
   0x000362e4      8f610294       bl 0xce920
   0x000362e8      fd031daa       mov x29, x29
   0x000362ec      e3430294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000362f0      fa0300aa       mov x26, x0
   0x000362f4      e00319aa       mov x0, x25
   0x000362f8      e2031aaa       mov x2, x26
   0x000362fc      b9630294       bl 0xcf1e0
   0x00036300      e0031aaa       mov x0, x26
   0x00036304      cd430294       bl sym.imp.objc_release
   0x00036308      600644f9       ldr x0, [x19, 0x808]
   0x0003630c      6b430294       bl sym.imp.objc_alloc
   0x00036310      e20315aa       mov x2, x21
   0x00036314      e30318aa       mov x3, x24
   0x00036318      1a550294       bl 0xcb780
   0x0003631c      fa0300aa       mov x26, x0
   0x00036320      e00319aa       mov x0, x25
   0x00036324      e2031aaa       mov x2, x26
   0x00036328      de450294       bl 0xc7aa0
   0x0003632c      e00315aa       mov x0, x21
   0x00036330      04610294       bl 0xce740
   0x00036334      fd031daa       mov x29, x29
   0x00036338      d0430294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x0003633c      fb0300aa       mov x27, x0
   0x00036340      e20319aa       mov x2, x25
   0x00036344      3f460294       bl 0xc7c40
   0x00036348      e0031baa       mov x0, x27
   0x0003634c      bb430294       bl sym.imp.objc_release
   0x00036350      e00314aa       mov x0, x20
   0x00036354      e20317aa       mov x2, x23
   0x00036358      da5a0294       bl 0xccec0
   0x0003635c      fd031daa       mov x29, x29
   0x00036360      c6430294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x00036364      fb0300aa       mov x27, x0
   0x00036368      e00319aa       mov x0, x25
   0x0003636c      e1031baa       mov x1, x27
   0x00036370      70000094       bl sym.func.00036530
   0x00036374      e0031baa       mov x0, x27
   0x00036378      b0430294       bl sym.imp.objc_release
   0x0003637c      e0031aaa       mov x0, x26
   0x00036380      ae430294       bl sym.imp.objc_release
   0x00036384      e00319aa       mov x0, x25
   0x00036388      ac430294       bl sym.imp.objc_release
   0x0003638c      e00316aa       mov x0, x22
   0x00036390      aa430294       bl sym.imp.objc_release
   0x00036394      f7060091       add x23, x23, 1
   0x00036398      9fffff17       b 0x36214
   0x0003639c      e00314aa       mov x0, x20
   0x000363a0      f30740f9       ldr x19, [sp, 8]
   0x000363a4      374d0294       bl 0xc9880
   0x000363a8      f70300aa       mov x23, x0
   0x000363ac      e00314aa       mov x0, x20
   0x000363b0      344d0294       bl 0xc9880
   0x000363b4      f80300aa       mov x24, x0
   0x000363b8      e00315aa       mov x0, x21
   0x000363bc      e1600294       bl 0xce740
   0x000363c0      fd031daa       mov x29, x29
   0x000363c4      ad430294       bl sym.imp.objc_retainAutoreleasedReturnValue
   0x000363c8      f60300aa       mov x22, x0
   0x000363cc      1f0300f1       cmp x24, 0
   0x000363d0      080ae8d2       mov x8, 0x4050000000000000
   0x000363d4      0001679e       fmov d0, x8
   0x000363d8      01e4006f       movi v1.2d, 0000000000000000
   0x000363dc      210c601e       fcsel d1, d1, d0, eq
   0x000363e0      e002639e       ucvtf d0, x23
   0x000363e4      c809e8d2       mov x8, 0x404e000000000000
   0x000363e8      0201679e       fmov d2, x8
   0x000363ec      0008621e       fmul d0, d0, d2
   0x000363f0      74650294       bl 0xcf9c0
   0x000363f4      e00316aa       mov x0, x22
   0x000363f8      90430294       bl sym.imp.objc_release
        └─> 0x000363fc      e00314aa       mov x0, x20
            0x00036400      204d0294       bl 0xc9880
            0x00036404      1f0000f1       cmp x0, 0
            0x00036408      e2179f1a       cset w2, eq
            0x0003640c      e00315aa       mov x0, x21
            0x00036410      94670294       bl 0xd0260

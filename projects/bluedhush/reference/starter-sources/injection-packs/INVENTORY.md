# injection-packs — 注入包 dylib 清单（只记清单，二进制不在仓库）

两份注入包 zip（Blued.zip 2025-05-27、Blued-460860a1.zip 2025-06-10/18）里各 4 个 dylib，共 8 个。
二进制本身绝不进仓库，这里只记文件名、大小、SHA-256 前 12 位，供以后核对。

## Blued.zip — Blued_净化/

| 文件 | 大小 | SHA-256 前 12 位 |
|---|---|---|
| 012插件.dylib | 140,563 | e6c34656f27a |
| BluedClean.dylib | 110,755 | 06d249d8a245 |
| bluedset.dylib | 112,259 | ec82ce364623 |
| 去除截图限制.dylib | 89,395 | 3930c030c1c6 |

## Blued-460860a1.zip — Blued注入包/

| 文件 | 大小 | SHA-256 前 12 位 |
|---|---|---|
| 解锁闪照.dylib | 140,567 | 59487b72af8f |
| 左滑返回.dylib | 110,515 | e423cad4c395 |
| 解锁隐私相册.dylib | 112,259 | d08924682f00 |
| 去除截图限制.dylib | 89,478 | f7f088a8d4b6 |

## 备注

- bluedset.dylib（Blued.zip）与解锁隐私相册.dylib（460860a1）大小相同（112,259 B）但 SHA 不同，不是同一份；单独存的 bluedset.dylib（SHA d0892468…）与解锁隐私相册是同一份。
- u0x01 的 bluedhook.dylib（78a896c0…）也不在仓库，见 starter-sources/u0x01-bluedhook/（源码已收，dylib 已排除）。

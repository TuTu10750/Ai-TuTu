# host-glass-inventory

Blued 7.50.3（`com.danlan.xiaolan`）宿主主界面液态玻璃化只读清点。

## 范围

- 只读：解包 IPA、解析 Mach-O ObjC 元数据、arm64 反汇编、nib 类名扫描
- 未做：改包、注入、编译、签名、真机/模拟器运行
- 不包含：IPA、可执行文件、dylib、插件源码、激活码/密钥

## 方法

1. `unzip` 取 `Payload/Blued.app/Blued`（161,699,808 字节）
2. 自写 Mach-O 解析器读 `__objc_classlist` / `__objc_data` / `__objc_selrefs` / `__objc_classrefs` / `__objc_stubs` / `LC_DYLD_INFO_ONLY` bind
3. capstone 反汇编每个方法，解析 `adrp+ldr` 选择器槽、`bl` 选择器 stub、类引用 bind
4. 输出类清单、选择器命中、方法级调用链
5. 按面（底栏/导航/身边/聊天/我的/弹窗/悬浮）归档结论

## 文件

| 文件 | 内容 |
|---|---|
| `HOST-GLASS-INVENTORY.md` | 主报告：总表 + 逐面证据 + 难度 + 未闭合项 |
| `class-inventory.csv` | 39 个关键类清单（surface/role/super/方法数/关键 ivar/证据） |
| `class-family-inventory.txt` | 386 个相关类族的 super 与方法数 |
| `selectors-glass-blur.txt` | glass/blur/effect/background 选择器摘录 |
| `evidence/01-tabbar.txt` … `08-lynx-glass.txt` | 逐方法调用链原始证据 |

## 结论速览

- 主界面 0 处使用 `UIGlassEffect`；唯一使用点是 Lynx 的 `LynxUIBlurView`
- 七个面都能垫玻璃；底栏/导航/弹窗/悬浮低成本，身边/聊天/我的中高成本
- 主要障碍不是“能不能加”，而是“卡片/表/cell 不透明，玻璃会被盖住”

## 限制

- `super` 为 `?` 表示父类不在本镜像（UIKit/系统类）

- 主题色具体值未取（需要运行时/主题表）
- 全量 14,839 类的玻璃交叉引用未逐一扫（已扫 2,001 个 UI 相关类 / 44,169 个方法）
- 无真机渲染验证

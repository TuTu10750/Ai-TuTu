# EXP196 (076ALBUMCITY196) 探针
- 195真机: v195 proactive vc=1 win=1 但 v194 album-api 零日志; album strip/cellH 也零日志 -> 装饰链没走到(或 uid=0)。
- 196: 只加两行诊断日志(不改逻辑): v196 cell uid/userCls/albumOn、v196 decorate uid/cellH。用于确认 setUser->decorate 是否到达、uid 是否为0。

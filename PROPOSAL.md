# MoonNav · 项目申报书

1. **项目名称与负责人** — MoonNav，GitHub 账号 `1483910393`，Apache-2.0。
2. **项目简介与现有基础** — 纯 MoonBit 导航网格库。初验已能从一份带洞的 2D JSON 地图生成凸多边形网格、查询通道、拉直路径并输出 SVG。
3. **方向与适用场景** — 游戏与空间计算基础库。
   - 游戏角色绕障。将关卡的边界与障碍烘焙成导航网格，把路径点交给角色移动或群集避障模块。
   - 联机游戏移动校验。服务端使用同一份可通行网格与区域过滤规则，检查起终点及可达通道。
   - 多层室内导览。规划支持由坡道和楼梯连接的 2.5D 楼层，门禁变化后对受影响区域重新规划。
4. **计划交付** — 2D 带洞构网、BVTree、面积权重与 Flag 过滤、通道 A* 与 Funnel、OBJ/JSON 读取、SVG 调试图。后续交付 3D 体素烘焙、Polyanya 精确任意角搜索和局部重烘焙。
5. **原创性** — 基于公开算法原理独立实现。示例与测试几何由项目自行编写。
6. **参考来源与许可证** — [RecastNavigation](https://github.com/recastnavigation/recastnavigation) 使用 zlib 许可证，参考通道与门边设计。[Funnel 算法说明](https://digestingduck.blogspot.com/2010/03/simple-stupid-funnel-algorithm.html)用于路径拉直。[Polyanya 论文](https://doi.org/10.24963/ijcai.2017/70)为后续精确路径基线。出处见 NOTICE。
7. **GitHub 仓库** — [1483910393/moonnav](https://github.com/1483910393/moonnav)，公开 `main` 保存初验各项独立提交。
8. **技术路线、测试与文档** — 用约束耳切生成三角网，按凸性合并，再以 BVTree 定位、A* 选通道、Funnel 生成可直接跟随的路径。以带洞三角剖分面积、共边邻接、断连错误和路径全段可走性作为回归测试。Linux、macOS、Windows 按四后端运行 CI，README 提供复现命令和可执行 API 示例。

如报名渠道按 OSC 2026 主赛章程另收 GitLink 同步仓库链接，由申报人补充。

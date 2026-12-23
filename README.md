# chain-together-more-people

《链在一起 / Chained Together》多人联机人数上限 Mod，基于 **UE4SS v4.0.0 + Lua**。

默认把主机建房人数上限从 **4 人** 提升到 **8 人**（可配置，见下文）。

> ⚠️ 这是学习 GitHub 协作开发 Mod 的项目。核心机制（改 `CustomGI_C.MaxPlayers`）已在运行时验证，但 **5 人以上的真实联机连接与链条同步尚未实测**，请先在私人房间测试。

---

## 原理

通过 UE4SS 的运行时反射，确认游戏里控制人数上限的是游戏实例 `CustomGI_C` 上的属性 `MaxPlayers`（默认值 4）。本 Mod 会：

1. 把 `CustomGI_C.MaxPlayers` 设为目标值。
2. 把引擎 `GameSession.MaxPlayers`（若存在）也设为目标值。
3. 尽力给建房间界面的玩家数下拉框（`W_ComboBox_NumPlayerSelect`）补上 `5 ~ MaxPlayers` 的选项。
4. 每 2 秒重新应用一次，避免游戏在切场景 / 建房时把值重置回 4。

详细的逆向分析过程见 [docs/RESEARCH.md](docs/RESEARCH.md)。

---

## 环境要求

- Windows
- Steam 版《Chained Together》
- [UE4SS v4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases) 已注入本游戏

本仓库**只包含 Mod 本体**，不包含 UE4SS 本体，也不包含游戏文件。

---

## 安装

1. 确认 UE4SS 已安装到游戏的 `Binaries\Win64` 目录（即该目录下存在 `dwmapi.dll` 和 `ue4ss\UE4SS.dll`）。
2. 把本仓库的 `MorePlayers` 文件夹复制到：
   ```
   ChainedTogether\ChainedTogether\Binaries\Win64\ue4ss\Mods\MorePlayers
   ```
3. 编辑 `ue4ss\Mods\mods.txt`，确保其中有（没有就加一行，不要删掉其它行）：
   ```
   MorePlayers : 1
   ```
4. 启动游戏。

---

## 配置

编辑 `MorePlayers\Scripts\main.lua` 顶部的 `CONFIG`：

```lua
local CONFIG = {
    MaxPlayers = 8,          -- 想要的人数上限（推荐 5~16）
    PollIntervalMs = 2000,   -- 重新应用间隔（毫秒）
    ExtendUiOptions = true,  -- 是否尝试给下拉框补 5~MaxPlayers 的选项
}
```

---

## 验证方法

启动游戏后，打开 UE4SS 日志（游戏目录 `ue4ss\UE4SS.log`），应能看到类似：

```
[MorePlayers] 已加载 v0.1.0（目标人数上限 = 8）
[MorePlayers] CustomGI_C.MaxPlayers: 4 -> 8
```

如果出现 `CustomGI_C.MaxPlayers: 4 -> 8`，说明上限已经改成功。

---

## 已知问题 / 待办

- [ ] **5 人以上真实联机未实测**：需要至少 6 名玩家验证加入、角色生成、状态同步是否正常。
- [ ] **链条修复**：游戏默认的链条建立逻辑可能只处理到 4 人，5 人以上时相邻玩家的链条连接可能需要额外补修（游戏角色类 `BP_Character_C` 上已定位到 `Rep Attached Characters` / `ConnectedChains` 数组和 `AddAttachedCharacter` / `AddConnectedChain` / `SpawnChainsServer` 等函数，待实现）。
- [ ] **下拉框选项扩展**：`W_ComboBox_C.AddOneOption` 是否可用因游戏版本而异；若补选项失败，上限本身仍然生效，但 UI 仍显示 1~4。
- [ ] **游戏更新兼容性**：游戏更新后，类名/属性名若变化，需重新确认（本 Mod 用名称反射而非硬编码偏移，已尽量降低该风险）。

---

## 目录结构

```
chain-together-more-people/
├── MorePlayers/
│   └── Scripts/
│       └── main.lua        # Mod 主脚本
├── docs/
│   └── RESEARCH.md          # 逆向分析记录
└── README.md
```

---

## 致谢与许可

- 逆向方向参考了 [UnchainedTogether](https://github.com/xiaoxiao921/UnchainedTogether)（GPL-3.0）与 [Chained-Together-more-players-mod](https://github.com/Madoa5561/Chained-Together-more-players-mod) 的公开思路，但本 Mod 为独立编写的 UE4SS Lua 实现，不包含上述项目的代码。
- 本仓库代码以 [MIT](LICENSE) 许可发布（若后续加入 GPL 衍生代码，会相应调整并注明）。

> 本 Mod 仅供学习与私人联机使用，请遵守游戏的相关条款，勿用于破坏他人游戏体验。

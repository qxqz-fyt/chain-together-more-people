# 逆向分析记录：Chained Together 人数上限

> 本文记录如何定位游戏里的人数上限，以及为什么采用当前实现方式。所有结论都来自对**当前安装的游戏版本**做 UE4SS 运行时反射，而不是猜类名。

## 环境

- 游戏：《Chained Together》，Steam AppID `2567870`
- 引擎：Unreal Engine 5.3（Shipping）
- 游戏可执行文件：`ChainedTogether\Binaries\Win64\ChainedTogether-Win64-Shipping.exe`
- 当前安装版本 SHA-256：`AEA3E3E3ECF9FE0BDD30499B2FBC4734328CA8964AB4F209CB9293152F57F745`
- 注入器：UE4SS v4.0.0（Git SHA `30afe5ff`）

## 定位方法

用一段临时的 UE4SS Lua 探针，在游戏内遍历所有 UObject，找出：

1. 类名里含 `session` / `lobby` / `player` / `host` / `chain` 等关键词的 UClass。
2. 这些类的实时实例，并 dump 它们的反射属性（属性名 + 类型 + 偏移）和函数名。

探针结果（完整 dump 见当时运行的 `ue4ss\UE4SS.log`）给出了关键对象：

## 关键对象

### 1. 游戏实例：`CustomGI_C`（人数上限所在）

```
CustomGI_C /Engine/Transient.GameEngine_2147482615:CustomGI_C_2147482572
  VALUE MaxPlayers = 4        <-- 这就是人数上限
  VALUE OpenedChain = true    <-- 链条是否闭环
```

**结论**：把 `CustomGI_C.MaxPlayers` 从 4 改大，就是突破人数上限的核心操作。

### 2. 玩家数下拉框：`W_ComboBox_NumPlayerSelect`

建房间界面（`W_CreateSession`）里的玩家数下拉框，完整路径：

```
W_ComboBox_C /V_SteamSessions/Widgets/W_CreateSession.W_CreateSession_C:WidgetTree.W_ComboBox_NumPlayerSelect
```

它默认只有 `1 Player` ~ `4 Players` 的选项。参考实现里通过给 `W_ComboBox_C` 增加选项（`AddOneOption`）来让 UI 支持 5~16 人。

### 3. 游戏状态：`GS_Game_C`

```
GS_Game_C /Game/Levels/L_Game02.L_Game02:PersistentLevel.GS_Game_C_2147481979
```

参考实现用它来做 5 人以上的链条补修（读取 `PawnsArray`，对相邻玩家调用连接函数）。

### 4. 角色：`BP_Character_C`（链条数据）

`BP_Character_C` 上有关链条的关键属性和函数：

- 属性：
  - `Rep Attached Characters`（ArrayProperty，复制用）
  - `InitialAttachedCharacters`（ArrayProperty）
  - `ConnectedChains`（ArrayProperty）
- 函数（部分）：
  - `AddAttachedCharacter`
  - `AddConnectedChain`
  - `SpawnChainsServer`
  - `Spawn Chains`
  - `AddChainSocket`
  - `AddChainPhysic`
  - `Add Character Constraint`
  - `SetChainComp`

参考实现（C++）在 5 人以上时，会对 `PawnsArray` 里相邻的 `BP_Character_C` 调用 `AddAttachedCharacter`（双向）+ `Add_Chain`，并检查 `ChainAlreadyExist?`，从而补上游戏默认只处理到 4 人的链条。

## 为什么用 Lua + 反射，而不是 C++ 硬编码偏移

参考的 C++ 实现里，读取下拉框用了硬编码内存偏移（如 `widget + 0x350`、`widget + 0x3B0`）。这类偏移在游戏更新后大概率失效（参考项目自己也注明了这一点）。

UE4SS 的 Lua 运行时反射按**属性名**读写（`obj.MaxPlayers = 8`），不依赖硬编码偏移，因此对游戏小版本更新更鲁棒。代价是：某些 C++ 内存级操作（如直接改 widget 内部字段）在 Lua 里没有直接对应，需要用反射能拿到的属性/函数来实现。

## 当前实现的取舍

- ✅ 已验证：`CustomGI_C.MaxPlayers` 确实是人数上限，改成 8 会在日志里看到 `4 -> 8`。
- ✅ 已实现：同步 `GameSession.MaxPlayers`；尽力扩展下拉框选项；周期性重设。
- ⏳ 未验证：5 人以上真实联机、链条补修、下拉框选项扩展是否在当前游戏版本生效。
- ⏳ 待做：`BP_Character_C` 的链条补修（5 人以上需要）。

## 下一步

1. 找 6+ 名玩家，在私人房间验证「改成 8 后能否真的加入第 5、6 名玩家」。
2. 若 5 人以上加入后链条断开，则实现 `BP_Character_C` 链条补修。
3. 若游戏更新导致 `CustomGI_C` / `MaxPlayers` 属性名变化，用同一探针重新定位。

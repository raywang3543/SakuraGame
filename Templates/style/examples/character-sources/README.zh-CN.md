# 角色动画资源包

[English](README.md)

这组已绑定骨骼的角色可离线用于游戏制作。运行 `node scripts/game-glb-inspect.mjs templates/game-kits/characters/Mage.glb` 查看模型。三角形数量按网格定义汇总，不代表每帧实际渲染量。时长取自内嵌动画的时间访问器，单位为秒。时长为零的片段表示静态姿势。

## 法师（Mage）

12 个网格、1 个蒙皮、41 根独立骨骼、5683 个三角形、12 段动画。

| 动画片段 | 时长（秒） |
|---|---:|
| 1H_Melee_Attack_Chop | 1.066667 |
| 1H_Ranged_Shoot | 1.066667 |
| Block | 1.066667 |
| Cheer | 1.666667 |
| Death_A | 0.8 |
| Dodge_Forward | 0.4 |
| Hit_A | 0.666667 |
| Idle | 1.066667 |
| Jump_Full_Short | 1.166667 |
| Running_A | 0.8 |
| Spellcast_Shoot | 0.933333 |
| Walking_A | 1.066667 |

## 骑士（Knight）

15 个网格、1 个蒙皮、41 根独立骨骼、6952 个三角形、12 段动画。

| 动画片段 | 时长（秒） |
|---|---:|
| 1H_Melee_Attack_Chop | 1.066667 |
| 1H_Ranged_Shoot | 1.066667 |
| Block | 1.066667 |
| Cheer | 1.666667 |
| Death_A | 0.8 |
| Dodge_Forward | 0.4 |
| Hit_A | 0.666667 |
| Idle | 1.066667 |
| Jump_Full_Short | 1.166667 |
| Running_A | 0.8 |
| Spellcast_Shoot | 0.933333 |
| Walking_A | 1.066667 |

## 致谢

KayKit Adventurers 1.0 由 Kay Lousberg（KayKit Game Assets）制作，采用 CC0。Mage.glb 和 Knight.glb 均从原始文件中选取 12 段常用动画（Idle、Walking_A、Running_A、Jump_Full_Short、Dodge_Forward、Spellcast_Shoot、1H_Melee_Attack_Chop、1H_Ranged_Shoot、Block、Hit_A、Death_A、Cheer），使每个文件小于 1 MiB。网格、蒙皮和骨骼保持原样。包含全部 76 段动画的资源包可从 KayKit 获取。详见 [LICENSE-KayKit.txt](LICENSE-KayKit.txt)。CC0 无需署名，此处保留作者信息便于追溯来源。

# GameSteam 桌面验证程序

按[构建说明](../README.zh-CN.md)在 Windows 或 macOS 打包。先启动 Steam 并登录，再运行程序。

1. 核对实际 AppID 等于 480，用户显示在线，统计接口可用。
2. 点击「查询成就」。默认读取 Spacewar 的 ACH_WIN_ONE_GAME。已解锁和未解锁都代表读取成功。换成不存在的名称会显示读取失败。
3. 点击「重新检测」刷新，或「复制报告」取得不含 SteamID 的 JSON。
4. 退出后再测试其他 AppID 480 程序。测试器不会调用成就解锁或重置。

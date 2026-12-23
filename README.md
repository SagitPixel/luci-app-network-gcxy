# network-gcxy v2.0

适用于 OpenWrt 的新疆工程学院宿舍校园网自动认证插件。通过 procd 后台检测连接，断网时重连 WAN 并尝试认证。

## 功能

- 原生 JavaScript LuCI 页面，保留“网络 → 校园网认证”入口。
- 手机号配置、启用开关、服务运行状态和实时日志。
- 强制认证、立即检测网络、重连 WAN、清理日志。
- 自动获取 WAN IPv4 和 MAC 地址，支持 DSA 等接口命名。
- UCI 配置变更后自动重载服务，后台和手动操作互斥。
- 同一套源码支持 IPK 和 APK。

## 安装

从 [GitHub Releases](https://github.com/SagitPixel/luci-app-network-gcxy/releases) 下载与你的固件系列对应的软件包。包内没有架构相关二进制程序，构建产物为 `all`（IPK）或 `noarch`（APK），依赖由路由器的软件源提供。

| OpenWrt | 格式 | 安装命令 |
| --- | --- | --- |
| 24.10 | IPK | `opkg update && opkg install /tmp/network-gcxy*.ipk` |
| 25.12 | APK | `apk update && apk add --allow-untrusted /tmp/network-gcxy*.apk` |

将下载的文件上传到路由器的 `/tmp` 目录后执行对应命令。APK 是 GitHub Actions 构建的未签名本地软件包，`--allow-untrusted` 仅用于该已确认来源的软件包。发布附件包含 SHA256SUMS。

从 v1.x 升级时仍使用 `network-gcxy` 包名和 `/etc/config/network-gcxy` 配置，原手机号与启用状态可保留。升级后如未立即出现菜单，请刷新 LuCI 页面。

## 使用

进入“网络 → 校园网认证”，填写中国移动校园卡 11 位手机号，勾选启用并保存应用。系统会自动拼接为 g+手机号格式。

查看日志和服务：

```sh
/etc/init.d/network-gcxy status
tail -f /var/log/network_gcxy.log
ubus call luci.network-gcxy status
```

手动操作：

```sh
/usr/bin/network-gcxy.sh force
/usr/bin/network-gcxy.sh test
/usr/bin/network-gcxy.sh reconnect
/usr/bin/network-gcxy.sh clear
```

监控默认检测百度 HTTP 200，认证使用原校园网接口。需要在可访问该校园网认证服务器且逻辑 WAN 接口名为 `wan` 的环境下使用。

## 源码编译

使用与你的固件系列对应的 OpenWrt SDK。

```sh
echo 'src-git gcxy https://github.com/SagitPixel/luci-app-network-gcxy.git' >> feeds.conf.default
./scripts/feeds update gcxy
./scripts/feeds install -a -p gcxy
make menuconfig
make package/network-gcxy/compile V=s
```

在菜单 Network 中选择 network-gcxy（`M` 编译软件包）。可在 `bin/packages` 下找到对应格式的产物。

## 自动构建和发布

GitHub Actions 在 PR、main 分支更新及手动触发时分别使用 24.10 和 25.12 的 OpenWrt SDK 编译，上传 IPK/APK 构建产物。推送与 Makefile 中 PKG_VERSION 对应的版本标签（如 `v2.0`）后，两个构建都成功才自动创建 GitHub Release 并上传软件包和 SHA256SUMS。

## 致谢

- 核心认证逻辑参考 [xiananrain/gcxy](https://github.com/xiananrain/gcxy)。
- 原项目开发由 Google Gemini 辅助。

[MIT License](LICENSE)

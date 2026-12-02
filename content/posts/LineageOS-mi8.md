---
title: LineageOS-mi8
heading:  
date: 2026-11-30T13:14:54.949Z
tags: 
categories: ["code"]
Description:  Install LineageOS on Xiaomi 8
---

## 前言

5年前把小米8 root 了，参考《[22年小米手机8获取root权限刷机教程](https://sxy91.com/posts/xiaomi8-root/)》。现在想尝试刷一个 [LineageOS](https://wiki.lineageos.cn/devices/dipper/) 体验下。


## 步骤

设置了锁屏密码，没有登录 MIUI 账号。

1. 找到自己手机型号，依次下载 recovery.img 、lineage-22.2-xxx.zip 文件
2. 如需 [google 服务框架](https://wiki.lineageos.cn/gapps/) 下载与系统版本和架构对应的 MindTheGapps-xx.zip
3. 进入到 fastboot 模式（约27） `adb -d reboot bootloader`
4. 测试 `fastboot devices`
5. 刷入 recovery `fastboot flash recovery recovery.img`
6. 进入 recovery 模式`adb reboot recovery` 若命令无效可按住音量上+电源键不动，直到出现 MI 标志松开，过一会自动进入 LineageOS 的 recovery 界面
7. 用音量下键选中 `Factory Reset` 电源键确认  
8. 同理选中 `Format data / factory reset ` --> `Format data`
9. 按左上角的返回键回到主界面，选择 `Apply update` --> `Apply from ADB`
10. 安装 LineageOS `adb -d sideload lineage-22.2-xxx.zip`
11. 用同样的方法（回到主界面，选择 `Apply update` --> `Apply from ADB`）安装 MindTheGapps `adb -d sideload MindTheGapps-15.0.0-arm64-xxx.zip`
12.  显示 Signature verification failed（签名验证失败）的屏幕时，点击 Yes（是）
13.  然后点击 `Reboot system now` 立即重启系统

## 体验总结

## 优点
1. 确实很极简，除了电话、短信、联系人、浏览器、文件等几个必要的系统app 之外，没有任何多余的app。
2. 也确实没有系统广告，但打开第三方app该有还是有。

### 缺点

1. 连上 Wi-Fi 也提示无法上网，但用浏览器打开国内网站是能上网的；
2. 用系统内置浏览器下载 apk 无法下载；
3. 安装了抖音、微信之后卡到经常弹出“无反应” ，系统交互都卡很多秒。比原本系统卡太多了。


## 刷回 MIUI
1. 搜索 `MIUI 历史版本库` 下载 [小米8卡刷包](https://miuiver.com/) 格式为 .tgz ，解压。
2. 进入reboot 模式 `adb -d reboot bootloader` ，直到 `fastboot devices` 有值
3. 进入解压后的文件夹，执行 `chmod +x flash_all.sh` 
4. 运行刷机脚本 `./flash_all.sh`



## 刷机小知识

### fastboot or Recovery 模式

1. Recovery 相当一套极其精简的厂商系统，从 sdcard 读取系统文件，覆盖 system、boot 等核心系统分区，不重写底层分区表。
2. fastboot 更底层的系统，不依赖现有系统或 Recovery，从电脑读取系统文件，全量重写所有分区（包括基带、底层固件、分区表、Recovery、系统等）

### 卡刷 or 线刷

分别对应上面的 Recovery 模式（读卡）和 fastboot 模式（数据线连接电脑）









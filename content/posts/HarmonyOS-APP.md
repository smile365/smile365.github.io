---
title: HarmonyOS-APP
heading:  鸿蒙原生应用开发上架初体验-相册瘦身鸿蒙版
date: 2026-12-18T03:38:37.367Z
tags: 
categories: ["code"]
Description:  鸿蒙 app 开发和上架。开发‘相册瘦身’鸿蒙 app 版本的切身体会
---

## 前言

开发了原生的安卓应用【[相册瘦身](https://pxact.com/imgtool/download.html)】后，有部分鸿蒙原生系统用户反馈：在卓易通中安装相册瘦身，体验不是很好，希望使用原生版本。这两天刚好有时间，也想尝试下鸿蒙原生系统开发 app 的能力。

## 准备

[所需文件](https://developer.huawei.com/consumer/cn/doc/doccenter-deveco-studio/ide-signing-manual#section1245916381106)：
1. 密钥：格式为.p12，在 DevEco Studio 中点击： 构建 -> 生成私钥和证书请求文件
2. 证书请求文件：格式为.csr，生成密钥时，Generate Certificate Request File (CSR) 窗口会引导同步生成 csr 
3. 数字证书：格式为.cer，登录  [HarmonyOS开发者中心](https://developer.huawei.com/consumer/cn/hdc-console) ，点击：开发者管理 -> ID、证书和Profile -> 证书 -> 新增证书，上传第2 步生成的 csr 文件。
4. [真实设备 UDID](https://developer.huawei.com/consumer/cn/doc/doccenter-getting-started/agc-help-add-device-0000002283189937#section67331926102911)：真机打开开发者模式，连接电脑，获取 UDID 后，在：开发者管理 -> ID、证书和Profile -> 设备 -> 添加设备，填入。
5. [模拟器 UDID](https://developer.huawei.com/consumer/cn/doc/doccenter-capabilities/cloudfoundation-emulator)：使用 DevEco Studio 在模拟器中启动一次，日志里查到 UDID
6. [云端设备 UDID](https://developer.huawei.com/consumer/cn/hdc-console)：在：应用管理 -> 质量和运维 -> 云调试，选择一台设备测试，并在：控制参数 -> shell 脚本，输入 `hdc shell bm get --udid` 获取
7. Profile文件：格式为.p7b，选择类型、第 3 步的证书、4/5/6 步骤的设备，即可生成。

> `发布`类型的 Profile 无需关联设备，只能用于上架，签名不能直接安装到手机或模拟器。
> `调试`类型的 Profile 可关联最多 100 台设备，可直接用于安装调试。

## 上架
1. hap 包可以安装到云端设备调试，上架到应用商店仅支持 app 包
2. 不要等功能开发完成才考虑上架，可提前在开发者中心尝试提交审核，看看需要哪些素材，提前准备。
3. 备案时间比较长，初版本可提供完全离线版本。


## App备案

纯离线版本不需要备案，AGC 上架时选择 “ APP 为单机 APP” 即可。

有联网功能需要办理 APP 备案（常说的 APP ICP 备案），不是直接找工信部，而是通过服务器接入商代备案。安卓版、鸿蒙版、iOS 版需要分别备案。服务器在哪家云厂商，就在哪家的备案系统提交。



流程与时间
1. 接入商初审：约 3–5 个工作日
2. 工信部短信核验：初审通过后 24 小时内完成
3. 通信管理局审核：约 2–20 个工作日
4. 获得 APP 备案号，总耗时通常 5–25 个工作日
备案完成后
- 在 AGC「应用上架 → 版本信息 → 备案信息」选择“APP 服务器在中国大陆”，填写主办单位、备案号，并校验证件号
- App 名称和包名必须与备案信息完全一致
- 需在 App 内显著位置展示备案号，并链接到工信部备案查询系统
注意：只要接入了云数据库、云函数或第三方联网 API，就不再属于单机应用，需要备案；AGC 云数据库本身没有备案码，仍需准备一台可备案的服务器或备案授权码。

## 总结

优点：
1. 打包后的 app 包小到只有 700k，着实吓到我了。还没一张照片大。不知道它怎么做到的。
2. 对比安卓平台的 aab 包，简直是天差地别。

缺点：
1. 可 `dependencies` 的库比较少，大部分都需要自己造轮子。相比安卓 10 万+ 的依赖库，鸿蒙还需要很长一段时间。 
2. 不过现在有了 AI ，自己造轮子相当快，似乎也不是什么大问题。
3. 模拟器容易闪退。


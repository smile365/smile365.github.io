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
1. 上架审核时间较长，若有真机的话可在 DevEco 进行一次 [上架前体检](https://developer.huawei.com/consumer/cn/doc/doccenter-deveco-studio/ide-app-analyzer-before-appgallery)
2. hap 包可以安装到云端设备调试，上架到应用商店仅支持 app 包
3. 不要等功能开发完成才考虑上架，可提前在开发者中心尝试提交审核，看看需要哪些素材，提前准备。
4. 备案时间比较长，初版本可提供完全离线版本。


## App备案

**流程：** 云厂商初审 -- [短信核验](https://cloud.tencent.com/document/product/243/13435?from=console_document_search#validationStep) 

纯离线版本不需要备案，AGC 上架时选择 “ APP 为单机 APP” 即可。

有联网功能需要办理 APP 备案（常说的 APP ICP 备案），不是直接找工信部，而是通过服务器接入商代备案。安卓版、鸿蒙版、iOS 版需要分别备案。服务器在哪家云厂商，就在哪家的备案系统提交。

如同一款APP已核准（备案）安卓或iOS等平台，需要新增上架[鸿蒙平台](https://developer.huawei.com/consumer/cn/doc/doccenter-submission/50130#section1098967080)（HarmonyOS应用），可申请变更核准（备案），增加勾选鸿蒙平台，并对应增加鸿蒙平台的包名等信息（可添加多个）。

>提交失败
1、APP名称(相册瘦身)已在管局备案，当前订单为（新增服务），已备案APP服务不能在该订单操作。
应该使用变更服务，增加鸿蒙平台的包名等信息。

**建议安卓、iOS、鸿蒙平台一起备案，备案时安卓和鸿蒙包名不能一样。**

备案需要签署承诺书

```text
承 诺 书
  ___省通信管理局：
        我单位/公司_（公司名称）_,域名__，服务名称：相册瘦身, 实际开办内容： 用于注册登录相册瘦身app 。
承诺在未取得对应前置审批文件前，服务内容不会涉及到前置审批内容，如有涉及愿意承担将主体拉入黑名单的风险。

                                     特此承诺！
                承诺方：____（公司）
    （签字盖章）  法人签字
2026年12 月19 日 

```



## 总结

优点：
1. 打包后的 app 包小到只有 700k，着实吓到我了。还没一张照片大。不知道它怎么做到的。
2. 安卓平台的 aab 包我精简到 8 MB 已经是极限 ，鸿蒙平台竟然不到 1MB。

缺点：
1. 可 `dependencies` 的库比较少，大部分都需要自己造轮子。相比安卓 10 万+ 的依赖库，鸿蒙还需要很长一段时间。 
2. 不过现在有了 AI ，自己造轮子相当快，似乎也不是什么大问题。
3. 模拟器容易闪退。


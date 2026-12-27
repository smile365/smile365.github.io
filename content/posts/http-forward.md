---
title: 任意 http 端口动态转发
heading:  
date: 2026-12-27T07:20:27.277Z
tags: 
categories: ["code"]
Description:  任意 http 端口转发，动态http端口转发
---

## 前言

做 web 开发的人大体都遇到需要把内网 http 服务暴露给公网的场景，比如：

1. 本机调试接口时需接入各大接口回调：在微信支付、支付宝支付，填写带 https 的 notify url ；
2. 家里装了 nas、PVE 等内网服务，出门了有时候需要远程用一下；
3. 自己开发的各种 web 服务、小工具，需要临时给家人朋友用一下；
4. 开发的移动 app 测试功能时，要求后端 url 必须是 https

每次都去配一遍这样的反向代理很麻烦，因为 DHCP 的缘故，有时候配好了内网 ip 也会动态切换。

所以我打算做一套能自动转发到任意内网 ip+端口 的 http 转发服务，解决每次都需要配置的问题。功能如下：

- 输入内网 ip+端口，反向代理提供一个 https 的网页地址。
- 输入 https 的地址，自动解析出内网 ip+端口


## 用到的工具

1. [Caddy](https://github.com/caddyserver/caddy#features) ：自动申请 ssl 证书，自动启用 HTTPS
2. [dns.providers.tencentcloud](https://github.com/caddy-dns/tencentcloud) ：Caddy 模块，让 Caddy 调用腾讯云 DNSPod API 自动完成 ssl 证书验证和续期。
3. [WireGuard](https://github.com/WireGuard/wireguard-linux)：内网穿透 
4. [OpenResty](https://github.com/openresty/openresty) ：高性能反向代理，使用 lua 脚本编写动态代理规则

## 技术方案

### IP 与 端口映射

#### 内网网段

内网 IPv4 地址一共有 17,891,328 个（约 1700 万）： 
- A 类 10.0.0.0 - 10.255.255.255（即 10.0.0.0/8）
- B 类 172.16.0.0 - 172.31.255.255（即 172.16.0.0/12）
- C 类 192.168.0.0 - 192.168.255.255（即 192.168.0.0/16）

#### IP 地址映射规则
1. 把所有内网 IPv4 地址映射到一个连续整数，然后转换为5位36进制字符串（0-9, a-z）。
  1. 如：10.0.0.0 → 00000
2. 36的5 次方=60,466,176，总量大于内网 ip 地址数量，仅需 5 个字符。

#### 端口映射规则
主机端口有 65535，大多数情况用不到这么多，使用3 个字符[a-z0~9] 可表示 46656 个端口（ 36 的 3次方）

### 代理  HTTP/WebSocket 协议

使用 [ipcode]-[portcode] 的域名形式来反向代理内网 ip v4 地址。共需要 5 个字符表示域名，加 3 个字符表示端口。

思路：
1. 在 server 里用 set_by_lua / content_by_lua 解析 Host 头（xx-xxxx.mydomain.com）。
2. 将 xx 和 xxxx 转成 IP 和端口。
3. 拼出 proxy_pass http://内网ip:port。


### 代理 TCP 协议
思路：
- 启用 stream {} 配置块（需要编译 Nginx/OpenResty 时加 --with-stream --with-stream_lua_module）。
- 在 preread_by_lua 里解析 SNI（如果是 TLS），或者通过其他手段获取连接的目标域名。
- 动态计算 IP:Port，然后用 ngx.var.upstream 转发

## 局域网拓扑图



## 步骤

### 1.安装带 TencentCloud DNS 插件的 Caddy

方式一：官网编译自选插件版本

1. 在 Caddy 的 [download](https://caddyserver.com/download) 页面选择自己电脑的 Platform 然后搜索 `tencent` 并点击（此时显示 Extra features: 1 ）
2. 点击 Download ，会下载二进制文件
3. 原子替换
```bash
scp /Users/sxy/Downloads/caddy_linux_amd64_custom myserver:/tmp/
ssh myserver
chmod +x /tmp/caddy_linux_amd64_custom
/tmp/caddy_linux_amd64_custom list-modules | grep tencentcloud
# 1. 避免升级时被替换成无插件的版本
# 仅限 apt 安装的，系统有 /usr/bin/caddy 否则跳过
dpkg-divert --divert /usr/bin/caddy.default --rename /usr/bin/caddy
# 2. 使用 mv 原子移动并覆盖 /usr/bin/caddy（即使 Caddy 正在运行也不会报错）
mv /tmp/caddy_linux_amd64_custom /usr/bin/caddy
# 确认版本与模块生效
caddy version
caddy list-modules | grep tencentcloud
# 重启 Caddy 服务
# 若之前不是通过 systemctl 启动的，需要先 stop 否则 systemctl 无法管理
caddy stop
systemctl restart caddy
# 检查服务运行状态（显示 active (running) 即为正常）
systemctl status caddy

```

> 注：不推荐使用 `caddy start`命令启动。 会直接拉起一个脱离 systemd 管控的独立后台进程（一般以当前登录的 root 身份运行），它不会随系统启动，也不会读取 systemd 里配置的环境变量。


方式二：使用 xcaddy 安装
```bash
# 更新包列表
sudo apt update
# 安装 Go
sudo apt install golang-go -y
# 验证安装
go version
# 安装 xcaddy
go install github.com/caddyserver/xcaddy/cmd/xcaddy@latest
# 编译插件
xcaddy build --with github.com/caddy-dns/tencentcloud
```

方式三：动态安装（适合服务器在境外，且已安装 Caddy）
```bash
caddy add-package github.com/caddy-dns/tencentcloud
# 可能需要重启 caddy
```
> **⚠️注意**：不推荐在生产环境使用此命令，会替换正在运行的 caddy 二进制文件，下载非常慢，若出错则会毁坏 /usr/bin/caddy，需要重新安装。


### 2.申请腾讯云 API 凭证

1. 登录[腾讯云](https://console.cloud.tencent.com/)，右上角头像 → 访问管理（CAM）
2. 创建子用户：用户 → 用户列表 → 新建用户。用户类型：可访问资源和 API；访问方式： 编程访问
3. 搜索权限 QcloudDNSPodFullAccess 并授权
4. 保存 SecretId / SecretKey 到环境变量
```bash
# 若使用了Ghostty终端
TERM=xterm-256color systemctl edit caddy
```
内容
```ini
[Service]
Environment="TENCENTCLOUD_SECRET_ID=AKIDxxxxxxxx"
Environment="TENCENTCLOUD_SECRET_KEY=xxxxxxxxxxxx"
```

或者配置到 Caddyfile 中（不推荐）
```json
*.mydomain.com {
    tls {
        dns tencentcloud {
            secret_id xxx
            secret_key xxx
        }
    }
    reverse_proxy 127.0.0.1:8888
}
```

5. 重启 `caddy`
```bash
sudo systemctl daemon-reexec
sudo systemctl restart caddy
```

### 3.安装 WireGuard

根据自己的平台和网络拓扑结构，配置好 WireGuard 确保内网畅通。

之前写过详细的文章《[WireGuard内网穿透教程](https://sxy91.com/posts/wireguard/)》，这里略过。

### 4. 安装 openresty

安装很简单，同样之前也写过详细的步骤《[OpenResty安装配置教程](https://sxy91.com/posts/openresty/)》，安装过程略过。


## 相关配置

caddy 监听 80/443 端口，openresty 监听 4343 端口。caddy 把 `*.to.example.com` 转发给 openresty 处理

cat /etc/caddy/Caddyfile
```
*.to.example.com {
    tls {
        dns tencentcloud
    }
    reverse_proxy 127.0.0.1:8080
}

```

cat /usr/local/openresty/nginx/conf/nginx.conf
```nginx
worker_processes auto;

events {
    worker_connections 10240;
}

http {
    lua_shared_dict dyn_cache 20m;

    resolver 8.8.8.8 ipv6=off;
	client_max_body_size 16m; # 限制上传文件大小

    server {
        listen 4343;
        set $upstream "";
        set $domain_suffix "to.mydomain.com";

        access_by_lua_block {
 			-- 代码太长，后期有时间整理到 github ，着急的可私聊我获取（微信公众号 下课了）
        }

        location / {
            proxy_pass http://$upstream;
        }
    }
}
```

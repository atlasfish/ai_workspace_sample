## Why
模拟器用户配置需要直接表达连接主机、账号、认证方式和远端编译目录。共享工具负责选择认证实现和推导镜像目录，使团队成员使用一致、清晰的四字段配置。

## What Changes
- 用户 JSON 包含 host、user、auth、buildDirectory。
- buildDirectory 表示远端 Android 源码根目录，输出和任务状态位于该目录下。
- sshkey 模式使用包内 OpenSSH 自动读取系统用户的默认密钥、SSH 配置和公私钥配对文件，并预检服务器认证。
- password 模式从进程环境或安全交互输入读取密码。
- 更新工具说明、工作区 skill 和分发包。

## Impact
共享配置加载及 SSH 传输组件，三个工具入口共用配置与认证。

# GPT-Food v0.1

家庭食品库存管理 PWA：食品档案、批次库存、入库/出库、临期/过期视图、家庭邀请码共享。

## 当前版本说明
- 已实现移动端界面与 Supabase 数据读写代码。
- 云端家庭共享需要 Supabase 项目配置；本仓库不包含任何密钥。
- PWA 离线缓存目前只缓存应用外壳；库存数据和进出库操作需要联网。不要把它理解为完整离线同步。
- 第一版的出库按最早到期批次优先扣减（FEFO）。
- 临期提醒在打开应用时计算；iOS 后台推送通知尚未实现。

## 云端初始化（Supabase）
1. 在 Supabase 创建项目。
2. 打开 SQL Editor，完整执行 `supabase.sql`。
3. 在 Project Settings → API 中复制 Project URL 和 anon/public key。
4. 编辑 `app.js` 顶部两项：`SUPABASE_URL`、`SUPABASE_ANON_KEY`。
5. 在 Authentication → Providers 中启用 Email 登录。建议初期保留邮箱验证。
6. 将整个目录部署到支持 HTTPS 的静态托管服务。
7. 首位家庭成员注册并登录，创建家庭空间；其他成员注册后输入邀请码加入。

## iPhone 安装
1. 用 iPhone Safari 打开部署后的 HTTPS 地址。
2. 点分享按钮 → 添加到主屏幕。
3. 从主屏幕启动 GPT-Food。

## 本地预览
由于 Service Worker 与 PWA 安装需要安全上下文，建议用本地静态服务器预览（例如 `python3 -m http.server 8000`），然后访问 `http://localhost:8000`。未配置 Supabase 时会显示配置提示，不会写入云端数据。

## 安全
- 前端只放 Supabase anon/public key；绝不能把 service_role key 放入前端。
- 表级 RLS 已按家庭成员关系限制数据访问。
- 邀请码相当于加入家庭的凭证，请只分享给家庭成员。

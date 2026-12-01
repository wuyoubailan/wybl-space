# WYBL Space 部署记录

本站采用 [Firefly](https://github.com/CuteLeaf/Firefly) 6.17.0（上游提交 `5de25c4`），由 Astro 生成简体中文静态站。站点由 1Panel 的 OpenResty 托管。[打开 WYBL Space](https://wybl.space/)

## 本地更新

站点配置位于 `src/config/`，文章位于 `src/content/posts/`。运行环境为 Node.js `>=22.23.4`，项目锁定 `pnpm@12.23.0`。

```powershell
npx --yes --package=pnpm@12.23.0 pnpm install --frozen-lockfile
npx --yes --package=pnpm@12.23.0 pnpm check
npx --yes --package=pnpm@12.23.0 pnpm type-check
npx --yes --package=pnpm@12.23.0 pnpm build
```

将修改提交到本地 `main`，再执行 `git push origin main`。[发布仓库](https://github.com/wuyoubailan/wybl-space)

## 自动发布

服务器上的 `wybl-space.timer` 每五分钟检查一次 `main`。`wybl-space.service` 发现新提交后，使用 Node 26 与冻结的 pnpm 锁文件构建并验证首页和 Pagefind 产物，再原子切换 `/firefly/current` 软链接。构建失败时继续提供上一版。推送后需要等待定时器和构建完成。

1Panel 站点条目为 `wybl.space`，类型为静态站，运行目录为 `/firefly/current`。`wybl.space` 和 `www.wybl.space` 共用 Let's Encrypt 证书，由服务器的 Certbot 管理。服务器发布脚本使用 GitHub 仓库的只读部署密钥。

```bash
systemctl list-timers wybl-space.timer
sudo journalctl -u wybl-space.service -n 50 --no-pager
readlink /opt/1panel/apps/openresty/openresty/www/sites/wybl-space/index/firefly/current
```

部署文件在 `scripts/deploy-firefly.sh`、`scripts/wybl-space.service`、`scripts/wybl-space.timer` 和 `ops/wybl-space.conf`。修改文章或站点配置只需推送。修改部署脚本、systemd 单元或 OpenResty 配置时，还需要将对应文件安装到服务器。

## 主题迁移

本站使用 CuteLeaf/Firefly 的公开 Fork，发布分支为 `main`。[发布仓库](https://github.com/wuyoubailan/wybl-space)

本地将 Firefly 配置为 `upstream`。更新主题时，将 `upstream/master` 合并到 `main`，完成本地验证后再推送。[Firefly 上游](https://github.com/CuteLeaf/Firefly)

迁移前的 Fuwari 历史（`c6d7e39`）、首次迁移到 Firefly 的提交（`dc30f20`）和回滚标签 `wybl-space-before-firefly-fork` 保存在私有备份仓库。Firefly 的示例文章和主题署名仍在，模板的打赏功能和未配置的留言板已关闭。[私有备份仓库](https://github.com/wuyoubailan/wybl-space-legacy)

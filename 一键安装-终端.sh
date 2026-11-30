#!/bin/bash
# ============================================================
#  DeepSeek Harness 离线安装（无管理员权限 / 装到当前用户目录）
#  用法：把本脚本和 dsh_*.deb 放在同一个文件夹里，然后
#        bash 一键安装-终端.sh
#  适合没有管理员密码、或者不确定 deb 双击安装是否可用的机器。
#  安装位置：~/.local/...  卸载：删掉 ~/.local/lib/node_modules/@deepseek-ai/dsh
# ============================================================
set -u

HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
PREFIX="$HOME/.local"
NODEDIR="$PREFIX/node-v24.22.3-linux-arm64"
APPDIR="$PREFIX/lib/node_modules/@deepseek-ai/dsh"
BINDIR="$PREFIX/bin"

say()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[错误]\033[0m %s\n' "$*" >&2; exit 1; }

# ---------- 0. 基本环境检查 ----------
[ "$(uname -m)" = "aarch64" ] || die "本安装包仅适用于 arm64（aarch64）机器，当前是 $(uname -m)。"
[ -n "${HOME:-}" ] || die "HOME 环境变量为空，无法安装到用户目录。"

DEB=""
if [ -f "$HERE/dsh_0.2.2~rc.5_arm64.deb" ]; then
    DEB="$HERE/dsh_0.2.2~rc.5_arm64.deb"
else
    DEB="$(ls -1 "$HERE"/dsh_*_arm64.deb 2>/dev/null | head -n 1)"
fi
[ -n "$DEB" ] && [ -f "$DEB" ] || die "没有在 $HERE 找到 dsh_*_arm64.deb，请把脚本和 deb 放在同一文件夹。"

if [ -x /opt/dsh/node/bin/node ]; then
    say "检测到系统里已通过 deb 安装过（/opt/dsh），无需再用本脚本。"
    exit 0
fi

say "安装包：$DEB"

# ---------- 1. 解包 ----------
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
if command -v dpkg-deb >/dev/null 2>&1; then
    dpkg-deb -x "$DEB" "$TMP/root" || die "解包失败：$DEB"
else
    ( cd "$TMP" && ar x "$DEB" ) || die "解包失败（缺少 dpkg-deb 和 ar）"
    mkdir -p "$TMP/root"
    tar -xJf "$TMP"/data.tar.* -C "$TMP/root" || die "解压 data.tar 失败"
fi
[ -f "$TMP/root/opt/dsh/app/lib/bin.js" ] || die "安装包内容不完整，请重新复制。"

# ---------- 2. Node 运行时 ----------
mkdir -p "$PREFIX"
if [ -x "$NODEDIR/bin/node" ] && [ "$("$NODEDIR/bin/node" -v 2>/dev/null)" = "v24.22.3" ]; then
    say "已存在 Node v24.22.3，跳过。"
else
    say "安装 Node v24.22.3 → $NODEDIR"
    rm -rf "$NODEDIR"
    cp -a "$TMP/root/opt/dsh/node" "$NODEDIR" || die "复制 Node 运行时失败。"
fi

# ---------- 3. DSH 本体 ----------
say "安装 DeepSeek Harness → $APPDIR"
mkdir -p "$PREFIX/lib/node_modules/@deepseek-ai"
case "$(readlink -f "$APPDIR" 2>/dev/null)" in
    "$PREFIX"/lib/node_modules/@deepseek-ai/dsh) rm -rf "$APPDIR" ;;
    *) warn "已存在非本安装器创建的 $APPDIR，将覆盖。" ; rm -rf "$APPDIR" ;;
esac
cp -a "$TMP/root/opt/dsh/app" "$APPDIR" || die "复制应用本体失败。"

# ---------- 4. 配置结构（不含 API Key / 会话） ----------
if [ ! -e "$HOME/.dsh/profiles/web" ] && [ -d "$TMP/root/opt/dsh/profile-template/profiles/web" ]; then
    say "写入初始配置结构 ~/.dsh/profiles/web"
    mkdir -p "$HOME/.dsh/profiles"
    cp -a "$TMP/root/opt/dsh/profile-template/profiles/web" "$HOME/.dsh/profiles/web"
fi

# ---------- 5. 命令行入口 ----------
mkdir -p "$BINDIR"
cat > "$BINDIR/dsh" <<EOF
#!/bin/sh
set -e
DSH_ROOT="\$HOME/.local"
NODE="\$DSH_ROOT/node-v24.22.3-linux-arm64/bin/node"
APP="\$DSH_ROOT/lib/node_modules/@deepseek-ai/dsh/lib/bin.js"
[ -x "\$NODE" ] || { echo "dsh: 找不到内置 Node 运行时：\$NODE" >&2; exit 1; }
if [ -n "\${HOME:-}" ] && [ ! -e "\$HOME/.dsh/profiles/web" ] \\
   && [ -d "\$DSH_ROOT/share/dsh/profile-template/profiles/web" ]; then
    mkdir -p "\$HOME/.dsh/profiles" 2>/dev/null || true
    cp -a "\$DSH_ROOT/share/dsh/profile-template/profiles/web" "\$HOME/.dsh/profiles/web" 2>/dev/null || true
fi
exec "\$NODE" "\$APP" "\$@"
EOF
chmod 755 "$BINDIR/dsh"

# 界面启动器：直接用安装包里那份（保证带 token 打开、可重复打开、可用 --stop）
sed "s|/opt/dsh|\$HOME/.local|g" "$TMP/root/usr/bin/dsh-web" > "$BINDIR/dsh-web"
chmod 755 "$BINDIR/dsh-web"

mkdir -p "$PREFIX/share/dsh"
cp -a "$TMP/root/opt/dsh/profile-template" "$PREFIX/share/dsh/" 2>/dev/null || true

# ---------- 6. 桌面图标 ----------
ICONDIR="$PREFIX/share/icons/hicolor/512x512/apps"
APPDIR_DESKTOP="$PREFIX/share/applications"
mkdir -p "$ICONDIR" "$APPDIR_DESKTOP"
[ -f "$TMP/root/usr/share/icons/hicolor/512x512/apps/dsh.png" ] && \
    cp -f "$TMP/root/usr/share/icons/hicolor/512x512/apps/dsh.png" "$ICONDIR/dsh.png"

cat > "$APPDIR_DESKTOP/dsh.desktop" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=DeepSeek Harness
Name[zh_CN]=DeepSeek Harness
Comment=DeepSeek Harness 浏览器界面
Comment[zh_CN]=启动 DeepSeek Harness 并打开浏览器界面
Exec=$BINDIR/dsh-web
Icon=dsh
Terminal=false
StartupNotify=false
Categories=Development;Utility;
Keywords=dsh;deepseek;agent;ai;
EOF
chmod 755 "$APPDIR_DESKTOP/dsh.desktop"

DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || true)"
[ -n "$DESKTOP_DIR" ] && [ -d "$DESKTOP_DIR" ] || { [ -d "$HOME/Desktop" ] && DESKTOP_DIR="$HOME/Desktop"; }
[ -n "${DESKTOP_DIR:-}" ] && [ -d "$DESKTOP_DIR" ] || DESKTOP_DIR="$HOME/Desktop"
mkdir -p "$DESKTOP_DIR"
cp -f "$APPDIR_DESKTOP/dsh.desktop" "$DESKTOP_DIR/dsh.desktop"
chmod 755 "$DESKTOP_DIR/dsh.desktop"
gio set "$DESKTOP_DIR/dsh.desktop" metadata::trusted true 2>/dev/null || true
say "桌面快捷方式：$DESKTOP_DIR/dsh.desktop"

# ---------- 7. PATH ----------
MARK="# >>> dsh (offline installer) >>>"
if ! grep -qF "$MARK" "$HOME/.bashrc" 2>/dev/null; then
    {
        echo ""
        echo "$MARK"
        echo 'export PATH="$HOME/.local/node-v24.22.3-linux-arm64/bin:$HOME/.local/bin:$PATH"'
        echo "# <<< dsh (offline installer) <<<"
    } >> "$HOME/.bashrc"
    say "已把 ~/.local/bin 加入 ~/.bashrc 的 PATH。"
fi

# ---------- 8. 校验 ----------
if "$BINDIR/dsh" --version >/dev/null 2>&1; then
    say "校验通过，DSH 版本：$("$BINDIR/dsh" --version 2>/dev/null | head -n 1)"
else
    die "安装完成但启动校验失败，请在本终端执行 $BINDIR/dsh --version 查看报错。"
fi

if [ ! -x /opt/apps/com.360.browser-stable/files/com.360.browser ]; then
    warn "本机尚未安装 360 安全浏览器；系统自带的旧浏览器可能打不开界面。"
    warn "建议先双击同目录下的 360 安全浏览器安装包（需要管理员密码），再使用 DSH。"
fi

cat <<EOF

安装完成！可用方式：
  1) 双击桌面上的 “DeepSeek Harness” 图标，或
  2) 打开新终端执行：dsh web
已装 360 安全浏览器的机器，图标会自动用它打开界面。
首次使用请在网页里打开 设置 → 模型，填入自己的 DeepSeek API Key。
EOF

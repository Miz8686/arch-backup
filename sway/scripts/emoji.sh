#!/bin/bash
# Emoji picker: minimal, no daemon. Needs: noto-fonts-emoji (you may already have it)
# Picks emoji via fuzzel, copies + pastes via wtype if available
EMOJI_FILE="$HOME/.local/share/emoji.txt"
if [ ! -f "$EMOJI_FILE" ]; then
  mkdir -p "$(dirname "$EMOJI_FILE")"
  cat > "$EMOJI_FILE" <<'EOF'
😀 😃 😄 😁 😆 😅 😂 🤣 😊 😇 🙂 🙃 😉 😌 😍 🥰 😘
👍 👎 👏 🙌 🤝 ✌️ 🤞 ✊ 👊 🙏 💪
❤️ 🧡 💛 💚 💙 💜 🖤 🤍 💔 ✨ 🔥 🎉
😹 😻 🙀 😿 😾 🐱 🐈
👀 🙈 🙉 🙊 💯 🚀 🌙 ⭐ 🌸 🍵 ☕ 🍜
EOF
fi
SEL=$(tr ' ' '\n' < "$EMOJI_FILE" | fuzzel --dmenu --prompt="😀 " --lines=8)
[ -n "$SEL" ] && echo -n "$SEL" | wl-copy && (command -v wtype >/dev/null && wtype "$SEL" || true)

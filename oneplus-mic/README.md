# OnePlus 8T Microphone Setup

Forward phone mic to PC over ADB via scrcpy.

## Files

| File | Restore to | Purpose |
|---|---|---|
| `oneplus-mic.sh` | `/usr/local/bin/oneplus-mic.sh` | Creates null sink, virtual source, launches scrcpy, routes audio |
| `oneplus-mic.service` | `~/.config/systemd/user/oneplus-mic.service` | systemd user service, auto-starts via udev |
| `override.conf` | `~/.config/systemd/user/mpd.service.d/override.conf` | Adds DBUS_SESSION_BUS_ADDRESS env for mpd |
| `99-oneplus-mic.rules` | `/etc/udev/rules.d/99-oneplus-mic.rules` | Triggers service when OnePlus 8T plugged in |

## Restore

```bash
sudo cp oneplus-mic.sh /usr/local/bin/
sudo chmod +x /usr/local/bin/oneplus-mic.sh
mkdir -p ~/.config/systemd/user
cp oneplus-mic.service ~/.config/systemd/user/
mkdir -p ~/.config/systemd/user/mpd.service.d
cp override.conf ~/.config/systemd/user/mpd.service.d/
sudo cp 99-oneplus-mic.rules /etc/udev/rules.d/
sudo udevadm control --reload-rules
systemctl --user daemon-reload
systemctl --user enable --now oneplus-mic.service
```

## How it works

- `oneplus-mic.sh` creates a null PulseAudio sink (`phone-mic-sink`), a virtual source (`output.phone-mic-input`) that loops back from it, sets it as default input, then runs `scrcpy --audio-source=mic` to capture phone mic audio over ADB and pump it into the null sink.
- Requires USB debugging enabled on the OnePlus 8T and ADB authorized.
- USB vendor:product = `22d9:908c`

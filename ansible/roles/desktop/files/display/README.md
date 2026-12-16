# Split Screen Toggle

My 49" Samsung CRG9 is still going strong. Equivalent of two 27" 2560x1440 monitors with no bezels in
between. One reason I kept using Windows was for its seemingly unique ability to easily split my
ultrawide display into multiple virtual monitors (native capability in Citrix Workspace on Windows).

This automation and global keybinding (**Ctrl+Alt+Super+M**) uses X11 to split the ultrawide display
into two logical monitors (jsh-left and jsh-right) that Citrix Workspace can recognize.

I've been Windows sober (outside of work) for almost the entirety of 2026.

![Toggle in action](toggle.svg)

## How it works

The [Linux display task](../../tasks/display/linux.yml) binds the shortcut on
GNOME and XFCE with `xrandr` installed. It skips Wayland. Each press runs
[`bash toggle.sh toggle`](toggle.sh) directly, without running Ansible.

The helper takes a per-display lock with `flock` and reads `xrandr --listmonitors`.
You can run that command to check the current layout.

- **No `jsh-left`:** Select the first active output at least three times as
  wide as it is tall. Create `jsh-left` and `jsh-right` with `xrandr --setmonitor`.
  Each gets half the width and the full height. The helper assumes the output
  starts at `(0,0)`, even if other displays are connected.
- **`jsh-left` present:** Remove both logical monitors with `xrandr --delmonitor`
  so the physical display spans the full width again.

Both paths try to refresh the framebuffer and [reapply the wallpaper](../wallpaper/apply.sh).
On XFCE, the helper waits for the desktop geometry to settle before reapplying
the wallpaper, spans it across the split, and reloads `xfdesktop`.

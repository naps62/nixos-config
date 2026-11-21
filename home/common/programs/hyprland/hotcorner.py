"""Bottom-right hot corner: rest the pointer there to run a command.

One small transparent layer-shell surface per monitor. The command runs once
the pointer has stayed inside for DWELL_MS, and again only after it leaves
and comes back.

Usage: hotcorner <size-px> <dwell-ms> <command> [args...]
"""

import subprocess
import sys

import gi

gi.require_version("Gdk", "4.0")
gi.require_version("Gtk", "4.0")
gi.require_version("Gtk4LayerShell", "1.0")
from gi.repository import Gdk, GLib, Gtk  # noqa: E402
from gi.repository import Gtk4LayerShell as LayerShell  # noqa: E402

SIZE = int(sys.argv[1])
DWELL_MS = int(sys.argv[2])
COMMAND = sys.argv[3:]


def log(msg):
    print(msg, flush=True)


class Corner:
    def __init__(self, app, monitor):
        self.timer = None
        self.fired = False
        self.monitor = monitor

        win = Gtk.Window(application=app)
        win.set_default_size(SIZE, SIZE)
        LayerShell.init_for_window(win)
        LayerShell.set_namespace(win, "hotcorner")
        LayerShell.set_layer(win, LayerShell.Layer.OVERLAY)
        LayerShell.set_monitor(win, monitor)
        LayerShell.set_anchor(win, LayerShell.Edge.BOTTOM, True)
        LayerShell.set_anchor(win, LayerShell.Edge.RIGHT, True)
        LayerShell.set_exclusive_zone(win, -1)
        LayerShell.set_keyboard_mode(win, LayerShell.KeyboardMode.NONE)

        motion = Gtk.EventControllerMotion()
        motion.connect("enter", self.on_enter)
        motion.connect("leave", self.on_leave)
        win.add_controller(motion)
        win.present()
        self.win = win

    def on_enter(self, *_):
        log(f"enter {self.monitor.get_connector()}")
        if self.timer is None and not self.fired:
            self.timer = GLib.timeout_add(DWELL_MS, self.fire)

    def on_leave(self, *_):
        log("leave")
        if self.timer is not None:
            GLib.source_remove(self.timer)
        self.timer = None
        self.fired = False

    def fire(self):
        self.timer = None
        self.fired = True
        log(f"run {COMMAND}")
        subprocess.Popen(COMMAND, start_new_session=True)
        return GLib.SOURCE_REMOVE


def main():
    app = Gtk.Application(application_id="dev.naps62.hotcorner")
    corners = []

    def sync(monitors, *_):
        # Rebuild on hotplug: one corner per connected monitor.
        for corner in corners:
            corner.win.destroy()
        corners.clear()
        for i in range(monitors.get_n_items()):
            corners.append(Corner(app, monitors.get_item(i)))
        names = [c.monitor.get_connector() for c in corners]
        log(f"hot corners on {names}")

    def on_activate(app):
        display = Gdk.Display.get_default()
        if not LayerShell.is_supported():
            sys.exit(f"layer shell not supported on {type(display).__name__}")
        provider = Gtk.CssProvider()
        provider.load_from_string(
            "window, window.background { background: transparent; box-shadow: none; }"
        )
        Gtk.StyleContext.add_provider_for_display(
            display, provider, Gtk.STYLE_PROVIDER_PRIORITY_USER + 1
        )
        monitors = display.get_monitors()
        monitors.connect("items-changed", sync)
        sync(monitors)
        app.hold()

    app.connect("activate", on_activate)
    app.run([])


if __name__ == "__main__":
    main()

// Receive only XKB action messages, without subscribing to keyboard input.
#include <X11/XKBlib.h>
#include <X11/keysym.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>

int main(int argc, char **argv) {
    int base, opcode, error, major = XkbMajorVersion, minor = XkbMinorVersion;
    Display *display = XOpenDisplay(NULL);
    if (argc != 2 || !display ||
        !XkbQueryExtension(display, &opcode, &base, &error, &major, &minor) ||
        !XkbSelectEvents(display, XkbUseCoreKbd, XkbActionMessageMask, XkbActionMessageMask))
        return 1;

    KeyCode home = XKeysymToKeycode(display, XK_Home);
    XSync(display, False);
    puts("Listening for the workspace shortcut.");
    fflush(stdout);
    for (;;) {
        XkbEvent event;
        XNextEvent(display, &event.core);
        if (event.type != base || event.any.xkb_type != XkbActionMessage ||
            event.message.send_event || event.message.keycode != home ||
            !event.message.press || memcmp(event.message.message, "vdi\0\0\0", 6))
            continue;

        pid_t child = fork();
        if (child == 0) {
            close(ConnectionNumber(display));
            execl("/bin/bash", "bash", argv[1], "toggle", (char *)NULL);
            _exit(127);
        }
        if (child > 0) {
            int status;
            if (waitpid(child, &status, 0) > 0 && status != 0)
                fprintf(stderr, "Workspace toggle failed (%d).\n", status);
        }
    }
}

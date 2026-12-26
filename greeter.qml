//@ pragma Env QS_NO_RELOAD_POPUP=1

import Quickshell
import qs.greeter

/** The login screen. 'aether login-screen install' sets it up, greeter/start.sh starts it. */
ShellRoot {
    LoginScreen {}
}

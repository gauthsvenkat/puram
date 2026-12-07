{
  # Matches the name on the receiver (wireless)
  # and the longer name as well when wired.
  deviceName = "Logitech G502";

  dpi = 1200;
  pollRate = 125;

  profiles = [
    {
      logoColor = "33FFFF"; # default
      buttons = {
        thumbBack = "macro +KEY_LEFTCTRL +KEY_LEFTSHIFT KEY_TAB -KEY_LEFTSHIFT -KEY_LEFTCTRL";
        thumbFront = "macro +KEY_LEFTCTRL KEY_TAB -KEY_LEFTCTRL";
        thumbMid = "macro +KEY_LEFTCTRL KEY_W -KEY_LEFTCTRL";
        indexBack = "macro KEY_SYSRQ";
        indexFront = "button 3";
        profileCycle = "special profile-cycle-up";
        tiltRight = "macro +KEY_LEFTALT KEY_L -KEY_LEFTALT";
        tiltLeft = "macro +KEY_LEFTALT KEY_H -KEY_LEFTALT";
      };
    }
    {
      logoColor = "FF0000"; # gaming
      buttons = {
        thumbBack = "macro KEY_KP1";
        thumbFront = "macro KEY_KP2";
        thumbMid = "macro KEY_KP3";
        indexBack = "macro KEY_KP7";
        indexFront = "macro KEY_KP9";
        profileCycle = "special profile-cycle-up";
        tiltRight = "special wheel-right";
        tiltLeft = "special wheel-left";
      };
    }
  ];
}

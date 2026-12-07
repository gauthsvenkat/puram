{
  inputs,
}:
let
  inherit (inputs) moergo-zmk;

  firmware = import moergo-zmk {
    pkgs = import "${moergo-zmk}/nix/pinned-nixpkgs.nix" { system = "x86_64-linux"; };
  };

  mkHalf =
    board:
    (firmware.zmk.override {
      inherit board;
      keymap = ./glove80.keymap;
      kconfig = ./glove80.conf;
    }).overrideAttrs
      {
        # HACK: This `select` makes the left half drop off USB until a replug; see
        # https://github.com/JavierOrtegaP/glove80-usb-drop. Upstream ZMK removed it
        # in https://github.com/zmkfirmware/zmk/pull/3070.
        postPatch = ''
          substituteInPlace Kconfig --replace-fail "select USB_DEVICE_SOF" ""
        '';
      };
in
firmware.combine_uf2 (mkHalf "glove80_lh") (mkHalf "glove80_rh") "glove80"

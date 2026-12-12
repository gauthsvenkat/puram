{
  # TODO: remove once the USB-C to slim tip adapters are replaced; the current
  # ones cut power when the CPU bursts to its full limits.
  services.undervolt = {
    enable = true;
    # sustained (PL1)
    p1 = {
      limit = 25; # W
      window = 28; # s
    };
    # burst (PL2)
    p2 = {
      limit = 25; # W
      window = 2.5e-3; # s
    };
  };
}

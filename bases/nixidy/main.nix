{
  nixidy = {
    # Helm runs a hook only at a set moment (e.g. uninstall). We apply with kubectl, not Helm,
    # so the hook annotations are ignored and the hook would run as soon as it is applied.
    # https://helm.sh/docs/topics/charts_hooks/
    defaults.helm.extraOpts = [ "--no-hooks" ];
    target = {
      repository = "https://not/used.git";
      branch = "main";
    };
  };
}

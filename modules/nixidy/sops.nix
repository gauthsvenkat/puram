{ lib, pkgs, ... }:
let
  annotation = "sops/file";
in
{
  nixidy.postProcessors.sops = {
    match =
      resource:
      resource.kind == "Secret"
      && lib.hasAttrByPath [
        "metadata"
        "annotations"
        annotation
      ] resource;
    runtimeInputs = with pkgs; [
      sops
      yq-go
    ];
    command =
      { resource, ... }:
      let
        file = ../.. + "/${resource.metadata.annotations.${annotation}}";
      in
      # Pass the secret to yq in a variable, not in the yq command itself:
      # other users on a machine can see a running command (with `ps`), but not its variables.
      # Decrypt on its own line so that a failed decrypt stops the script.
      # https://www.shellcheck.net/wiki/SC2155
      # Write `data`, not `stringData`: `kubectl apply` cannot remove a key from `stringData`,
      # so a key removed from the sops file would stay in the Secret.
      # https://github.com/kubernetes/kubernetes/issues/89938
      ''
        data=$(sops decrypt --output-type json ${file})
        DATA=$data yq '.data = (env(DATA) | map_values(@base64)) | del(.metadata.annotations."${annotation}")'
      '';
  };
}

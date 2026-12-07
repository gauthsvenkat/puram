set working-directory := '..'

[arg('target', pattern='dilemma-max|g502|g502-x')]
apply target:
    nix run .#{{ target }}-apply

[arg('target', pattern='glove80')]
build target:
    nom build .#{{ target }}-firmware --no-link --print-out-paths

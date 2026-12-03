{ lib, ... }:
{
  variable."opentofu_encryption_passphrase".sensitive = true;

  terraform = {
    required_version = ">= 1.8";

    backend.local.path = "../secrets/terraform.tfstate";

    encryption = {
      key_provider.pbkdf2."passphrase".passphrase = lib.tf.ref "var.opentofu_encryption_passphrase";
      method.aes_gcm."main".keys = "key_provider.pbkdf2.passphrase";
      plan = {
        method = "method.aes_gcm.main";
        enforced = true;
      };
      state = {
        method = "method.aes_gcm.main";
        enforced = true;
      };
    };
  };
}

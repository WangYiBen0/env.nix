# DeepSeek Harness: the `web` profile and the unit that serves it.
#
# No third-party plugins are declared here: this only turns on dsh's shipped
# `web` template, and all plugin management stays with dsh itself.
{
  config,
  lib,
  ...
}:

let
  cfg = config.machine.modules.deepseek-harness;
in
{
  options.machine.modules.deepseek-harness = {
    # `enable` lives in modules/common/options.nix, declared once for both the
    # NixOS and Home Manager trees.
    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = ''
        Address the web UI binds to. Like honk's API this must be one concrete
        local address; a wildcard such as 0.0.0.0 is rejected by the profile
        itself. Anything other than loopback exposes the launch token to the
        network, so widen it only behind a TLS proxy.
      '';
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 3080;
      description = "Port the web UI listens on.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.dsh = {
      enable = true;
      # `package` stays at the module default: that default is this flake's own
      # build (`pkgs/deepseek-harness.nix`), which installs the shell
      # completions. `pkgs.deepseek-harness` would silently pick up whatever an
      # overlay put there — the nixpkgs derivation installs no completions.

      profiles.web.template = "web";

      services.web = {
        enable = true;
        profile = "web";
        inherit (cfg) host port;
      };
    };
  };
}

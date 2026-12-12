{
  description = "Tang server container image";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = {nixpkgs, ...}: let
    pkgs = nixpkgs.legacyPackages.x86_64-linux;
    inherit (pkgs) tang;
    # tang's store path changes with any of its inputs: CI pushes a new tag only when this changes.
    closureId = builtins.unsafeDiscardStringContext (builtins.substring 11 32 tang.outPath);
  in {
    packages.x86_64-linux = {
      default = pkgs.dockerTools.buildLayeredImage {
        name = "ghcr.io/jhofer-cloud/tang";
        tag = "build";
        config = {
          Entrypoint = ["${tang}/libexec/tangd" "-l" "-p" "8080" "/keys"];
          ExposedPorts."8080/tcp" = {};
          User = "65534:65534";
          Labels = {
            "org.opencontainers.image.source" = "https://github.com/JHOFER-Cloud/tang";
            "org.opencontainers.image.version" = tang.version;
            "dev.jhofer.tang.closure" = closureId;
          };
        };
      };

      ci-tools = pkgs.buildEnv {
        name = "tang-ci-tools";
        paths = [tang pkgs.clevis pkgs.curl pkgs.skopeo pkgs.jq];
        pathsToLink = ["/bin" "/libexec"];
      };
    };

    lib = {
      inherit closureId;
      # Tags are <major>.<minor>.<build>: tang releases integer versions, and a bare `15.<build>` would sort a later 15.1 below 15.2.
      tagPrefix = let
        parts = pkgs.lib.splitVersion tang.version;
      in "${builtins.elemAt parts 0}.${
        if builtins.length parts > 1
        then builtins.elemAt parts 1
        else "0"
      }";
    };
  };
}

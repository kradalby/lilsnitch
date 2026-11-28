{
  description = "lilsnitch";

  # Placeholders so a plain flake can `follows` them (manic-systems/tack#260);
  # the real inputs are tack pins (.tack/pins.toml), moved by `tack update`.
  inputs = {
    # An empty file; garnix rejects file:///dev/null.
    empty = {
      url = "file+https://raw.githubusercontent.com/NixOS/nixpkgs/619c39f6eac5d1ed6b8f073a9414baf7034b2356/nixos/tests/empty-file";
      flake = false;
    };
    nixpkgs.follows = "empty";
    go.follows = "empty";
    flake-utils.follows = "empty";
  };

  outputs =
    { self, ... }@args:
    let
      inputs = (import ./.tack) {
        overrides = args.tackOverrides or { };
        flakeInputs = args;
      };
      inherit (inputs) nixpkgs flake-utils kranix;
      kn = kranix.lib;
      callApp = pkgs: kn.callGoApp pkgs inputs.go ./package.nix { };
      common = pkgs: {
        inherit pkgs;
        root = ./.;
        pname = "lilsnitch";
        vendorHash = "sha256-nC+OMSlty8PHqIDbn8CmIs4NYFzR1dLiJzaqauLIa3g=";
        # go.dev's newest Go; nixpkgs lags it.
        goSource = inputs.go;
        package = callApp pkgs;
      };
    in
    {
      overlays.default = final: _prev: {
        lilsnitch = callApp final;
      };
    }
    # eachDefaultSystem still lists x86_64-darwin, which nixpkgs 26.11 dropped:
    # evaluating any output for it throws.
    // flake-utils.lib.eachSystem [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ] (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        common' = common pkgs;
        tools = kn.goDevTools common';
      in
      {
        packages.default = callApp pkgs;

        formatter = kn.formatter common';

        checks = {
          build = callApp pkgs;
          golangci-lint = kn.goLint common';
          formatting = kn.goFormat common';
        };

        devShells.default = pkgs.mkShell {
          packages = [
            tools.go
            tools.golangci-lint
            tools.gopls
            tools.gotools
            pkgs.gotestsum
          ];
        };
      }
    );
}

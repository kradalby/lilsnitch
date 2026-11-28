{
  description = "lilsnitch";

  # Inputs are tack pins (.tack/pins.toml); `tack update` moves them.
  outputs =
    { self, ... }@args:
    let
      inputs = (import ./.tack) { overrides = args.tackOverrides or { }; };
      inherit (inputs) nixpkgs flake-utils kranix;
    in
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        kn = kranix.lib;
        common = {
          inherit pkgs;
          root = ./.;
          pname = "lilsnitch";
          version = "0.0.1";
          vendorHash = "sha256-nC+OMSlty8PHqIDbn8CmIs4NYFzR1dLiJzaqauLIa3g=";
          goPkg = pkgs.go_1_26;
        };
      in
      {
        packages.default = kn.goBuild common;

        formatter = kn.formatter common;

        checks = {
          build = kn.goBuild common;
          gotest = kn.goTest common;
          golangci-lint = kn.goLint common;
          formatting = kn.goFormat common;
        };

        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [ go_1_26 golangci-lint gotestsum gopls gotools ];
        };
      }
    );
}

{
  perSystem = {
    treefmt = {
      projectRootFile = "flake.nix";

      programs = {
        nixfmt.enable = true;
        gofmt.enable = true;
        prettier = {
          enable = true;
          excludes = [
            "*.svelte"
            "frontend/pnpm-lock.yaml"
            "flake.lock"
          ];
        };
      };
    };
  };
}

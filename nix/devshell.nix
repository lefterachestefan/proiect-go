{
  perSystem =
    { config, pkgs, ... }:
    {
      devShells.default = pkgs.mkShell {
        name = "online-shop-dev";

        inputsFrom = [
          config.treefmt.build.devShell
        ];

        packages = with pkgs; [
          # Nix tooling
          nixd
          nixfmt
          statix
          deadnix

          # Go toolchain & LSP
          go
          gopls
          golangci-lint
          delve

          # Svelte / TypeScript toolchain & LSP
          nodejs_22
          pnpm
          svelte-language-server
          vtsls

          # Lean 4 formal verification & LSP (lean --server)
          lean4

          # Database client & utilities
          postgresql
          curl
        ];

        DATABASE_URL = "postgres://postgres@127.0.0.1:5432/magazin?sslmode=disable";
        PORT = "8080";

        shellHook = ''
          echo "=== online-shop dev shell ==="
          echo "  Go:   $(go version | awk '{print $3}')"
          echo "  Lean: $(lean --version | awk '{print $3}' | tr -d ',')"
          echo "  Node: $(node --version) | pnpm: $(pnpm --version)"
          echo "  psql: $(psql --version | awk '{print $3}')"
          echo "  DB:   $DATABASE_URL"
          echo ""
          echo "Commands:"
          echo "  nix run                     # start PostgreSQL + Go + Svelte stack"
          echo "  nix build .#docker-backend  # build layered Go backend Docker image"
          echo "  nix build .#docker-frontend # build layered Svelte nginx Docker image"
          echo "  nix fmt                     # format Nix, Go, TS/CSS/HTML/JSON"
          echo "  nix flake check             # run tests, builds, and formatting check"
        '';
      };
    };
}

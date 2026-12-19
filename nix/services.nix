{ inputs, ... }:
{
  perSystem =
    { self', pkgs, ... }:
    let
      databaseUrl = "postgres://postgres@127.0.0.1:5432/magazin?sslmode=disable";
    in
    {
      process-compose."dev" = {
        imports = [
          inputs.services-flake.processComposeModules.default
        ];

        services.postgres."pg" = {
          enable = true;
          listen_addresses = "127.0.0.1";
          port = 5432;
          superuser = "postgres";
          initialDatabases = [
            { name = "magazin"; }
          ];
        };

        settings.processes = {
          backend = {
            command = pkgs.writeShellApplication {
              name = "run-backend";
              runtimeInputs = [ pkgs.go ];
              text = ''
                export DATABASE_URL="${databaseUrl}"
                export PORT="8080"
                cd backend
                exec go run ./cmd/server
              '';
            };
            depends_on."pg".condition = "process_healthy";
            readiness_probe = {
              http_get = {
                host = "127.0.0.1";
                port = 8080;
                path = "/api/health";
              };
              initial_delay_seconds = 1;
              period_seconds = 2;
            };
          };

          frontend = {
            command = pkgs.writeShellApplication {
              name = "run-frontend";
              runtimeInputs = [
                pkgs.nodejs_22
                pkgs.pnpm
              ];
              text = ''
                cd frontend
                if [ ! -d node_modules ]; then
                  pnpm install --frozen-lockfile
                fi
                exec pnpm dev
              '';
            };
            depends_on."backend".condition = "process_healthy";
          };
        };
      };

      packages.default = self'.packages.dev;

      apps.default = {
        type = "app";
        program = pkgs.lib.getExe self'.packages.dev;
        meta.description = "Start PostgreSQL, Go backend, and Svelte dev stack";
      };
    };
}

{
  perSystem =
    { self', pkgs, ... }:
    let
      nginxConf = pkgs.writeText "nginx.conf" ''
        worker_processes auto;
        error_log /dev/stderr warn;
        pid /tmp/nginx.pid;

        events {
          worker_connections 1024;
        }

        http {
          include ${pkgs.mailcap}/etc/nginx/mime.types;
          default_type application/octet-stream;
          access_log /dev/stdout;
          sendfile on;

          client_body_temp_path /tmp/client_body;
          proxy_temp_path /tmp/proxy;
          fastcgi_temp_path /tmp/fastcgi;
          uwsgi_temp_path /tmp/uwsgi;
          scgi_temp_path /tmp/scgi;

          server {
            listen 8080;
            server_name _;
            root ${self'.packages.frontend};
            index index.html;

            location /api/ {
              proxy_pass http://backend:8080;
              proxy_http_version 1.1;
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            }

            location / {
              try_files $uri $uri/ /index.html;
            }
          }
        }
      '';
    in
    {
      packages = {
        backend = pkgs.buildGoModule {
          pname = "online-shop-backend";
          version = "0.1.0";
          src = ../backend;
          vendorHash = null;
          meta.mainProgram = "server";
        };

        frontend = pkgs.stdenv.mkDerivation (finalAttrs: {
          pname = "online-shop-frontend";
          version = "0.1.0";
          src = ../frontend;

          pnpmDeps = pkgs.fetchPnpmDeps {
            inherit (finalAttrs) pname version src;
            fetcherVersion = 5;
            hash = "sha256-8UwfGo4yg4nX4wTfgXG6y++QmhrAkw4pUb6sNZ/rT4A=";
          };

          nativeBuildInputs = [
            pkgs.nodejs_22
            pkgs.pnpm
            pkgs.pnpmConfigHook
          ];

          buildPhase = ''
            runHook preBuild
            pnpm check
            pnpm build
            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall
            cp -r dist "$out"
            runHook postInstall
          '';
        });

        verification = pkgs.stdenv.mkDerivation {
          pname = "online-shop-verification";
          version = "0.1.0";
          src = ../verification;

          nativeBuildInputs = [ pkgs.lean4 ];

          buildPhase = ''
            runHook preBuild
            export HOME="$TMPDIR"
            lake build
            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall
            mkdir -p "$out"
            cp -r .lake/build "$out/build"
            runHook postInstall
          '';
        };

        docker-backend = pkgs.dockerTools.buildLayeredImage {
          name = "online-shop-backend";
          tag = "latest";
          contents = [
            self'.packages.backend
            pkgs.cacert
            pkgs.tzdata
          ];
          config = {
            Cmd = [ "${self'.packages.backend}/bin/server" ];
            ExposedPorts = {
              "8080/tcp" = { };
            };
            Env = [
              "PORT=8080"
              "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
            ];
          };
        };

        docker-frontend = pkgs.dockerTools.buildLayeredImage {
          name = "online-shop-frontend";
          tag = "latest";
          contents = [
            pkgs.nginx
            pkgs.fakeNss
            self'.packages.frontend
          ];
          extraCommands = ''
            mkdir -p tmp var/log/nginx var/cache/nginx
            chmod 1777 tmp
          '';
          config = {
            Cmd = [
              "${pkgs.nginx}/bin/nginx"
              "-c"
              "${nginxConf}"
              "-g"
              "daemon off;"
            ];
            ExposedPorts = {
              "8080/tcp" = { };
            };
          };
        };
      };

      checks = {
        backend = self'.packages.backend;
        frontend = self'.packages.frontend;
        verification = self'.packages.verification;
        docker-backend = self'.packages.docker-backend;
        docker-frontend = self'.packages.docker-frontend;
      };
    };
}

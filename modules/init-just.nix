{ ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      apps.init-just = {
        type = "app";
        meta = {
          description = "Generate initial .justfile and .just modules";
        };

        program = pkgs.lib.getExe (
          pkgs.writeShellApplication {
            name = "init-just";
            runtimeInputs = [ pkgs.coreutils ];
            text = ''
              src_dir=${../tools/just}
              mod_dir=.just
              out=.justfile
              force=0
              update=0
              workloads=()

              for arg in "$@"; do
                case "$arg" in
                  --force) force=1 ;;
                  --update) update=1 ;;
                  -*) echo "unknown option: $arg" >&2; exit 1 ;;
                  *) workloads+=("$arg") ;;
                esac
              done

              if [ "$update" -eq 1 ]; then
                # Refresh the modules already installed; leave .justfile alone.
                if [ "''${#workloads[@]}" -gt 0 ]; then
                  echo "--update takes no workloads; it refreshes the modules in $mod_dir" >&2
                  exit 1
                fi
                if [ ! -d "$mod_dir" ]; then
                  echo "$mod_dir not found; run without --update first" >&2
                  exit 1
                fi
                for f in "$mod_dir"/*.just; do
                  [ -e "$f" ] || continue
                  name=$(basename "$f" .just)
                  [ "$name" = base ] || workloads+=("$name")
                done
              elif [ -e "$out" ] && [ "$force" -eq 0 ]; then
                echo "$out already exists; pass --force to overwrite" >&2
                exit 1
              fi

              for w in "''${workloads[@]}"; do
                if [ "$w" = base ]; then
                  echo "base is always included" >&2
                  exit 1
                fi
                if [ ! -f "$src_dir/$w.just" ]; then
                  echo "unknown workload: $w" >&2
                  exit 1
                fi
              done

              mkdir -p "$mod_dir"
              for name in base "''${workloads[@]}"; do
                install -m 644 "$src_dir/$name.just" "$mod_dir/$name.just"
              done

              [ "$update" -eq 1 ] && exit 0

              {
                echo "import? '.just/base.just'"
                echo
                for w in "''${workloads[@]}"; do
                  echo "mod? $w '.just/$w.just'"
                done
                [ "''${#workloads[@]}" -gt 0 ] && echo
                cat <<'EOF'
              nix := require('nix')

              [doc('Update just modules')]
              update:
                  {{ nix }} run --refresh github:arekisannda/templates#init-just -- --update

              [doc('Run lint checks')]
              lint:
                  @pre-commit run --all-files
              EOF
              } > "$out"
            '';
          }
        );
      };
    };
}

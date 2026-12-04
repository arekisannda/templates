{ ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      apps.init-pre-commit =
        let
          mergeExpr = pkgs.writeText "merge.yq" ''
            . as $i ireduce ({}; . *+ $i)
          '';
        in
        {
          type = "app";
          meta = {
            description = "Generate initial .pre-commit-config.yaml";
          };

          program = pkgs.lib.getExe (
            pkgs.writeShellApplication {
              name = "init-pre-commit";
              runtimeInputs = [ pkgs.yq-go ];
              text = ''
                frags_dir=${../tools/pre-commit}
                out=.pre-commit-config.yaml
                workload=""
                force=0

                for arg in "$@"; do
                case "$arg" in
                    --force) force=1 ;;
                    -*) echo "unknown option: $arg" >&2; exit 1 ;;
                    *) workload=$arg ;;
                esac
                done

                if [ -e "$out" ] && [ "$force" -eq 0 ]; then
                echo "$out already exists; pass --force to overwrite" >&2
                exit 1
                fi

                frags=("$frags_dir/base.yaml")
                if [ -n "$workload" ]; then
                if [ ! -f "$frags_dir/$workload.yaml" ]; then
                    echo "unknown workload: $workload" >&2
                    exit 1
                fi
                frags+=("$frags_dir/$workload.yaml")
                fi

                yq ea --from-file ${mergeExpr} "''${frags[@]}" > "$out"
              '';
            }
          );
        };
    };
}

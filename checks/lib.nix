{ pkgs, libExt, rolesDir }:
let
  lib = pkgs.lib;
  yamllintConfig = ../checks/config/yamllint.yml;
  ansibleLintConfig = ../checks/config/ansible-lint.yml;

  diskRoles = libExt.discoverRoles rolesDir;

  perRoleChecks = lib.mapAttrs' (n: r: {
    name = "role-${n}";
    value = libExt.mkRoleCheck {
      inherit pkgs yamllintConfig ansibleLintConfig;
      name = n;
      path = r.path;
      rolesPath = toString rolesDir;
    };
  }) diskRoles;

  perRoleLintPackages = lib.mapAttrs' (n: r: {
    name = "${n}-lint";
    value = pkgs.writeShellApplication {
      name = "${n}-lint";
      runtimeInputs = [ pkgs.yamllint pkgs.ansible-lint pkgs.ansible ];
      text = ''
        export ANSIBLE_ROLES_PATH="${rolesDir}"
        yamllint -c ${yamllintConfig} ${r.path}
        ansible-lint --offline -c ${ansibleLintConfig} ${r.path}
      '';
    };
  }) diskRoles;

  aggregate = pkgs.symlinkJoin {
    name = "ansnix-checks";
    paths = builtins.attrValues perRoleChecks;
  };
in
{
  allChecks = perRoleChecks;
  inherit perRoleLintPackages aggregate;
}

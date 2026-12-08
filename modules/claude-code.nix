{ pkgs, ... }:

let
  claude-git-guard = pkgs.callPackage ../pkgs/claude-git-guard.nix { };
in
{
  # Configurações gerais do Claude Code, valem para todos os projetos e contas.
  # Como em claude-usage.nix, ficam em managed settings (drop-in): os dois
  # hosts recebem o mesmo valor e o ~/.claude/settings.json continua mutável.
  environment.etc."claude-code/managed-settings.d/52-claude-git-guard.json".text = builtins.toJSON {
    hooks.PreToolUse = [
      {
        matcher = "Bash";
        hooks = [
          {
            type = "command";
            command = "${claude-git-guard}/bin/claude-git-guard";
            timeout = 5;
          }
        ];
      }
    ];
  };

  # Corta as descrições na listagem de skills que vai em toda requisição
  # (padrão 1536). Com 300, a listagem cai de ~6,9 mil para ~4,1 mil caracteres;
  # o gatilho de cada skill costuma estar no começo da descrição.
  environment.etc."claude-code/managed-settings.d/53-claude-skills.json".text = builtins.toJSON {
    skillListingMaxDescChars = 300;
  };
}

{ pkgs, ... }:

# Skills de terceiros escolhidas a dedo, com a fonte fixada num commit. Plugin
# é tudo ou nada; aqui entra só a pasta de cada skill. Para atualizar, troque
# rev e hash (nix flake prefetch github:<dono>/<repo>/<rev>).

let
  mattpocock = pkgs.fetchFromGitHub {
    owner = "mattpocock";
    repo = "skills";
    rev = "c31e1691f9d22911b0819d8bf8e4624fdf190a9f";
    hash = "sha256-nfoE6Ln3GUQe/+L4xl2GcPo+1ARXD05MtlVMKDvfRm8=";
  };
  addyosmani = pkgs.fetchFromGitHub {
    owner = "addyosmani";
    repo = "agent-skills";
    rev = "57d90c8b288b6d87787e6451f24af6e095ef4488";
    hash = "sha256-AjTH0d/+BcRkmM1Ltzxl8XqJ98ZxBSl5RF6TbUrpgPA=";
  };
  pstack = pkgs.fetchFromGitHub {
    owner = "ahmedbenaw";
    repo = "pstack";
    rev = "d478a0dd244b72c5bbac8c98b132c373a3502375";
    hash = "sha256-HpCSyu0V2t2CXHeCmg1WikrHGQtkrvQlJwgOFhruyew=";
  };

  # A blast-radius manda usar how, why, arena e unslop, outras skills do pstack
  # que não estão instaladas; troca por git/gh e falha se o texto mudar.
  blast-radius = pkgs.runCommand "claude-skill-blast-radius" { } ''
    cp -r ${pstack}/skills/blast-radius $out && chmod -R u+w $out
    f=$out/SKILL.md
    sed -i \
      -e 's/Use `why` step 2 to pull the PR and commits\./Use `git log` and `gh pr view` to pull the PR and commits./' \
      -e 's/Same rules as `why`\. //' \
      -e '/run it as an `arena`/d' \
      -e 's/Write it through `unslop`, cite/Cite/' \
      $f
    if grep -q '`why` step\|`arena`\|`unslop`' $f; then
      echo "blast-radius mudou: revise o patch" >&2
      exit 1
    fi
  '';
in
{
  home.file = {
    ".claude/skills/diagnosing-bugs".source = "${mattpocock}/skills/engineering/diagnosing-bugs";
    ".claude/skills/grilling".source = "${mattpocock}/skills/productivity/grilling";
    ".claude/skills/retro".source = "${mattpocock}/skills/engineering/retro";
    ".claude/skills/doubt-driven-development".source = "${addyosmani}/skills/doubt-driven-development";
    ".claude/skills/deprecation-and-migration".source = "${addyosmani}/skills/deprecation-and-migration";
    ".claude/skills/blast-radius".source = blast-radius;
    ".claude/skills/create-verification-skill".source = "${pstack}/skills/create-verification-skill";
  };
}

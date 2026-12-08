{ config, pkgs, inputs, lib, ... }:
let
  aider-with-extras = inputs.aider-chat.packages.${pkgs.system}.passthru.withOptional {
    withPlaywright = true;
    withHelp = true;
    withBrowser = true;
  };
in
{
  environment.systemPackages = with pkgs; [
    inputs.llama-cpp.packages.${pkgs.stdenv.hostPlatform.system}.vulkan
    lmstudio
    sillytavern
    ramalama
    opencode
    antigravity-cli
    antigravity-ide
    litellm
    inputs.hermes-agent.packages.${pkgs.system}.default
    ollama-vulkan
    stable-diffusion-cpp-vulkan
    koboldcpp
    claude-code
  ];
}

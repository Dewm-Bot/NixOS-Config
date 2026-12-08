{ config, pkgs, inputs, lib, ... }:
let
  aider-with-extras = inputs.aider-chat.packages.${pkgs.system}.passthru.withOptional {
    withPlaywright = true;
    withHelp = true;
    withBrowser = true;
  };

  # Workaround for upstream llama.cpp webui build: writeBrandFavicons() copies
  # read-only SVGs from /nix/store into static/ and then fails with EACCES on
  # the second invocation (pwa-assets-dark.config.ts).
  # Also unpack any unextracted codeload tarballs in node_modules (e.g. llama-brand
  # in OpenSenseNova/llama.cpp, where importNpmLock fetched the URL as a raw file).
  patchWebui = pkg: pkg.overrideAttrs (old: {
    webui = old.webui.overrideAttrs (oldWebui: {
      postPatch = (oldWebui.postPatch or "") + ''
        substituteInPlace scripts/brand-favicons.ts \
          --replace-fail "import { copyFileSync, mkdirSync } from 'node:fs';" \
                         "import { chmodSync, copyFileSync, mkdirSync } from 'node:fs';" \
          --replace-fail "copyFileSync(require.resolve(specifier), resolve(outDir, fileName));" \
                         "const dest = resolve(outDir, fileName); copyFileSync(require.resolve(specifier), dest); chmodSync(dest, 0o644);"
      '';
      postConfigure = (oldWebui.postConfigure or "") + ''
        if [ -L node_modules/llama-brand ] && [ -f node_modules/llama-brand ]; then
          tarball=$(readlink -f node_modules/llama-brand)
          rm node_modules/llama-brand
          mkdir -p node_modules/llama-brand
          tar -xzf "$tarball" --strip-components=1 -C node_modules/llama-brand
        fi
      '';
    });
  });

  llamaVulkan = patchWebui inputs.llama-cpp.packages.${pkgs.system}.vulkan;

  llamaLoopVulkan = (patchWebui inputs.llama-loop.packages.${pkgs.system}.vulkan).overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      ${pkgs.python3}/bin/python3 - <<'EOF'
      with open("src/models/sensenova-loop.cpp", "r") as f:
          code = f.read()

      old_hparams = """    ml.get_key(LLM_KV_LOOP_START, hparams.loop_start);
          ml.get_key(LLM_KV_LOOP_END,   hparams.loop_end);
          ml.get_key(LLM_KV_LOOP_COUNT, hparams.loop_count);
          if (!ml.get_key(ml.arch_name + ".mhc.start", hparams.mhc_start, false)) {
              ml.get_key(LLM_KV_HYPER_CONNECTION_START, hparams.mhc_start);
          }
          if (!ml.get_key(ml.arch_name + ".mhc.end", hparams.mhc_end, false)) {
              ml.get_key(LLM_KV_HYPER_CONNECTION_END, hparams.mhc_end);
          }
          if (!ml.get_key(ml.arch_name + ".mhc.streams", hparams.dsv4_hc_mult, false)) {
              ml.get_key(LLM_KV_HYPER_CONNECTION_COUNT, hparams.dsv4_hc_mult);
          }
          if (!ml.get_key(ml.arch_name + ".mhc.iterations", hparams.dsv4_hc_sinkhorn_iters, false)) {
              ml.get_key(LLM_KV_HYPER_CONNECTION_SINKHORN_ITERATIONS, hparams.dsv4_hc_sinkhorn_iters);
          }
          if (!ml.get_key(ml.arch_name + ".mhc.pre_scale", hparams.mhc_pre_scale, false)) {
              ml.get_key(LLM_KV_HYPER_CONNECTION_PRE_SCALE, hparams.mhc_pre_scale);
          }
          if (!ml.get_key(ml.arch_name + ".mhc.fixed_identity", hparams.mhc_fixed_identity, false)) {
              ml.get_key(LLM_KV_HYPER_CONNECTION_FIXED_IDENTITY, hparams.mhc_fixed_identity);
          }"""

      new_hparams = """    if (!ml.get_key(ml.arch_name + ".mhc.streams", hparams.dsv4_hc_mult, false)) {
              ml.get_key(LLM_KV_HYPER_CONNECTION_COUNT, hparams.dsv4_hc_mult);
          }
          if (!ml.get_key(LLM_KV_LOOP_START, hparams.loop_start, false)) {
              const int kid = gguf_find_key(ml.metadata, (ml.arch_name + ".mhc.layer_kinds").c_str());
              if (kid < 0 || gguf_get_kv_type(ml.metadata, kid) != GGUF_TYPE_ARRAY) {
                  ml.get_key(LLM_KV_LOOP_START, hparams.loop_start);
              }
              const size_t n_kinds = gguf_get_arr_n(ml.metadata, kid);
              const int32_t * kinds = (const int32_t *) gguf_get_arr_data(ml.metadata, kid);
              std::vector<uint32_t> starts, ends;
              for (size_t i = 0; i < n_kinds; ++i) {
                  if (kinds[i] == 1) starts.push_back((uint32_t) i);
                  else if (kinds[i] == 2) ends.push_back((uint32_t) i + 1);
              }
              if (starts.empty() || starts.size() != ends.size()) {
                  throw std::runtime_error("invalid SenseNova Loop mhc.layer_kinds");
              }
              hparams.loop_start = starts[0];
              hparams.loop_end   = ends[0];
              hparams.loop_count = starts.size();
              hparams.mhc_start  = starts[0];
              hparams.mhc_end    = ends[0];
              hparams.dsv4_hc_sinkhorn_iters = 20;
              hparams.mhc_pre_scale = 0.01f;
              hparams.mhc_fixed_identity = false;
              ml.get_key(ml.arch_name + ".mhc.iterations", hparams.dsv4_hc_sinkhorn_iters, false);
              ml.get_key(ml.arch_name + ".mhc.pre_scale", hparams.mhc_pre_scale, false);
              ml.get_key(ml.arch_name + ".mhc.fixed_identity", hparams.mhc_fixed_identity, false);
          } else {
              ml.get_key(LLM_KV_LOOP_START, hparams.loop_start);
              ml.get_key(LLM_KV_LOOP_END,   hparams.loop_end);
              ml.get_key(LLM_KV_LOOP_COUNT, hparams.loop_count);
              if (!ml.get_key(ml.arch_name + ".mhc.start", hparams.mhc_start, false)) {
                  ml.get_key(LLM_KV_HYPER_CONNECTION_START, hparams.mhc_start);
              }
              if (!ml.get_key(ml.arch_name + ".mhc.end", hparams.mhc_end, false)) {
                  ml.get_key(LLM_KV_HYPER_CONNECTION_END, hparams.mhc_end);
              }
              if (!ml.get_key(ml.arch_name + ".mhc.iterations", hparams.dsv4_hc_sinkhorn_iters, false)) {
                  ml.get_key(LLM_KV_HYPER_CONNECTION_SINKHORN_ITERATIONS, hparams.dsv4_hc_sinkhorn_iters);
              }
              if (!ml.get_key(ml.arch_name + ".mhc.pre_scale", hparams.mhc_pre_scale, false)) {
                  ml.get_key(LLM_KV_HYPER_CONNECTION_PRE_SCALE, hparams.mhc_pre_scale);
              }
              if (!ml.get_key(ml.arch_name + ".mhc.fixed_identity", hparams.mhc_fixed_identity, false)) {
                  ml.get_key(LLM_KV_HYPER_CONNECTION_FIXED_IDENTITY, hparams.mhc_fixed_identity);
              }
          }"""

      assert old_hparams in code, "old_hparams not found"
      code = code.replace(old_hparams, new_hparams, 1)

      old_tensors = """        layer.hc_attn_fn   = create_tensor(tn(LLM_TENSOR_HC_ATTN_FN, "weight", il), {2*n_embd, n_route}, flags);
              layer.hc_attn_fn_b = create_tensor(tn(LLM_TENSOR_HC_ATTN_FN, "bias",   il), {n_route}, flags);
              layer.hc_ffn_fn    = create_tensor(tn(LLM_TENSOR_HC_FFN_FN,  "weight", il), {2*n_embd, n_route}, flags);
              layer.hc_ffn_fn_b  = create_tensor(tn(LLM_TENSOR_HC_FFN_FN,  "bias",   il), {n_route}, flags);"""

      new_tensors = """        layer.hc_attn_fn   = create_tensor(tn(LLM_TENSOR_HC_ATTN_FN, "weight", il), {2*n_embd, n_route}, flags | TENSOR_NOT_REQUIRED);
              if (!layer.hc_attn_fn) {
                  layer.hc_attn_fn   = create_tensor(tn(LLM_TENSOR_HC_ATTN_NORM, "weight", il), {2*n_embd, n_route}, flags);
                  layer.hc_attn_fn_b = create_tensor(tn(LLM_TENSOR_HC_ATTN_NORM, "bias",   il), {n_route}, flags);
                  layer.hc_ffn_fn    = create_tensor(tn(LLM_TENSOR_HC_FFN_NORM,  "weight", il), {2*n_embd, n_route}, flags);
                  layer.hc_ffn_fn_b  = create_tensor(tn(LLM_TENSOR_HC_FFN_NORM,  "bias",   il), {n_route}, flags);
              } else {
                  layer.hc_attn_fn_b = create_tensor(tn(LLM_TENSOR_HC_ATTN_FN, "bias",   il), {n_route}, flags);
                  layer.hc_ffn_fn    = create_tensor(tn(LLM_TENSOR_HC_FFN_FN,  "weight", il), {2*n_embd, n_route}, flags);
                  layer.hc_ffn_fn_b  = create_tensor(tn(LLM_TENSOR_HC_FFN_FN,  "bias",   il), {n_route}, flags);
              }"""

      assert old_tensors in code, "old_tensors not found"
      code = code.replace(old_tensors, new_tensors, 1)

      with open("src/models/sensenova-loop.cpp", "w") as f:
          f.write(code)

      with open("src/llama-arch.cpp", "r") as f:
          arch_code = f.read()
      arch_code = arch_code.replace(
          '{ LLM_TENSOR_HC_ATTN_NORM,                           "blk.%d.hc_attn_norm" },',
          '{ LLM_TENSOR_HC_ATTN_NORM,                           "blk.%d.mhc_attn" },'
      ).replace(
          '{ LLM_TENSOR_HC_FFN_NORM,                            "blk.%d.hc_ffn_norm" },',
          '{ LLM_TENSOR_HC_FFN_NORM,                            "blk.%d.mhc_ffn" },'
      )
      with open("src/llama-arch.cpp", "w") as f:
          f.write(arch_code)
      EOF
    '';
  });

  llama-loop = pkgs.symlinkJoin {
    name = "llama-loop";
    paths = [ llamaLoopVulkan ];
    postBuild = ''
      for f in $out/bin/*; do
        mv "$f" "$out/bin/$(basename "$f")-loop"
      done
    '';
  };
in
{
  environment.systemPackages = with pkgs; [
    llamaVulkan
    llama-loop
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

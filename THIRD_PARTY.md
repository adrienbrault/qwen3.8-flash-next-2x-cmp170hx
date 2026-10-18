# Third-party attribution

Original documentation, launcher wrappers and benchmark instruments in this repository use [MIT](LICENSE), as stated in the existing license file. The runtime image, its dependencies and the checkpoint retain their respective licenses, including Apache-2.0 for the vLLM runtime code. This repository does not redistribute weights or a runtime patch bundle.

| project | source and license | role |
| --- | --- | --- |
| DominikBucko/qwen38-flash-next-2x3090 | [Runtime base](https://github.com/DominikBucko/qwen38-flash-next-2x3090), Apache-2.0 | Base runtime and Docker recipe at `4dca58f7243f3910ba072a97e7f29fcf6f5636f3`; its overlay, checkpoint integration and offload path underlie the served fork. |
| adrienbrault/vllm | [Public runtime branch](https://github.com/adrienbrault/vllm/tree/adrien/dominik-4dca58f/170hx), Apache-2.0 | Carries the Ampere port, pipeline/MTP work, offload fixes and measured settings used by this recipe. The served revision is `067236d`. |
| vLLM | [Upstream source](https://github.com/vllm-project/vllm), Apache-2.0 | Inference engine, chat API, scheduling, benchmark CLI, Marlin W4A16 MoE and Marlin W8A16 dense kernels. The runtime recipe also uses its vendor base image. |
| Upstream vLLM `PPHandler` | [vLLM source](https://github.com/vllm-project/vllm), Apache-2.0 | Upstream padding and draft-token relay behavior is backported into the runtime’s pipeline/MTP path. The supplied record does not identify an upstream pull request or commit, so none is inferred. |
| albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE | [Model card](https://huggingface.co/albucino/Qwen3.8-Flash-Next-W4A16-FP8PLE); see the model card for the checkpoint license | Served W4A16 checkpoint with the FP8 PLE table and runtime MTP files. Its model-card license text was not included in the source material. |
| Morrowmake/vllm-cmp170hx | [PLE reader design, commit `db8c7072`](https://github.com/Morrowmake/vllm-cmp170hx/commit/db8c7072), Apache-2.0 runtime fork | Idea credit for native PLE row reads using `preadv2` with `RWF_NOWAIT` and a thread pool for cold rows. No code was copied for this design credit. |
| Morrowmake/vllm-cmp170hx `thin_gemm_gluon.py` | [Source revision `701e877b`](https://github.com/Morrowmake/vllm-cmp170hx/tree/701e877b), Apache-2.0 | The engine vendors this file for a default-off experiment. This is copied runtime code, separate from the PLE reader design credit above; it is not enabled in the served policy. |
| Zanooda/deepseek-v4.1-flash-cmp170hx | [Project](https://github.com/Zanooda/deepseek-v4.1-flash-cmp170hx), patch `0019` | Prior art for spreading PP decode cohorts, credited for the idea behind `QWEN38_PP_BALANCE`. No code was copied. No source license is asserted here because the license text was not supplied. |
| amoghmunikote/cmpunlocker | [Project](https://github.com/amoghmunikote/cmpunlocker) | Host memory and PCIe unlock tooling used in the recorded setup. No setup script or driver patch is redistributed here; see that project for its license and installation instructions. |
| cachenetics/170tune | [Project](https://github.com/cachenetics/170tune) | Host GPU profile and integrity tooling used for the measurement setup. No setup script or tuning code is redistributed here; see that project for its license and instructions. |

The Docker build is delegated to the pinned runtime repository’s recipe, including its own dependency and overlay checks. Preserve that repository’s licenses and notices when distributing a built image. The attribution links above identify the supplied sources; their remote contents were not fetched during preparation.

The quality probes in [`scripts/quality/`](scripts/quality/README.md) derive from the owner’s own instruments and are original repository material under MIT. They introduce no third-party code attribution. The quality corpus is not distributed here.

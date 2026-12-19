# Local Codex images

Codex generates images through the user's own local Codex CLI and its built-in image generation tool. The service invokes the installed CLI; it never reads, copies or refreshes Codex credentials. Usage counts against the user's Codex plan.

The provider list includes provider `codex` once the local Codex CLI is signed in. It is usable (`available: true`) only when Codex is signed in (`codex login`), the `image_generation` feature is enabled and the CLI supports ephemeral `exec`; otherwise its `reason` names the missing step. Selecting Codex in **Settings → Model providers** does not change these requirements.

Codex exposes one built-in image model, `image-generation` (Codex Image). Confirm it in the Codex model list; other models cannot be added. New image example:

Example with requestId `codex-image-one`, model `codex:image-generation`, modality `image`, prompt “A ceramic cup on a linen tablecloth”.

To edit an image, add exactly one pinned `references` entry (`assetId` and `versionId`) of a PNG, JPEG or WebP image; the original asset is not modified. Codex does not generate video, speech or music, and it takes no size, quality or aspect-ratio parameters: describe framing in the prompt. The project-direct generation route does not accept Codex.

A run can take several minutes and stops after ten. Poll the original job as the [job procedure](../jobs.md) describes. Failures report the Codex service message when one is available; do not resubmit automatically.

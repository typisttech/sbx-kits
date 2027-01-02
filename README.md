# sbx kits

## Sandbox setup

```bash
sbx reset --force && \
sbx login

sbx settings set diagnostics.autoUpload no && \
sbx settings set model.server.enabled false && \
sbx settings set platform.images.useDHI true && \
sbx settings set clipboard.imagePaste true && \
sbx settings set clipboard.textCopy true && \
sbx settings set telemetry.disabled true && \
sbx settings set feature.ssh true && \
sbx daemon restart

sbx policy init balanced

sbx setup ssh remove && \
sbx setup ssh

sbx secret set openai --oauth
sbx secret set github --ref 'op://Private/XXX/token' --refresh 24h

sbx skills add mattpocock/skills \
--skill codebase-design \
--skill domain-modeling \
--skill grill-me \
--skill grill-with-docs \
--skill grilling \
--skill improve-codebase-architecture \
--skill retro \
--skill wait-what \
--skill writing-for-agents

sbx skills add cursor/plugins \
--skill correct \
--skill in-your-own-words \
--skill sharpen \
--skill tdd \
--skill technical-writing \
--skill unslop

sbx daemon restart && \
sbx diagnose

cd ~/Developer/Code
sbx env create --force
sbx env run --detach --force
sbx env exec -- bash -lc runsetup
sbx env exec -w $(pwd)/wpsecadv -- bash -lc runsetup
sbx env exec -it -- bash

KIT=go
LAYOUT="$(mktemp -d)/tt-sbx-kit-${KIT}"

docker buildx build \
    ${KIT} -f ${KIT}/${KIT}.yaml \
    -t tt-sbx-kit/${KIT}:dev \
    --output type=oci,dest=${LAYOUT},tar=false

kit-tck inspect -layout ${LAYOUT} dev
kit-tck validate -layout ${LAYOUT} dev
```

When building `agent-browser` or `gh-stack`, export `GH_TOKEN` and add `--secret id=GH_TOKEN,env=GH_TOKEN` to the build command. GitHub CLI uses it to install the skill from the same release tag as the binary.

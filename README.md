# sbx kits

```bash
sbx reset --force && \
sbx login

sbx policy init balanced

sbx settings set diagnostics.autoUpload no && \
sbx settings set model.server.enabled false && \
sbx settings set platform.images.useDHI true && \
sbx settings set clipboard.imagePaste true && \
sbx settings set clipboard.textCopy true && \
sbx settings set telemetry.disabled true && \
sbx settings set feature.ssh true && \
sbx daemon restart

sbx setup ssh remove && \
ssh setup ssh

sbx secret set openai --oauth
sbx secret set github --ref 'op://Private/XXX/token' --refresh 24h

sbx skills add mattpocock/skills \
--skill domain-modeling \
--skill grill-me \
--skill grill-with-docs \
--skill grilling \
--skill retro \
--skill handoff \
--skill wait-what \
--skill writing-for-agents

sbx skills add cursor/plugins \
--skill correct \
--skill in-your-own-words \
--skill sharpen \
--skill tdd \
--skill technical-writing \
--skill unslop

sbx skills add spf13/cli-style && \
sbx skills add spf13/go-skills --skill go && \
sbx skills add vercel-labs/agent-browser --skill agent-browser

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

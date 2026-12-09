# sbx kits

```bash
sbx reset --force

sbx policy init balanced

sbx settings set diagnostics.autoUpload no
sbx settings set model.server.enabled false
sbx settings set platform.images.useDHI true
sbx settings set telemetry.disabled true
sbx settings set feature.ssh true

sbx login
sbx secret set openai --oauth

sbx setup ssh remove
ssh setup ssh

sbx daemon restart
sbx diagnose

sbx skills add vercel-labs/agent-browser --skill agent-browser

cd ~/Developer/Code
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

# sbx kits

```bash
sbx policy init balanced

sbx env rm -f && sbx --no-input policy reset --force && sbx policy init deny-all && sbx env run -f -D --detach && sbx env exec bash -lc 'setup-scripts'


KIT=go
LAYOUT="$(mktemp -d)/tt-sbx-kit-${KIT}"

docker buildx build \
    ${KIT} -f ${KIT}/${KIT}.yaml \
    -t tt-sbx-kit/${KIT}:dev \
    --output type=oci,dest=${LAYOUT},tar=false

kit-tck inspect -layout ${LAYOUT} dev
kit-tck validate -layout ${LAYOUT} dev
```

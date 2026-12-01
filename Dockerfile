# Use Alpine as the base image
FROM alpine:latest

# Install yq and entr
RUN apk add --no-cache yq entr tini

RUN <<EOF cat >> /file-to-json
#!/bin/sh
SOURCE_FILE="\$1"
DEST_FILE="\$2"
mkdir -p "$(dirname "\$DEST_FILE")"
if [ "\$3" = "-w" ]; then
  echo "Starting in watch mode..."
  echo "\$1" | entr -n -r sh -c "/file-to-json \\"\$SOURCE_FILE\\" \\"\$DEST_FILE\\""
else
  echo -n "Converting \$SOURCE_FILE to \$DEST_FILE... "
  yq -o json eval "\$SOURCE_FILE" > "\$DEST_FILE"
  echo "ok"
fi
EOF
RUN chmod a+x /file-to-json

RUN <<EOF cat >> /file-to-yaml
#!/bin/sh
SOURCE_FILE="\$1"
DEST_FILE="\$2"
mkdir -p "$(dirname "\$DEST_FILE")"
if [ "\$3" = "-w" ]; then
  echo "Starting in watch mode..."
  echo "\$1" | entr -n -r sh -c "/file-to-yaml \\"\$SOURCE_FILE\\" \\"\$DEST_FILE\\""
else
  echo -n "Converting \$SOURCE_FILE to \$DEST_FILE... "
  cat "\$SOURCE_FILE" | yq -e -P - > "\$DEST_FILE"
  echo "ok"
fi
EOF
RUN chmod a+x /file-to-yaml

RUN <<EOF cat >> /dir-to-json
#!/bin/sh
SOURCE_DIR="\$1"
DEST_DIR="\$2"
if [ "\$3" = "-w" ]; then
  echo "Starting in watch mode..."
  ls "\$SOURCE_DIR"/*.yaml | entr -n -r sh -c "/dir-to-json \\"\$SOURCE_DIR\\" \\"\$DEST_DIR\\""
else
  for file in "\$SOURCE_DIR"/*.yaml; do
    basefile=\$(basename "\$file" .yaml)
    /file-to-json \$file "\$DEST_DIR/\$basefile.json"
  done
fi
EOF
RUN chmod a+x /dir-to-json

RUN <<EOF cat >> /dir-to-yaml
#!/bin/sh
SOURCE_DIR="\$1"
DEST_DIR="\$2"
if [ "\$3" = "-w" ]; then
  echo "Starting in watch mode..."
  ls "\$SOURCE_DIR"/*.json | entr -n -r sh -c "/dir-to-yaml \\"\$SOURCE_DIR\\" \\"\$DEST_DIR\\""
else
  for file in "\$SOURCE_DIR"/*.json; do
    basefile=\$(basename "\$file" .json)
    /file-to-yaml \$file "\$DEST_DIR/\$basefile.yaml"
  done
fi
EOF
RUN chmod a+x /dir-to-yaml

ENTRYPOINT ["/sbin/tini", "--"]
{{/*
The image reference. The Deployment and the migration Job must resolve to the
same image. The Job used to render repository:tag while the Deployment rendered
repository@digest, so the pre-upgrade hook migrated with an old image.
*/}}
{{- define "courier.image" -}}
{{- if .Values.image.digest -}}
{{- if not (regexMatch "^sha256:[0-9a-f]{64}$" .Values.image.digest) -}}
{{- fail (printf "image.digest is %q, not sha256:<64 hex> — refusing to render repository@not-a-digest" .Values.image.digest) -}}
{{- end -}}
{{ .Values.image.repository }}@{{ .Values.image.digest }}
{{- else -}}
{{ .Values.image.repository }}:{{ .Values.image.tag }}
{{- end -}}
{{- end -}}

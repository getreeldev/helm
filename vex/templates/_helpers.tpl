{{- define "reel-vex.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/* Cut at 54 so that "-postgres" still fits in a 63-character name. */}}
{{- define "reel-vex.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 54 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 54 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 54 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{- define "reel-vex.postgresName" -}}
{{- include "reel-vex.fullname" . }}-postgres
{{- end }}

{{- define "reel-vex.selectorLabels" -}}
app.kubernetes.io/name: {{ include "reel-vex.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "reel-vex.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{ include "reel-vex.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "reel-vex.postgresImage" -}}
{{- printf "%s:%s" .Values.postgres.image.repository (toString .Values.postgres.image.tag) }}
{{- end }}

{{/*
The feed list: your own config, or the shipped one less feeds.disabled.
*/}}
{{- define "reel-vex.config" -}}
{{- if .Values.config }}
{{- if .Values.feeds.disabled }}
{{- fail "set config or feeds.disabled, not both: a config of your own already says which feeds run." }}
{{- end }}
{{- .Values.config }}
{{- else if .Values.feeds.disabled }}
{{- $cfg := .Files.Get "files/config.yaml" | fromYaml }}
{{- $known := list }}
{{- $keep := list }}
{{- range $cfg.adapters }}
{{- $known = append $known .id }}
{{- if not (has .id $.Values.feeds.disabled) }}
{{- $keep = append $keep . }}
{{- end }}
{{- end }}
{{- range .Values.feeds.disabled }}
{{- if not (has . $known) }}
{{- fail (printf "feeds.disabled: no feed has the id %q. The ids are: %s" (toString .) (join ", " $known)) }}
{{- end }}
{{- end }}
{{- if not $keep }}
{{- fail "feeds.disabled leaves no feed at all, and reel-vex does not start without one." }}
{{- end }}
{{- set $cfg "adapters" $keep | toYaml }}
{{- else }}
{{- .Files.Get "files/config.yaml" }}
{{- end }}
{{- end }}

{{/* Refuse an install that cannot work, saying what to set. */}}
{{- define "reel-vex.validate" -}}
{{- $v := .Values }}
{{- if not (or $v.adminToken $v.existingAdminSecret) }}
{{- fail "adminToken or existingAdminSecret is required: without a token anybody who reaches the API can start an ingest. Generate one with `openssl rand -hex 32`." }}
{{- end }}
{{- if $v.postgres.enabled }}
{{- if not (or $v.postgres.password $v.postgres.existingSecret) }}
{{- fail "postgres.password or postgres.existingSecret is required for the bundled database." }}
{{- end }}
{{- if or $v.database.url $v.database.existingSecret }}
{{- fail "database.url or database.existingSecret is set while postgres.enabled is true. To use your own database, set postgres.enabled=false." }}
{{- end }}
{{- else if not (or $v.database.url $v.database.existingSecret) }}
{{- fail "postgres.enabled is false, so set database.url or database.existingSecret to your own database." }}
{{- end }}
{{- if and $v.ingest.enabled (gt (int $v.replicaCount) 1) }}
{{- fail "replicaCount is over 1 and ingest.enabled is true: one database takes one ingest at a time. Run one release that ingests and another with ingest.enabled=false and several replicas." }}
{{- end }}
{{- if and $v.ingress.enabled (not $v.ingress.host) }}
{{- fail "ingress.enabled is true, so set ingress.host." }}
{{- end }}
{{- end }}

global:
  resolve_timeout: 5m
  slack_api_url: {{ ansible_slack_webhook_url }}


route:
  receiver: 'slack-default'
  group_by: ['alertname', 'cluster', 'service']
  group_wait: 10s
  group_interval: 10s
  repeat_interval: 1h
  
  routes:
    - match:
        severity: critical
      receiver: 'slack-critical'
      continue: true
    - match:
        severity: warning
      receiver: 'slack-default'

receivers:
  # --- DEFAULT RECEIVER (Handles Warnings/Resolved) ---
  - name: 'slack-default'
    slack_configs:
      - channel: '#sre-alerts'
        send_resolved: true
        icon_emoji: ':bell:'
        
        title: |-
          {% raw %}{{ if eq .Status "firing" }}{% endraw %}:warning: [FIRING:{% raw %}{{ .Alerts.Firing | len }}{% endraw %}] {% raw %}{{ .GroupLabels.alertname }}{% endraw %}{% raw %}{{ else }}{% endraw %}:white_check_mark: [RESOLVED] {% raw %}{{ .GroupLabels.alertname }}{% endraw %}{% raw %}{{ end }}{% endraw %}
        
        text: |-
          {% raw %}{{ range .Alerts }}{% endraw %}
          *Alert:* {% raw %}{{ .Labels.alertname }}{% endraw %}
          *Instance:* {% raw %}{{ .Labels.instance }}{% endraw %}
          *Severity:* {% raw %}{{ .Labels.severity | toUpper }}{% endraw %}
          *Status:* {% raw %}{{ .Status | toUpper }}{% endraw %}

          *Description:* {% raw %}{{ .Annotations.description }}{% endraw %}
          *Summary:* {% raw %}{{ .Annotations.summary }}{% endraw %}

          *Started At:* {% raw %}{{ .StartsAt.Format "2006-01-02 15:04:05" }}{% endraw %}
          {% raw %}{{ if eq .Status "resolved" }}{% endraw %}*Ended At:* {% raw %}{{ .EndsAt.Format "2006-01-02 15:04:05" }}{% endraw %}{% raw %}{{ end }}{% endraw %}

          *Labels:*
          {% raw %}{{ range .Labels.SortedPairs }}{% endraw %}  • {% raw %}{{ .Name }}{% endraw %}: {% raw %}{{ .Value }}{% endraw %}
          {% raw %}{{ end }}{% endraw %}
          {% raw %}{{ end }}{% endraw %}
        
        color: |-
          {% raw %}{{ if eq .Status "firing" }}{% endraw %}warning{% raw %}{{ else }}{% endraw %}good{% raw %}{{ end }}{% endraw %}

  # --- CRITICAL RECEIVER (Handles Critical Alerts) ---
  - name: 'slack-critical'
    slack_configs:
      - channel: '#sre-alerts'
        send_resolved: true
        icon_emoji: ':rotating_light:'
        
        title: |-
          {% raw %}{{ if eq .Status "firing" }}{% endraw %}:rotating_light: [CRITICAL:{% raw %}{{ .Alerts.Firing | len }}{% endraw %}] {% raw %}{{ .GroupLabels.alertname }}{% endraw %}{% raw %}{{ else }}{% endraw %}:white_check_mark: [RESOLVED] {% raw %}{{ .GroupLabels.alertname }}{% endraw %}{% raw %}{{ end }}{% endraw %}
        
        text: |-
          {% raw %}{{ range .Alerts }}{% endraw %}
          *Alert:* {% raw %}{{ .Labels.alertname }}{% endraw %}
          *Instance:* {% raw %}{{ .Labels.instance }}{% endraw %}
          *Severity:* {% raw %}{{ .Labels.severity | toUpper }}{% endraw %}
          *Status:* {% raw %}{{ .Status | toUpper }}{% endraw %}

          *Description:* {% raw %}{{ .Annotations.description }}{% endraw %}
          *Summary:* {% raw %}{{ .Annotations.summary }}{% endraw %}

          *Started At:* {% raw %}{{ .StartsAt.Format "2006-01-02 15:04:05" }}{% endraw %}
          {% raw %}{{ if eq .Status "resolved" }}{% endraw %}*Ended At:* {% raw %}{{ .EndsAt.Format "2006-01-02 15:04:05" }}{% endraw %}{% raw %}{{ end }}{% endraw %}

          *Labels:*
          {% raw %}{{ range .Labels.SortedPairs }}{% endraw %}  • {% raw %}{{ .Name }}{% endraw %}: {% raw %}{{ .Value }}{% endraw %}
          {% raw %}{{ end }}{% endraw %}
          {% raw %}{{ end }}{% endraw %}
        
        color: |-
          {% raw %}{{ if eq .Status "firing" }}{% endraw %}danger{% raw %}{{ else }}{% endraw %}good{% raw %}{{ end }}{% endraw %}

inhibit_rules:
  - source_match:
      severity: 'critical'
    target_match:
      severity: 'warning'
    equal: ['alertname', 'cluster', 'service']

templates: []
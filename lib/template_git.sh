# Shared by cn-doctor and cn-warm. Only print commands with known public URLs:
# a CN_WARM_REPOS override or Git's error text may contain credentials.
CN_SDK_TEMPLATE=https://gitlab.cloud.codenow.com/codenow-dev/demo-tenant/codenow-langchain-agent-sdk.git
CN_ADK_TEMPLATE=https://gitlab.cloud.codenow.com/codenow-dev/demo-tenant/demo-tenant-adk-based-agent.git
CN_WARM_REPOS_DEFAULT="$CN_SDK_TEMPLATE $CN_ADK_TEMPLATE"

template_git_noninteractive() {
  export GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never GIT_ASKPASS=/bin/false
  if [ -z "${GIT_SSH_COMMAND:-}${GIT_SSH:-}" ]; then
    export GIT_SSH_COMMAND="ssh -o BatchMode=yes"
  fi
}

template_git_hint() {
  local url="$1"
  say "Git cannot prompt in cn-warm. Check the repository URL, network and read access."
  say "If Git asks for a login, use Git Credential Manager in this shell or a temporary credential cache."
  case "$url" in
    "$CN_SDK_TEMPLATE"|"$CN_ADK_TEMPLATE")
      say "On Linux/WSL without a helper, cache credentials in memory for 8 hours, then sign in once:"
      printf '%s\n' "git config --global credential.https://gitlab.cloud.codenow.com.helper 'cache --timeout=28800'" \
        "git ls-remote $url HEAD" \
        "GIT_TERMINAL_PROMPT=0 git ls-remote $url HEAD"
      ;;
    *) say "Run git ls-remote <template-url> HEAD for the failing CN_WARM_REPOS entry, without its #ref." ;;
  esac
  say "Retry cn-doctor, then cn-warm. Git access is separate from the pip index."
}

template_git_report() {
  local repo url rc first_failure="" n=0 label
  local repos="${CN_WARM_REPOS:-$CN_WARM_REPOS_DEFAULT}"
  for repo in $repos; do
    url="${repo%%#*}"
    n=$((n + 1))
    case "$url" in
      "$CN_SDK_TEMPLATE") label="SDK" ;;
      "$CN_ADK_TEMPLATE") label="Google ADK" ;;
      *) label="CN_WARM_REPOS entry $n" ;;
    esac
    rc=0
    (template_git_noninteractive; run_limited 10 git ls-remote -- "$url" HEAD) || rc=$?
    if [ "$rc" = 0 ]; then
      say "Git: $label template readable without prompting"
    else
      [ -n "$first_failure" ] || first_failure="$url"
      if [ "$rc" = 124 ]; then note "Git: $label template check timed out after 10 s"
      else note "Git: cannot read $label template without prompting (git exit $rc)"; fi
    fi
  done
  if [ -n "$first_failure" ]; then template_git_hint "$first_failure"; fi
}

# gco - interactive branch switcher using fzf
branch=$(
  (git branch --all --format='%(refname:short)' | grep -v '/HEAD$' || true) |
    fzf
) || exit 0

if [ -n "$branch" ]; then
  if git show-ref --verify --quiet "refs/heads/$branch"; then
    git checkout "$branch"
  else
    # Strip the remote prefix (`origin/foo` -> `foo`) so git creates a tracking
    # branch instead of detaching HEAD.
    git checkout "${branch#*/}"
  fi
fi

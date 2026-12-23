# Sourced by each case's fixture.sh: the toolshed repo on main, with ./bin/git beside it.

shared=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

# Apple's /usr/bin/git fails inside the macOS sandbox, so ./bin comes first on the eval's PATH.
mkdir bin
if [ -x /opt/homebrew/bin/git ]; then
  printf '#!/bin/sh\nexec /opt/homebrew/bin/git "$@"\n' > bin/git
  chmod +x bin/git
fi

export GIT_AUTHOR_DATE='2026-11-30T10:00:00Z' GIT_COMMITTER_DATE='2026-11-30T10:00:00Z'
git init -q -b main .
git config user.name eval
git config user.email eval@example.com
printf '/bin/\n' >> .git/info/exclude
printf '__pycache__/\n' > .gitignore

cp -R "$shared/toolshed/." .
git add .gitignore README.md migrations toolshed/*.py toolshed/api toolshed/templates tests/__init__.py tests/support.py
git commit -qm 'feat: lend, reserve and return items'
git add tests
git commit -qm 'test: cover loans, reservations and renewals'
git add .
git commit -qm 'feat: run the nightly jobs from cron'

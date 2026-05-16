# claude-jj-commit

Claude Code hooks that automatically commit working-copy changes on
`Stop`, `SubagentStop`, and `TaskCompleted` events. Works with both
[jj](https://github.com/jj-vcs/jj) and [git](https://git-scm.com/)
repositories.

# Installation

1. Clone this repository
2. Add the following to `~/.claude/settings.json`:

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "/this-repo-path/auto-commit.sh",
            "timeout": 30
          }
        ]
      }
    ],
    "SubagentStop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "/this-repo-path/auto-commit.sh",
            "timeout": 30
          }
        ]
      }
    ],
    "TaskCompleted": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "/this-repo-path/auto-commit.sh",
            "timeout": 30
          }
        ]
      }
    ]
  }
}
```

# Non-repo directories

The script exits without doing anything when run outside a jj or git
repository.

# Shared ASC-related instructions

Use [.agents/skills/asc-upstream-sync/SKILL.md](.agents/skills/asc-upstream-sync/SKILL.md)
as a general source of truth about ASC implementations (documents how it works,
when to use what, and what gaps remain.

For project operations such as tests, builds, services, and deployments, read and
follow [.agents/skills/asc-actions-priority/SKILL.md](.agents/skills/asc-actions-priority/SKILL.md).

For every task that creates, changes, proposes, or reviews ASC code in this
project, read and follow [.agents/skills/asc-author-code/SKILL.md](.agents/skills/asc-author-code/SKILL.md)
before beginning the code work or review, including code examples in responses.
This is required even when the skill is not automatically selected or the
change seems small.

Use the current builder templates and review the applicable anti-pattern
records before editing and again against the final changes. Follow the code
skill's guidance for locating these sources. Keep these requirements active
throughout the task; revisit the sources when scope changes. Pass this
requirement to any delegated agent working on ASC code.

The README defines ASC concepts and scope. Direct user instructions take
precedence over this guidance. Historical changelogs are context, not automatic
authorization to implement their proposals.

When a task adds or references shared guidance needed in ASC instances, inspect
its installation and upgrade path and make the necessary installer, verification,
and documentation changes as part of the task. Preserve instance-owned files;
do not defer a needed installer change merely because the task began as docs work.

For ASC documentation, README proposals, changelogs, and project instructions,
read and follow [.agents/skills/asc-author-docs/SKILL.md](.agents/skills/asc-author-docs/SKILL.md).
For the mother repository's main README, preserve human-written text through
adjacent dated proposals unless the user explicitly authorizes a direct rewrite.

Before changing or publishing public mother content, or preparing a transfer
from a client instance, read and follow
[.agents/skills/asc-mother-guard/SKILL.md](.agents/skills/asc-mother-guard/SKILL.md).
Client-identifying information, private search lists, agreements, and plans stay
in the owning client repository. Keep instance-specific policies and knowledge
in that instance; only generic, reusable changes belong in the mother.

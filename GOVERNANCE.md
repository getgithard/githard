# Governance

## How decisions get made

GitHard has one maintainer today, James Conway (@jamesconwaydev), who makes the final call. Most decisions happen in public, in pull requests and issues. A change merges when it meets the review standards in [CONTRIBUTING.md](CONTRIBUTING.md) and its checks pass. Anything bigger, such as a new skill or a change to how the project runs, starts as an issue or a discussion, and the reasoning stays in that thread.

## Roles

| Role | Who | What they do |
|---|---|---|
| Lead maintainer | @jamesconwaydev | Sets direction, reviews and merges PRs, cuts releases, owns the getgithard org, its settings and githard.dev |
| Reviewer and backup org owner | @foothillsdigital | Reviews every PR before it merges, and holds owner access to the getgithard org, so the project can carry on if the lead maintainer can't |
| Maintainer | none yet | Reviews and merges PRs, triages issues, answers security reports |
| Contributor | anyone | Opens issues, discussions and PRs. See [CONTRIBUTING.md](CONTRIBUTING.md) |

How to become a maintainer: after several merged PRs and reviews, a maintainer suggests it in a discussion, and the lead maintainer decides.

Claude Code does much of the day-to-day GitHub work under the lead maintainer's account, following the same rules as everyone else in [CONTRIBUTING.md](CONTRIBUTING.md). It merges only on passing checks, and asks before anything that touches money, legal questions, account settings or people.

## If someone can't continue

The project should keep going if any one person is lost, within a week. Here's where that stands:

- Two people own the getgithard org: @jamesconwaydev and @foothillsdigital, since 1 Dec 2026. Either one can manage the repos, merge, publish releases and add maintainers, so the GitHub side doesn't depend on one person.
- 2FA is required for every org member.
- githard.dev and its Cloudflare account are still in one person's hands (@jamesconwaydev). If they're lost, the code and releases carry on at github.com/getgithard, and the site can be republished from [getgithard/githard-site](https://github.com/getgithard/githard-site) under a new domain.

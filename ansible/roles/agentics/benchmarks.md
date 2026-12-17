# Agent and skill benchmarks

On 2026-12-16, three rounds of tuning reduced the combined size of the expanded
catalog's 87 entry files from 207,435 to 92,043 tokens (55.6%). Most tasks use
only a few files. In the broadest routing exercise the mean selected agent and
skill cost fell from 2,433 to 1,602 tokens (34.2%).

The [inventory](entries.csv) records every entry at each stage, including
unchanged controls. See [maintenance](README.md) for where the files live and
what happens during updates.

## How to read the numbers

| Snapshot                | Agents | Skills | Discovery tokens | All entry files |
| ----------------------- | -----: | -----: | ---------------: | --------------: |
| Original, reconstructed |      7 |     62 |            3,793 |         172,459 |
| Expanded, before tuning |     10 |     77 |            5,327 |         207,435 |
| Specialists             |     10 |     77 |            4,387 |         178,126 |
| Writing                 |     10 |     77 |            4,161 |         159,730 |
| Catalog                 |     10 |     77 |            3,217 |          92,043 |

The original agent prompts were reconstructed by reversing the first additions
and matching the seven earlier file sizes. Each later round started with the
preceding round's final files. The inventory pairs `entry_` and `discovery_`
columns with the snapshot names above. A blank means the entry did not exist.
The source column describes the final installation.

- **Discovery** sums each name and trimmed description, joined with a spaced em
  dash and terminated by a newline. This estimates the cost of presenting the
  full catalog. Host formatting, filtering and caching can change it.
- **Entry** counts a complete agent or skill file including frontmatter. The
  selected cost adds at most one agent and one primary skill, with zero for an
  empty slot. An assigned cost counts one designated entry even if a router
  would have selected something else.
- **Answer** counts the visible response. Counts use offline `bpe-lite` with
  `openai-o200k`. Means use unrounded observations. No measurement includes
  tool calls, subsequent reference reads, hidden context, billing or latency.

Compare task costs within a round. The three rounds use different tasks and
sampling rules. Their percentage reductions cannot be added or compounded.

## Round 1. Add and separate specialists

Three new agents divided the work. PE owns reusable provisioning and pre-rollout
instrumentation. QA verifies outcomes independently. RCA reconstructs past
incidents from supplied evidence. SRE retains active operations. SWE implements
focused changes and evaluators. SWE-P reviews architecture. TW and SWE-S gained
specialist handoffs. The integration also added 15 skills.

| Work                                     | Skills                                                                                       | How they were installed            |
| ---------------------------------------- | -------------------------------------------------------------------------------------------- | ---------------------------------- |
| Automation and infrastructure            | `write-content`, `write-module`, `opentofu`                                                  | Shortened in this round            |
| Kubernetes diagnosis                     | `k8s-workload-troubleshooting`, `k8s-network-troubleshooting`, `k8s-storage-troubleshooting` | Shortened in this round            |
| Observability                            | `promql`, `loki`, `prometheus-label-strategy`                                                | Shortened in this round            |
| Trace review                             | `error-discovery`                                                                            | Shortened in this round            |
| Documentation, diagrams and architecture | `doc-coauthoring`, `drawio`, `improve-codebase-architecture`                                 | Short local entries from the start |
| History and trace checks                 | `commit-archaeologist`, `write-code-eval`                                                    | Direct vendor links                |

The 15 entries together went from 33,303 to 4,054 tokens. Each configuration
used fresh same-model workers for 24 core tasks and 10 challenge cases. A second
worker independently routed the core tasks. Selected costs use the first pass
plus the challenges. After narrowing the workload trigger, the core tasks were
rerun. The ten challenge answers were retained because none used that skill.

| Measurement                       | Original | Expanded | Specialists |
| --------------------------------- | -------: | -------: | ----------: |
| Acceptance criteria passed        |    34/34 |    34/34 |       34/34 |
| Same agent in both routing passes |    21/24 |    22/24 |       24/24 |
| Mean selected tokens              |    2,784 |    3,103 |       1,522 |
| Median selected tokens            |    3,477 |    3,278 |       1,350 |
| Mean answer tokens                |       80 |       78 |          79 |

Checks included running generated trace predicates against fixtures, parsing
Ansible YAML and draw.io XML, checking OpenTofu addresses and offline formatting,
checking arithmetic and timestamps, and reviewing answers against task criteria.
PromQL and LogQL received text review only. All configurations reached the score
ceiling, so this round demonstrated lower cost and greater routing agreement.

Both final routing passes matched all 15 specialist cases and avoided those
skills on the other nine core tasks. Workload diagnosis stopped competing for
static deployment reviews. Pre-rollout label design moved to PE.

## Round 2. Separate writing and engineering responsibilities

TW retained documentation, review and commit workflows. SWE-S retained its
three engineering tiers, testing, escalation and approval rules. Humanizer
preserves voice, Stop Slop cuts filler and scores prose, Unslop handles saved
profiles and audits, and Mintlify handles platform-specific work. Ordinary
copyedits can stay with TW. The six files fell from 22,262 to 3,866 tokens.

Workers made two routing passes over 30 tasks and one over eight additional
cases. The separate answer exercise assigned one entry to each of 38 prompts.
Reviewers split the randomized pairs and scored each answer against its criterion.

| Measurement                                  | Specialists | Writing |
| -------------------------------------------- | ----------: | ------: |
| Acceptance criteria passed                   |       36/38 |   38/38 |
| Mean assigned entry tokens                   |       3,872 |   1,056 |
| Mean selected tokens across 68 routes        |       5,501 |   1,796 |
| Mean answer tokens                           |       70.68 |   70.63 |
| More than one prose editor considered        |       10/14 |    0/14 |
| Intended primary prose editor                |       12/14 |   14/14 |
| Mintlify chosen on generic API or wiki tasks |         4/4 |     0/4 |

Both explicit Mintlify cases still selected it. TW addressed the risk of a
reversed staged change after an isolated commit. SWE-S distinguished a harmless
unused import from a blocking issue. Reviewers preferred seven revised answers
and six originals, with 25 ties. Unslop retained command guidance but lost the
upstream argument hint in its portable metadata. Editor menus were not tested.

## Round 3. Review the full catalog

The last pass changed four agents and 30 skills. Ghostwriter gained a specific
self-evaluation trigger and clearer attribution rules. Universal Janitor
separated audit from cleanup. SWE shortened implementation and regression
guidance. SRE preserved the distinct gates for repository edits, live reads
and mutations. Tools and delegation lists stayed unchanged in this pass.

Four local skills changed in place. Dragoon covers device targeting, GitHub
Actions Hardening covers workflow trust, Project Verification creates a reusable
workflow and Quality Gates reviews a completed diff. Twenty-six new local
entries cover Cloudflare, UI and diagram tooling, planning, testing, debugging,
review and Git workflows. Detailed material stays upstream. The original
`requesting-code-review` and `using-superpowers` directories were retained
because sibling workflows link to their files.

The routing exercise used 95 prompts twice per configuration. It covered all
87 entries, with 11 prompts scored for a particular agent. The separate
67-prompt exercise covered all 34 changed entries and four unchanged controls
(PE, QA, RCA and SWE-P). It excluded the two withheld replacements.

| Measurement                                | Writing | Catalog |
| ------------------------------------------ | ------: | ------: |
| Acceptance criteria passed                 |   63/67 |   67/67 |
| Intended agent                             |   18/22 |   22/22 |
| Intended primary skill, including no skill | 188/190 | 189/190 |
| Intended primary skill on specialist tasks | 162/162 | 162/162 |
| Same primary skill in both passes          |   95/95 |   94/95 |
| Routes with a competing skill              |  15/190 |  12/190 |
| Total alternative skills named             |      23 |      13 |
| Mean selected tokens                       |   2,433 |   1,602 |
| Median selected tokens                     |   1,722 |     980 |
| Mean assigned entry tokens                 |   2,222 |     407 |
| Mean answer tokens                         |    94.4 |    86.8 |

The changed files fell from 79,272 to 11,585 tokens. Original answers missed
criteria on singleton disruption, image pinning, sanitized migration discovery
and discount edge cases. Reviewers preferred ten revised answers and six
originals, with 51 ties. One routine parser fix split the two final selectors
on whether to use test-driven development. Design skills, skill authoring and
the explicit `grill-me` alias for `grilling` still overlap.

### What happens when a skill reads its upstream guide?

The 26 new local entries were selected on 57 of the 190 final routes. Holding
those choices fixed, the table adds a fraction of each corresponding original
entry's token count. This models additional reading. It does not measure what
an editor actually loaded. Both versions may also need other reference files.

| Share of upstream entry read when selected | Mean tokens | Change from 2,433 |
| ------------------------------------------ | ----------: | ----------------: |
| None                                       |       1,602 |            −34.2% |
| One quarter                                |       1,818 |            −25.3% |
| Half                                       |       2,034 |            −16.4% |
| All                                        |       2,466 |             +1.4% |

## Later addition. tstack PR workflows

On 2026-12-17, four bundled skills replaced seven
[tstack](https://github.com/t3dotgg/tstack) entries. `ship` merges `file-pr`,
`full-stop` and `full-send`. `council` merges `council` and `sol-loop`.
`babysit` replaces `babysit-pr` and its polling script with `gh pr checks --watch`
and `gh event listen`. `modernize` is condensed. Model attribution and T3 Code
tools were removed. `catch-up`, `takeover` and `leaving-pr-comments` were not
imported. Their comment rules moved into `babysit`. These entries are not in the
[inventory](entries.csv), whose snapshots predate them.

| Measurement                               | tstack | Bundled |
| ----------------------------------------- | -----: | ------: |
| Entries                                   |      7 |       4 |
| Entry tokens                              |  4,159 |   2,000 |
| Discovery tokens                          |    144 |     153 |
| Intended primary skill, new-skill prompts |      — |   18/18 |
| Intended primary skill, neighbor controls |      — |   10/10 |
| No skill on "Full stop." used as emphasis |      — |     2/2 |

Two independent routing passes used the 81-entry catalog and 16 prompts. Nine
prompts targeted the new skills. Five targeted `gh-fix-ci`,
`gh-address-comments`, `requesting-code-review`, `receiving-code-review` and
`quality-gates`. The rest were tasks that should load no skill, or should not
load `modernize`. A routine rebase never selected `modernize`. One pass chose
`finishing-a-development-branch` for it. No answers were scored.

## How to repeat the comparison

1. Snapshot the installed entries, tool and delegation lists, vendor revisions
   and catalog descriptions outside tracked source. Record the model, tokenizer,
   response limit and any references the worker may read.
2. Define each prompt's intended owner and observable acceptance criterion
   before scoring. Include a neighboring task and a case needing no specialist.
   For example, use an unbound PVC, a Service with no endpoints and a static
   manifest review to distinguish three different decisions.
3. Route each prompt twice in independent contexts with only names and
   descriptions. Record the agent, primary skill and other skills that could
   perform the same job. Count agreement separately from correct selection.
4. Compare matched answers under the same constraints. Prefer executable checks
   on isolated fixtures where possible. For judgment calls shuffle A and B per
   pair, hide the version labels, grade both individually, then record a winner
   or tie with evidence. Report failures even when aggregate scores improve.
5. Check the installed paths, reference files, metadata and role mappings.
   Repeat affected cases after changes. Reserve new cases for a final check.
   Record additional reference reads separately if estimating runtime cost.

These runs used short, batched simulations with one answer per case per
configuration. The later rounds used one blinded judgment per pair. Some
prompts informed revisions and affected cases were rerun. The results do not
establish statistical equivalence, complete workflow coverage, native editor
selection, remote sync or production reliability.

The role checks used temporary homes and prelinked fixtures. A separate
update-mode check used 48 checkout links and 25 mock vendor links with Git
fetching disabled. It reported zero changes and zero failures. This verifies
the link mapping, leaving actual upstream updates and fresh installs untested.

# itsyclaude

A tiny macOS menu bar app that monitors your Claude Code usage in real time —
inspired by [Itsycal](https://github.com/sfsam/Itsycal)'s minimal menu bar
footprint and [Claude-Code-Usage-Monitor](https://github.com/Maciek-roboblog/Claude-Code-Usage-Monitor)'s
analytics.

## Features

- **Live menu bar indicator** — pick what to display: percent of plan, tokens,
  cost, burn rate, or time remaining. Icon and text recolor as usage climbs
  (green → yellow → orange → red).
- **5-hour rolling session view** — token / cost / message progress bars with
  projection overlay.
- **Burn rate & projections** — tokens per minute, cost per hour, projected
  total at session end, projected runout time.
- **Daily and monthly totals** — full history of every session you've ever run.
- **Plan presets** — Pro, Max5, Max20, plus a Custom plan whose token limit is
  auto-detected via P90 of your completed sessions.
- **Native notifications** — alerts at 80% / 100% of plan limits with a 24h
  cooldown.
- **Per-model breakdown** — see token spend split across Opus / Sonnet / Haiku.

## Installation

Requires macOS 13+ and Swift 5.9+.

```sh
git clone https://github.com/ohdoyoel/itsyclaude.git
cd itsyclaude
./build.sh release
open itsyclaude.app
```

The app reads JSONL usage logs Claude Code writes to `~/.claude/projects/` —
no API keys, no network calls.

## How it works

itsyclaude reimplements the core analytics from Claude-Code-Usage-Monitor
in pure Swift:

- `Core/JSONLReader.swift` — recursively scans `~/.claude/projects/**/*.jsonl`,
  dedupes on `messageId:requestId`.
- `Core/SessionAnalyzer.swift` — buckets entries into 5-hour blocks aligned to
  hour boundaries, with gap detection.
- `Core/Pricing.swift` — per-model pricing for input / output / cache create /
  cache read tokens.
- `Core/P90Calculator.swift` — 90th-percentile token limit across completed
  sessions for the Custom plan.
- `Core/BurnRate.swift` — tokens-per-minute and cost-per-hour, plus runout
  projection against the active plan.
- `Monitoring/FileWatcher.swift` — debounced FSEvents stream so we refresh
  promptly without thrashing on every Claude Code write.

## Credits

- [sfsam/Itsycal](https://github.com/sfsam/Itsycal) — design inspiration.
- [Maciek-roboblog/Claude-Code-Usage-Monitor](https://github.com/Maciek-roboblog/Claude-Code-Usage-Monitor)
  — analytics, pricing tables, and plan limits.

## License

MIT.

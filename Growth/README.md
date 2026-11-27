# OmniSift Growth System

This folder turns the growth plan into repeatable files and scripts.

## Launch Playbook

- `Growth/search-submission-checklist.md`: Google Search Console and Bing Webmaster Tools checklist.
- `Growth/auto-growth-geo-plan.md`: strategy notes for the automated promotion and GEO system.

## Current Public Positioning

OmniSift should be described as: collect a week of scattered AI and web fragments, then turn them into judgments, knowledge gaps, and three concrete next actions. Keep pricing public as Free 5 AI processing uses per day plus the first review after 4 cards; Pro adds weekly reviews, AI star-map organization, 50 uses per day, and 12 weeks of local history at ¥12/month or ¥68/year.

## Commands

Run from the repository root:

```bash
node Growth/scripts/check_geo_readiness.mjs
node Growth/scripts/generate_growth_pack.mjs
node Growth/scripts/weekly_report.mjs
node Growth/scripts/publish_queue.mjs
node Growth/scripts/social_opportunity_radar.mjs
node Growth/scripts/reddit_opportunity_radar.mjs # compatibility alias for the social radar
```

Optional week override:

```bash
node Growth/scripts/generate_growth_pack.mjs 2026-W22
node Growth/scripts/weekly_report.mjs 2026-W22
```

## What Gets Generated

- `Growth/dist/<week>/`: weekly blog, social, video, and keyword drafts
- `Growth/dist/geo-readiness-report.md`: technical GEO/SEO check output
- `Growth/metrics/<week>.md`: manual weekly metrics template
- `Growth/outbox/day-<n>.md`: promotion posts queued for a launch day
- `Growth/outbox/social-opportunities/<date>.md`: daily X and Reddit conversation opportunity report

Generated files are ignored by Git by default. The GitHub Actions workflow uploads them as artifacts for review.

## Operating Rule

This system is dry-run by default. To publish automatically, connect a compliant publisher such as Make, Zapier, n8n, or an official platform API through `PROMOTION_WEBHOOK_URL`, then set `PROMOTION_PUBLISH_MODE=webhook` in GitHub Actions variables. Do not use Buffer for X publishing, and do not use browser automation to bypass platform rate limits, bot detection, CAPTCHA, or account safety systems.

X and Reddit are discovery-only for now. Use the radar report to find relevant conversations and draft useful personal-account replies, then manually review thread fit and community rules before posting. Do not auto-comment.

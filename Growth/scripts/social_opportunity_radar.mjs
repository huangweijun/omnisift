#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";

const root = process.cwd();
const policyPath = path.join(root, "Growth", "promotion-policy.json");
const seedPath = path.join(root, "Growth", "sources", "social-opportunity-seeds.json");
const outboxDir = path.join(root, "Growth", "outbox", "social-opportunities");
const reportDate = process.env.SOCIAL_RADAR_DATE || new Date().toISOString().slice(0, 10);
const userAgent = process.env.REDDIT_USER_AGENT || "OmniSiftGrowthRadar/1.0";
const redditClientId = process.env.REDDIT_CLIENT_ID || "";
const redditClientSecret = process.env.REDDIT_CLIENT_SECRET || "";
const redditAccessToken = process.env.REDDIT_ACCESS_TOKEN || "";

const policy = JSON.parse(fs.readFileSync(policyPath, "utf8"));
const seeds = JSON.parse(fs.readFileSync(seedPath, "utf8"));
const discovery = policy.approvalPolicy?.conversationDiscovery || {};
const redditDiscovery = discovery.reddit || {};
const xDiscovery = discovery.x || {};
const redditSeeds = seeds.reddit || {};
const xSeeds = seeds.x || {};
const seedSubreddits = redditDiscovery.seedSubreddits || redditSeeds.seedSubreddits || [];
const redditSearchQueries = redditDiscovery.searchQueries || redditSeeds.searchQueries || [];
const xSearchQueries = xDiscovery.searchQueries || xSeeds.searchQueries || [];
const blockedSubreddits = new Set(redditDiscovery.blockedSubreddits || []);
const minRelevanceScore = Number(discovery.minRelevanceScore || 3);
const maxCandidatesPerPlatform = Number(discovery.maxCandidatesPerPlatform || 8);

function redditSearchUrl(query, subreddit = "") {
  const params = new URLSearchParams({
    q: query,
    sort: "new",
    t: "week"
  });
  if (subreddit) params.set("restrict_sr", "1");
  const prefix = subreddit ? `https://www.reddit.com/r/${subreddit}/search/` : "https://www.reddit.com/search/";
  return `${prefix}?${params.toString()}`;
}

function xSearchUrl(query) {
  const params = new URLSearchParams({
    q: `${query} -filter:replies`,
    f: "live"
  });
  return `https://x.com/search?${params.toString()}`;
}

async function getRedditBearerToken() {
  if (redditAccessToken) return redditAccessToken;
  if (!redditClientId || !redditClientSecret) return "";

  const response = await fetch("https://www.reddit.com/api/v1/access_token", {
    method: "POST",
    headers: {
      authorization: `Basic ${Buffer.from(`${redditClientId}:${redditClientSecret}`).toString("base64")}`,
      "content-type": "application/x-www-form-urlencoded",
      "user-agent": userAgent
    },
    body: new URLSearchParams({ grant_type: "client_credentials" })
  });

  if (!response.ok) {
    const body = await response.text();
    throw new Error(`Reddit OAuth failed: ${response.status} ${body}`);
  }

  const payload = await response.json();
  return payload.access_token || "";
}

async function redditGet(pathname, token) {
  const response = await fetch(`https://oauth.reddit.com${pathname}`, {
    headers: {
      authorization: `Bearer ${token}`,
      "user-agent": userAgent
    }
  });

  if (!response.ok) {
    const body = await response.text();
    throw new Error(`Reddit API failed for ${pathname}: ${response.status} ${body.slice(0, 300)}`);
  }

  return response.json();
}

function relevanceScore(text) {
  const haystack = text.toLowerCase();
  const matches = seeds.intentKeywords.filter((keyword) => haystack.includes(keyword.toLowerCase()));
  const questionBoost = /(\?|how do i|recommend|alternative|workflow|tool|app|save|capture|anyone use)/i.test(haystack) ? 1 : 0;
  return new Set(matches).size + questionBoost;
}

function classifyOpportunity({ text, rulesText = "", locked = false, archived = false }) {
  const lower = text.toLowerCase();
  const asksForTools = /(recommend|alternative|tool|app|workflow|how do i|what do you use|anyone use|looking for)/i.test(lower);
  const strictRules = /(no self.?promo|self.?promotion|advertis|promotion|spam|no links)/i.test(rulesText);
  const linkAllowed = asksForTools && !strictRules && discovery.disallowLinksUnlessAsked !== true;

  if (locked || archived) return { action: "skip", risk: "locked_or_archived", linkAllowed: false };
  if (strictRules && !asksForTools) return { action: "answer_only", risk: "strict_self_promo_rules", linkAllowed: false };
  if (asksForTools) return { action: "soft_mention_with_disclosure", risk: linkAllowed ? "medium" : "medium_no_link", linkAllowed };
  return { action: "answer_only", risk: "low_relevance_to_product_mention", linkAllowed: false };
}

function draftRedditComment(classification) {
  const templates = redditSeeds.commentTemplates || [];
  const base = [templates[0] || "I would separate capture from organization: save the useful fragment first, then decide later where it belongs."];

  if (classification.action === "soft_mention_with_disclosure") {
    base.push("");
    base.push("Bias note: I am building OmniSift, which is aimed at this exact capture layer. If you try any tool in this category, I would judge it by how quickly it handles snippets from AI answers, web pages, chats, and screenshots, not by how many editor features it has.");
    if (classification.linkAllowed) base.push("Website: https://omnisift.app/");
  }

  return base.join("\n");
}

function draftXReply(classification) {
  const templates = xSeeds.commentTemplates || [];
  const base = templates[0] || "I would separate capture from organization here. Save the useful fragment first, then decide later where it belongs.";
  if (classification.action !== "soft_mention_with_disclosure") return base;
  return `${base}\n\nBias note: I am building OmniSift around this exact iPhone capture layer, so I am not neutral here.`;
}

async function fetchRedditRules(subreddit, token) {
  try {
    const payload = await redditGet(`/r/${subreddit}/about/rules`, token);
    return (payload.rules || []).map((rule) => `${rule.short_name}: ${rule.description || ""}`).join("\n");
  } catch {
    return "";
  }
}

async function fetchRedditCandidates(token) {
  const candidates = [];

  for (const subreddit of seedSubreddits) {
    if (blockedSubreddits.has(subreddit)) continue;
    const rulesText = await fetchRedditRules(subreddit, token);

    for (const query of redditSearchQueries.slice(0, 4)) {
      const params = new URLSearchParams({
        q: query,
        restrict_sr: "1",
        sort: "new",
        t: "week",
        limit: "5"
      });
      const payload = await redditGet(`/r/${subreddit}/search?${params.toString()}`, token);
      for (const child of payload.data?.children || []) {
        const post = child.data;
        const text = `${post.title || ""}\n${post.selftext || ""}`;
        const score = relevanceScore(text);
        if (score < minRelevanceScore) continue;
        if (post.over_18 || post.quarantine || post.removed_by_category) continue;
        const classification = classifyOpportunity({
          text,
          rulesText,
          locked: post.locked,
          archived: post.archived
        });
        candidates.push({
          platform: "reddit",
          community: `r/${subreddit}`,
          query,
          score,
          title: post.title,
          url: `https://www.reddit.com${post.permalink}`,
          createdUtc: post.created_utc,
          numComments: post.num_comments,
          classification,
          draft: draftRedditComment(classification)
        });
      }
    }
  }

  const unique = new Map();
  for (const candidate of candidates.sort((a, b) => b.score - a.score || b.createdUtc - a.createdUtc)) {
    if (!unique.has(candidate.url)) unique.set(candidate.url, candidate);
  }
  return [...unique.values()].slice(0, maxCandidatesPerPlatform);
}

function buildXReviewCandidates() {
  return xSearchQueries.slice(0, maxCandidatesPerPlatform).map((query) => {
    const classification = classifyOpportunity({ text: query });
    return {
      platform: "x",
      community: "X search",
      query,
      score: relevanceScore(query),
      title: query,
      url: xSearchUrl(query),
      classification,
      draft: draftXReply(classification)
    };
  });
}

function renderCandidate(candidate, index) {
  return [
    `## ${index + 1}. ${candidate.platform.toUpperCase()} - ${candidate.title}`,
    "",
    `- URL: ${candidate.url}`,
    `- Place: ${candidate.community}`,
    `- Query: ${candidate.query}`,
    `- Relevance score: ${candidate.score}`,
    `- Suggested action: ${candidate.classification.action}`,
    `- Risk: ${candidate.classification.risk}`,
    `- Link allowed by heuristic: ${candidate.classification.linkAllowed ? "yes" : "no"}`,
    ...(candidate.numComments === undefined ? [] : [`- Comments: ${candidate.numComments}`]),
    "",
    "Draft reply:",
    "",
    "```text",
    candidate.draft,
    "```",
    ""
  ].join("\n");
}

function renderReport({ redditCandidates, xCandidates, redditStatus }) {
  const redditSearchLinks = redditSearchQueries.flatMap((query) => [
    `- Reddit global: [${query}](${redditSearchUrl(query)})`,
    ...seedSubreddits.slice(0, 6).map((subreddit) => `  - r/${subreddit}: [${query}](${redditSearchUrl(query, subreddit)})`)
  ]);
  const xSearchLinks = xSearchQueries.map((query) => `- X: [${query}](${xSearchUrl(query)})`);

  return [
    `# OmniSift Social Conversation Radar - ${reportDate}`,
    "",
    `Generated: ${new Date().toISOString()}`,
    "",
    `Reddit API status: ${redditStatus}`,
    "",
    "Operating rules:",
    "",
    ...seeds.commentRules.map((rule) => `- ${rule}`),
    "",
    "## Best Candidate Replies",
    "",
    ...(redditCandidates.length || xCandidates.length
      ? [...redditCandidates, ...xCandidates].map(renderCandidate)
      : ["No live candidates were collected. Use the review links below."]),
    "",
    "## Review Links",
    "",
    ...xSearchLinks,
    "",
    ...redditSearchLinks,
    "",
    "## Community Seeds",
    "",
    ...seedSubreddits.map((subreddit) => `- r/${subreddit}`),
    ""
  ].join("\n");
}

if (discovery.enabled !== true) {
  console.log("Conversation discovery is disabled in Growth/promotion-policy.json.");
  process.exit(0);
}

let redditCandidates = [];
let redditStatus = "not configured; generated review links only";

try {
  const token = await getRedditBearerToken();
  if (token) {
    redditCandidates = await fetchRedditCandidates(token);
    redditStatus = `official Reddit API collected ${redditCandidates.length} candidate(s)`;
  }
} catch (error) {
  redditStatus = `official Reddit API unavailable: ${error.message}`;
}

const xCandidates = xDiscovery.enabled === false ? [] : buildXReviewCandidates();

fs.mkdirSync(outboxDir, { recursive: true });
const reportPath = path.join(outboxDir, `${reportDate}.md`);
fs.writeFileSync(reportPath, renderReport({ redditCandidates, xCandidates, redditStatus }));

console.log(`Generated ${path.relative(root, reportPath)}.`);
console.log(redditStatus);
